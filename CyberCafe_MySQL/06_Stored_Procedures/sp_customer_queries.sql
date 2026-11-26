-- =============================================================================
-- File: sp_customer_queries.sql
-- Description: Stored procedures for customer management, search, update, and safe deletion.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_all_customers: Returns all customer records
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_customers;
DELIMITER $$
CREATE PROCEDURE sp_get_all_customers()
BEGIN
    SELECT 
        customer_id,
        name,
        phone,
        email,
        created_at
    FROM customers
    ORDER BY customer_id DESC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_customer_by_id: Returns a single customer by primary key
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_customer_by_id;
DELIMITER $$
CREATE PROCEDURE sp_get_customer_by_id(
    IN p_customer_id INT
)
BEGIN
    SELECT 
        customer_id,
        name,
        phone,
        email,
        created_at
    FROM customers
    WHERE customer_id = p_customer_id;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_update_customer: Updates customer profile details
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_update_customer;
DELIMITER $$
CREATE PROCEDURE sp_update_customer(
    IN p_customer_id INT,
    IN p_name VARCHAR(100),
    IN p_phone VARCHAR(15),
    IN p_email VARCHAR(100),
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while updating customer.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Customer not found.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSEIF p_name IS NULL OR TRIM(p_name) = '' THEN
        SET p_status_code = 2;
        SET p_message = 'Customer name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSEIF p_phone IS NULL OR TRIM(p_phone) = '' THEN
        SET p_status_code = 3;
        SET p_message = 'Customer phone cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSEIF EXISTS (SELECT 1 FROM customers WHERE phone = TRIM(p_phone) AND customer_id != p_customer_id) THEN
        SET p_status_code = 4;
        SET p_message = 'Another customer already uses this phone number.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSE
        START TRANSACTION;
        UPDATE customers
        SET name = TRIM(p_name),
            phone = TRIM(p_phone),
            email = NULLIF(TRIM(p_email), '')
        WHERE customer_id = p_customer_id;

        SET p_status_code = 0;
        SET p_message = 'Customer details updated successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message;
    END IF;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_delete_customer: Safe deletion preventing deletion if referenced by sessions or orders
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_delete_customer;
DELIMITER $$
CREATE PROCEDURE sp_delete_customer(
    IN p_customer_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_session_count INT DEFAULT 0;
    DECLARE v_order_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while deleting customer.';
        SELECT p_status_code AS status_code, p_message AS message;
    END;

    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        SET p_status_code = 1;
        SET p_message = 'Customer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message;
    ELSE
        SELECT COUNT(*) INTO v_session_count FROM sessions WHERE customer_id = p_customer_id;
        SELECT COUNT(*) INTO v_order_count FROM service_orders WHERE customer_id = p_customer_id;

        IF v_session_count > 0 OR v_order_count > 0 THEN
            SET p_status_code = 2;
            SET p_message = CONCAT('Cannot delete customer: customer has ', v_session_count, ' session(s) and ', v_order_count, ' service order(s) on record.');
            SELECT p_status_code AS status_code, p_message AS message;
        ELSE
            START TRANSACTION;
            DELETE FROM customers WHERE customer_id = p_customer_id;
            SET p_status_code = 0;
            SET p_message = 'Customer deleted successfully.';
            COMMIT;
            SELECT p_status_code AS status_code, p_message AS message;
        END IF;
    END IF;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_search_customers: Search customers by name, phone, or customer_id
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_search_customers;
DELIMITER $$
CREATE PROCEDURE sp_search_customers(
    IN p_query VARCHAR(100)
)
BEGIN
    DECLARE v_clean_query VARCHAR(100);
    SET v_clean_query = TRIM(IFNULL(p_query, ''));

    IF v_clean_query = '' THEN
        CALL sp_get_all_customers();
    ELSE
        SELECT 
            customer_id,
            name,
            phone,
            email,
            created_at
        FROM customers
        WHERE name LIKE CONCAT('%', v_clean_query, '%')
           OR phone LIKE CONCAT('%', v_clean_query, '%')
           OR CAST(customer_id AS CHAR) = v_clean_query
        ORDER BY customer_id DESC;
    END IF;
END $$
DELIMITER ;
