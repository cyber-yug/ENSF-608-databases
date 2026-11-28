-- Q03: Service per resident
-- Which communities get the least service per resident (weekday trips and stops per
-- 1,000 people)?
-- Tables: community, demographic, community_stop, route_serves_stop, route, schedule, trip
--
-- Trips are counted on Monday 9 Nov 2026, a normal weekday in the seed data. Cancelled
-- trips are left out because they never ran.
-- A trip belongs to one route, so trips per community = trips of every route that stops
-- in it. Counting per route first is much cheaper than joining every trip to every stop.

WITH residents AS (
    SELECT community_id, sum(population_count) AS residents
    FROM public.demographic
    GROUP BY community_id
),
served_stop AS (
    -- stops in a community that an Active route serves
    SELECT DISTINCT cs.community_id, cs.stop_id, rs.route_id
    FROM public.community_stop cs
    JOIN public.route_serves_stop rs ON rs.stop_id = cs.stop_id
    JOIN public.route r              ON r.route_id = rs.route_id AND r.route_status = 'Active'
),
route_trips AS (
    SELECT s.route_id, count(*) AS trips
    FROM public.trip t
    JOIN public.schedule s ON s.schedule_id = t.schedule_id
    WHERE t.service_date = DATE '2026-11-09'
      AND t.trip_status <> 'Cancelled'
    GROUP BY s.route_id
),
stops AS (
    SELECT community_id, count(DISTINCT stop_id) AS active_stops
    FROM served_stop
    GROUP BY community_id
),
trips AS (
    SELECT cr.community_id, sum(rt.trips) AS weekday_trips
    FROM (SELECT DISTINCT community_id, route_id FROM served_stop) AS cr
    JOIN route_trips rt ON rt.route_id = cr.route_id
    GROUP BY cr.community_id
)
SELECT c.community_name,
       p.residents,
       coalesce(s.active_stops, 0)                                   AS active_stops,
       coalesce(t.weekday_trips, 0)                                  AS weekday_trips,
       round(1000.0 * coalesce(s.active_stops, 0)  / p.residents, 1) AS stops_per_1000,
       round(1000.0 * coalesce(t.weekday_trips, 0) / p.residents, 1) AS trips_per_1000
FROM public.community c
JOIN residents p  ON p.community_id = c.community_id
LEFT JOIN stops s ON s.community_id = c.community_id
LEFT JOIN trips t ON t.community_id = c.community_id
WHERE p.residents > 0
ORDER BY trips_per_1000, c.community_name;
