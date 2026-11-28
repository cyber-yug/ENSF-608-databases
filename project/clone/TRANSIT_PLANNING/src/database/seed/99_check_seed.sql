-- Seed file 99: check the loaded data (read-only), version for the real Calgary data
-- Run it after 01 to 07. It only reads, so it is safe anywhere, also on Neon.
-- It gives three results:
--   1. how many rows each of the 34 tables has
--   2. rules the database does not enforce by itself; every line should say ok = true
--   3. the SDG 11.2.1 picture: who lives where, and how much service they get

-- 1. Row counts
SELECT 'app_user' AS table_name, count(*) AS row_count FROM public.app_user
UNION ALL SELECT 'employee',                 count(*) FROM public.employee
UNION ALL SELECT 'rider',                    count(*) FROM public.rider
UNION ALL SELECT 'rider_accessibility_need', count(*) FROM public.rider_accessibility_need
UNION ALL SELECT 'planner',                  count(*) FROM public.planner
UNION ALL SELECT 'inspector',                count(*) FROM public.inspector
UNION ALL SELECT 'maintenance_worker',       count(*) FROM public.maintenance_worker
UNION ALL SELECT 'community',                count(*) FROM public.community
UNION ALL SELECT 'demographic',              count(*) FROM public.demographic
UNION ALL SELECT 'transport_mode',           count(*) FROM public.transport_mode
UNION ALL SELECT 'postal_area',              count(*) FROM public.postal_area
UNION ALL SELECT 'provider',                 count(*) FROM public.provider
UNION ALL SELECT 'route',                    count(*) FROM public.route
UNION ALL SELECT 'stop',                     count(*) FROM public.stop
UNION ALL SELECT 'route_serves_stop',        count(*) FROM public.route_serves_stop
UNION ALL SELECT 'community_stop',           count(*) FROM public.community_stop
UNION ALL SELECT 'schedule',                 count(*) FROM public.schedule
UNION ALL SELECT 'vehicle',                  count(*) FROM public.vehicle
UNION ALL SELECT 'trip',                     count(*) FROM public.trip
UNION ALL SELECT 'feature_type',             count(*) FROM public.feature_type
UNION ALL SELECT 'vehicle_feature',          count(*) FROM public.vehicle_feature
UNION ALL SELECT 'stop_feature',             count(*) FROM public.stop_feature
UNION ALL SELECT 'incident_report',          count(*) FROM public.incident_report
UNION ALL SELECT 'inspection',               count(*) FROM public.inspection
UNION ALL SELECT 'inspection_incident',      count(*) FROM public.inspection_incident
UNION ALL SELECT 'inspection_note',          count(*) FROM public.inspection_note
UNION ALL SELECT 'maintenance_order',        count(*) FROM public.maintenance_order
UNION ALL SELECT 'inspection_finding',       count(*) FROM public.inspection_finding
UNION ALL SELECT 'planning_proposal',        count(*) FROM public.planning_proposal
UNION ALL SELECT 'evaluation',               count(*) FROM public.evaluation
UNION ALL SELECT 'evaluation_comment',       count(*) FROM public.evaluation_comment
UNION ALL SELECT 'proposal_community',       count(*) FROM public.proposal_community
UNION ALL SELECT 'proposal_route',           count(*) FROM public.proposal_route
UNION ALL SELECT 'proposal_stop',            count(*) FROM public.proposal_stop;

-- 2. Rules that only the data keeps (no constraint checks them).
--    "found" is how many rows break the rule, "expected" is what the seed data should give.
SELECT check_name, found, expected, found = expected AS ok
FROM (
    SELECT 1 AS nr, 'Vehicle has a stop-only feature' AS check_name,
           (SELECT count(*) FROM public.vehicle_feature vf
            JOIN public.feature_type f USING (feature_type_id) WHERE f.applies_to = 'STOP') AS found,
           0 AS expected
    UNION ALL
    SELECT 2, 'Stop has a vehicle-only feature',
           (SELECT count(*) FROM public.stop_feature sf
            JOIN public.feature_type f USING (feature_type_id) WHERE f.applies_to = 'VEHICLE'), 0
    UNION ALL
    SELECT 3, 'Trip vehicle has another mode or provider than its route',
           (SELECT count(*) FROM public.trip t
            JOIN public.schedule s USING (schedule_id)
            JOIN public.route r USING (route_id)
            JOIN public.vehicle v ON v.vehicle_id = t.vehicle_id
            WHERE v.mode_id <> r.mode_id OR v.provider_id <> r.provider_id), 0
    UNION ALL
    SELECT 4, 'Trip outside its schedule dates or on the wrong kind of day',
           (SELECT count(*) FROM public.trip t
            JOIN public.schedule s USING (schedule_id)
            WHERE t.service_date < s.effective_start
               OR t.service_date > coalesce(s.effective_end, DATE '9999-12-31')
               OR s.day_type <> CASE WHEN t.service_date = DATE '2026-11-11' THEN 'Holiday'
                                     WHEN extract(isodow FROM t.service_date) = 6 THEN 'Saturday'
                                     WHEN extract(isodow FROM t.service_date) = 7 THEN 'Sunday'
                                     ELSE 'Weekday' END), 0
    UNION ALL
    SELECT 5, 'Incident stop is not on the route of its trip or route',
           (SELECT count(*) FROM public.incident_report i
            LEFT JOIN public.trip t ON t.trip_id = i.trip_id
            LEFT JOIN public.schedule s ON s.schedule_id = t.schedule_id
            WHERE i.stop_id IS NOT NULL
              AND coalesce(i.route_id, s.route_id) IS NOT NULL
              AND NOT EXISTS (SELECT 1 FROM public.route_serves_stop rs
                              WHERE rs.route_id = coalesce(i.route_id, s.route_id)
                                AND rs.stop_id = i.stop_id)), 0
    UNION ALL
    SELECT 6, 'Incident is at another stop than the inspection it is linked to',
           (SELECT count(*) FROM public.inspection_incident ii
            JOIN public.inspection n USING (inspection_id)
            JOIN public.incident_report i USING (incident_id)
            WHERE i.stop_id IS DISTINCT FROM n.stop_id), 0
    UNION ALL
    SELECT 7, 'Incident reported after the inspection it is linked to',
           (SELECT count(*) FROM public.inspection_incident ii
            JOIN public.inspection n USING (inspection_id)
            JOIN public.incident_report i USING (incident_id)
            WHERE i.reported_at > n.inspection_date), 0
    UNION ALL
    SELECT 8, 'Order from a finding targets another place than the inspected stop',
           (SELECT count(*) FROM public.inspection_finding f
            JOIN public.inspection n USING (inspection_id)
            JOIN public.maintenance_order o ON o.order_id = f.order_id
            WHERE o.stop_id IS DISTINCT FROM n.stop_id), 0
    UNION ALL
    SELECT 9, 'Finding is Resolved but its order is not Completed',
           (SELECT count(*) FROM public.inspection_finding f
            JOIN public.maintenance_order o ON o.order_id = f.order_id
            WHERE f.finding_status = 'Resolved' AND o.order_status <> 'Completed'), 0
    UNION ALL
    SELECT 10, 'Evaluation dated before its proposal',
           (SELECT count(*) FROM public.evaluation e
            JOIN public.planning_proposal p USING (proposal_id)
            WHERE e.evaluation_date < p.proposed_date), 0
    UNION ALL
    SELECT 11, 'Proposal evaluated by the planner who wrote it',
           (SELECT count(*) FROM public.evaluation e
            JOIN public.planning_proposal p USING (proposal_id)
            WHERE e.planner_id = p.planner_id), 0
    UNION ALL
    SELECT 12, 'Incident reported before the rider registered',
           (SELECT count(*) FROM public.incident_report i
            JOIN public.app_user u ON u.user_id = i.rider_id
            WHERE i.reported_at < u.registered_at), 0
    UNION ALL
    SELECT 13, 'Employee with no role, or with two roles',
           (SELECT count(*) FROM public.employee e
            WHERE (SELECT count(*) FROM public.planner p WHERE p.user_id = e.user_id)
                + (SELECT count(*) FROM public.inspector n WHERE n.user_id = e.user_id)
                + (SELECT count(*) FROM public.maintenance_worker m WHERE m.user_id = e.user_id) <> 1), 0
    UNION ALL
    SELECT 14, 'User who is both an employee and a rider',
           (SELECT count(*) FROM public.employee e JOIN public.rider r USING (user_id)), 0
    UNION ALL
    SELECT 15, 'Inspection done after the inspector''s certificate ran out (on purpose: 1)',
           (SELECT count(*) FROM public.inspection n
            JOIN public.inspector p ON p.user_id = n.inspector_id
            WHERE n.inspection_date::date > p.certification_expiry), 1
    UNION ALL
    SELECT 16, 'Vehicle on two trips at the same time',
           (SELECT count(*) FROM public.trip a
            JOIN public.trip b ON b.vehicle_id = a.vehicle_id AND b.trip_id > a.trip_id
            WHERE a.trip_status <> 'Cancelled' AND b.trip_status <> 'Cancelled'
              AND a.scheduled_departure < b.scheduled_arrival
              AND b.scheduled_departure < a.scheduled_arrival), 0
    UNION ALL
    SELECT 17, 'Passenger count above vehicle capacity',
           (SELECT count(*) FROM public.trip t
            JOIN public.vehicle v ON v.vehicle_id = t.vehicle_id
            WHERE t.passenger_count > v.seating_capacity + v.standing_capacity), 0
) AS checks
ORDER BY nr;

-- 3. The SDG 11.2.1 picture per community.
--    population, 65+ and disability come from 02 (2019 census; disability is an estimate).
--    active_stops  = stops in the community that an Active route serves (only the routes in 03).
--    weekday_trips = trips on Monday 2026-11-09 that stop in the community.
--    stops_per_1000 and trips_per_1000 compare communities of different size.
WITH per_community AS (
    SELECT c.community_id, c.community_name,
           sum(d.population_count)                                                        AS population,
           sum(d.population_count) FILTER (WHERE d.age_group = '65+')                     AS age_65_plus,
           sum(d.population_count) FILTER (WHERE d.disability_status = 'With Disability') AS with_disability
    FROM public.community c
    JOIN public.demographic d USING (community_id)
    GROUP BY c.community_id, c.community_name
)
SELECT p.community_name, p.population, p.age_65_plus, p.with_disability,
       x.active_stops, x.weekday_trips,
       round(1000.0 * x.active_stops  / nullif(p.population, 0), 1) AS stops_per_1000,
       round(1000.0 * x.weekday_trips / nullif(p.population, 0), 1) AS trips_per_1000
FROM per_community p
CROSS JOIN LATERAL (
    SELECT (SELECT count(DISTINCT cs.stop_id)
            FROM public.community_stop cs
            JOIN public.route_serves_stop rs ON rs.stop_id = cs.stop_id
            JOIN public.route r ON r.route_id = rs.route_id AND r.route_status = 'Active'
            WHERE cs.community_id = p.community_id) AS active_stops,
           (SELECT count(DISTINCT t.trip_id)
            FROM public.community_stop cs
            JOIN public.route_serves_stop rs ON rs.stop_id = cs.stop_id
            JOIN public.schedule s ON s.route_id = rs.route_id
            JOIN public.trip t ON t.schedule_id = s.schedule_id AND t.service_date = DATE '2026-11-09'
            WHERE cs.community_id = p.community_id) AS weekday_trips
) AS x
ORDER BY trips_per_1000;
