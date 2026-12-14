USE campus_events;
-- Export: attendee list of Web Dev Summit for the registration desk
SELECT 'booking_id','attendee','email','ticket_type','quantity'
UNION ALL
SELECT b.booking_id, CONCAT(u.first_name,' ',u.last_name), u.email, t.name, bi.quantity
FROM bookings b
JOIN users u          ON u.user_id = b.user_id
JOIN booking_items bi ON bi.booking_id = b.booking_id
JOIN ticket_types t   ON t.ticket_type_id = bi.ticket_type_id
WHERE t.event_id = 6 AND b.status = 'confirmed'
INTO OUTFILE '/var/lib/mysql-files/web_dev_summit_attendees.csv'
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '\\'
LINES TERMINATED BY '\n';

-- Import: new venues from the facilities office
LOAD DATA INFILE '/var/lib/mysql-files/new_venues.csv'
INTO TABLE venues
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(name, building, @room, capacity)
SET room = NULLIF(@room, '');
SELECT * FROM venues;
