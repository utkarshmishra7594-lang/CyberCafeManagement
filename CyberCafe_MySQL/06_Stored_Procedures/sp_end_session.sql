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
