-- =============================================================================
-- File: sp_service_queries.sql
-- Description: Stored procedures for cyber cafe auxiliary services catalog and orders.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- sp_get_all_services: Returns catalog of available services
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_services;
DELIMITER $$
CREATE PROCEDURE sp_get_all_services()
BEGIN
    SELECT 
        service_id,
        service_name,
        price
    FROM services
    ORDER BY service_name ASC;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_add_service: Adds a new service to the catalog
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_add_service;
DELIMITER $$
CREATE PROCEDURE sp_add_service(
    IN p_service_name VARCHAR(100),
    IN p_price DECIMAL(8, 2),
    OUT p_service_id INT,
    OUT p_status_code INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_service_id = 0;
        SET p_status_code = -1;
        SET p_message = 'Database error occurred while adding service.';
        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    END;

    IF p_service_name IS NULL OR TRIM(p_service_name) = '' THEN
        SET p_service_id = 0;
        SET p_status_code = 1;
        SET p_message = 'Service name cannot be empty.';
        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    ELSEIF p_price IS NULL OR p_price < 0 THEN
        SET p_service_id = 0;
        SET p_status_code = 2;
        SET p_message = 'Service price must be non-negative.';
        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    ELSEIF EXISTS (SELECT 1 FROM services WHERE service_name = TRIM(p_service_name)) THEN
        SET p_service_id = 0;
        SET p_status_code = 3;
        SET p_message = 'A service with this name already exists.';
        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    ELSE
        START TRANSACTION;
        INSERT INTO services (service_name, price)
        VALUES (TRIM(p_service_name), p_price);
        
        SET p_service_id = LAST_INSERT_ID();
        SET p_status_code = 0;
        SET p_message = 'Service added successfully.';
        COMMIT;

        SELECT p_status_code AS status_code, p_message AS message, p_service_id AS service_id;
    END IF;
END $$
DELIMITER ;

-- -----------------------------------------------------------------------------
-- sp_get_all_service_orders: Retrieves all service orders with customer and service details
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_get_all_service_orders;
DELIMITER $$
CREATE PROCEDURE sp_get_all_service_orders()
BEGIN
    SELECT 
        o.order_id,
        o.customer_id,
        c.name AS customer_name,
        c.phone AS customer_phone,
        o.service_id,
        s.service_name,
        s.price AS unit_price,
        o.quantity,
        o.total_amount,
        o.order_time
    FROM service_orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN services s ON o.service_id = s.service_id
    ORDER BY o.order_id DESC;
END $$
DELIMITER ;
