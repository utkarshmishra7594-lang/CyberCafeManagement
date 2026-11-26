-- =============================================================================
-- File: 00_Execute_All.sql
-- Description: COMPLETE ALL-IN-ONE MASTER SCRIPT for Cyber Cafe Management System
--              Contains 100% of all SQL code in one single file:
--              1. Database Setup
--              2. Clean Re-creation of 7 Tables
--              3. Constraints (Foreign Keys and CHECK constraints)
--              4. B-Tree Performance Indexes
--              5. Relational Views (5 Views)
--              6. Stored Procedures (All 16 Procedures)
--              7. Triggers (Workstation Sync & Payment Validation)
--              8. Initial Catalog Data
--
-- How to run: Open this file in MySQL Workbench and click the Execute button!
-- =============================================================================

-- =============================================================================
-- INCLUDED FROM: 01_Create_Database.sql
-- =============================================================================
-- =============================================================================
-- File: 01_Create_Database.sql
-- Description: Creates the cyber_cafe_db database with UTF-8 character encoding.
-- Target DBMS: MySQL 8.0+
-- Project: Cyber Cafe Management System (College DBMS Project)
-- =============================================================================

CREATE DATABASE IF NOT EXISTS cyber_cafe_db
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE cyber_cafe_db;



-- -----------------------------------------------------------------------------
-- CLEAN TABLE RE-CREATION (Allows safe re-execution of this master file)
-- -----------------------------------------------------------------------------
USE cyber_cafe_db;
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS payments, service_orders, sessions, services, computers, customers, admins;
SET FOREIGN_KEY_CHECKS = 1;

-- =============================================================================
-- INCLUDED FROM: 02_Create_Tables.sql
-- =============================================================================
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


-- =============================================================================
-- INCLUDED FROM: 03_Constraints.sql
-- =============================================================================
-- =============================================================================
-- File: 03_Constraints.sql
-- Description: Establishes Foreign Key relationships and CHECK constraints to maintain
--              referential integrity and domain validation across all tables.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- Foreign Key Constraints
-- -----------------------------------------------------------------------------

-- Sessions Foreign Keys: Link to Customers and Computers
ALTER TABLE sessions
    ADD CONSTRAINT fk_sessions_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE sessions
    ADD CONSTRAINT fk_sessions_computer
    FOREIGN KEY (computer_id) REFERENCES computers(computer_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- Payments Foreign Key: Link to Sessions
ALTER TABLE payments
    ADD CONSTRAINT fk_payments_session
    FOREIGN KEY (session_id) REFERENCES sessions(session_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- Service Orders Foreign Keys: Link to Customers and Services
ALTER TABLE service_orders
    ADD CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE service_orders
    ADD CONSTRAINT fk_orders_service
    FOREIGN KEY (service_id) REFERENCES services(service_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- -----------------------------------------------------------------------------
-- CHECK Constraints (Enforced in MySQL 8.0+)
-- -----------------------------------------------------------------------------

ALTER TABLE computers
    ADD CONSTRAINT chk_computers_hourly_rate
    CHECK (hourly_rate > 0);

ALTER TABLE sessions
    ADD CONSTRAINT chk_sessions_duration
    CHECK (duration_minutes >= 0);

ALTER TABLE sessions
    ADD CONSTRAINT chk_sessions_amount
    CHECK (total_amount >= 0);

ALTER TABLE payments
    ADD CONSTRAINT chk_payments_amount
    CHECK (amount >= 0);

ALTER TABLE services
    ADD CONSTRAINT chk_services_price
    CHECK (price >= 0);

ALTER TABLE service_orders
    ADD CONSTRAINT chk_orders_quantity
    CHECK (quantity >= 1);

ALTER TABLE service_orders
    ADD CONSTRAINT chk_orders_total
    CHECK (total_amount >= 0);


-- =============================================================================
-- INCLUDED FROM: 04_Indexes.sql
-- =============================================================================
-- =============================================================================
-- File: 04_Indexes.sql
-- Description: Creates secondary B-Tree indexes on frequently filtered and joined columns
--              to optimize query and stored procedure performance.
-- =============================================================================

USE cyber_cafe_db;

-- 1. Index on customer phone and name for rapid lookups and search
CREATE INDEX idx_customers_phone ON customers(phone);
CREATE INDEX idx_customers_name ON customers(name);

-- 2. Index on computer status to quickly filter Available/Occupied/Maintenance
CREATE INDEX idx_computers_status ON computers(status);

-- 3. Indexes on sessions table for active status filtering and foreign key lookups
CREATE INDEX idx_sessions_status ON sessions(status);
CREATE INDEX idx_sessions_customer_id ON sessions(customer_id);
CREATE INDEX idx_sessions_computer_id ON sessions(computer_id);
CREATE INDEX idx_sessions_start_time ON sessions(start_time);

-- 4. Indexes on payments table for session matching, status, and payment time
CREATE INDEX idx_payments_session_id ON payments(session_id);
CREATE INDEX idx_payments_status ON payments(payment_status);
CREATE INDEX idx_payments_time ON payments(payment_time);

-- 5. Indexes on service orders table
CREATE INDEX idx_orders_customer_id ON service_orders(customer_id);
CREATE INDEX idx_orders_service_id ON service_orders(service_id);
CREATE INDEX idx_orders_time ON service_orders(order_time);


-- =============================================================================
-- INCLUDED FROM: 05_Views.sql
-- =============================================================================
-- =============================================================================
-- File: 05_Views.sql
-- Description: Creates the 5 required database views for reporting, active session monitoring,
--              payment tracking, and computer availability.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- 1. vw_available_computers
-- Displays all workstations that are currently Available for new sessions.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_available_computers AS
SELECT 
    computer_id,
    computer_name,
    specifications,
    hourly_rate,
    status
FROM computers
WHERE status = 'Available';

-- -----------------------------------------------------------------------------
-- 2. vw_active_sessions
-- Displays all currently running customer sessions, computer details, elapsed
-- duration in minutes, and real-time calculated estimated cost.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_active_sessions AS
SELECT 
    s.session_id,
    s.customer_id,
    c.name AS customer_name,
    c.phone AS customer_phone,
    s.computer_id,
    comp.computer_name,
    comp.hourly_rate,
    s.start_time,
    TIMESTAMPDIFF(MINUTE, s.start_time, NOW()) AS current_duration_minutes,
    ROUND(
        GREATEST(TIMESTAMPDIFF(MINUTE, s.start_time, NOW()), 1) * (comp.hourly_rate / 60.0), 
        2
    ) AS estimated_amount,
    s.status
FROM sessions s
INNER JOIN customers c ON s.customer_id = c.customer_id
INNER JOIN computers comp ON s.computer_id = comp.computer_id
WHERE s.status = 'Active';

-- -----------------------------------------------------------------------------
-- 3. vw_customer_history
-- Aggregates customer computer sessions along with associated payment details.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_customer_history AS
SELECT 
    c.customer_id,
    c.name AS customer_name,
    c.phone AS customer_phone,
    c.email AS customer_email,
    s.session_id,
    comp.computer_id,
    comp.computer_name,
    s.start_time,
    s.end_time,
    s.duration_minutes,
    s.total_amount AS session_amount,
    s.status AS session_status,
    p.payment_id,
    p.amount AS payment_amount,
    p.payment_method,
    p.payment_status,
    p.payment_time
FROM customers c
INNER JOIN sessions s ON c.customer_id = s.customer_id
INNER JOIN computers comp ON s.computer_id = comp.computer_id
LEFT JOIN payments p ON s.session_id = p.session_id;

-- -----------------------------------------------------------------------------
-- 4. vw_payment_details
-- Detailed view of all payment transactions including customer and workstation metadata.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_payment_details AS
SELECT 
    p.payment_id,
    p.session_id,
    s.customer_id,
    c.name AS customer_name,
    c.phone AS customer_phone,
    s.computer_id,
    comp.computer_name,
    s.start_time AS session_start,
    s.end_time AS session_end,
    s.duration_minutes,
    p.amount,
    p.payment_method,
    p.payment_status,
    p.payment_time
FROM payments p
INNER JOIN sessions s ON p.session_id = s.session_id
INNER JOIN customers c ON s.customer_id = c.customer_id
INNER JOIN computers comp ON s.computer_id = comp.computer_id;

-- -----------------------------------------------------------------------------
-- 5. vw_daily_revenue
-- Summarizes daily financial revenue and transactions from sessions and service orders.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_daily_revenue AS
SELECT 
    report_date,
    SUM(session_revenue) AS session_revenue,
    SUM(service_revenue) AS service_revenue,
    SUM(session_revenue + service_revenue) AS total_daily_revenue,
    SUM(completed_sessions) AS total_sessions_completed,
    SUM(service_orders_count) AS total_service_orders
FROM (
    -- Session Payments
    SELECT 
        DATE(payment_time) AS report_date,
        SUM(amount) AS session_revenue,
        0.00 AS service_revenue,
        COUNT(DISTINCT session_id) AS completed_sessions,
        0 AS service_orders_count
    FROM payments
    WHERE payment_status = 'Paid'
    GROUP BY DATE(payment_time)
    
    UNION ALL
    
    -- Service Orders
    SELECT 
        DATE(order_time) AS report_date,
        0.00 AS session_revenue,
        SUM(total_amount) AS service_revenue,
        0 AS completed_sessions,
        COUNT(order_id) AS service_orders_count
    FROM service_orders
    GROUP BY DATE(order_time)
) AS unified_daily
GROUP BY report_date
ORDER BY report_date DESC;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_add_computer.sql
-- =============================================================================
-- =============================================================================
-- File: sp_add_computer.sql
-- Description: Adds a new computer workstation with initial 'Available' status.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_add_computer;

DELIMITER $$
CREATE PROCEDURE sp_add_computer(
    IN p_computer_name VARCHAR(50),
    IN p_specifications VARCHAR(255),
    IN p_hourly_rate DECIMAL(8, 2),
    OUT p_computer_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_computer_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while adding computer.';
        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;
    END;

    -- Validate computer name
    IF p_computer_name IS NULL OR TRIM(p_computer_name) = '' THEN
        SET p_computer_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Computer name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;

    -- Validate hourly rate
    ELSEIF p_hourly_rate IS NULL OR p_hourly_rate <= 0 THEN
        SET p_computer_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Hourly rate must be greater than zero.';
        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;

    -- Check for duplicate computer name
    ELSEIF EXISTS (SELECT 1 FROM computers WHERE computer_name = TRIM(p_computer_name)) THEN
        SET p_computer_id = 0;
        SET p_status_code = 3;
        SET p_message = 'A computer with this name already exists.';
        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;

    ELSE
        START TRANSACTION;
        INSERT INTO computers (computer_name, specifications, hourly_rate, status)
        VALUES (TRIM(p_computer_name), TRIM(p_specifications), p_hourly_rate, 'Available');
        
        SET p_computer_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Computer added successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_add_service_order.sql
-- =============================================================================
-- =============================================================================
-- File: sp_add_service_order.sql
-- Description: Records a customer order for services (printing, scanning, etc.)
--              and automatically computes charges based on unit price and quantity.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_add_service_order;

DELIMITER $$
CREATE PROCEDURE sp_add_service_order(
    IN p_customer_id INT,
    IN p_service_id INT,
    IN p_quantity INT,
    OUT p_order_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_unit_price DECIMAL(8, 2);
    DECLARE v_total_amount DECIMAL(8, 2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_order_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while placing service order.';
        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id;
    END;

    -- 1. Validate customer existence
    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        SET p_order_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Customer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id;

    -- 2. Validate service existence
    ELSEIF NOT EXISTS (SELECT 1 FROM services WHERE service_id = p_service_id) THEN
        SET p_order_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Selected service does not exist in the catalog.';
        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id;

    -- 3. Validate quantity
    ELSEIF p_quantity IS NULL OR p_quantity < 1 THEN
        SET p_order_id = 0;
        SET p_status_code = 3;
        SET p_message = 'Quantity must be at least 1.';
        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id;

    ELSE
        -- Fetch service price
        SELECT price INTO v_unit_price FROM services WHERE service_id = p_service_id;
        SET v_total_amount = ROUND(v_unit_price * p_quantity, 2);

        START TRANSACTION;

        INSERT INTO service_orders (customer_id, service_id, quantity, total_amount, order_time)
        VALUES (p_customer_id, p_service_id, p_quantity, v_total_amount, NOW());

        SET p_order_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Service order created successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id, v_total_amount AS total_amount;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_admin_auth.sql
-- =============================================================================
-- =============================================================================
-- File: sp_admin_auth.sql
-- Description: Stored procedures for administrator authentication and initial setup.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_check_admin_exists: Checks if at least one admin account exists
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_check_admin_exists;
DELIMITER $$
CREATE PROCEDURE sp_check_admin_exists()
BEGIN
    SELECT COUNT(*) AS admin_count FROM admins;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_create_admin: Creates a new admin with hashed password
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_create_admin;
DELIMITER $$
CREATE PROCEDURE sp_create_admin(
    IN p_username VARCHAR(50),
    IN p_password_hash VARCHAR(255),
    OUT p_admin_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_admin_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while creating admin account.';
        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    END;

    IF p_username IS NULL OR TRIM(p_username) = '' THEN
        SET p_admin_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Username cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    ELSEIF p_password_hash IS NULL OR TRIM(p_password_hash) = '' THEN
        SET p_admin_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Password hash cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    ELSEIF EXISTS (SELECT 1 FROM admins WHERE username = TRIM(p_username)) THEN
        SET p_admin_id = 0;
        SET p_status_code = 3;
        SET p_message = 'Admin username already exists.';
        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    ELSE
        START TRANSACTION;
        INSERT INTO admins (username, password_hash)
        VALUES (TRIM(p_username), TRIM(p_password_hash));
        
        SET p_admin_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Admin created successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    END IF;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_admin_by_username: Retrieves admin credentials for verification
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_admin_by_username;
DELIMITER $$
CREATE PROCEDURE sp_get_admin_by_username(
    IN p_username VARCHAR(50)
)
BEGIN
    SELECT admin_id, username, password_hash, created_at
    FROM admins
    WHERE username = TRIM(p_username)
    LIMIT 1;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_computer_queries.sql
-- =============================================================================
-- =============================================================================
-- File: sp_computer_queries.sql
-- Description: Stored procedures for computer retrieval and safe deletion.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_all_computers: Retrieves all computers sorted by ID
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_computers;
DELIMITER $$
CREATE PROCEDURE sp_get_all_computers()
BEGIN
    SELECT 
        computer_id,
        computer_name,
        specifications,
        hourly_rate,
        status
    FROM computers
    ORDER BY computer_id ASC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_computer_by_id: Retrieves single computer record by ID
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_computer_by_id;
DELIMITER $$
CREATE PROCEDURE sp_get_computer_by_id(
    IN p_computer_id INT
)
BEGIN
    SELECT 
        computer_id,
        computer_name,
        specifications,
        hourly_rate,
        status
    FROM computers
    WHERE computer_id = p_computer_id;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_available_computers: Retrieves computers available for allocation
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_available_computers;
DELIMITER $$
CREATE PROCEDURE sp_get_available_computers()
BEGIN
    SELECT 
        computer_id,
        computer_name,
        specifications,
        hourly_rate,
        status
    FROM vw_available_computers
    ORDER BY computer_name ASC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_delete_computer: Safely removes a computer if not currently active or referenced
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_delete_computer;
DELIMITER $$
CREATE PROCEDURE sp_delete_computer(
    IN p_computer_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_active_sessions INT DEFAULT 0;
    DECLARE v_total_sessions INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while deleting computer.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    IF NOT EXISTS (SELECT 1 FROM computers WHERE computer_id = p_computer_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Computer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSE
        SELECT COUNT(*) INTO v_active_sessions FROM sessions WHERE computer_id = p_computer_id AND status = 'Active';
        SELECT COUNT(*) INTO v_total_sessions FROM sessions WHERE computer_id = p_computer_id;

        IF v_active_sessions > 0 THEN
            SET p_status_code = 2;
            SET p_message = 'Cannot delete computer while a session is actively running on it.';
            SELECT p_status_code AS status_code, p_message AS message;
        ELSEIF v_total_sessions > 0 THEN
            SET p_status_code = 3;
            SET p_message = 'Cannot delete computer because historical session logs reference it. Set status to Maintenance instead.';
            SELECT p_status_code AS status_code, p_message AS message;
        ELSE
            START TRANSACTION;
            DELETE FROM computers WHERE computer_id = p_computer_id;
            SET p_status_code = 0;
            SET p_message = 'Computer deleted successfully.';
            COMMIT;
            SELECT p_status_code AS status_code, p_message AS message;
        END IF;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_customer_queries.sql
-- =============================================================================
-- =============================================================================
-- File: sp_customer_queries.sql
-- Description: Stored procedures for customer management, search, update, and safe deletion.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_all_customers: Returns all customer records
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_customers;
DELIMITER $$
CREATE PROCEDURE sp_get_all_customers()
BEGIN
    SELECT 
        customer_id,
        name,
        phone,
        email,
        created_at
    FROM customers
    ORDER BY customer_id DESC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_customer_by_id: Returns a single customer by primary key
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_customer_by_id;
DELIMITER $$
CREATE PROCEDURE sp_get_customer_by_id(
    IN p_customer_id INT
)
BEGIN
    SELECT 
        customer_id,
        name,
        phone,
        email,
        created_at
    FROM customers
    WHERE customer_id = p_customer_id;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_update_customer: Updates customer profile details
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_update_customer;
DELIMITER $$
CREATE PROCEDURE sp_update_customer(
    IN p_customer_id INT,
    IN p_name VARCHAR(100),
    IN p_phone VARCHAR(15),
    IN p_email VARCHAR(100),
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while updating customer.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Customer not found.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSEIF p_name IS NULL OR TRIM(p_name) = '' THEN
        SET p_status_code = 2;
        SET p_message = 'Customer name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSEIF p_phone IS NULL OR TRIM(p_phone) = '' THEN
        SET p_status_code = 3;
        SET p_message = 'Customer phone cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSEIF EXISTS (SELECT 1 FROM customers WHERE phone = TRIM(p_phone) AND customer_id != p_customer_id) THEN
        SET p_status_code = 4;
        SET p_message = 'Another customer already uses this phone number.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSE
        START TRANSACTION;
        UPDATE customers
        SET name = TRIM(p_name),
            phone = TRIM(p_phone),
            email = NULLIF(TRIM(p_email), '')
        WHERE customer_id = p_customer_id;

        SET p_status_code = 0;
        SET p_message = 'Customer details updated successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message;
    END IF;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_delete_customer: Safe deletion preventing deletion if referenced by sessions or orders
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_delete_customer;
DELIMITER $$
CREATE PROCEDURE sp_delete_customer(
    IN p_customer_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_session_count INT DEFAULT 0;
    DECLARE v_order_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while deleting customer.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Customer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSE
        SELECT COUNT(*) INTO v_session_count FROM sessions WHERE customer_id = p_customer_id;
        SELECT COUNT(*) INTO v_order_count FROM service_orders WHERE customer_id = p_customer_id;

        IF v_session_count > 0 OR v_order_count > 0 THEN
            SET p_status_code = 2;
            SET p_message = CONCAT('Cannot delete customer: customer has ', v_session_count, ' session(s) and ', v_order_count, ' service order(s) on record.');
            SELECT p_status_code AS status_code, p_message AS message;
        ELSE
            START TRANSACTION;
            DELETE FROM customers WHERE customer_id = p_customer_id;
            SET p_status_code = 0;
            SET p_message = 'Customer deleted successfully.';
            COMMIT;
            SELECT p_status_code AS status_code, p_message AS message;
        END IF;
    END IF;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_search_customers: Search customers by name, phone, or customer_id
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_search_customers;
DELIMITER $$
CREATE PROCEDURE sp_search_customers(
    IN p_query VARCHAR(100)
)
BEGIN
    DECLARE v_clean_query VARCHAR(100);
    SET v_clean_query = TRIM(IFNULL(p_query, ''));

    IF v_clean_query = '' THEN
        CALL sp_get_all_customers();
    ELSE
        SELECT 
            customer_id,
            name,
            phone,
            email,
            created_at
        FROM customers
        WHERE name LIKE CONCAT('%', v_clean_query, '%')
           OR phone LIKE CONCAT('%', v_clean_query, '%')
           OR CAST(customer_id AS CHAR) = v_clean_query
        ORDER BY customer_id DESC;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_dashboard_queries.sql
-- =============================================================================
-- =============================================================================
-- File: sp_dashboard_queries.sql
-- Description: Stored procedures providing key performance indicators (KPIs)
--              for the admin dashboard and monthly revenue reporting.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_dashboard_stats: Fetches aggregated metrics for the dashboard cards
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_dashboard_stats;
DELIMITER $$
CREATE PROCEDURE sp_get_dashboard_stats()
BEGIN
    SELECT 
        (SELECT COUNT(*) FROM customers) AS total_customers,
        (SELECT COUNT(*) FROM computers) AS total_computers,
        (SELECT COUNT(*) FROM computers WHERE status = 'Available') AS available_computers,
        (SELECT COUNT(*) FROM computers WHERE status = 'Occupied') AS occupied_computers,
        (SELECT COUNT(*) FROM computers WHERE status = 'Maintenance') AS maintenance_computers,
        (SELECT COUNT(*) FROM sessions WHERE status = 'Active') AS active_sessions,
        (
            IFNULL((
                SELECT SUM(amount) 
                FROM payments 
                WHERE DATE(payment_time) = CURDATE() AND payment_status = 'Paid'
            ), 0.00) 
            + 
            IFNULL((
                SELECT SUM(total_amount) 
                FROM service_orders 
                WHERE DATE(order_time) = CURDATE()
            ), 0.00)
        ) AS today_revenue,
        (SELECT COUNT(*) FROM sessions WHERE DATE(start_time) = CURDATE() AND status = 'Completed') AS today_completed_sessions,
        (
            IFNULL((SELECT SUM(amount) FROM payments WHERE payment_status = 'Paid'), 0.00)
            +
            IFNULL((SELECT SUM(total_amount) FROM service_orders), 0.00)
        ) AS all_time_revenue;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_monthly_report: Aggregates revenue, session counts, and breakdown for a month
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_monthly_report;
DELIMITER $$
CREATE PROCEDURE sp_get_monthly_report(
    IN p_year INT,
    IN p_month INT
)
BEGIN
    DECLARE v_year INT;
    DECLARE v_month INT;

    SET v_year = IFNULL(p_year, YEAR(CURDATE()));
    SET v_month = IFNULL(p_month, MONTH(CURDATE()));

    -- 1. Monthly Summary KPIs
    SELECT 
        v_year AS report_year,
        v_month AS report_month,
        
        IFNULL((
            SELECT COUNT(*) 
            FROM sessions 
            WHERE YEAR(start_time) = v_year AND MONTH(start_time) = v_month AND status = 'Completed'
        ), 0) AS completed_sessions_count,
        
        IFNULL((
            SELECT SUM(duration_minutes) 
            FROM sessions 
            WHERE YEAR(start_time) = v_year AND MONTH(start_time) = v_month AND status = 'Completed'
        ), 0) AS total_usage_minutes,
        
        IFNULL((
            SELECT SUM(amount) 
            FROM payments 
            WHERE YEAR(payment_time) = v_year AND MONTH(payment_time) = v_month AND payment_status = 'Paid'
        ), 0.00) AS session_revenue,
        
        IFNULL((
            SELECT SUM(amount) 
            FROM payments 
            WHERE YEAR(payment_time) = v_year AND MONTH(payment_time) = v_month AND payment_status = 'Paid' AND payment_method = 'Cash'
        ), 0.00) AS cash_revenue,

        IFNULL((
            SELECT SUM(amount) 
            FROM payments 
            WHERE YEAR(payment_time) = v_year AND MONTH(payment_time) = v_month AND payment_status = 'Paid' AND payment_method = 'UPI'
        ), 0.00) AS upi_revenue,

        IFNULL((
            SELECT SUM(amount) 
            FROM payments 
            WHERE YEAR(payment_time) = v_year AND MONTH(payment_time) = v_month AND payment_status = 'Paid' AND payment_method = 'Card'
        ), 0.00) AS card_revenue,

        IFNULL((
            SELECT SUM(total_amount) 
            FROM service_orders 
            WHERE YEAR(order_time) = v_year AND MONTH(order_time) = v_month
        ), 0.00) AS service_revenue,

        (
            IFNULL((
                SELECT SUM(amount) 
                FROM payments 
                WHERE YEAR(payment_time) = v_year AND MONTH(payment_time) = v_month AND payment_status = 'Paid'
            ), 0.00) 
            + 
            IFNULL((
                SELECT SUM(total_amount) 
                FROM service_orders 
                WHERE YEAR(order_time) = v_year AND MONTH(order_time) = v_month
            ), 0.00)
        ) AS total_revenue;

    -- 2. Daily breakdown for the selected month
    SELECT 
        DATE(unified.tx_time) AS tx_date,
        SUM(unified.session_amt) AS daily_session_revenue,
        SUM(unified.service_amt) AS daily_service_revenue,
        SUM(unified.session_amt + unified.service_amt) AS daily_total_revenue,
        SUM(unified.session_cnt) AS daily_sessions_count
    FROM (
        SELECT payment_time AS tx_time, amount AS session_amt, 0.00 AS service_amt, 1 AS session_cnt
        FROM payments
        WHERE YEAR(payment_time) = v_year AND MONTH(payment_time) = v_month AND payment_status = 'Paid'
        
        UNION ALL
        
        SELECT order_time AS tx_time, 0.00 AS session_amt, total_amount AS service_amt, 0 AS session_cnt
        FROM service_orders
        WHERE YEAR(order_time) = v_year AND MONTH(order_time) = v_month
    ) AS unified
    GROUP BY DATE(unified.tx_time)
    ORDER BY tx_date ASC;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_end_session.sql
-- =============================================================================
-- =============================================================================
-- File: sp_end_session.sql
-- Description: Concludes an active session, computes duration and charges, marks
--              the computer available, and generates a pending payment record.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_end_session;

DELIMITER $$
CREATE PROCEDURE sp_end_session(
    IN p_session_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_customer_id INT;
    DECLARE v_computer_id INT;
    DECLARE v_start_time TIMESTAMP;
    DECLARE v_session_status VARCHAR(20);
    DECLARE v_hourly_rate DECIMAL(8, 2);
    DECLARE v_duration INT;
    DECLARE v_total_amount DECIMAL(8, 2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while ending session.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    -- Validate session existence
    IF NOT EXISTS (SELECT 1 FROM sessions WHERE session_id = p_session_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Session record not found.';
        SELECT p_status_code AS status_code, p_message AS message;

    ELSE
        -- Retrieve session details
        SELECT customer_id, computer_id, start_time, status 
        INTO v_customer_id, v_computer_id, v_start_time, v_session_status
        FROM sessions 
        WHERE session_id = p_session_id;

        -- Validate that session is currently Active
        IF v_session_status != 'Active' THEN
            SET p_status_code = 2;
            SET p_message = CONCAT('Cannot end session because it is already ', v_session_status, '.');
            SELECT p_status_code AS status_code, p_message AS message;

        ELSE
            -- Fetch computer hourly rate
            SELECT hourly_rate INTO v_hourly_rate 
            FROM computers 
            WHERE computer_id = v_computer_id;

            -- Calculate duration in minutes (minimum 1 minute)
            SET v_duration = TIMESTAMPDIFF(MINUTE, v_start_time, NOW());
            IF v_duration < 1 THEN
                SET v_duration = 1;
            END IF;

            -- Calculate usage bill based on hourly rate
            SET v_total_amount = ROUND(v_duration * (v_hourly_rate / 60.0), 2);
            IF v_total_amount < 1.00 THEN
                SET v_total_amount = 1.00;
            END IF;

            -- Atomic Transaction: Complete session, release computer, create pending bill
            START TRANSACTION;

            UPDATE sessions
            SET end_time = NOW(),
                duration_minutes = v_duration,
                total_amount = v_total_amount,
                status = 'Completed'
            WHERE session_id = p_session_id;

            UPDATE computers
            SET status = 'Available'
            WHERE computer_id = v_computer_id;

            -- Create pending payment record if not already created
            IF NOT EXISTS (SELECT 1 FROM payments WHERE session_id = p_session_id) THEN
                INSERT INTO payments (session_id, amount, payment_method, payment_status, payment_time)
                VALUES (p_session_id, v_total_amount, 'Cash', 'Pending', NOW());
            ELSE
                UPDATE payments
                SET amount = v_total_amount
                WHERE session_id = p_session_id AND payment_status = 'Pending';
            END IF;

            SET p_status_code = 0;
            SET p_message = 'Session ended successfully. Billing calculated.';
            COMMIT;

            SELECT p_status_code AS status_code, p_message AS message, p_session_id AS session_id,
                   v_duration AS duration_minutes, v_total_amount AS total_amount;
        END IF;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_get_customer_history.sql
-- =============================================================================
-- =============================================================================
-- File: sp_get_customer_history.sql
-- Description: Retrieves complete usage and payment history for a specific customer.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_get_customer_history;

DELIMITER $$
CREATE PROCEDURE sp_get_customer_history(
    IN p_customer_id INT
)
BEGIN
    -- Query the customer history view for the given customer ID
    SELECT 
        customer_id,
        customer_name,
        customer_phone,
        customer_email,
        session_id,
        computer_id,
        computer_name,
        start_time,
        end_time,
        duration_minutes,
        session_amount,
        session_status,
        payment_id,
        payment_amount,
        payment_method,
        payment_status,
        payment_time
    FROM vw_customer_history
    WHERE customer_id = p_customer_id
    ORDER BY session_id DESC;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_get_daily_report.sql
-- =============================================================================
-- =============================================================================
-- File: sp_get_daily_report.sql
-- Description: Aggregates daily financial revenue, completed sessions count, and
--              total workstation minutes for a specified date (defaults to current date).
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_get_daily_report;

DELIMITER $$
CREATE PROCEDURE sp_get_daily_report(
    IN p_report_date DATE
)
BEGIN
    DECLARE v_target_date DATE;
    SET v_target_date = IFNULL(p_report_date, CURDATE());

    SELECT 
        v_target_date AS report_date,
        
        -- Total completed sessions on target date
        IFNULL((
            SELECT COUNT(*) 
            FROM sessions 
            WHERE DATE(start_time) = v_target_date AND status = 'Completed'
        ), 0) AS completed_sessions_count,
        
        -- Total computer usage minutes on target date
        IFNULL((
            SELECT SUM(duration_minutes) 
            FROM sessions 
            WHERE DATE(start_time) = v_target_date AND status = 'Completed'
        ), 0) AS total_usage_minutes,
        
        -- Session payments collected on target date
        IFNULL((
            SELECT SUM(amount) 
            FROM payments 
            WHERE DATE(payment_time) = v_target_date AND payment_status = 'Paid'
        ), 0.00) AS session_revenue,
        
        -- Revenue broken down by payment method
        IFNULL((
            SELECT SUM(amount) 
            FROM payments 
            WHERE DATE(payment_time) = v_target_date AND payment_status = 'Paid' AND payment_method = 'Cash'
        ), 0.00) AS cash_revenue,

        IFNULL((
            SELECT SUM(amount) 
            FROM payments 
            WHERE DATE(payment_time) = v_target_date AND payment_status = 'Paid' AND payment_method = 'UPI'
        ), 0.00) AS upi_revenue,

        IFNULL((
            SELECT SUM(amount) 
            FROM payments 
            WHERE DATE(payment_time) = v_target_date AND payment_status = 'Paid' AND payment_method = 'Card'
        ), 0.00) AS card_revenue,

        -- Service orders revenue on target date
        IFNULL((
            SELECT SUM(total_amount) 
            FROM service_orders 
            WHERE DATE(order_time) = v_target_date
        ), 0.00) AS service_revenue,

        -- Grand total revenue on target date
        (
            IFNULL((
                SELECT SUM(amount) 
                FROM payments 
                WHERE DATE(payment_time) = v_target_date AND payment_status = 'Paid'
            ), 0.00) 
            + 
            IFNULL((
                SELECT SUM(total_amount) 
                FROM service_orders 
                WHERE DATE(order_time) = v_target_date
            ), 0.00)
        ) AS total_revenue;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_payment_queries.sql
-- =============================================================================
-- =============================================================================
-- File: sp_payment_queries.sql
-- Description: Stored procedures for payment querying and reconciliation.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_all_payments: Retrieves all payments via vw_payment_details
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_payments;
DELIMITER $$
CREATE PROCEDURE sp_get_all_payments()
BEGIN
    SELECT 
        payment_id,
        session_id,
        customer_id,
        customer_name,
        customer_phone,
        computer_id,
        computer_name,
        session_start,
        session_end,
        duration_minutes,
        amount,
        payment_method,
        payment_status,
        payment_time
    FROM vw_payment_details
    ORDER BY payment_id DESC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_payment_by_session_id: Retrieves payment record linked to a session
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_payment_by_session_id;
DELIMITER $$
CREATE PROCEDURE sp_get_payment_by_session_id(
    IN p_session_id INT
)
BEGIN
    SELECT 
        p.payment_id,
        p.session_id,
        p.amount,
        p.payment_method,
        p.payment_status,
        p.payment_time,
        s.total_amount AS session_amount,
        s.status AS session_status
    FROM payments p
    INNER JOIN sessions s ON p.session_id = s.session_id
    WHERE p.session_id = p_session_id
    LIMIT 1;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_process_payment.sql
-- =============================================================================
-- =============================================================================
-- File: sp_process_payment.sql
-- Description: Records and finalizes payment for a completed session, preventing duplicates.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_process_payment;

DELIMITER $$
CREATE PROCEDURE sp_process_payment(
    IN p_session_id INT,
    IN p_amount DECIMAL(8, 2),
    IN p_payment_method VARCHAR(20),
    OUT p_payment_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_existing_payment_id INT DEFAULT 0;
    DECLARE v_existing_status VARCHAR(20) DEFAULT '';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_payment_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while processing payment.';
        SELECT p_status_code AS status_code, p_message AS message, p_payment_id AS payment_id;
    END;

    -- 1. Validate session existence
    IF NOT EXISTS (SELECT 1 FROM sessions WHERE session_id = p_session_id) THEN
        SET p_payment_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Session does not exist.';
        SELECT p_status_code AS status_code, p_message AS message, p_payment_id AS payment_id;

    -- 2. Validate payment amount
    ELSEIF p_amount IS NULL OR p_amount <= 0 THEN
        SET p_payment_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Payment amount must be greater than zero.';
        SELECT p_status_code AS status_code, p_message AS message, p_payment_id AS payment_id;

    -- 3. Validate payment method
    ELSEIF p_payment_method NOT IN ('Cash', 'UPI', 'Card') THEN
        SET p_payment_id = 0;
        SET p_status_code = 3;
        SET p_message = 'Invalid payment method. Allowed methods: Cash, UPI, Card.';
        SELECT p_status_code AS status_code, p_message AS message, p_payment_id AS payment_id;

    ELSE
        -- Check if a paid record already exists for this session
        SELECT payment_id, payment_status 
        INTO v_existing_payment_id, v_existing_status
        FROM payments 
        WHERE session_id = p_session_id
        LIMIT 1;

        IF v_existing_payment_id > 0 AND v_existing_status = 'Paid' THEN
            SET p_payment_id = v_existing_payment_id;
            SET p_status_code = 4;
            SET p_message = 'A successful payment has already been completed for this session.';
            SELECT p_status_code AS status_code, p_message AS message, p_payment_id AS payment_id;

        ELSE
            START TRANSACTION;

            IF v_existing_payment_id > 0 THEN
                -- Update existing pending payment to Paid
                UPDATE payments
                SET amount = p_amount,
                    payment_method = p_payment_method,
                    payment_status = 'Paid',
                    payment_time = NOW()
                WHERE payment_id = v_existing_payment_id;

                SET p_payment_id = v_existing_payment_id;
            ELSE
                -- Insert new payment as Paid
                INSERT INTO payments (session_id, amount, payment_method, payment_status, payment_time)
                VALUES (p_session_id, p_amount, p_payment_method, 'Paid', NOW());

                SET p_payment_id = LAST_INSERT_ID();
            END IF;

            SET p_status_code = 0;
            SET p_message = 'Payment processed and recorded successfully.';
            COMMIT;

            SELECT p_status_code AS status_code, p_message AS message, p_payment_id AS payment_id;
        END IF;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_register_customer.sql
-- =============================================================================
-- =============================================================================
-- File: sp_register_customer.sql
-- Description: Registers a new customer with validation and duplicate phone checking.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_register_customer;

DELIMITER $$
CREATE PROCEDURE sp_register_customer(
    IN p_name VARCHAR(100),
    IN p_phone VARCHAR(15),
    IN p_email VARCHAR(100),
    OUT p_customer_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_customer_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred during customer registration.';
        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;
    END;

    -- Validate required name
    IF p_name IS NULL OR TRIM(p_name) = '' THEN
        SET p_customer_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Customer name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;

    -- Validate required phone
    ELSEIF p_phone IS NULL OR TRIM(p_phone) = '' THEN
        SET p_customer_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Customer phone number cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;

    -- Check for duplicate phone number
    ELSEIF EXISTS (SELECT 1 FROM customers WHERE phone = TRIM(p_phone)) THEN
        SET p_customer_id = 0;
        SET p_status_code = 3;
        SET p_message = 'A customer with this phone number already exists.';
        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;

    ELSE
        START TRANSACTION;
        INSERT INTO customers (name, phone, email)
        VALUES (TRIM(p_name), TRIM(p_phone), NULLIF(TRIM(p_email), ''));
        
        SET p_customer_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Customer registered successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_service_queries.sql
-- =============================================================================
-- =============================================================================
-- File: sp_service_queries.sql
-- Description: Stored procedures for cyber cafe auxiliary services catalog and orders.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_all_services: Returns catalog of available services
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_services;
DELIMITER $$
CREATE PROCEDURE sp_get_all_services()
BEGIN
    SELECT 
        service_id,
        service_name,
        price
    FROM services
    ORDER BY service_name ASC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_add_service: Adds a new service to the catalog
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_add_service;
DELIMITER $$
CREATE PROCEDURE sp_add_service(
    IN p_service_name VARCHAR(100),
    IN p_price DECIMAL(8, 2),
    OUT p_service_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_service_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while adding service.';
        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    END;

    IF p_service_name IS NULL OR TRIM(p_service_name) = '' THEN
        SET p_service_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Service name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    ELSEIF p_price IS NULL OR p_price < 0 THEN
        SET p_service_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Service price must be non-negative.';
        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    ELSEIF EXISTS (SELECT 1 FROM services WHERE service_name = TRIM(p_service_name)) THEN
        SET p_service_id = 0;
        SET p_status_code = 3;
        SET p_message = 'A service with this name already exists.';
        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    ELSE
        START TRANSACTION;
        INSERT INTO services (service_name, price)
        VALUES (TRIM(p_service_name), p_price);
        
        SET p_service_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Service added successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    END IF;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_all_service_orders: Retrieves all service orders with customer and service details
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_service_orders;
DELIMITER $$
CREATE PROCEDURE sp_get_all_service_orders()
BEGIN
    SELECT 
        o.order_id,
        o.customer_id,
        c.name AS customer_name,
        c.phone AS customer_phone,
        o.service_id,
        s.service_name,
        s.price AS unit_price,
        o.quantity,
        o.total_amount,
        o.order_time
    FROM service_orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN services s ON o.service_id = s.service_id
    ORDER BY o.order_id DESC;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_session_queries.sql
-- =============================================================================
-- =============================================================================
-- File: sp_session_queries.sql
-- Description: Stored procedures for querying session records and details.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_all_sessions: Retrieves all sessions with customer and computer names
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_sessions;
DELIMITER $$
CREATE PROCEDURE sp_get_all_sessions()
BEGIN
    SELECT 
        s.session_id,
        s.customer_id,
        c.name AS customer_name,
        c.phone AS customer_phone,
        s.computer_id,
        comp.computer_name,
        comp.hourly_rate,
        s.start_time,
        s.end_time,
        s.duration_minutes,
        s.total_amount,
        s.status AS session_status,
        IFNULL(p.payment_status, 'Unbilled') AS payment_status,
        p.payment_method,
        p.payment_id
    FROM sessions s
    INNER JOIN customers c ON s.customer_id = c.customer_id
    INNER JOIN computers comp ON s.computer_id = comp.computer_id
    LEFT JOIN payments p ON s.session_id = p.session_id
    ORDER BY s.session_id DESC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_active_sessions: Retrieves active sessions from the view
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_active_sessions;
DELIMITER $$
CREATE PROCEDURE sp_get_active_sessions()
BEGIN
    SELECT 
        session_id,
        customer_id,
        customer_name,
        customer_phone,
        computer_id,
        computer_name,
        hourly_rate,
        start_time,
        current_duration_minutes,
        estimated_amount,
        status
    FROM vw_active_sessions
    ORDER BY session_id DESC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_session_by_id: Retrieves full single session record with bill and payment status
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_session_by_id;
DELIMITER $$
CREATE PROCEDURE sp_get_session_by_id(
    IN p_session_id INT
)
BEGIN
    SELECT 
        s.session_id,
        s.customer_id,
        c.name AS customer_name,
        c.phone AS customer_phone,
        c.email AS customer_email,
        s.computer_id,
        comp.computer_name,
        comp.specifications,
        comp.hourly_rate,
        s.start_time,
        s.end_time,
        s.duration_minutes,
        s.total_amount,
        s.status AS session_status,
        p.payment_id,
        p.amount AS payment_amount,
        p.payment_method,
        IFNULL(p.payment_status, 'Unbilled') AS payment_status,
        p.payment_time
    FROM sessions s
    INNER JOIN customers c ON s.customer_id = c.customer_id
    INNER JOIN computers comp ON s.computer_id = comp.computer_id
    LEFT JOIN payments p ON s.session_id = p.session_id
    WHERE s.session_id = p_session_id;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_start_session.sql
-- =============================================================================
-- =============================================================================
-- File: sp_start_session.sql
-- Description: Starts a customer session on an available computer with strict validations.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_start_session;

DELIMITER $$
CREATE PROCEDURE sp_start_session(
    IN p_customer_id INT,
    IN p_computer_id INT,
    OUT p_session_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_comp_status VARCHAR(20);
    DECLARE v_active_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_session_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while starting session.';
        SELECT p_status_code AS status_code, p_message AS message, p_session_id AS session_id;
    END;

    -- 1. Validate customer existence
    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        SET p_session_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Customer does not exist. Please register the customer first.';
        SELECT p_status_code AS status_code, p_message AS message, p_session_id AS session_id;

    -- 2. Validate computer existence
    ELSEIF NOT EXISTS (SELECT 1 FROM computers WHERE computer_id = p_computer_id) THEN
        SET p_session_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Selected computer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message, p_session_id AS session_id;

    -- 3. Check customer does not already have an active session
    ELSEIF (SELECT COUNT(*) FROM sessions WHERE customer_id = p_customer_id AND status = 'Active') > 0 THEN
        SET p_session_id = 0;
        SET p_status_code = 3;
        SET p_message = 'This customer already has an active session currently running.';
        SELECT p_status_code AS status_code, p_message AS message, p_session_id AS session_id;

    ELSE
        -- 4. Check computer current status
        SELECT status INTO v_comp_status FROM computers WHERE computer_id = p_computer_id;

        IF v_comp_status != 'Available' THEN
            SET p_session_id = 0;
            SET p_status_code = 4;
            SET p_message = CONCAT('Computer is currently ', v_comp_status, ' and cannot be allocated.');
            SELECT p_status_code AS status_code, p_message AS message, p_session_id AS session_id;

        -- 5. Prevent multiple active sessions on same computer
        ELSEIF (SELECT COUNT(*) FROM sessions WHERE computer_id = p_computer_id AND status = 'Active') > 0 THEN
            SET p_session_id = 0;
            SET p_status_code = 5;
            SET p_message = 'Computer already has an active session recorded.';
            SELECT p_status_code AS status_code, p_message AS message, p_session_id AS session_id;

        ELSE
            -- Atomic Transaction: Create active session and mark computer Occupied
            START TRANSACTION;

            INSERT INTO sessions (customer_id, computer_id, start_time, status)
            VALUES (p_customer_id, p_computer_id, NOW(), 'Active');

            SET p_session_id = LAST_INSERT_ID();

            UPDATE computers
            SET status = 'Occupied'
            WHERE computer_id = p_computer_id;

            SET p_status_code = 0;
            SET p_message = 'Session started successfully.';
            COMMIT;

            SELECT p_status_code AS status_code, p_message AS message, p_session_id AS session_id;
        END IF;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 06_Stored_Procedures\sp_update_computer.sql
-- =============================================================================
-- =============================================================================
-- File: sp_update_computer.sql
-- Description: Updates computer workstation details with validation against conflicts.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_update_computer;

DELIMITER $$
CREATE PROCEDURE sp_update_computer(
    IN p_computer_id INT,
    IN p_computer_name VARCHAR(50),
    IN p_specifications VARCHAR(255),
    IN p_hourly_rate DECIMAL(8, 2),
    IN p_status VARCHAR(20),
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_active_sessions INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while updating computer.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    -- Check computer existence
    IF NOT EXISTS (SELECT 1 FROM computers WHERE computer_id = p_computer_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Computer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message;

    -- Validate name
    ELSEIF p_computer_name IS NULL OR TRIM(p_computer_name) = '' THEN
        SET p_status_code = 2;
        SET p_message = 'Computer name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message;

    -- Validate rate
    ELSEIF p_hourly_rate IS NULL OR p_hourly_rate <= 0 THEN
        SET p_status_code = 3;
        SET p_message = 'Hourly rate must be greater than zero.';
        SELECT p_status_code AS status_code, p_message AS message;

    -- Validate status ENUM
    ELSEIF p_status NOT IN ('Available', 'Occupied', 'Maintenance') THEN
        SET p_status_code = 4;
        SET p_message = 'Invalid status. Allowed values: Available, Occupied, Maintenance.';
        SELECT p_status_code AS status_code, p_message AS message;

    -- Validate uniqueness of name for other computers
    ELSEIF EXISTS (SELECT 1 FROM computers WHERE computer_name = TRIM(p_computer_name) AND computer_id != p_computer_id) THEN
        SET p_status_code = 5;
        SET p_message = 'Another computer already has this name.';
        SELECT p_status_code AS status_code, p_message AS message;

    ELSE
        -- Prevent changing to Maintenance if an active session is in progress
        SELECT COUNT(*) INTO v_active_sessions FROM sessions WHERE computer_id = p_computer_id AND status = 'Active';
        IF p_status = 'Maintenance' AND v_active_sessions > 0 THEN
            SET p_status_code = 6;
            SET p_message = 'Cannot set computer to Maintenance while a session is actively running.';
            SELECT p_status_code AS status_code, p_message AS message;
        ELSE
            START TRANSACTION;
            UPDATE computers
            SET computer_name = TRIM(p_computer_name),
                specifications = TRIM(p_specifications),
                hourly_rate = p_hourly_rate,
                status = p_status
            WHERE computer_id = p_computer_id;

            SET p_status_code = 0;
            SET p_message = 'Computer updated successfully.';
            COMMIT;

            SELECT p_status_code AS status_code, p_message AS message;
        END IF;
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 07_Triggers\trg_update_computer_status.sql
-- =============================================================================
-- =============================================================================
-- File: trg_update_computer_status.sql
-- Description: Trigger that maintains computer status consistency when a session's
--              status is directly updated (e.g. marked Completed or Cancelled).
-- =============================================================================

USE cyber_cafe_db;

DROP TRIGGER IF EXISTS trg_update_computer_status;

DELIMITER $$
CREATE TRIGGER trg_update_computer_status
AFTER UPDATE ON sessions
FOR EACH ROW
BEGIN
    -- If an active session is completed or cancelled, ensure the computer is set back to Available
    IF NEW.status IN ('Completed', 'Cancelled') AND OLD.status = 'Active' THEN
        UPDATE computers 
        SET status = 'Available'
        WHERE computer_id = NEW.computer_id AND status = 'Occupied';
    END IF;
END $$
DELIMITER ;


-- =============================================================================
-- INCLUDED FROM: 07_Triggers\trg_validate_payment.sql
-- =============================================================================
-- =============================================================================
-- File: trg_validate_payment.sql
-- Description: Trigger to validate that payment amounts are strictly positive before insertion or update.
-- =============================================================================

USE cyber_cafe_db;

DROP TRIGGER IF EXISTS trg_validate_payment_before_insert;
DROP TRIGGER IF EXISTS trg_validate_payment_before_update;

DELIMITER $$

CREATE TRIGGER trg_validate_payment_before_insert
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN
    IF NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Trigger validation error: Payment amount must be strictly greater than zero.';
    END IF;
END $$

CREATE TRIGGER trg_validate_payment_before_update
BEFORE UPDATE ON payments
FOR EACH ROW
BEGIN
    IF NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Trigger validation error: Payment amount must be strictly greater than zero.';
    END IF;
END $$

DELIMITER ;



-- =============================================================================
-- STEP 8: DEFAULT SERVICES CATALOG SEED
-- =============================================================================
INSERT INTO services (service_name, price) VALUES
('Black & White Printing (Per Page)', 5.00),
('Color Printing (Per Page)', 15.00),
('Document Scanning (Per Page)', 10.00),
('Photocopy (Per Page)', 2.00)
ON DUPLICATE KEY UPDATE price=VALUES(price);
