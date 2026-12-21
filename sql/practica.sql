-- =====================================================================
-- SQL practice on the RailOps database (H2, standard SQL)
-- Run all:  ./scripts/db-shell.sh -f sql/practica.sql
-- Or copy one query into:  ./scripts/db-shell.sh
-- =====================================================================

-- 1. Basic SELECT + WHERE + ORDER BY: delayed departures, most delayed first
SELECT train_number, scheduled_time, delay_minutes
FROM departures
WHERE status = 'DELAYED'
ORDER BY delay_minutes DESC;

-- 2. INNER JOIN: departure board with destination names
SELECT d.scheduled_time, d.train_number, s.name AS destination, d.platform, d.status
FROM departures d
JOIN stations s ON s.id = d.destination_station_id
ORDER BY d.scheduled_time;

-- 3. GROUP BY + aggregate functions: KPIs per train category
SELECT t.category,
       COUNT(*)                                           AS departures,
       SUM(CASE WHEN d.delay_minutes > 5 THEN 1 ELSE 0 END) AS late,
       ROUND(AVG(CAST(d.delay_minutes AS DOUBLE)), 1)     AS avg_delay,
       MAX(d.delay_minutes)                               AS max_delay
FROM departures d
JOIN trains t ON t.train_number = d.train_number
WHERE d.status <> 'CANCELLED'
GROUP BY t.category
ORDER BY avg_delay DESC;

-- 4. HAVING: destinations served by more than one departure
SELECT s.name, COUNT(*) AS departures
FROM departures d
JOIN stations s ON s.id = d.destination_station_id
GROUP BY s.name
HAVING COUNT(*) > 1;

-- 5. LEFT JOIN: stations with NO departures (only the origin, Berlin Hbf, should appear)
SELECT s.code, s.name
FROM stations s
LEFT JOIN departures d ON d.destination_station_id = s.id
WHERE d.id IS NULL;

-- 6. Subquery: departures more delayed than the average
SELECT train_number, delay_minutes
FROM departures
WHERE delay_minutes > (SELECT AVG(delay_minutes) FROM departures WHERE status <> 'CANCELLED');

-- 7. Self-join: track conflicts directly in SQL (same idea as ConflictDetector.java)
SELECT a.track_id, a.train_number AS train_a, b.train_number AS train_b,
       a.occupied_from, a.occupied_to, b.occupied_from AS b_from, b.occupied_to AS b_to
FROM track_occupations a
JOIN track_occupations b
  ON a.track_id = b.track_id
 AND a.id < b.id                          -- each pair once
 AND a.occupied_from < b.occupied_to
 AND b.occupied_from < a.occupied_to;

-- 8. Window function: rank departures by delay within each operator
SELECT t.operator_name, d.train_number, d.delay_minutes,
       RANK() OVER (PARTITION BY t.operator_name ORDER BY d.delay_minutes DESC) AS rank_in_operator
FROM departures d
JOIN trains t ON t.train_number = d.train_number
ORDER BY t.operator_name, rank_in_operator;

-- 9. Date/time arithmetic: expected departure time
SELECT train_number, scheduled_time,
       DATEADD(MINUTE, delay_minutes, scheduled_time) AS expected_time
FROM departures
ORDER BY expected_time;
