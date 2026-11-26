-- =============================================================================
-- File: sp_add_computer.sql
-- Description: Adds a new computer workstation with initial 'Available' status.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_add_computer;

DELIMITER $$
CREATE PROCEDURE sp_add_computer(
    IN p_computer_name VARCHAR(50),
    IN p_specifications VARCHAR(255),
    IN p_hourly_rate DECIMAL(8, 2),
    OUT p_computer_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_computer_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while adding computer.';
        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;
    END;

    -- Validate computer name
    IF p_computer_name IS NULL OR TRIM(p_computer_name) = '' THEN
        SET p_computer_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Computer name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;

    -- Validate hourly rate
    ELSEIF p_hourly_rate IS NULL OR p_hourly_rate <= 0 THEN
        SET p_computer_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Hourly rate must be greater than zero.';
        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;

    -- Check for duplicate computer name
    ELSEIF EXISTS (SELECT 1 FROM computers WHERE computer_name = TRIM(p_computer_name)) THEN
        SET p_computer_id = 0;
        SET p_status_code = 3;
        SET p_message = 'A computer with this name already exists.';
        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;

    ELSE
        START TRANSACTION;
        INSERT INTO computers (computer_name, specifications, hourly_rate, status)
        VALUES (TRIM(p_computer_name), TRIM(p_specifications), p_hourly_rate, 'Available');
        
        SET p_computer_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Computer added successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_computer_id AS computer_id;
    END IF;
END $$
DELIMITER ;
