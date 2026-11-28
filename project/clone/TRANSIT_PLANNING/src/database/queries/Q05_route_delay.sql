-- Q05: Routes with the highest average delay
-- Which routes have the highest average delay, and what percentage of their trips
-- arrive more than 5 minutes late?
-- Tables: v_trip_delay (from V003), schedule, route, transport_mode
--
-- delay_min is actual minus scheduled arrival. A negative number means early.
-- The view only has trips that arrived, so cancelled and future trips are already out.
-- Actual times in the seed data are made up.

SELECT r.route_number,
       r.route_name,
       m.mode_name,
       count(*)                                                             AS arrived_trips,
       round(avg(d.delay_min), 1)                                           AS avg_delay_min,
       max(d.delay_min)                                                     AS worst_delay_min,
       round(100.0 * count(*) FILTER (WHERE d.delay_min > 5) / count(*), 1) AS pct_over_5_min_late
FROM public.v_trip_delay d
JOIN public.schedule s       ON s.schedule_id = d.schedule_id
JOIN public.route r          ON r.route_id = s.route_id
JOIN public.transport_mode m ON m.mode_id = r.mode_id
GROUP BY r.route_id, m.mode_name
ORDER BY avg_delay_min DESC, pct_over_5_min_late DESC;
