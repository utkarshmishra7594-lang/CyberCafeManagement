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
