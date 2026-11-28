-- Q08: Cancellation rate per route and day type
-- What is the cancellation rate per route and per day type (weekday, weekend, holiday)?
-- Tables: trip, schedule, route
--
-- Trips still marked Scheduled haven't happened yet, so they are left out. Counting
-- them would make the rate look lower than it is.
-- Rates are percentages. Cancellations in the seed data are made up.

SELECT r.route_number,
       r.route_name,
       count(*)                                                  AS trips,
       count(*) FILTER (WHERE t.trip_status = 'Cancelled')       AS cancelled,
       round(100.0 * count(*) FILTER (WHERE t.trip_status = 'Cancelled')
                   / count(*), 2)                                AS pct_cancelled,
       round(100.0 * count(*) FILTER (WHERE t.trip_status = 'Cancelled' AND s.day_type = 'Weekday')
                   / nullif(count(*) FILTER (WHERE s.day_type = 'Weekday'), 0), 2)  AS pct_weekday,
       round(100.0 * count(*) FILTER (WHERE t.trip_status = 'Cancelled' AND s.day_type IN ('Saturday', 'Sunday'))
                   / nullif(count(*) FILTER (WHERE s.day_type IN ('Saturday', 'Sunday')), 0), 2) AS pct_weekend,
       round(100.0 * count(*) FILTER (WHERE t.trip_status = 'Cancelled' AND s.day_type = 'Holiday')
                   / nullif(count(*) FILTER (WHERE s.day_type = 'Holiday'), 0), 2)  AS pct_holiday
FROM public.trip t
JOIN public.schedule s ON s.schedule_id = t.schedule_id
JOIN public.route r    ON r.route_id = s.route_id
WHERE t.trip_status <> 'Scheduled'
GROUP BY r.route_id
ORDER BY pct_cancelled DESC, r.route_number;
