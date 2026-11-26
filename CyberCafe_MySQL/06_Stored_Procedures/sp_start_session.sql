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
