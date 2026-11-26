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
