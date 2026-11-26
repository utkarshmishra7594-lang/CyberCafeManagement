-- =============================================================================
-- File: trg_update_computer_status.sql
-- Description: Trigger that maintains computer status consistency when a session's
--              status is directly updated (e.g. marked Completed or Cancelled).
-- =============================================================================

USE cyber_cafe_db;

DROP TRIGGER IF EXISTS trg_update_computer_status;

DELIMITER $$
CREATE TRIGGER trg_update_computer_status
AFTER UPDATE ON sessions
FOR EACH ROW
BEGIN
    -- If an active session is completed or cancelled, ensure the computer is set back to Available
    IF NEW.status IN ('Completed', 'Cancelled') AND OLD.status = 'Active' THEN
        UPDATE computers 
        SET status = 'Available'
        WHERE computer_id = NEW.computer_id AND status = 'Occupied';
    END IF;
END $$
DELIMITER ;
