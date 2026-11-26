-- =============================================================================
-- File: trg_validate_payment.sql
-- Description: Trigger to validate that payment amounts are strictly positive before insertion or update.
-- =============================================================================

USE cyber_cafe_db;

DROP TRIGGER IF EXISTS trg_validate_payment_before_insert;
DROP TRIGGER IF EXISTS trg_validate_payment_before_update;

DELIMITER $$

CREATE TRIGGER trg_validate_payment_before_insert
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN
    IF NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Trigger validation error: Payment amount must be strictly greater than zero.';
    END IF;
END $$

CREATE TRIGGER trg_validate_payment_before_update
BEFORE UPDATE ON payments
FOR EACH ROW
BEGIN
    IF NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Trigger validation error: Payment amount must be strictly greater than zero.';
    END IF;
END $$

DELIMITER ;
