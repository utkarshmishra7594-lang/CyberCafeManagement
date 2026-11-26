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
