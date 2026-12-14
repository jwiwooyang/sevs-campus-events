SELECT v.name     AS venue,
       v.capacity,
       COUNT(e.event_id) AS scheduled_events
FROM events e
RIGHT JOIN venues v ON v.venue_id = e.venue_id
                   AND e.status IN ('published', 'draft')
GROUP BY v.venue_id, v.name, v.capacity
ORDER BY scheduled_events DESC, v.name;
