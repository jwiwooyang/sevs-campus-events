SELECT b.booking_id,
       CONCAT(u.first_name, ' ', u.last_name) AS attendee,
       e.title       AS event,
       v.name        AS venue,
       t.name        AS ticket,
       bi.quantity,
       bi.unit_price,
       bi.quantity * bi.unit_price AS line_total
FROM bookings b
INNER JOIN users u          ON u.user_id = b.user_id
INNER JOIN booking_items bi ON bi.booking_id = b.booking_id
INNER JOIN ticket_types t   ON t.ticket_type_id = bi.ticket_type_id
INNER JOIN events e         ON e.event_id = t.event_id
INNER JOIN venues v         ON v.venue_id = e.venue_id
WHERE b.booking_id = 14;
