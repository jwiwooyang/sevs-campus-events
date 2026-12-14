-- =====================================================================
--  Part 3: Views, functions, stored procedures and triggers
-- =====================================================================
USE campus_events;

-- ---------------------------------------------------------------------
-- VIEWS
-- ---------------------------------------------------------------------

-- Security view: user directory without the password hash. The web app's
-- read-only account is granted this view instead of the users table.
CREATE OR REPLACE VIEW v_user_directory AS
SELECT user_id,
       CONCAT(first_name, ' ', last_name) AS full_name,
       email,
       role,
       created_at
FROM users;

-- Live seat count per ticket type (cancelled bookings give their seats back).
CREATE OR REPLACE VIEW v_ticket_availability AS
SELECT t.ticket_type_id,
       t.event_id,
       e.title                                   AS event_title,
       t.name                                    AS ticket_type,
       t.price,
       t.quantity                                AS total_seats,
       COALESCE(SUM(CASE WHEN b.status <> 'cancelled' THEN bi.quantity END), 0) AS sold,
       t.quantity - COALESCE(SUM(CASE WHEN b.status <> 'cancelled' THEN bi.quantity END), 0) AS remaining,
       t.sales_start,
       t.sales_end
FROM ticket_types t
JOIN events e              ON e.event_id = t.event_id
LEFT JOIN booking_items bi ON bi.ticket_type_id = t.ticket_type_id
LEFT JOIN bookings b       ON b.booking_id = bi.booking_id
GROUP BY t.ticket_type_id, t.event_id, e.title, t.name, t.price, t.quantity, t.sales_start, t.sales_end;

-- Public event catalog shown on the home page: published events only.
CREATE OR REPLACE VIEW v_event_catalog AS
SELECT e.event_id,
       e.title,
       o.short_name  AS organization,
       c.name        AS category,
       v.name        AS venue,
       v.building,
       e.start_time,
       e.end_time,
       MIN(t.price)  AS price_from,
       SUM(t.quantity) AS total_seats
FROM events e
JOIN organizations o ON o.organization_id = e.organization_id
JOIN categories c    ON c.category_id = e.category_id
JOIN venues v        ON v.venue_id = e.venue_id
LEFT JOIN ticket_types t ON t.event_id = e.event_id
WHERE e.status = 'published'
GROUP BY e.event_id, e.title, o.short_name, c.name, v.name, v.building, e.start_time, e.end_time;

-- Reporting view for organizers and admins: confirmed sales and revenue per event.
CREATE OR REPLACE VIEW v_event_sales_report AS
SELECT e.event_id,
       e.title,
       o.name   AS organization,
       e.status,
       COUNT(DISTINCT CASE WHEN b.status = 'confirmed' THEN b.booking_id END)          AS confirmed_bookings,
       COALESCE(SUM(CASE WHEN b.status = 'confirmed' THEN bi.quantity END), 0)               AS tickets_sold,
       COALESCE(SUM(CASE WHEN b.status = 'confirmed' THEN bi.quantity * bi.unit_price END), 0.00) AS gross_revenue
FROM events e
JOIN organizations o       ON o.organization_id = e.organization_id
LEFT JOIN ticket_types t   ON t.event_id = e.event_id
LEFT JOIN booking_items bi ON bi.ticket_type_id = t.ticket_type_id
LEFT JOIN bookings b       ON b.booking_id = bi.booking_id
GROUP BY e.event_id, e.title, o.name, e.status;

-- One row per booking with its total and payment state ("My Tickets" wallet).
CREATE OR REPLACE VIEW v_booking_summary AS
SELECT b.booking_id,
       b.user_id,
       CONCAT(u.first_name, ' ', u.last_name) AS attendee,
       e.title                                AS event_title,
       e.start_time,
       b.status                               AS booking_status,
       SUM(bi.quantity)                       AS tickets,
       SUM(bi.quantity * bi.unit_price)       AS total_amount,
       COALESCE(p.status, 'unpaid')           AS payment_status,
       p.method                               AS payment_method
FROM bookings b
JOIN users u          ON u.user_id = b.user_id
JOIN booking_items bi ON bi.booking_id = b.booking_id
JOIN ticket_types t   ON t.ticket_type_id = bi.ticket_type_id
JOIN events e         ON e.event_id = t.event_id
LEFT JOIN payments p  ON p.booking_id = b.booking_id
GROUP BY b.booking_id, b.user_id, u.first_name, u.last_name, e.title, e.start_time, b.status, p.status, p.method;

DELIMITER $$

-- ---------------------------------------------------------------------
-- FUNCTION: seats still available for a ticket type
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_seats_remaining(p_ticket_type_id INT UNSIGNED)
RETURNS INT
READS SQL DATA
BEGIN
  DECLARE v_total INT DEFAULT NULL;
  DECLARE v_sold  INT DEFAULT 0;

  SELECT quantity INTO v_total FROM ticket_types WHERE ticket_type_id = p_ticket_type_id;
  IF v_total IS NULL THEN
    RETURN NULL;
  END IF;

  SELECT COALESCE(SUM(bi.quantity), 0) INTO v_sold
  FROM booking_items bi
  JOIN bookings b ON b.booking_id = bi.booking_id
  WHERE bi.ticket_type_id = p_ticket_type_id AND b.status <> 'cancelled';

  RETURN v_total - v_sold;
END$$

-- ---------------------------------------------------------------------
-- STORED PROCEDURE: book tickets (transaction + row lock + error handling)
--   CALL sp_book_tickets(user_id, ticket_type_id, quantity, @booking_id);
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_book_tickets(
  IN  p_user_id        INT UNSIGNED,
  IN  p_ticket_type_id INT UNSIGNED,
  IN  p_quantity       INT UNSIGNED,
  OUT p_booking_id     INT UNSIGNED)
BEGIN
  DECLARE v_price      DECIMAL(10,2);
  DECLARE v_capacity   INT;
  DECLARE v_sold       INT;
  DECLARE v_start      DATETIME;
  DECLARE v_end        DATETIME;
  DECLARE v_status     VARCHAR(20);

  -- Any error inside the transaction undoes every step, then re-raises it.
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    SET p_booking_id = NULL;
    RESIGNAL;
  END;

  IF p_quantity IS NULL OR p_quantity < 1 OR p_quantity > 10 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity must be between 1 and 10 per booking';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown user';
  END IF;

  START TRANSACTION;

  -- Concurrency control: lock the ticket type row so two buyers cannot
  -- both take the last seats. A second session waits here until COMMIT.
  SELECT t.price, t.quantity, t.sales_start, t.sales_end, e.status
    INTO v_price, v_capacity, v_start, v_end, v_status
  FROM ticket_types t
  JOIN events e ON e.event_id = t.event_id
  WHERE t.ticket_type_id = p_ticket_type_id
  FOR UPDATE;

  IF v_price IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown ticket type';
  END IF;
  IF v_status <> 'published' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Event is not open for booking';
  END IF;
  IF NOW() NOT BETWEEN v_start AND v_end THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tickets are not on sale right now';
  END IF;

  SELECT COALESCE(SUM(bi.quantity), 0) INTO v_sold
  FROM booking_items bi
  JOIN bookings b ON b.booking_id = bi.booking_id
  WHERE bi.ticket_type_id = p_ticket_type_id AND b.status <> 'cancelled';

  IF v_sold + p_quantity > v_capacity THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough seats left for this ticket type';
  END IF;

  INSERT INTO bookings (user_id, status) VALUES (p_user_id, 'pending');
  SET p_booking_id = LAST_INSERT_ID();

  -- Price is copied at booking time so later price changes do not alter old orders.
  INSERT INTO booking_items (booking_id, ticket_type_id, quantity, unit_price)
  VALUES (p_booking_id, p_ticket_type_id, p_quantity, v_price);

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- STORED PROCEDURE: pay a booking (records payment + confirms booking atomically)
--   CALL sp_process_payment(booking_id, 'gcash', 'GC-...');
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_process_payment(
  IN p_booking_id      INT UNSIGNED,
  IN p_method          VARCHAR(10),
  IN p_transaction_ref VARCHAR(100))
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_amount DECIMAL(10,2);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  IF p_method NOT IN ('card','gcash','cash') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Payment method must be card, gcash or cash';
  END IF;

  START TRANSACTION;

  SELECT status INTO v_status FROM bookings WHERE booking_id = p_booking_id FOR UPDATE;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown booking';
  END IF;
  IF v_status <> 'pending' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only pending bookings can be paid';
  END IF;

  SELECT SUM(quantity * unit_price) INTO v_amount
  FROM booking_items WHERE booking_id = p_booking_id;

  -- A failed earlier attempt is replaced by the successful one.
  DELETE FROM payments WHERE booking_id = p_booking_id AND status = 'failed';

  INSERT INTO payments (booking_id, amount, method, status, transaction_ref, paid_at)
  VALUES (p_booking_id, v_amount, p_method, 'paid', p_transaction_ref, NOW());

  UPDATE bookings SET status = 'confirmed' WHERE booking_id = p_booking_id;

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- STORED PROCEDURE: cancel a booking and refund it
--   CALL sp_cancel_booking(booking_id);
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cancel_booking(IN p_booking_id INT UNSIGNED)
BEGIN
  DECLARE v_status     VARCHAR(20);
  DECLARE v_event_time DATETIME;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  -- Lock the booking row first so a payment cannot run at the same time.
  SELECT status INTO v_status FROM bookings WHERE booking_id = p_booking_id FOR UPDATE;

  SELECT MIN(e.start_time) INTO v_event_time
  FROM booking_items bi
  JOIN ticket_types t ON t.ticket_type_id = bi.ticket_type_id
  JOIN events e       ON e.event_id = t.event_id
  WHERE bi.booking_id = p_booking_id;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown booking';
  END IF;
  IF v_status = 'cancelled' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking is already cancelled';
  END IF;
  IF v_event_time <= NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot cancel after the event has started';
  END IF;

  UPDATE bookings SET status = 'cancelled' WHERE booking_id = p_booking_id;
  UPDATE payments SET status = 'refunded'  WHERE booking_id = p_booking_id AND status = 'paid';

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- STORED PROCEDURE: sales report for one organization (parameterized reporting)
--   CALL sp_organization_report(1);
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_organization_report(IN p_organization_id INT UNSIGNED)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM organizations WHERE organization_id = p_organization_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown organization';
  END IF;

  SELECT e.event_id, e.title, e.start_time, e.status,
         COALESCE(SUM(CASE WHEN b.status = 'confirmed' THEN bi.quantity END), 0)                 AS tickets_sold,
         COALESCE(SUM(CASE WHEN b.status = 'confirmed' THEN bi.quantity * bi.unit_price END), 0) AS revenue,
         (SELECT ROUND(AVG(r.rating), 1) FROM reviews r WHERE r.event_id = e.event_id)           AS avg_rating
  FROM events e
  LEFT JOIN ticket_types t   ON t.event_id = e.event_id
  LEFT JOIN booking_items bi ON bi.ticket_type_id = t.ticket_type_id
  LEFT JOIN bookings b       ON b.booking_id = bi.booking_id
  WHERE e.organization_id = p_organization_id
  GROUP BY e.event_id, e.title, e.start_time, e.status
  ORDER BY e.start_time;
END$$

-- ---------------------------------------------------------------------
-- TRIGGERS: validation (BEFORE) and audit trail (AFTER)
-- ---------------------------------------------------------------------

-- BEFORE INSERT: never oversell a ticket type, and only sell for published events.
CREATE TRIGGER trg_booking_items_before_insert
BEFORE INSERT ON booking_items
FOR EACH ROW
BEGIN
  DECLARE v_capacity INT;
  DECLARE v_status   VARCHAR(20);
  DECLARE v_sold     INT;

  SELECT t.quantity, e.status INTO v_capacity, v_status
  FROM ticket_types t JOIN events e ON e.event_id = t.event_id
  WHERE t.ticket_type_id = NEW.ticket_type_id;

  IF v_status <> 'published' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot book tickets for an event that is not published';
  END IF;

  SELECT COALESCE(SUM(bi.quantity), 0) INTO v_sold
  FROM booking_items bi JOIN bookings b ON b.booking_id = bi.booking_id
  WHERE bi.ticket_type_id = NEW.ticket_type_id AND b.status <> 'cancelled';

  IF v_sold + NEW.quantity > v_capacity THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ticket type is sold out';
  END IF;
END$$

-- BEFORE INSERT: the seats of all ticket types of an event cannot exceed the venue capacity.
CREATE TRIGGER trg_ticket_types_before_insert
BEFORE INSERT ON ticket_types
FOR EACH ROW
BEGIN
  DECLARE v_capacity INT;
  DECLARE v_allocated INT;

  SELECT v.capacity INTO v_capacity
  FROM events e JOIN venues v ON v.venue_id = e.venue_id
  WHERE e.event_id = NEW.event_id;

  SELECT COALESCE(SUM(quantity), 0) INTO v_allocated
  FROM ticket_types WHERE event_id = NEW.event_id;

  IF v_allocated + NEW.quantity > v_capacity THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Total ticket quantity exceeds the venue capacity';
  END IF;
END$$

-- BEFORE UPDATE: ticket stock cannot be lowered below what is already sold.
CREATE TRIGGER trg_ticket_types_before_update
BEFORE UPDATE ON ticket_types
FOR EACH ROW
BEGIN
  IF NEW.quantity < OLD.quantity THEN
    IF NEW.quantity < (SELECT COALESCE(SUM(bi.quantity), 0)
                       FROM booking_items bi JOIN bookings b ON b.booking_id = bi.booking_id
                       WHERE bi.ticket_type_id = OLD.ticket_type_id AND b.status <> 'cancelled') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity cannot be lower than tickets already sold';
    END IF;
  END IF;
END$$

-- BEFORE INSERT: only attendees with a confirmed booking can review, and only after the event.
CREATE TRIGGER trg_reviews_before_insert
BEFORE INSERT ON reviews
FOR EACH ROW
BEGIN
  IF NOT EXISTS (
      SELECT 1
      FROM bookings b
      JOIN booking_items bi ON bi.booking_id = b.booking_id
      JOIN ticket_types t   ON t.ticket_type_id = bi.ticket_type_id
      WHERE b.user_id = NEW.user_id AND t.event_id = NEW.event_id AND b.status = 'confirmed') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only attendees with a confirmed booking can review this event';
  END IF;

  IF (SELECT end_time FROM events WHERE event_id = NEW.event_id) > NOW() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Reviews open after the event ends';
  END IF;
END$$

-- AFTER UPDATE: log password changes (never the hash itself).
CREATE TRIGGER trg_users_after_update
AFTER UPDATE ON users
FOR EACH ROW
BEGIN
  IF NEW.password_hash <> OLD.password_hash THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('users', NEW.user_id, 'UPDATE', 'password_hash', 'password changed', CURRENT_USER());
  END IF;
  IF NEW.role <> OLD.role THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('users', NEW.user_id, 'UPDATE', CONCAT('role=', OLD.role), CONCAT('role=', NEW.role), CURRENT_USER());
  END IF;
END$$

-- AFTER UPDATE: log every booking status change.
CREATE TRIGGER trg_bookings_after_update
AFTER UPDATE ON bookings
FOR EACH ROW
BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('bookings', NEW.booking_id, 'UPDATE', CONCAT('status=', OLD.status), CONCAT('status=', NEW.status), CURRENT_USER());
  END IF;
END$$

-- AFTER INSERT / UPDATE: log payments (money movements must be traceable).
CREATE TRIGGER trg_payments_after_insert
AFTER INSERT ON payments
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
  VALUES ('payments', NEW.payment_id, 'INSERT', NULL,
          CONCAT('booking=', NEW.booking_id, ' amount=', NEW.amount, ' ', NEW.method, ' ', NEW.status), CURRENT_USER());
END$$

CREATE TRIGGER trg_payments_after_update
AFTER UPDATE ON payments
FOR EACH ROW
BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('payments', NEW.payment_id, 'UPDATE', CONCAT('status=', OLD.status), CONCAT('status=', NEW.status), CURRENT_USER());
  END IF;
END$$

-- AFTER UPDATE: log event status changes (publish, cancel, complete).
CREATE TRIGGER trg_events_after_update
AFTER UPDATE ON events
FOR EACH ROW
BEGIN
  IF NEW.status <> OLD.status THEN
    INSERT INTO audit_log (table_name, record_id, action, old_value, new_value, changed_by)
    VALUES ('events', NEW.event_id, 'UPDATE', CONCAT('status=', OLD.status), CONCAT('status=', NEW.status), CURRENT_USER());
  END IF;
END$$

DELIMITER ;
