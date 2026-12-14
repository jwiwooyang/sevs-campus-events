-- Part 4: activity run through the stored procedures (fills audit_log)
USE campus_events;
CALL sp_book_tickets(10, 7, 2, @b1);           -- Kevin: 2 Student tickets, Web Dev Summit
CALL sp_process_payment(@b1, 'gcash', 'GC-2026121400001');
CALL sp_book_tickets(5, 11, 3, @b2);           -- Bea: 3 General, Battle of the Bands
CALL sp_process_payment(@b2, 'card', 'CD-2026121400001');
CALL sp_book_tickets(8, 13, 1, @b3);           -- Rafael: HackHer participant (left pending)
CALL sp_process_payment(16, 'gcash', 'GC-2026121400002');  -- Paolo retries his failed payment
CALL sp_cancel_booking(15);                    -- Bea cancels her Web Dev Summit Regular ticket
UPDATE users SET password_hash = '$2b$10$Zz9Yy8Xx7Ww6Vv5Uu4Tt3eYh6m2K8zZp1cR5tW7aL2bN9dF0gH9z' WHERE user_id = 2;
UPDATE events SET status = 'published' WHERE event_id = 10;
SELECT @b1, @b2, @b3;
