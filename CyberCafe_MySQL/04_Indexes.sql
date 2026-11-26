-- =============================================================================
-- File: 04_Indexes.sql
-- Description: Creates secondary B-Tree indexes on frequently filtered and joined columns
--              to optimize query and stored procedure performance.
-- =============================================================================

USE cyber_cafe_db;

-- 1. Index on customer phone and name for rapid lookups and search
CREATE INDEX idx_customers_phone ON customers(phone);
CREATE INDEX idx_customers_name ON customers(name);

-- 2. Index on computer status to quickly filter Available/Occupied/Maintenance
CREATE INDEX idx_computers_status ON computers(status);

-- 3. Indexes on sessions table for active status filtering and foreign key lookups
CREATE INDEX idx_sessions_status ON sessions(status);
CREATE INDEX idx_sessions_customer_id ON sessions(customer_id);
CREATE INDEX idx_sessions_computer_id ON sessions(computer_id);
CREATE INDEX idx_sessions_start_time ON sessions(start_time);

-- 4. Indexes on payments table for session matching, status, and payment time
CREATE INDEX idx_payments_session_id ON payments(session_id);
CREATE INDEX idx_payments_status ON payments(payment_status);
CREATE INDEX idx_payments_time ON payments(payment_time);

-- 5. Indexes on service orders table
CREATE INDEX idx_orders_customer_id ON service_orders(customer_id);
CREATE INDEX idx_orders_service_id ON service_orders(service_id);
CREATE INDEX idx_orders_time ON service_orders(order_time);
