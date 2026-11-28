-- Version: 7   Author: Fernando Javier Rios Lucia   Date: 2026-11-27
-- Purpose: Add one view per entity for the derived attributes of the logical model, so they
--          are calculated when read and never stored (like v_trip_delay from V003).
-- Objects: public.v_community, public.v_transport_mode, public.v_stop, public.v_vehicle,
--          public.v_route, public.v_community_stop, public.v_planning_proposal
-- Undo   : U007__add_derived_attribute_views.sql
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
--          v_community_stop uses PostGIS, so step 2 makes sure the extension is there
--          (on Neon it already is, and then that line does nothing).

BEGIN;

-- 1. Start: stops if version 7 is already applied or version 6 is missing
SELECT meta.start_migration(7, 'V007__add_derived_attribute_views.sql');

-- 2. The change
CREATE EXTENSION IF NOT EXISTS postgis;

-- Total_Population. A community with no demographic rows shows NULL (unknown), not 0.
CREATE VIEW public.v_community AS
SELECT c.community_id, c.community_name, SUM(d.population_count) AS total_population
FROM public.community AS c
LEFT JOIN public.demographic AS d ON d.community_id = c.community_id
GROUP BY c.community_id, c.community_name;

-- Access_Threshold_M: 500 m for a low-capacity mode, 1 km for a high-capacity one (SDG 11.2.1)
CREATE VIEW public.v_transport_mode AS
SELECT mode_id, mode_name, capacity_class,
       CASE
           WHEN capacity_class = 'High' THEN 1000
           WHEN capacity_class = 'Low'  THEN 500
           ELSE NULL
       END AS access_threshold_m
FROM public.transport_mode;

-- Is_Accessible: the stop has at least one feature whose type is an accessibility feature
CREATE VIEW public.v_stop AS
SELECT s.stop_id, s.stop_code, s.stop_name, COUNT(ft.feature_type_id) > 0 AS is_accessible
FROM public.stop AS s
LEFT JOIN public.stop_feature AS sf ON sf.stop_id = s.stop_id
LEFT JOIN public.feature_type AS ft ON ft.feature_type_id = sf.feature_type_id AND ft.is_accessibility = TRUE
GROUP BY s.stop_id, s.stop_code, s.stop_name;

-- Is_Wheelchair_Accessible: the vehicle has a wheelchair ramp
CREATE VIEW public.v_vehicle AS
SELECT v.vehicle_id, v.fleet_number, COUNT(ft.feature_type_id) > 0 AS is_wheelchair_accessible
FROM public.vehicle AS v
LEFT JOIN public.vehicle_feature AS vf ON vf.vehicle_id = v.vehicle_id
LEFT JOIN public.feature_type AS ft ON ft.feature_type_id = vf.feature_type_id AND ft.feature_name = 'Wheelchair Ramp'
GROUP BY v.vehicle_id, v.fleet_number;

-- Origin: the stop with the lowest stop_sequence. A route with no stops (Planned) shows NULL.
CREATE VIEW public.v_route AS
SELECT r.route_id, r.route_number, s.stop_name AS origin
FROM public.route AS r
LEFT JOIN (SELECT route_id, MIN(stop_sequence) AS first_seq
           FROM public.route_serves_stop
           GROUP BY route_id) AS f ON f.route_id = r.route_id
LEFT JOIN public.route_serves_stop AS rs ON rs.route_id = f.route_id AND rs.stop_sequence = f.first_seq
LEFT JOIN public.stop AS s ON s.stop_id = rs.stop_id;

-- Walking_Distance: straight line from the community centre to the stop, in metres
CREATE VIEW public.v_community_stop AS
SELECT cs.community_id, cs.stop_id, c.community_name, s.stop_name,
       round(ST_Distance(ST_SetSRID(ST_MakePoint(s.longitude, s.latitude), 4326)::geography,
                         ST_SetSRID(ST_MakePoint(c.longitude, c.latitude), 4326)::geography)) AS walking_distance_m
FROM public.community_stop AS cs
INNER JOIN public.community AS c ON c.community_id = cs.community_id
INNER JOIN public.stop AS s ON s.stop_id = cs.stop_id;

-- Population_Coverage: residents of the linked communities as a % of the study area
CREATE VIEW public.v_planning_proposal AS
SELECT pp.proposal_id, pp.title, SUM(d.population_count) AS residents_affected,
       round(100.0 * SUM(d.population_count)
             / (SELECT SUM(population_count) FROM public.demographic), 1) AS population_coverage_pct
FROM public.planning_proposal AS pp
LEFT JOIN public.proposal_community AS pc ON pc.proposal_id = pp.proposal_id
LEFT JOIN public.demographic AS d ON d.community_id = pc.community_id
GROUP BY pp.proposal_id, pp.title;

-- 3. Finish: writes the log row. Who and when are filled in automatically.
SELECT meta.finish_migration(7, 'V007__add_derived_attribute_views.sql',
       'Added 7 views for the derived attributes (population, access threshold, accessibility, origin, distance, coverage)',
       'public.v_community, public.v_transport_mode, public.v_stop, public.v_vehicle, public.v_route, public.v_community_stop, public.v_planning_proposal');

COMMIT;

-- 4. Read-only: the newest rows of the log. Your row should be on top.
SELECT version_label, type, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
