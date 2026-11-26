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
