SELECT user_id, CONCAT(first_name, ' ', last_name) AS attendee, email
FROM users
WHERE role = 'attendee'
  AND user_id IN (SELECT b.user_id
                  FROM bookings b
                  JOIN booking_items bi ON bi.booking_id = b.booking_id
                  JOIN ticket_types t   ON t.ticket_type_id = bi.ticket_type_id
                  JOIN events e         ON e.event_id = t.event_id
                  WHERE e.organization_id = 1 AND b.status = 'confirmed')
ORDER BY user_id;
