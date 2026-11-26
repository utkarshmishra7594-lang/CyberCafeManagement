-- =============================================================================
-- File: sp_computer_queries.sql
-- Description: Stored procedures for computer retrieval and safe deletion.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_all_computers: Retrieves all computers sorted by ID
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_computers;
DELIMITER $$
CREATE PROCEDURE sp_get_all_computers()
BEGIN
    SELECT 
        computer_id,
        computer_name,
        specifications,
        hourly_rate,
        status
    FROM computers
    ORDER BY computer_id ASC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_computer_by_id: Retrieves single computer record by ID
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_computer_by_id;
DELIMITER $$
CREATE PROCEDURE sp_get_computer_by_id(
    IN p_computer_id INT
)
BEGIN
    SELECT 
        computer_id,
        computer_name,
        specifications,
        hourly_rate,
        status
    FROM computers
    WHERE computer_id = p_computer_id;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_available_computers: Retrieves computers available for allocation
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_available_computers;
DELIMITER $$
CREATE PROCEDURE sp_get_available_computers()
BEGIN
    SELECT 
        computer_id,
        computer_name,
        specifications,
        hourly_rate,
        status
    FROM vw_available_computers
    ORDER BY computer_name ASC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_delete_computer: Safely removes a computer if not currently active or referenced
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_delete_computer;
DELIMITER $$
CREATE PROCEDURE sp_delete_computer(
    IN p_computer_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_active_sessions INT DEFAULT 0;
    DECLARE v_total_sessions INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while deleting computer.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    IF NOT EXISTS (SELECT 1 FROM computers WHERE computer_id = p_computer_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Computer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSE
        SELECT COUNT(*) INTO v_active_sessions FROM sessions WHERE computer_id = p_computer_id AND status = 'Active';
        SELECT COUNT(*) INTO v_total_sessions FROM sessions WHERE computer_id = p_computer_id;

        IF v_active_sessions > 0 THEN
            SET p_status_code = 2;
            SET p_message = 'Cannot delete computer while a session is actively running on it.';
            SELECT p_status_code AS status_code, p_message AS message;
        ELSEIF v_total_sessions > 0 THEN
            SET p_status_code = 3;
            SET p_message = 'Cannot delete computer because historical session logs reference it. Set status to Maintenance instead.';
            SELECT p_status_code AS status_code, p_message AS message;
        ELSE
            START TRANSACTION;
            DELETE FROM computers WHERE computer_id = p_computer_id;
            SET p_status_code = 0;
            SET p_message = 'Computer deleted successfully.';
            COMMIT;
            SELECT p_status_code AS status_code, p_message AS message;
        END IF;
    END IF;
END $$
DELIMITER ;
