-- =============================================================================
-- File: sp_update_computer.sql
-- Description: Updates computer workstation details with validation against conflicts.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_update_computer;

DELIMITER $$
CREATE PROCEDURE sp_update_computer(
    IN p_computer_id INT,
    IN p_computer_name VARCHAR(50),
    IN p_specifications VARCHAR(255),
    IN p_hourly_rate DECIMAL(8, 2),
    IN p_status VARCHAR(20),
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_active_sessions INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while updating computer.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    -- Check computer existence
    IF NOT EXISTS (SELECT 1 FROM computers WHERE computer_id = p_computer_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Computer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message;

    -- Validate name
    ELSEIF p_computer_name IS NULL OR TRIM(p_computer_name) = '' THEN
        SET p_status_code = 2;
        SET p_message = 'Computer name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message;

    -- Validate rate
    ELSEIF p_hourly_rate IS NULL OR p_hourly_rate <= 0 THEN
        SET p_status_code = 3;
        SET p_message = 'Hourly rate must be greater than zero.';
        SELECT p_status_code AS status_code, p_message AS message;

    -- Validate status ENUM
    ELSEIF p_status NOT IN ('Available', 'Occupied', 'Maintenance') THEN
        SET p_status_code = 4;
        SET p_message = 'Invalid status. Allowed values: Available, Occupied, Maintenance.';
        SELECT p_status_code AS status_code, p_message AS message;

    -- Validate uniqueness of name for other computers
    ELSEIF EXISTS (SELECT 1 FROM computers WHERE computer_name = TRIM(p_computer_name) AND computer_id != p_computer_id) THEN
        SET p_status_code = 5;
        SET p_message = 'Another computer already has this name.';
        SELECT p_status_code AS status_code, p_message AS message;

    ELSE
        -- Prevent changing to Maintenance if an active session is in progress
        SELECT COUNT(*) INTO v_active_sessions FROM sessions WHERE computer_id = p_computer_id AND status = 'Active';
        IF p_status = 'Maintenance' AND v_active_sessions > 0 THEN
            SET p_status_code = 6;
            SET p_message = 'Cannot set computer to Maintenance while a session is actively running.';
            SELECT p_status_code AS status_code, p_message AS message;
        ELSE
            START TRANSACTION;
            UPDATE computers
            SET computer_name = TRIM(p_computer_name),
                specifications = TRIM(p_specifications),
                hourly_rate = p_hourly_rate,
                status = p_status
            WHERE computer_id = p_computer_id;

            SET p_status_code = 0;
            SET p_message = 'Computer updated successfully.';
            COMMIT;

            SELECT p_status_code AS status_code, p_message AS message;
        END IF;
    END IF;
END $$
DELIMITER ;
