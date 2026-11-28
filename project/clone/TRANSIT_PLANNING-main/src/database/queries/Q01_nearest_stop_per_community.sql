-- Q01: Nearest active stop for each community
-- For each community, how far is the nearest active stop from its centre, and does it
-- meet the SDG 11.2.1 access rule?
-- Tables: community, stop, route_serves_stop, route, transport_mode.
--
-- Access rule: 500 m to a low-capacity stop, 1 km to a high-capacity one. The radius is
-- taken from transport_mode.capacity_class; a stop served by both kinds gets 1 km.
-- Only Active routes count, so the Green Line (Planned) is left out.
-- Distance is a straight line from the community centre, not a walking route.
WITH active_stop AS (
    SELECT s.stop_id,
           s.stop_code,
           s.stop_name,
           ST_SetSRID(ST_MakePoint(s.longitude, s.latitude), 4326)::geography AS location,
           CASE WHEN bool_or(m.capacity_class = 'High') THEN 1000 ELSE 500 END AS access_radius_m
    FROM public.stop s
    JOIN public.route_serves_stop rs ON rs.stop_id = s.stop_id
    JOIN public.route r              ON r.route_id = rs.route_id AND r.route_status = 'Active'
    JOIN public.transport_mode m     ON m.mode_id = r.mode_id
    GROUP BY s.stop_id
)
SELECT c.community_name,
       n.stop_code               AS nearest_stop_code,
       n.stop_name               AS nearest_stop,
       round(n.distance_m)::int  AS nearest_distance_m,
       r.stops_in_reach,
       r.stops_in_reach > 0      AS meets_access_rule
FROM public.community c
CROSS JOIN LATERAL (
    -- closest active stop, whatever its radius
    SELECT a.stop_code, a.stop_name, ST_Distance(a.location, ST_SetSRID(ST_MakePoint(c.longitude, c.latitude), 4326)::geography) AS distance_m
    FROM active_stop a
    ORDER BY a.location <-> ST_SetSRID(ST_MakePoint(c.longitude, c.latitude), 4326)::geography
    LIMIT 1
) AS n
CROSS JOIN LATERAL (
    -- stops that are close enough under their own radius
    SELECT count(*) AS stops_in_reach
    FROM active_stop a
    WHERE ST_DWithin(a.location, ST_SetSRID(ST_MakePoint(c.longitude, c.latitude), 4326)::geography, a.access_radius_m)
) AS r
ORDER BY meets_access_rule, nearest_distance_m DESC;
