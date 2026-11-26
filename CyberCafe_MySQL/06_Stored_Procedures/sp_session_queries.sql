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
