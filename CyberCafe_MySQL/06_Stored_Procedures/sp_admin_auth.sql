-- =============================================================================
-- File: sp_admin_auth.sql
-- Description: Stored procedures for administrator authentication and initial setup.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_check_admin_exists: Checks if at least one admin account exists
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_check_admin_exists;
DELIMITER $$
CREATE PROCEDURE sp_check_admin_exists()
BEGIN
    SELECT COUNT(*) AS admin_count FROM admins;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_create_admin: Creates a new admin with hashed password
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_create_admin;
DELIMITER $$
CREATE PROCEDURE sp_create_admin(
    IN p_username VARCHAR(50),
    IN p_password_hash VARCHAR(255),
    OUT p_admin_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_admin_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while creating admin account.';
        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    END;

    IF p_username IS NULL OR TRIM(p_username) = '' THEN
        SET p_admin_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Username cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    ELSEIF p_password_hash IS NULL OR TRIM(p_password_hash) = '' THEN
        SET p_admin_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Password hash cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    ELSEIF EXISTS (SELECT 1 FROM admins WHERE username = TRIM(p_username)) THEN
        SET p_admin_id = 0;
        SET p_status_code = 3;
        SET p_message = 'Admin username already exists.';
        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    ELSE
        START TRANSACTION;
        INSERT INTO admins (username, password_hash)
        VALUES (TRIM(p_username), TRIM(p_password_hash));
        
        SET p_admin_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Admin created successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_admin_id AS admin_id;
    END IF;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_admin_by_username: Retrieves admin credentials for verification
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_admin_by_username;
DELIMITER $$
CREATE PROCEDURE sp_get_admin_by_username(
    IN p_username VARCHAR(50)
)
BEGIN
    SELECT admin_id, username, password_hash, created_at
    FROM admins
    WHERE username = TRIM(p_username)
    LIMIT 1;
END $$
DELIMITER ;
