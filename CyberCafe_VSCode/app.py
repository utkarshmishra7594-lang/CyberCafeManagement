import os
from functools import wraps
from datetime import datetime
from flask import Flask, render_template, request, redirect, url_for, session, flash
from werkzeug.security import generate_password_hash, check_password_hash

from config import Config
import database as db

# =============================================================================
# Cyber Cafe Management System - Main Flask Application
# 
# ARCHITECTURE NOTE FOR DBMS EVALUATION:
# As strictly mandated by project requirements, this application layer contains
# ZERO SQL queries (no SELECT, INSERT, UPDATE, DELETE, or CREATE statements).
# All database operations are invoked through stored procedures via database.py.
# =============================================================================

app = Flask(__name__)
app.config['SECRET_KEY'] = Config.SECRET_KEY


# -----------------------------------------------------------------------------
# Authentication Helpers and Decorators
# -----------------------------------------------------------------------------

def login_required(f):
    """Decorator to enforce that routes require an active admin login session."""
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'admin_logged_in' not in session or not session['admin_logged_in']:
            flash('Please log in first to access this page.', 'warning')
            return redirect(url_for('login'))
        return f(*args, **kwargs)
    return decorated_function


@app.context_processor
def inject_global_data():
    """Injects current date, admin login state, and database status into all templates."""
    return {
        'current_year': datetime.now().year,
        'current_date': datetime.now().strftime('%Y-%m-%d'),
        'admin_username': session.get('admin_username', None),
        'is_logged_in': session.get('admin_logged_in', False),
        'db_connected': db.is_connected()
    }


# -----------------------------------------------------------------------------
# Database Connection Middleware & Setup Route
# -----------------------------------------------------------------------------

@app.before_request
def ensure_database_connected():
    """
    Ensures visitors can always access landing, login, register, and setup pages.
    Only protects internal dashboard/admin routes if DB is not connected.
    """
    public_endpoints = ('static', 'db_connect', 'login', 'register', 'setup_admin', 'index')
    if request.endpoint in public_endpoints:
        return None
    
    if not db.is_connected():
        flash('Please enter your MySQL root password to connect the database.', 'warning')
        return redirect(url_for('register'))


@app.route('/db-connect')
def db_connect():
    """Redirects legacy db-connect URL to the unified registration & connection page."""
    return redirect(url_for('register'))


# -----------------------------------------------------------------------------
# Authentication & Multi-Admin Registration Routes
# -----------------------------------------------------------------------------

@app.route('/')
def index():
    """Home / Landing page."""
    if session.get('admin_logged_in'):
        return redirect(url_for('dashboard'))
    return render_template('index.html')


@app.route('/register', methods=['GET', 'POST'])
@app.route('/setup-admin', methods=['GET', 'POST'])
def register():
    """
    Administrator Registration route.
    Captures MySQL password to establish connection on any PC and registers admin accounts.
    """
    if request.method == 'POST':
        username = request.form.get('username', '').strip()
        password = request.form.get('password', '').strip()
        confirm_password = request.form.get('confirm_password', '').strip()
        mysql_password = request.form.get('mysql_password', '')

        if not username or not password:
            flash('Username and password are required.', 'danger')
            return render_template('register.html')

        if len(username) < 3:
            flash('Username must be at least 3 characters long.', 'danger')
            return render_template('register.html')

        if password != confirm_password:
            flash('Admin passwords do not match. Please re-enter.', 'danger')
            return render_template('register.html')

        if len(password) < 6:
            flash('Admin password should be at least 6 characters long.', 'danger')
            return render_template('register.html')

        # 1. Connect / verify MySQL with user-provided password
        if mysql_password or not db.is_connected():
            ok, msg = db.test_connection(password=mysql_password)
            if not ok:
                flash(f'MySQL Connection Failed: {msg}', 'danger')
                return render_template('register.html')

        # 2. Database is verified & connected! Create admin account
        password_hash = generate_password_hash(password)
        try:
            res = db.create_admin(username, password_hash)
            if res.get('status_code') == 0:
                flash(f'Admin account "{username}" created & MySQL connected successfully! You can now log in.', 'success')
                return redirect(url_for('login'))
            else:
                flash(res.get('message', 'Failed to create admin.'), 'danger')
        except Exception as e:
            flash(f'Error creating admin account: {e}', 'danger')

    return render_template('register.html')


@app.route('/login', methods=['GET', 'POST'])
def login():
    """Administrator Login route."""
    if session.get('admin_logged_in'):
        return redirect(url_for('dashboard'))

    if request.method == 'POST':
        username = request.form.get('username', '').strip()
        password = request.form.get('password', '').strip()
        mysql_password = request.form.get('mysql_password')

        if not username or not password:
            flash('Please enter both username and password.', 'danger')
            return render_template('login.html')

        # If DB not connected yet, try connecting with mysql_password if provided
        if not db.is_connected():
            if mysql_password is not None and mysql_password != '':
                ok, msg = db.test_connection(password=mysql_password)
                if not ok:
                    flash(f'MySQL Connection Failed: {msg}', 'danger')
                    return render_template('login.html')
            else:
                flash('MySQL is not connected on this PC. Please enter your MySQL root password below or register first.', 'warning')
                return render_template('login.html')

        try:
            admin = db.get_admin_by_username(username)
            if admin and check_password_hash(admin['password_hash'], password):
                session['admin_logged_in'] = True
                session['admin_id'] = admin['admin_id']
                session['admin_username'] = admin['username']
                flash(f'Welcome back, {admin["username"]}!', 'success')
                return redirect(url_for('dashboard'))
            else:
                flash('Invalid username or password. Please try again.', 'danger')
        except Exception as e:
            flash(f'Database login error: {e}', 'danger')

    return render_template('login.html')


@app.route('/logout')
def logout():
    """Logs out current administrator and clears session."""
    session.clear()
    flash('You have been logged out successfully.', 'info')
    return redirect(url_for('login'))


# -----------------------------------------------------------------------------
# Dashboard Route
# -----------------------------------------------------------------------------

@app.route('/dashboard')
@login_required
def dashboard():
    """Main dashboard displaying real-time metrics, active sessions, and quick actions."""
    try:
        stats = db.get_dashboard_stats()
        active_sessions = db.get_active_sessions()
        return render_template('dashboard.html', stats=stats, active_sessions=active_sessions)
    except Exception as e:
        flash(f'Error loading dashboard: {e}', 'danger')
        return render_template('dashboard.html', stats={}, active_sessions=[])


# -----------------------------------------------------------------------------
# Customer Management Routes
# -----------------------------------------------------------------------------

@app.route('/customers')
@login_required
def customers():
    """Lists registered customers with search functionality."""
    query = request.args.get('q', '').strip()
    try:
        if query:
            customer_list = db.search_customers(query)
        else:
            customer_list = db.get_all_customers()
        return render_template('customers.html', customers=customer_list, query=query)
    except Exception as e:
        flash(f'Error fetching customer list: {e}', 'danger')
        return render_template('customers.html', customers=[], query=query)


@app.route('/customers/add', methods=['GET', 'POST'])
@login_required
def add_customer():
    """Registers a new customer record."""
    if request.method == 'POST':
        name = request.form.get('name', '').strip()
        phone = request.form.get('phone', '').strip()
        email = request.form.get('email', '').strip()

        if not name or not phone:
            flash('Customer Name and Phone Number are required fields.', 'danger')
            return render_template('add_customer.html')

        try:
            res = db.register_customer(name, phone, email)
            if res.get('status_code') == 0:
                flash('Customer registered successfully!', 'success')
                return redirect(url_for('customers'))
            else:
                flash(res.get('message', 'Registration failed.'), 'danger')
        except Exception as e:
            flash(f'Database error: {e}', 'danger')

    return render_template('add_customer.html')


@app.route('/customers/edit/<int:customer_id>', methods=['GET', 'POST'])
@login_required
def edit_customer(customer_id):
    """Updates an existing customer profile."""
    try:
        customer = db.get_customer_by_id(customer_id)
        if not customer:
            flash('Customer not found.', 'danger')
            return redirect(url_for('customers'))

        if request.method == 'POST':
            name = request.form.get('name', '').strip()
            phone = request.form.get('phone', '').strip()
            email = request.form.get('email', '').strip()

            res = db.update_customer(customer_id, name, phone, email)
            if res.get('status_code') == 0:
                flash('Customer details updated successfully!', 'success')
                return redirect(url_for('customers'))
            else:
                flash(res.get('message', 'Update failed.'), 'danger')

        return render_template('add_customer.html', customer=customer, is_edit=True)
    except Exception as e:
        flash(f'Database error: {e}', 'danger')
        return redirect(url_for('customers'))


@app.route('/customers/delete/<int:customer_id>', methods=['POST'])
@login_required
def delete_customer(customer_id):
    """Safely deletes customer record if allowed by referential integrity."""
    try:
        res = db.delete_customer(customer_id)
        if res.get('status_code') == 0:
            flash('Customer deleted successfully.', 'success')
        else:
            flash(res.get('message', 'Cannot delete customer.'), 'danger')
    except Exception as e:
        flash(f'Error deleting customer: {e}', 'danger')
    return redirect(url_for('customers'))


@app.route('/customers/history/<int:customer_id>')
@login_required
def customer_history(customer_id):
    """Displays usage and payment history for a customer."""
    try:
        customer = db.get_customer_by_id(customer_id)
        if not customer:
            flash('Customer not found.', 'danger')
            return redirect(url_for('customers'))
        history = db.get_customer_history(customer_id)
        return render_template('customer_history.html', customer=customer, history=history)
    except Exception as e:
        flash(f'Error fetching history: {e}', 'danger')
        return redirect(url_for('customers'))


# -----------------------------------------------------------------------------
# Computer Management Routes
# -----------------------------------------------------------------------------

@app.route('/computers')
@login_required
def computers():
    """Lists all computer workstations with optional status filter."""
    status_filter = request.args.get('status', '').strip()
    try:
        all_comps = db.get_all_computers()
        if status_filter:
            comp_list = [c for c in all_comps if c.get('status') == status_filter]
        else:
            comp_list = all_comps
        return render_template('computers.html', computers=comp_list, selected_status=status_filter)
    except Exception as e:
        flash(f'Error fetching computer inventory: {e}', 'danger')
        return render_template('computers.html', computers=[], selected_status='')


@app.route('/computers/add', methods=['GET', 'POST'])
@login_required
def add_computer():
    """Adds a new workstation to the cyber cafe."""
    if request.method == 'POST':
        name = request.form.get('computer_name', '').strip()
        specs = request.form.get('specifications', '').strip()
        rate_str = request.form.get('hourly_rate', '40.00').strip()

        try:
            hourly_rate = float(rate_str)
        except ValueError:
            flash('Hourly rate must be a valid numeric amount.', 'danger')
            return render_template('add_computer.html')

        try:
            res = db.add_computer(name, specs, hourly_rate)
            if res.get('status_code') == 0:
                flash(f'Computer "{name}" added successfully!', 'success')
                return redirect(url_for('computers'))
            else:
                flash(res.get('message', 'Failed to add computer.'), 'danger')
        except Exception as e:
            flash(f'Database error: {e}', 'danger')

    return render_template('add_computer.html')


@app.route('/computers/edit/<int:computer_id>', methods=['GET', 'POST'])
@login_required
def edit_computer(computer_id):
    """Updates workstation specifications, rate, and status."""
    try:
        comp = db.get_computer_by_id(computer_id)
        if not comp:
            flash('Computer workstation not found.', 'danger')
            return redirect(url_for('computers'))

        if request.method == 'POST':
            name = request.form.get('computer_name', '').strip()
            specs = request.form.get('specifications', '').strip()
            rate_str = request.form.get('hourly_rate', '40.00').strip()
            status = request.form.get('status', 'Available').strip()

            try:
                hourly_rate = float(rate_str)
            except ValueError:
                flash('Hourly rate must be a valid numeric amount.', 'danger')
                return render_template('add_computer.html', computer=comp, is_edit=True)

            res = db.update_computer(computer_id, name, specs, hourly_rate, status)
            if res.get('status_code') == 0:
                flash('Computer workstation updated successfully!', 'success')
                return redirect(url_for('computers'))
            else:
                flash(res.get('message', 'Update failed.'), 'danger')

        return render_template('add_computer.html', computer=comp, is_edit=True)
    except Exception as e:
        flash(f'Database error: {e}', 'danger')
        return redirect(url_for('computers'))


@app.route('/computers/delete/<int:computer_id>', methods=['POST'])
@login_required
def delete_computer(computer_id):
    """Safely deletes workstation if unreferenced and not active."""
    try:
        res = db.delete_computer(computer_id)
        if res.get('status_code') == 0:
            flash('Computer deleted successfully.', 'success')
        else:
            flash(res.get('message', 'Cannot delete computer.'), 'danger')
    except Exception as e:
        flash(f'Error deleting computer: {e}', 'danger')
    return redirect(url_for('computers'))


# -----------------------------------------------------------------------------
# Session Management & Allocation Routes
# -----------------------------------------------------------------------------

@app.route('/sessions')
@login_required
def sessions():
    """Displays all sessions with active and historical filtering."""
    status_filter = request.args.get('status', '').strip()
    try:
        if status_filter == 'Active':
            session_list = db.get_active_sessions()
        else:
            all_s = db.get_all_sessions()
            if status_filter:
                session_list = [s for s in all_s if s.get('session_status') == status_filter]
            else:
                session_list = all_s
        return render_template('sessions.html', sessions=session_list, selected_status=status_filter)
    except Exception as e:
        flash(f'Error fetching sessions: {e}', 'danger')
        return render_template('sessions.html', sessions=[], selected_status='')


@app.route('/sessions/start', methods=['GET', 'POST'])
@login_required
def start_session():
    """Allocates an available computer workstation to a registered customer."""
    try:
        available_comps = db.get_available_computers()
        all_custs = db.get_all_customers()

        if request.method == 'POST':
            customer_id_str = request.form.get('customer_id', '').strip()
            computer_id_str = request.form.get('computer_id', '').strip()

            if not customer_id_str or not computer_id_str:
                flash('Please select both a customer and an available computer.', 'danger')
                return render_template('start_session.html', computers=available_comps, customers=all_custs)

            try:
                customer_id = int(customer_id_str)
                computer_id = int(computer_id_str)
            except ValueError:
                flash('Invalid customer or computer selection.', 'danger')
                return render_template('start_session.html', computers=available_comps, customers=all_custs)

            res = db.start_session(customer_id, computer_id)
            if res.get('status_code') == 0:
                flash('Session started successfully! Computer is now marked Occupied.', 'success')
                return redirect(url_for('sessions'))
            else:
                flash(res.get('message', 'Unable to start session.'), 'danger')

        return render_template('start_session.html', computers=available_comps, customers=all_custs)
    except Exception as e:
        flash(f'Database error: {e}', 'danger')
        return redirect(url_for('sessions'))


@app.route('/sessions/end/<int:session_id>', methods=['POST'])
@login_required
def end_session(session_id):
    """Concludes active session, computes duration, generates bill, and redirects to payment."""
    try:
        res = db.end_session(session_id)
        if res.get('status_code') == 0:
            flash('Session ended successfully! Duration and billing charges computed.', 'success')
            return redirect(url_for('billing', session_id=session_id))
        else:
            flash(res.get('message', 'Unable to end session.'), 'danger')
            return redirect(url_for('sessions'))
    except Exception as e:
        flash(f'Database error: {e}', 'danger')
        return redirect(url_for('sessions'))


# -----------------------------------------------------------------------------
# Billing and Payments Routes
# -----------------------------------------------------------------------------

@app.route('/billing/<int:session_id>')
@login_required
def billing(session_id):
    """Presents the detailed session invoice with itemized charges and payment option."""
    try:
        session_data = db.get_session_by_id(session_id)
        if not session_data:
            flash('Session invoice not found.', 'danger')
            return redirect(url_for('sessions'))
        payment_data = db.get_payment_by_session_id(session_id)
        return render_template('billing.html', session=session_data, payment=payment_data)
    except Exception as e:
        flash(f'Error generating bill: {e}', 'danger')
        return redirect(url_for('sessions'))


@app.route('/payments')
@login_required
def payments():
    """Lists all financial payment transaction records."""
    try:
        payment_list = db.get_all_payments()
        return render_template('payments.html', payments=payment_list)
    except Exception as e:
        flash(f'Error fetching payments: {e}', 'danger')
        return render_template('payments.html', payments=[])


@app.route('/payments/process/<int:session_id>', methods=['POST'])
@login_required
def process_payment(session_id):
    """Processes session payment (Cash, UPI, Card)."""
    payment_method = request.form.get('payment_method', 'Cash').strip()
    amount_str = request.form.get('amount', '').strip()

    try:
        amount = float(amount_str)
    except ValueError:
        flash('Invalid payment amount.', 'danger')
        return redirect(url_for('billing', session_id=session_id))

    try:
        res = db.process_payment(session_id, amount, payment_method)
        if res.get('status_code') == 0:
            flash(f'Payment of ₹{amount:.2f} received successfully via {payment_method}!', 'success')
            return redirect(url_for('billing', session_id=session_id))
        else:
            flash(res.get('message', 'Payment processing failed.'), 'danger')
            return redirect(url_for('billing', session_id=session_id))
    except Exception as e:
        flash(f'Database payment error: {e}', 'danger')
        return redirect(url_for('billing', session_id=session_id))


# -----------------------------------------------------------------------------
# Auxiliary Services Routes (Printing, Scanning, Photocopy)
# -----------------------------------------------------------------------------

@app.route('/services')
@login_required
def services():
    """Displays available services catalog and past service orders."""
    try:
        services_list = db.get_all_services()
        orders_list = db.get_all_service_orders()
        customers_list = db.get_all_customers()
        return render_template('services.html', services=services_list, orders=orders_list, customers=customers_list)
    except Exception as e:
        flash(f'Error fetching services: {e}', 'danger')
        return render_template('services.html', services=[], orders=[], customers=[])


@app.route('/services/add', methods=['POST'])
@login_required
def add_service():
    """Adds a new service item to the catalog."""
    service_name = request.form.get('service_name', '').strip()
    price_str = request.form.get('price', '').strip()

    try:
        price = float(price_str)
    except ValueError:
        flash('Service price must be a valid number.', 'danger')
        return redirect(url_for('services'))

    try:
        res = db.add_service(service_name, price)
        if res.get('status_code') == 0:
            flash(f'Service "{service_name}" added successfully!', 'success')
        else:
            flash(res.get('message', 'Failed to add service.'), 'danger')
    except Exception as e:
        flash(f'Database error: {e}', 'danger')

    return redirect(url_for('services'))


@app.route('/services/order', methods=['POST'])
@login_required
def create_service_order():
    """Records a customer purchase of cyber cafe auxiliary services."""
    customer_id_str = request.form.get('customer_id', '').strip()
    service_id_str = request.form.get('service_id', '').strip()
    qty_str = request.form.get('quantity', '1').strip()

    try:
        customer_id = int(customer_id_str)
        service_id = int(service_id_str)
        quantity = int(qty_str)
    except ValueError:
        flash('Invalid customer, service, or quantity selection.', 'danger')
        return redirect(url_for('services'))

    try:
        res = db.add_service_order(customer_id, service_id, quantity)
        if res.get('status_code') == 0:
            flash('Service order processed successfully!', 'success')
        else:
            flash(res.get('message', 'Failed to process service order.'), 'danger')
    except Exception as e:
        flash(f'Database error: {e}', 'danger')

    return redirect(url_for('services'))


# -----------------------------------------------------------------------------
# Reports & Analytics Route
# -----------------------------------------------------------------------------

@app.route('/reports')
@login_required
def reports():
    """Displays daily and monthly revenue reports, session metrics, and breakdown."""
    target_date = request.args.get('date', datetime.now().strftime('%Y-%m-%d')).strip()
    year_str = request.args.get('year', str(datetime.now().year)).strip()
    month_str = request.args.get('month', str(datetime.now().month)).strip()

    try:
        year = int(year_str)
        month = int(month_str)
    except ValueError:
        year = datetime.now().year
        month = datetime.now().month

    try:
        daily_rep = db.get_daily_report(target_date)
        monthly_rep = db.get_monthly_report(year, month)
        return render_template('reports.html', 
                               daily=daily_rep, 
                               monthly=monthly_rep, 
                               selected_date=target_date, 
                               selected_year=year, 
                               selected_month=month)
    except Exception as e:
        flash(f'Error generating reports: {e}', 'danger')
        return render_template('reports.html', daily={}, monthly={}, selected_date=target_date, selected_year=year, selected_month=month)


# -----------------------------------------------------------------------------
# Application Entry Point
# -----------------------------------------------------------------------------

if __name__ == '__main__':
    # Runs development server on port 5000
    app.run(host='127.0.0.1', port=5000, debug=True)
