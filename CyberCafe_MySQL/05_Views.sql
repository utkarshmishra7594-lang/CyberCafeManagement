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
