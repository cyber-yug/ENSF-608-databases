-- Q12: Incidents per transport mode and category
-- How many incidents were reported per transport mode and category in a given period?
-- (Proposal question 6)
-- Tables: incident_report, trip, schedule, route, route_serves_stop, transport_mode
--
-- Period: 1 Sep to 30 Nov 2026. Change the two dates in the WHERE to report another one.
-- An incident is about a trip, a route or only a stop (normalization D3), so the mode
-- is found in three ways:
--   trip -> schedule -> route -> mode
--   route -> mode
--   stop only -> the mode of the routes serving that stop, if they all share one.
--                Otherwise it shows as "Several modes".
-- ROLLUP adds a subtotal for each mode and a grand total at the bottom.

WITH stop_mode AS (
    SELECT rs.stop_id,
           CASE WHEN count(DISTINCT r.mode_id) = 1 THEN min(r.mode_id) END AS mode_id
    FROM public.route_serves_stop rs
    JOIN public.route r ON r.route_id = rs.route_id
    GROUP BY rs.stop_id
),
incident_mode AS (
    SELECT i.incident_category,
           CASE WHEN r.route_id IS NOT NULL  THEN m.mode_name
                WHEN sm.stop_id IS NULL      THEN 'Unknown'
                ELSE coalesce(smm.mode_name, 'Several modes') END AS mode_name
    FROM public.incident_report i
    LEFT JOIN public.trip t                  ON t.trip_id = i.trip_id
    LEFT JOIN public.schedule s              ON s.schedule_id = t.schedule_id
    LEFT JOIN public.route r                 ON r.route_id = coalesce(i.route_id, s.route_id)
    LEFT JOIN public.transport_mode m        ON m.mode_id = r.mode_id
    LEFT JOIN stop_mode sm                   ON sm.stop_id = i.stop_id
    LEFT JOIN public.transport_mode smm      ON smm.mode_id = sm.mode_id
    WHERE i.reported_at >= DATE '2026-09-01'
      AND i.reported_at <  DATE '2026-12-01'
)
SELECT coalesce(mode_name, 'All modes')              AS mode_name,
       coalesce(incident_category, 'All categories') AS incident_category,
       count(*)                                      AS incidents
FROM incident_mode
GROUP BY ROLLUP (mode_name, incident_category)
ORDER BY GROUPING(mode_name), mode_name, GROUPING(incident_category), incidents DESC, incident_category;
