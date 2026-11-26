-- =============================================================================
-- File: 08_Optional_Sample_Data.sql
-- Description: OPTIONAL sample dataset for testing and demonstration purposes.
-- IMPORTANT: DO NOT execute this file automatically. By default, the database
--            starts empty as required. Execute this script ONLY if you wish to
--            load mock data for an academic viva or project demonstration.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- 1. Sample Services (Catalog items)
-- -----------------------------------------------------------------------------
INSERT INTO services (service_name, price) VALUES
('Black & White Printing (Per Page)', 5.00),
('Color Printing (Per Page)', 15.00),
('Document Scanning (Per Page)', 10.00),
('Photocopy (Per Page)', 2.00),
('Lamination (A4)', 30.00)
ON DUPLICATE KEY UPDATE price=VALUES(price);

-- -----------------------------------------------------------------------------
-- 2. Sample Computers
-- -----------------------------------------------------------------------------
INSERT INTO computers (computer_name, specifications, hourly_rate, status) VALUES
('PC-01', 'Intel Core i5-12400, 16GB RAM, GTX 1660 Super', 40.00, 'Available'),
('PC-02', 'Intel Core i5-12400, 16GB RAM, GTX 1660 Super', 40.00, 'Available'),
('PC-03', 'Intel Core i7-13700, 32GB RAM, RTX 3060', 60.00, 'Available'),
('PC-04', 'Intel Core i7-13700, 32GB RAM, RTX 3060', 60.00, 'Available'),
('PC-05', 'Intel Core i3-10100, 8GB RAM, Integrated Graphics', 30.00, 'Available'),
('PC-06', 'Intel Core i3-10100, 8GB RAM, Integrated Graphics', 30.00, 'Maintenance')
ON DUPLICATE KEY UPDATE specifications=VALUES(specifications);

-- -----------------------------------------------------------------------------
-- 3. Sample Customers
-- -----------------------------------------------------------------------------
INSERT INTO customers (name, phone, email) VALUES
('Rahul Sharma', '9876543210', 'rahul.sharma@example.com'),
('Priya Patel', '9823456781', 'priya.patel@example.com'),
('Amit Kumar', '9811223344', 'amit.kumar@example.com'),
('Sneha Reddy', '9899887766', 'sneha.reddy@example.com')
ON DUPLICATE KEY UPDATE name=VALUES(name);

-- -----------------------------------------------------------------------------
-- 4. Sample Completed Sessions and Payments
-- -----------------------------------------------------------------------------
-- Session 1: Rahul Sharma on PC-01 (60 minutes, Rs 40.00, Paid via UPI)
INSERT INTO sessions (customer_id, computer_id, start_time, end_time, duration_minutes, total_amount, status)
VALUES (1, 1, DATE_SUB(NOW(), INTERVAL 3 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR), 60, 40.00, 'Completed');

INSERT INTO payments (session_id, amount, payment_method, payment_status, payment_time)
VALUES (LAST_INSERT_ID(), 40.00, 'UPI', 'Paid', DATE_SUB(NOW(), INTERVAL 2 HOUR));

-- Session 2: Priya Patel on PC-03 (90 minutes, Rs 90.00, Paid via Cash)
INSERT INTO sessions (customer_id, computer_id, start_time, end_time, duration_minutes, total_amount, status)
VALUES (2, 3, DATE_SUB(NOW(), INTERVAL 4 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR + INTERVAL 30 MINUTE), 90, 90.00, 'Completed');

INSERT INTO payments (session_id, amount, payment_method, payment_status, payment_time)
VALUES (LAST_INSERT_ID(), 90.00, 'Cash', 'Paid', DATE_SUB(NOW(), INTERVAL 2 HOUR + INTERVAL 30 MINUTE));

-- -----------------------------------------------------------------------------
-- 5. Sample Service Orders
-- -----------------------------------------------------------------------------
INSERT INTO service_orders (customer_id, service_id, quantity, total_amount, order_time)
VALUES 
(1, 1, 10, 50.00, DATE_SUB(NOW(), INTERVAL 2 HOUR)), -- Rahul: 10 pages B&W printing
(2, 3, 2, 20.00, DATE_SUB(NOW(), INTERVAL 2 HOUR));   -- Priya: 2 pages scanning
