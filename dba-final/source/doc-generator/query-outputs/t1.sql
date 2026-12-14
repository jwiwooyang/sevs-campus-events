-- Ticket upgrade: Ana moves 1 of her 2 Student tickets (booking 14) to Regular
START TRANSACTION;

SELECT ticket_type_id, quantity FROM ticket_types
WHERE ticket_type_id IN (7, 8) FOR UPDATE;          -- lock both tiers

UPDATE booking_items SET quantity = quantity - 1
WHERE booking_id = 14 AND ticket_type_id = 7;

INSERT INTO booking_items (booking_id, ticket_type_id, quantity, unit_price)
VALUES (14, 8, 1, 250.00);

UPDATE payments
SET amount = (SELECT SUM(quantity * unit_price) FROM booking_items WHERE booking_id = 14)
WHERE booking_id = 14;

COMMIT;
