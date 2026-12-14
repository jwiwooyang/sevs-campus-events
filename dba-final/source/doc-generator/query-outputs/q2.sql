SELECT e.title,
       e.status,
       COUNT(r.review_id)      AS reviews,
       ROUND(AVG(r.rating), 1) AS avg_rating
FROM events e
LEFT JOIN reviews r ON r.event_id = e.event_id
GROUP BY e.event_id, e.title, e.status
ORDER BY e.start_time;
