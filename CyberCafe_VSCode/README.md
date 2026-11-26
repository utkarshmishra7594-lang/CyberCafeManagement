# 💻 CyberHub - Cyber Cafe Management System

> **College DBMS Full-Stack Academic Project**  
> **Technologies:** Python 3 (Flask) + MySQL 8.0 + HTML5 + CSS3 + Vanilla JavaScript  
> **Key Architecture:** Strict Two-Folder Separation with Zero SQL Query Strings in Application Code

---

## 📌 1. Project Introduction

The **Cyber Cafe Management System (CyberHub)** is a full-stack database management system engineered to automate the end-to-end operational workflows of a modern internet cafe. It manages workstation inventory, tracks live customer internet sessions, automatically calculates time-based usage bills, records digital and cash payment transactions, and processes auxiliary services like document printing, scanning, and photocopying.

Designed specifically for college DBMS course evaluations, this system showcases enterprise-grade relational database principles: **pure stored procedure data access**, **ACID-compliant transactions**, **relational constraints (FKs & CHECKs)**, **database views**, and **triggers**.

---

## 🎯 2. Project Objectives

1. **Eliminate Raw SQL from Application Code**: Decouple business logic into MySQL Stored Procedures, preventing SQL injection vulnerabilities and adhering to real-world database tier architecture.
2. **Automate Workstation Billing**: Dynamically calculate internet usage charges based on elapsed minutes and computer hourly rates.
3. **Concurrency & Resource Management**: Prevent double-booking by locking workstation status to `Occupied` upon session start and resetting to `Available` upon session conclusion.
4. **Referential Integrity**: Guarantee data consistency using Foreign Key constraints with `ON UPDATE CASCADE` and `ON DELETE RESTRICT`.
5. **Comprehensive Analytics**: Generate real-time dashboard KPIs and daily/monthly financial reports through database aggregation views.

---

## 🛠️ 3. Technologies Used

- **Database Engine:** MySQL Server 8.0+ (InnoDB storage engine)
- **Database Management Tool:** MySQL Workbench 8.0+
- **Backend Web Framework:** Python 3.10+ & Flask 3.0+
- **Database Connector:** `mysql-connector-python` (Official Oracle MySQL Driver)
- **Password Security:** `Werkzeug` (PBKDF2 SHA-256 secure password hashing)
- **Frontend Stack:** HTML5, Modern CSS3 (Cyber Dark theme), Vanilla JavaScript (ES6)

---

## 🏗️ 4. Project Folder Structure

The project strictly separates the database layer from the application code into two independent sibling folders:

```
cybermanagementsystemproject/
│
├── CyberCafe_MySQL/                  <-- ALL SQL CODE STORED HERE ONLY
│   ├── 00_Execute_All.sql            (Master runner script)
│   ├── 01_Create_Database.sql        (Database creation & charset)
│   ├── 02_Create_Tables.sql          (7 Relational tables)
│   ├── 03_Constraints.sql            (Foreign Keys & CHECK constraints)
│   ├── 04_Indexes.sql                (B-Tree Performance Indexes)
│   ├── 05_Views.sql                  (5 Relational Views)
│   ├── 06_Stored_Procedures/         (All Stored Procedures)
│   │   ├── sp_register_customer.sql
│   │   ├── sp_add_computer.sql
│   │   ├── sp_update_computer.sql
│   │   ├── sp_start_session.sql
│   │   ├── sp_end_session.sql
│   │   ├── sp_process_payment.sql
│   │   ├── sp_add_service_order.sql
│   │   ├── sp_get_customer_history.sql
│   │   ├── sp_get_daily_report.sql
│   │   ├── sp_admin_auth.sql
│   │   ├── sp_customer_queries.sql
│   │   ├── sp_computer_queries.sql
│   │   ├── sp_session_queries.sql
│   │   ├── sp_payment_queries.sql
│   │   ├── sp_service_queries.sql
│   │   └── sp_dashboard_queries.sql
│   ├── 07_Triggers/                  (Database Triggers)
│   │   ├── trg_update_computer_status.sql
│   │   └── trg_validate_payment.sql
│   └── 08_Optional_Sample_Data.sql   (Optional testing records)
│
└── CyberCafe_VSCode/                 <-- FLASK APPLICATION (ZERO SQL QUERIES)
    ├── app.py                        (Routing, validation, session management)
    ├── database.py                   (Calls stored procedures via callproc)
    ├── config.py                     (Environment & connection settings)
    ├── requirements.txt              (Python package dependencies)
    ├── README.md                     (Documentation & setup manual)
    ├── templates/                    (Jinja2 HTML templates)
    │   ├── base.html
    │   ├── index.html
    │   ├── login.html
    │   ├── dashboard.html
    │   ├── customers.html
    │   ├── add_customer.html
    │   ├── customer_history.html
    │   ├── computers.html
    │   ├── add_computer.html
    │   ├── sessions.html
    │   ├── start_session.html
    │   ├── billing.html
    │   ├── payments.html
    │   ├── services.html
    │   └── reports.html
    └── static/
        ├── css/
        │   └── style.css             (Cyber Dark responsive styling)
        ├── js/
        │   └── script.js             (Live clock, durations, form checks)
        └── images/
```

> **DBMS Project Notice:** `CyberCafe_VSCode` contains **ZERO** SQL query strings. Python calls only stored procedures via `cursor.callproc()` and reads results using `cursor.stored_results()`.

---

## 📊 5. Database Schema Explanation

### Tables

1. **`admins`**: Administrator credentials with encrypted passwords.
   - `admin_id` (INT, PK, Auto Increment)
   - `username` (VARCHAR(50), Unique, Not Null)
   - `password_hash` (VARCHAR(255), Not Null)
   - `created_at` (TIMESTAMP, Default CURRENT_TIMESTAMP)

2. **`customers`**: Client profiles and contact details.
   - `customer_id` (INT, PK, Auto Increment)
   - `name` (VARCHAR(100), Not Null)
   - `phone` (VARCHAR(15), Unique, Not Null)
   - `email` (VARCHAR(100), Nullable)
   - `created_at` (TIMESTAMP, Default CURRENT_TIMESTAMP)

3. **`computers`**: Workstation inventory, hardware specifications, and rates.
   - `computer_id` (INT, PK, Auto Increment)
   - `computer_name` (VARCHAR(50), Unique, Not Null)
   - `specifications` (VARCHAR(255), Nullable)
   - `hourly_rate` (DECIMAL(8,2), Not Null, CHECK > 0)
   - `status` (ENUM: `'Available'`, `'Occupied'`, `'Maintenance'`)

4. **`sessions`**: Core usage sessions tracking elapsed time and charges.
   - `session_id` (INT, PK, Auto Increment)
   - `customer_id` (INT, FK -> customers)
   - `computer_id` (INT, FK -> computers)
   - `start_time` (TIMESTAMP, Default CURRENT_TIMESTAMP)
   - `end_time` (TIMESTAMP, Nullable)
   - `duration_minutes` (INT, Default 0, CHECK >= 0)
   - `total_amount` (DECIMAL(8,2), Default 0.00, CHECK >= 0)
   - `status` (ENUM: `'Active'`, `'Completed'`, `'Cancelled'`)

5. **`payments`**: Payment transaction receipts.
   - `payment_id` (INT, PK, Auto Increment)
   - `session_id` (INT, FK -> sessions)
   - `amount` (DECIMAL(8,2), Not Null, CHECK >= 0)
   - `payment_method` (ENUM: `'Cash'`, `'UPI'`, `'Card'`)
   - `payment_status` (ENUM: `'Pending'`, `'Paid'`, `'Failed'`)
   - `payment_time` (TIMESTAMP, Default CURRENT_TIMESTAMP)

6. **`services`**: Auxiliary cyber cafe catalog (Printing, Scanning, Photocopy).
   - `service_id` (INT, PK, Auto Increment)
   - `service_name` (VARCHAR(100), Unique, Not Null)
   - `price` (DECIMAL(8,2), Not Null, CHECK >= 0)

7. **`service_orders`**: Individual customer purchases of auxiliary services.
   - `order_id` (INT, PK, Auto Increment)
   - `customer_id` (INT, FK -> customers)
   - `service_id` (INT, FK -> services)
   - `quantity` (INT, Default 1, CHECK >= 1)
   - `total_amount` (DECIMAL(8,2), Not Null, CHECK >= 0)
   - `order_time` (TIMESTAMP, Default CURRENT_TIMESTAMP)

---

## 📈 6. Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    CUSTOMERS ||--o{ SESSIONS : "starts"
    CUSTOMERS ||--o{ SERVICE_ORDERS : "purchases"
    COMPUTERS ||--o{ SESSIONS : "allocated_to"
    SESSIONS ||--o| PAYMENTS : "billed_by"
    SERVICES ||--o{ SERVICE_ORDERS : "includes"
    
    CUSTOMERS {
        int customer_id PK
        string name
        string phone UK
        string email
        timestamp created_at
    }

    COMPUTERS {
        int computer_id PK
        string computer_name UK
        string specifications
        decimal hourly_rate
        enum status
    }

    SESSIONS {
        int session_id PK
        int customer_id FK
        int computer_id FK
        timestamp start_time
        timestamp end_time
        int duration_minutes
        decimal total_amount
        enum status
    }

    PAYMENTS {
        int payment_id PK
        int session_id FK
        decimal amount
        enum payment_method
        enum payment_status
        timestamp payment_time
    }

    SERVICES {
        int service_id PK
        string service_name UK
        decimal price
    }

    SERVICE_ORDERS {
        int order_id PK
        int customer_id FK
        int service_id FK
        int quantity
        decimal total_amount
        timestamp order_time
    }

    ADMINS {
        int admin_id PK
        string username UK
        string password_hash
        timestamp created_at
    }
```

---

## 👁️ 7. Database Views Summary

1. **`vw_available_computers`**: Filters computers where `status = 'Available'` for real-time allocation.
2. **`vw_active_sessions`**: Computes live elapsed duration and estimated costs for running sessions.
3. **`vw_customer_history`**: Aggregates all customer sessions, computer names, times, and payment statuses.
4. **`vw_payment_details`**: Comprehensive transaction records linking customer, computer, and billing metadata.
5. **`vw_daily_revenue`**: Daily aggregate combining session payments and auxiliary service revenues.

---

## ⚙️ 8. Step-by-Step Setup Guide

### Step 1: Execute MySQL Scripts in MySQL Workbench

You can execute the scripts either using **MySQL Workbench** or via the **Command Line**.

#### Option A: Using MySQL Workbench (Recommended for Viva)
1. Open **MySQL Workbench** and connect to your local MySQL instance (e.g., `root@localhost`).
2. Go to **File -> Open SQL Script...**.
3. Execute the SQL scripts in this exact order:
   - `CyberCafe_MySQL/01_Create_Database.sql`
   - `CyberCafe_MySQL/02_Create_Tables.sql`
   - `CyberCafe_MySQL/03_Constraints.sql`
   - `CyberCafe_MySQL/04_Indexes.sql`
   - `CyberCafe_MySQL/05_Views.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_register_customer.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_add_computer.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_update_computer.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_start_session.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_end_session.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_process_payment.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_add_service_order.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_get_customer_history.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_get_daily_report.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_admin_auth.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_customer_queries.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_computer_queries.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_session_queries.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_payment_queries.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_service_queries.sql`
   - `CyberCafe_MySQL/06_Stored_Procedures/sp_dashboard_queries.sql`
   - `CyberCafe_MySQL/07_Triggers/trg_update_computer_status.sql`
   - `CyberCafe_MySQL/07_Triggers/trg_validate_payment.sql`
4. *Alternatively, you can open and run `CyberCafe_MySQL/00_Execute_All.sql` which executes the full setup in one single script!*

#### Option B: Via Command Line (PowerShell / CMD)
```powershell
cd c:\Users\ac477\Desktop\cybermanagementsystemproject
mysql -u root -p cyber_cafe_db < CyberCafe_MySQL\00_Execute_All.sql
```

---

### Step 2: Install Python Dependencies

Open your terminal in `CyberCafe_VSCode` and install required packages:
```powershell
cd CyberCafe_VSCode
pip install -r requirements.txt
```

---

### Step 3: Configure Database Credentials

Open `CyberCafe_VSCode/config.py` and verify your MySQL connection settings:
```python
class Config:
    DB_HOST = os.environ.get('DB_HOST', 'localhost')
    DB_PORT = int(os.environ.get('DB_PORT', 3306))
    DB_USER = os.environ.get('DB_USER', 'root')
    DB_PASSWORD = os.environ.get('DB_PASSWORD', 'Password@123') # Replace with your MySQL password
    DB_NAME = os.environ.get('DB_NAME', 'cyber_cafe_db')
```

---

### Step 4: Run the Flask Application

Run the application:
```powershell
python app.py
```
Open your browser and navigate to:
```
http://127.0.0.1:5000
```

---

### Step 5: First-Time Administrator Setup

1. Because the database starts completely clean with no hardcoded credentials, visiting `http://127.0.0.1:5000` automatically redirects you to **Admin Setup** (`/setup-admin`).
2. Choose a username (e.g., `admin`) and a password (e.g., `Admin@123`).
3. Click **Create Admin Account**. Your password is encrypted using Werkzeug PBKDF2 hashing and stored via `sp_create_admin`.
4. Log in with your new credentials to access the Dashboard.

---

## 🧪 9. Complete Feature Walkthrough & Testing Guide

| # | Feature | Test Action | Expected Result |
|---|---|---|---|
| **1** | **Empty State** | Open Dashboard, Customers, Computers, Sessions. | Shows: *"No records found. Add your first record."* |
| **2** | **Add Computer** | Go to **Computers -> Add Workstation**. Name: `PC-01`, Rate: `40.00`. | Workstation created with status `Available`. |
| **3** | **Customer Registration** | Go to **Customers -> Register New Customer**. Name: `Rahul Sharma`, Phone: `9876543210`. | Customer record created in database. |
| **4** | **Duplicate Phone Check** | Try adding another customer with `9876543210`. | Blocked with: *"A customer with this phone number already exists."* |
| **5** | **Start Session** | Go to **Start Session**, select Rahul and PC-01. | Session starts. PC-01 status changes to `Occupied`. |
| **6** | **Double Booking Prevention**| Try starting another session on PC-01. | Blocked with: *"Computer is currently Occupied."* |
| **7** | **Active Sessions** | Check Dashboard or Active Sessions. | Displays live elapsed minutes and calculated estimated charges. |
| **8** | **End Session & Billing** | Click **End & Bill** on the active session. | Session marked `Completed`, duration recorded, bill calculated, PC-01 becomes `Available`. |
| **9** | **Process Payment** | On Invoice page, select `UPI` and click **Confirm Payment**. | Payment marked `Paid`. Duplicate payment blocked. |
| **10** | **Auxiliary Services** | Go to **Aux Services**, order 5 pages of B&W Printing. | Order recorded. ₹25.00 added to revenue. |
| **11** | **Revenue Reports** | Go to **Revenue Reports**. | Displays exact revenue breakdown (Cash, UPI, Card, Services). |

---

## ❓ 10. Common Errors and Solutions

### 1. `Access denied for user 'root'@'localhost'`
- **Cause:** Incorrect MySQL root password in `config.py`.
- **Solution:** Open `CyberCafe_VSCode/config.py` and set `DB_PASSWORD` to your actual MySQL password (e.g., `Password@123`).

### 2. `Can't connect to MySQL server on 'localhost'`
- **Cause:** MySQL Windows service (`MySQL80`) is stopped.
- **Solution:** Press `Win + R`, type `services.msc`, locate `MySQL80`, right-click and select **Start**.

### 3. `PROCEDURE cyber_cafe_db.sp_... does not exist`
- **Cause:** Stored procedure scripts were not executed in MySQL.
- **Solution:** Run `CyberCafe_MySQL/00_Execute_All.sql` in MySQL Workbench.

---

## 🎓 11. DBMS Viva & College Evaluation Highlights

- **Pure Stored Procedure Architecture:** ZERO SQL strings in application code.
- **Integrity Constraints:** Foreign Keys prevent orphan sessions; CHECK constraints prevent negative prices or quantities.
- **Relational Views:** Abstract complex multi-table joins for active sessions and daily financial aggregation.
- **Triggers:** Automatically synchronize workstation status upon session state transitions and validate payment bounds.
- **Transactions:** `START TRANSACTION` / `COMMIT` / `ROLLBACK` guarantee atomicity across session start, end, and payment flows.
