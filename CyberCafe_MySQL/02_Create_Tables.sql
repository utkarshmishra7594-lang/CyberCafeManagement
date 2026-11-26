-- =============================================================================
-- File: 02_Create_Tables.sql
-- Description: Creates the 7 core relational tables for the Cyber Cafe Management System.
-- Note: Tables are created with InnoDB engine to support ACID transactions and referential integrity.
-- =============================================================================

USE cyber_cafe_db;

-- 1. Admins Table: For administrator credentials and authentication
CREATE TABLE IF NOT EXISTS admins (
    admin_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. Customers Table: For client records and contact information
CREATE TABLE IF NOT EXISTS customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) NOT NULL UNIQUE,
    email VARCHAR(100) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 3. Computers Table: For workstation inventory, hardware specs, and availability
CREATE TABLE IF NOT EXISTS computers (
    computer_id INT AUTO_INCREMENT PRIMARY KEY,
    computer_name VARCHAR(50) NOT NULL UNIQUE,
    specifications VARCHAR(255) NULL,
    hourly_rate DECIMAL(8, 2) NOT NULL DEFAULT 40.00,
    status ENUM('Available', 'Occupied', 'Maintenance') NOT NULL DEFAULT 'Available'
) ENGINE=InnoDB;

-- 4. Sessions Table: Tracks customer computer usage from start to end
CREATE TABLE IF NOT EXISTS sessions (
    session_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    computer_id INT NOT NULL,
    start_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    end_time TIMESTAMP NULL DEFAULT NULL,
    duration_minutes INT NOT NULL DEFAULT 0,
    total_amount DECIMAL(8, 2) NOT NULL DEFAULT 0.00,
    status ENUM('Active', 'Completed', 'Cancelled') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;

-- 5. Payments Table: Records transaction records for completed sessions
CREATE TABLE IF NOT EXISTS payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    session_id INT NOT NULL,
    amount DECIMAL(8, 2) NOT NULL,
    payment_method ENUM('Cash', 'UPI', 'Card') NOT NULL DEFAULT 'Cash',
    payment_status ENUM('Pending', 'Paid', 'Failed') NOT NULL DEFAULT 'Pending',
    payment_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 6. Services Table: Catalog of auxiliary cyber cafe services (printing, scanning, etc.)
CREATE TABLE IF NOT EXISTS services (
    service_id INT AUTO_INCREMENT PRIMARY KEY,
    service_name VARCHAR(100) NOT NULL UNIQUE,
    price DECIMAL(8, 2) NOT NULL
) ENGINE=InnoDB;

-- 7. Service Orders Table: Customer purchases of auxiliary cyber cafe services
CREATE TABLE IF NOT EXISTS service_orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    service_id INT NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    total_amount DECIMAL(8, 2) NOT NULL,
    order_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
