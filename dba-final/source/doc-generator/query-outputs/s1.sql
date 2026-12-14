SELECT e.title, t.name AS ticket, t.price
FROM ticket_types t
JOIN events e ON e.event_id = t.event_id
WHERE t.price > (SELECT AVG(price) FROM ticket_types WHERE price > 0)
ORDER BY t.price DESC;
