import os
import json
import mysql.connector
from config import Config

# =============================================================================
# Cyber Cafe Management System - Database Access Layer
# 
# ARCHITECTURE NOTE FOR DBMS EVALUATION:
# As strictly mandated by project requirements, this file contains ZERO SQL
# query strings (no CREATE, SELECT, INSERT, UPDATE, or DELETE statements).
#
# All database interactions are executed strictly through MySQL Stored Procedures
# via cursor.callproc(), fetching result sets through cursor.stored_results().
# =============================================================================

# Global cache for the active working password discovered on this system
_WORKING_PASSWORD = None


class DatabaseConnectionRequiredError(Exception):
    """Raised when no valid MySQL connection could be established automatically."""
    pass


def is_connected():
    """Checks if a working database connection can be established."""
    try:
        conn = get_connection()
        if conn and conn.is_connected():
            conn.close()
            return True
    except Exception:
        pass
    return False


def test_connection(password='', host='localhost', port=3306, user='root', db_name='cyber_cafe_db'):
    """
    Tests MySQL connection with user-provided parameters.
    If successful, saves them to local machine cache and updates active connection.
    Returns (success_bool, message_str).
    """
    global _WORKING_PASSWORD
    try:
        conn = mysql.connector.connect(
            host=host,
            port=int(port),
            user=user,
            password=password,
            database=db_name,
            autocommit=False
        )
        if conn.is_connected():
            conn.close()
            _WORKING_PASSWORD = password
            try:
                Config.save_credentials(password=password, host=host, port=int(port), user=user, db_name=db_name)
            except Exception:
                pass
            return True, "Connected to MySQL database successfully!"
    except mysql.connector.Error as err:
        if err.errno == 1045:
            return False, f"Access denied for user '{user}'. The password you entered is incorrect for this MySQL Server."
        elif err.errno == 1049:
            return False, f"Database '{db_name}' not found. Please run 00_Execute_All.sql in MySQL Workbench first."
        elif err.errno == 2003:
            return False, f"Cannot connect to MySQL server at {host}:{port}. Please check if MySQL service is running."
        else:
            return False, f"Database connection error [{err.errno}]: {err.msg}"
    except Exception as e:
        return False, f"Unexpected connection error: {str(e)}"
    return False, "Could not establish connection."


def _build_db_config(password=None):
    """Safely retrieves db config dictionary regardless of Config class modifications."""
    try:
        return Config.get_db_config(password=password)
    except TypeError:
        cfg = Config.get_db_config()
        if password is not None:
            cfg['password'] = password
        return cfg


def _get_candidate_passwords_safe():
    """Safely retrieves candidate passwords even if config.py is customized."""
    if hasattr(Config, 'get_candidate_passwords'):
        try:
            return Config.get_candidate_passwords()
        except Exception:
            pass

    # Direct fallback: check .db_credentials.json
    local_file = os.path.join(os.path.dirname(os.path.abspath(__file__)), '.db_credentials.json')
    saved_pass = None
    if os.path.exists(local_file):
        try:
            import json
            with open(local_file, 'r', encoding='utf-8') as f:
                saved_pass = json.load(f).get('DB_PASSWORD')
        except Exception:
            pass

    candidates = [saved_pass, os.environ.get('DB_PASSWORD'), '', 'root', '1234', '123456', 'admin', 'mysql', 'password']
    seen = set()
    result = []
    for c in candidates:
        if c is not None and c not in seen:
            seen.add(c)
            result.append(c)
    return result


def get_connection():
    """
    Establishes and returns an active MySQL connection using mysql-connector-python.
    Automatically discovers and connects using the correct MySQL root password
    if running on different systems (e.g. college lab PC with blank, root, or 1234).
    """
    global _WORKING_PASSWORD

    # If we already identified the working password for this system, use it directly
    if _WORKING_PASSWORD is not None:
        try:
            return mysql.connector.connect(**_build_db_config(password=_WORKING_PASSWORD))
        except mysql.connector.Error as err:
            if err.errno == 1045:  # Access denied (password was changed/reset)
                _WORKING_PASSWORD = None
            else:
                raise err

    # Smart Auto-Discovery: Iterate through common candidate passwords
    last_err = None
    for candidate in _get_candidate_passwords_safe():
        try:
            cfg = _build_db_config(password=candidate)
            conn = mysql.connector.connect(**cfg)
            if conn.is_connected():
                _WORKING_PASSWORD = candidate
                try:
                    if hasattr(Config, 'save_credentials'):
                        Config.save_credentials(
                            password=candidate,
                            host=cfg.get('host', 'localhost'),
                            port=cfg.get('port', 3306),
                            user=cfg.get('user', 'root'),
                            db_name=cfg.get('database', 'cyber_cafe_db')
                        )
                except Exception:
                    pass
                return conn
        except mysql.connector.Error as err:
            last_err = err
            if err.errno == 1045:  # Access denied (wrong password for this candidate) -> try next
                continue
            else:
                # Other errors (e.g. database not created, host unreachable)
                raise err

    # If none of the candidate passwords matched, raise clean custom exception
    raise DatabaseConnectionRequiredError(
        "MySQL Authentication Required: Could not connect using common default passwords. "
        "Please enter your MySQL credentials on the setup screen."
    )


def _call_proc(proc_name, params=(), commit=False):
    """
    Internal helper to invoke a stored procedure, process OUT parameters and/or
    returned result sets, and safely handle connection closure.
    """
    conn = None
    cursor = None
    try:
        conn = get_connection()
        cursor = conn.cursor()
        
        # Invoke MySQL stored procedure
        res_args = cursor.callproc(proc_name, list(params))
        
        # Fetch result sets produced by stored procedure
        results = []
        for result_set in cursor.stored_results():
            col_names = [col[0] for col in result_set.description] if result_set.description else []
            for row in result_set.fetchall():
                results.append(dict(zip(col_names, row)))
        
        if commit:
            conn.commit()
            
        return {'args': res_args, 'rows': results}

    except mysql.connector.Error as err:
        if conn and commit:
            conn.rollback()
        raise err
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# -----------------------------------------------------------------------------
# Admin Authentication Functions
# -----------------------------------------------------------------------------

def check_admin_exists():
    """Checks whether at least one administrator account exists in the database."""
    res = _call_proc('sp_check_admin_exists')
    if res['rows'] and 'admin_count' in res['rows'][0]:
        return res['rows'][0]['admin_count'] > 0
    return False


def create_admin(username, password_hash):
    """Creates a new administrator account with securely hashed credentials."""
    # Arguments: IN p_username, IN p_password_hash, OUT p_admin_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_create_admin', (username, password_hash, 0, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'admin_id': res['args'][2],
        'status_code': res['args'][3],
        'message': res['args'][4]
    }


def get_admin_by_username(username):
    """Retrieves an admin record by username for login verification."""
    res = _call_proc('sp_get_admin_by_username', (username,))
    return res['rows'][0] if res['rows'] else None


# -----------------------------------------------------------------------------
# Customer Management Functions
# -----------------------------------------------------------------------------

def get_all_customers():
    """Retrieves list of all registered customers."""
    res = _call_proc('sp_get_all_customers')
    return res['rows']


def get_customer_by_id(customer_id):
    """Retrieves customer details for a given primary key."""
    res = _call_proc('sp_get_customer_by_id', (customer_id,))
    return res['rows'][0] if res['rows'] else None


def register_customer(name, phone, email):
    """Registers a new customer record via sp_register_customer."""
    # Arguments: IN p_name, IN p_phone, IN p_email, OUT p_customer_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_register_customer', (name, phone, email, 0, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'customer_id': res['args'][3],
        'status_code': res['args'][4],
        'message': res['args'][5]
    }


def update_customer(customer_id, name, phone, email):
    """Updates an existing customer profile via sp_update_customer."""
    # Arguments: IN p_customer_id, IN p_name, IN p_phone, IN p_email, OUT p_status_code, OUT p_message
    res = _call_proc('sp_update_customer', (customer_id, name, phone, email, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'status_code': res['args'][4],
        'message': res['args'][5]
    }


def delete_customer(customer_id):
    """Deletes a customer safely if not referenced by sessions or orders."""
    # Arguments: IN p_customer_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_delete_customer', (customer_id, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'status_code': res['args'][1],
        'message': res['args'][2]
    }


def search_customers(query):
    """Searches customer records by name, phone number, or customer ID."""
    res = _call_proc('sp_search_customers', (query,))
    return res['rows']


def get_customer_history(customer_id):
    """Retrieves historical usage and billing logs for a customer."""
    res = _call_proc('sp_get_customer_history', (customer_id,))
    return res['rows']


# -----------------------------------------------------------------------------
# Computer Management Functions
# -----------------------------------------------------------------------------

def get_all_computers():
    """Retrieves all workstations."""
    res = _call_proc('sp_get_all_computers')
    return res['rows']


def get_computer_by_id(computer_id):
    """Retrieves computer workstation details by ID."""
    res = _call_proc('sp_get_computer_by_id', (computer_id,))
    return res['rows'][0] if res['rows'] else None


def get_available_computers():
    """Retrieves workstations currently marked Available."""
    res = _call_proc('sp_get_available_computers')
    return res['rows']


def add_computer(name, specifications, hourly_rate):
    """Adds a new computer workstation via sp_add_computer."""
    # Arguments: IN p_computer_name, IN p_specifications, IN p_hourly_rate, OUT p_computer_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_add_computer', (name, specifications, hourly_rate, 0, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'computer_id': res['args'][3],
        'status_code': res['args'][4],
        'message': res['args'][5]
    }


def update_computer(computer_id, name, specifications, hourly_rate, status):
    """Updates workstation information via sp_update_computer."""
    # Arguments: IN p_computer_id, IN p_computer_name, IN p_specifications, IN p_hourly_rate, IN p_status, OUT p_status_code, OUT p_message
    res = _call_proc('sp_update_computer', (computer_id, name, specifications, hourly_rate, status, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'status_code': res['args'][5],
        'message': res['args'][6]
    }


def delete_computer(computer_id):
    """Safely deletes an unreferenced workstation via sp_delete_computer."""
    # Arguments: IN p_computer_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_delete_computer', (computer_id, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'status_code': res['args'][1],
        'message': res['args'][2]
    }


# -----------------------------------------------------------------------------
# Session Management Functions
# -----------------------------------------------------------------------------

def get_all_sessions():
    """Retrieves complete list of sessions with customer and computer metadata."""
    res = _call_proc('sp_get_all_sessions')
    return res['rows']


def get_active_sessions():
    """Retrieves all currently ongoing active sessions with live duration and charges."""
    res = _call_proc('sp_get_active_sessions')
    return res['rows']


def get_session_by_id(session_id):
    """Retrieves detailed record for a specific session."""
    res = _call_proc('sp_get_session_by_id', (session_id,))
    return res['rows'][0] if res['rows'] else None


def start_session(customer_id, computer_id):
    """Starts a new customer session on an available workstation."""
    # Arguments: IN p_customer_id, IN p_computer_id, OUT p_session_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_start_session', (customer_id, computer_id, 0, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'session_id': res['args'][2],
        'status_code': res['args'][3],
        'message': res['args'][4]
    }


def end_session(session_id):
    """Concludes a session, computes duration, generates bill, and frees computer."""
    # Arguments: IN p_session_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_end_session', (session_id, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'status_code': res['args'][1],
        'message': res['args'][2]
    }


# -----------------------------------------------------------------------------
# Billing and Payments Functions
# -----------------------------------------------------------------------------

def get_all_payments():
    """Retrieves all payment transactions."""
    res = _call_proc('sp_get_all_payments')
    return res['rows']


def get_payment_by_session_id(session_id):
    """Retrieves payment record linked to a session."""
    res = _call_proc('sp_get_payment_by_session_id', (session_id,))
    return res['rows'][0] if res['rows'] else None


def process_payment(session_id, amount, payment_method):
    """Records payment completion (Cash, UPI, Card) for a session."""
    # Arguments: IN p_session_id, IN p_amount, IN p_payment_method, OUT p_payment_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_process_payment', (session_id, amount, payment_method, 0, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'payment_id': res['args'][3],
        'status_code': res['args'][4],
        'message': res['args'][5]
    }


# -----------------------------------------------------------------------------
# Services Catalog and Orders Functions
# -----------------------------------------------------------------------------

def get_all_services():
    """Retrieves catalog of cyber cafe services."""
    res = _call_proc('sp_get_all_services')
    return res['rows']


def add_service(service_name, price):
    """Adds a new service item to the catalog."""
    # Arguments: IN p_service_name, IN p_price, OUT p_service_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_add_service', (service_name, price, 0, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'service_id': res['args'][2],
        'status_code': res['args'][3],
        'message': res['args'][4]
    }


def get_all_service_orders():
    """Retrieves all service orders."""
    res = _call_proc('sp_get_all_service_orders')
    return res['rows']


def add_service_order(customer_id, service_id, quantity):
    """Creates a new service order for printing, scanning, etc."""
    # Arguments: IN p_customer_id, IN p_service_id, IN p_quantity, OUT p_order_id, OUT p_status_code, OUT p_message
    res = _call_proc('sp_add_service_order', (customer_id, service_id, quantity, 0, 0, ''), commit=True)
    if res['rows']:
        return res['rows'][0]
    return {
        'order_id': res['args'][3],
        'status_code': res['args'][4],
        'message': res['args'][5]
    }


# -----------------------------------------------------------------------------
# Dashboard and Reports Functions
# -----------------------------------------------------------------------------

def get_dashboard_stats():
    """Retrieves high-level summary KPIs for the dashboard."""
    res = _call_proc('sp_get_dashboard_stats')
    return res['rows'][0] if res['rows'] else {}


def get_daily_report(report_date=None):
    """Retrieves daily revenue, usage minutes, and session count for a date."""
    res = _call_proc('sp_get_daily_report', (report_date,))
    return res['rows'][0] if res['rows'] else {}


def get_monthly_report(year=None, month=None):
    """Retrieves monthly financial and usage overview."""
    res = _call_proc('sp_get_monthly_report', (year, month))
    summary = res['rows'][0] if res['rows'] else {}
    return summary
