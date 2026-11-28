-- Q07: Routes that look under capacity at peak hours
-- Which routes look under capacity at peak hours?
-- Tables: trip, vehicle, schedule, route, transport_mode
--
-- Load = passengers / (seats + standing room) of the vehicle on that trip, so 1.00 is full.
-- Peak = weekday trips leaving 06:00-08:59 or 15:00-17:59.
-- A route shows up when its average peak load is 0.70 or more. pct_trips_crowded is the
-- share of its peak trips at 90% load or more, to tell steady crowding from a few full trips.
-- Trips without a passenger count are skipped (NULL means not counted, not zero).
-- Passenger counts in the seed data are made up.

SELECT r.route_number,
       r.route_name,
       m.mode_name,
       count(*)                                                      AS peak_trips,
       round(avg(x.load_factor), 2)                                  AS avg_peak_load,
       round(100.0 * count(*) FILTER (WHERE x.load_factor >= 0.90)
                   / count(*), 1)                                    AS pct_trips_crowded
FROM (
    SELECT s.route_id,
           t.passenger_count::numeric / (v.seating_capacity + v.standing_capacity) AS load_factor
    FROM public.trip t
    JOIN public.schedule s ON s.schedule_id = t.schedule_id
    JOIN public.vehicle v  ON v.vehicle_id = t.vehicle_id
    WHERE s.day_type = 'Weekday'
      AND t.trip_status = 'Completed'
      AND t.passenger_count IS NOT NULL
      AND v.seating_capacity + v.standing_capacity > 0
      AND extract(hour FROM t.scheduled_departure) IN (6, 7, 8, 15, 16, 17)
) AS x
JOIN public.route r          ON r.route_id = x.route_id
JOIN public.transport_mode m ON m.mode_id = r.mode_id
GROUP BY r.route_id, m.mode_name
HAVING avg(x.load_factor) >= 0.70
ORDER BY avg_peak_load DESC, pct_trips_crowded DESC;
