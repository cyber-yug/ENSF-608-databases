-- Q06: Delay by time of day
-- How does delay change by time of day (morning peak, midday, evening peak)?
-- Tables: v_trip_delay (from V003), trip, schedule
--
-- Weekday schedules only, since rush hour is a weekday thing.
-- Periods are based on the scheduled departure. Early morning also holds the trips
-- after midnight that belong to the day before.

SELECT CASE WHEN extract(hour FROM t.scheduled_departure) < 6  THEN 'Early morning (00-06)'
            WHEN extract(hour FROM t.scheduled_departure) < 9  THEN 'Morning peak (06-09)'
            WHEN extract(hour FROM t.scheduled_departure) < 15 THEN 'Midday (09-15)'
            WHEN extract(hour FROM t.scheduled_departure) < 18 THEN 'Evening peak (15-18)'
            ELSE 'Evening (18-24)' END                                      AS time_of_day,
       count(*)                                                             AS arrived_trips,
       round(avg(d.delay_min), 1)                                           AS avg_delay_min,
       round(100.0 * count(*) FILTER (WHERE d.delay_min > 5) / count(*), 1) AS pct_over_5_min_late
FROM public.v_trip_delay d
JOIN public.trip t     ON t.trip_id = d.trip_id
JOIN public.schedule s ON s.schedule_id = d.schedule_id
WHERE s.day_type = 'Weekday'
GROUP BY time_of_day
ORDER BY min(t.scheduled_departure::time);
