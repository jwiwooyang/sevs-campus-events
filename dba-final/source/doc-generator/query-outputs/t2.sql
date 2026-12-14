-- Failed checkout: the second step is rejected, so the whole booking is undone
START TRANSACTION;
INSERT INTO bookings (user_id, status) VALUES (6, 'pending');
SET @new_booking = LAST_INSERT_ID();
INSERT INTO booking_items (booking_id, ticket_type_id, quantity, unit_price)
VALUES (@new_booking, 6, 1, 100.00);   -- ticket of the cancelled Debate Cup -> trigger error
ROLLBACK;
SELECT COUNT(*) AS orphan_bookings FROM bookings WHERE booking_id = @new_booking;
