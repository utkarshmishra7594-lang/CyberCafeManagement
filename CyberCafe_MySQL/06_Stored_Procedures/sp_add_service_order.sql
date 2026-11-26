-- =============================================================================
-- File: sp_add_service_order.sql
-- Description: Records a customer order for services (printing, scanning, etc.)
--              and automatically computes charges based on unit price and quantity.
-- =============================================================================

USE cyber_cafe_db;
DROP PROCEDURE IF EXISTS sp_add_service_order;

DELIMITER $$
CREATE PROCEDURE sp_add_service_order(
    IN p_customer_id INT,
    IN p_service_id INT,
    IN p_quantity INT,
    OUT p_order_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_unit_price DECIMAL(8, 2);
    DECLARE v_total_amount DECIMAL(8, 2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_order_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while placing service order.';
        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id;
    END;

    -- 1. Validate customer existence
    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        SET p_order_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Customer does not exist.';
        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id;

    -- 2. Validate service existence
    ELSEIF NOT EXISTS (SELECT 1 FROM services WHERE service_id = p_service_id) THEN
        SET p_order_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Selected service does not exist in the catalog.';
        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id;

    -- 3. Validate quantity
    ELSEIF p_quantity IS NULL OR p_quantity < 1 THEN
        SET p_order_id = 0;
        SET p_status_code = 3;
        SET p_message = 'Quantity must be at least 1.';
        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id;

    ELSE
        -- Fetch service price
        SELECT price INTO v_unit_price FROM services WHERE service_id = p_service_id;
        SET v_total_amount = ROUND(v_unit_price * p_quantity, 2);

        START TRANSACTION;

        INSERT INTO service_orders (customer_id, service_id, quantity, total_amount, order_time)
        VALUES (p_customer_id, p_service_id, p_quantity, v_total_amount, NOW());

        SET p_order_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Service order created successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_order_id AS order_id, v_total_amount AS total_amount;
    END IF;
END $$
DELIMITER ;
