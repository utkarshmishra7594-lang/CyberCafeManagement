-- =============================================================================
-- File: 03_Constraints.sql
-- Description: Establishes Foreign Key relationships and CHECK constraints to maintain
--              referential integrity and domain validation across all tables.
-- =============================================================================

USE cyber_cafe_db;

-- -----------------------------------------------------------------------------
-- Foreign Key Constraints
-- -----------------------------------------------------------------------------

-- Sessions Foreign Keys: Link to Customers and Computers
ALTER TABLE sessions
    ADD CONSTRAINT fk_sessions_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE sessions
    ADD CONSTRAINT fk_sessions_computer
    FOREIGN KEY (computer_id) REFERENCES computers(computer_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- Payments Foreign Key: Link to Sessions
ALTER TABLE payments
    ADD CONSTRAINT fk_payments_session
    FOREIGN KEY (session_id) REFERENCES sessions(session_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- Service Orders Foreign Keys: Link to Customers and Services
ALTER TABLE service_orders
    ADD CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE service_orders
    ADD CONSTRAINT fk_orders_service
    FOREIGN KEY (service_id) REFERENCES services(service_id)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- -----------------------------------------------------------------------------
-- CHECK Constraints (Enforced in MySQL 8.0+)
-- -----------------------------------------------------------------------------

ALTER TABLE computers
    ADD CONSTRAINT chk_computers_hourly_rate
    CHECK (hourly_rate > 0);

ALTER TABLE sessions
    ADD CONSTRAINT chk_sessions_duration
    CHECK (duration_minutes >= 0);

ALTER TABLE sessions
    ADD CONSTRAINT chk_sessions_amount
    CHECK (total_amount >= 0);

ALTER TABLE payments
    ADD CONSTRAINT chk_payments_amount
    CHECK (amount >= 0);

ALTER TABLE services
    ADD CONSTRAINT chk_services_price
    CHECK (price >= 0);

ALTER TABLE service_orders
    ADD CONSTRAINT chk_orders_quantity
    CHECK (quantity >= 1);

ALTER TABLE service_orders
    ADD CONSTRAINT chk_orders_total
    CHECK (total_amount >= 0);
