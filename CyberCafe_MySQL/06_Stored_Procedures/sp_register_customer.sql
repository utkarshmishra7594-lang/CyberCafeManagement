-- =============================================================================
-- File: sp_register_customer.sql
-- Description: Registers a new customer with validation and duplicate phone checking.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_register_customer;

DELIMITER $$
CREATE PROCEDURE sp_register_customer(
    IN p_name VARCHAR(100),
    IN p_phone VARCHAR(15),
    IN p_email VARCHAR(100),
    OUT p_customer_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_customer_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred during customer registration.';
        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;
    END;

    -- Validate required name
    IF p_name IS NULL OR TRIM(p_name) = '' THEN
        SET p_customer_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Customer name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;

    -- Validate required phone
    ELSEIF p_phone IS NULL OR TRIM(p_phone) = '' THEN
        SET p_customer_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Customer phone number cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;

    -- Check for duplicate phone number
    ELSEIF EXISTS (SELECT 1 FROM customers WHERE phone = TRIM(p_phone)) THEN
        SET p_customer_id = 0;
        SET p_status_code = 3;
        SET p_message = 'A customer with this phone number already exists.';
        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;

    ELSE
        START TRANSACTION;
        INSERT INTO customers (name, phone, email)
        VALUES (TRIM(p_name), TRIM(p_phone), NULLIF(TRIM(p_email), ''));
        
        SET p_customer_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Customer registered successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_customer_id AS customer_id;
    END IF;
END $$
DELIMITER ;
