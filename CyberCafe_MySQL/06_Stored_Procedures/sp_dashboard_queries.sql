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
