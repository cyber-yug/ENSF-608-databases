-- Q02: Share of the population with convenient access (SDG 11.2.1)
-- What percentage of the population has convenient access, by age group, sex and
-- disability status?
-- Tables: demographic, community, stop, route_serves_stop, route, transport_mode
-- Needs PostGIS (no extra columns: the points are built from latitude and longitude).
--
-- A community has access if at least one active stop is within its radius of the
-- community centre (same rule as Q01). We only have one point per community, so the
-- whole community counts the same way. That is a rough version of the UN method.
-- The UN reports by age, by sex and by disability separately, so GROUPING SETS gives one
-- block of rows for each, plus a total line.

WITH active_stop AS (
    SELECT s.stop_id,
           ST_SetSRID(ST_MakePoint(s.longitude, s.latitude), 4326)::geography AS location,
           CASE WHEN bool_or(m.capacity_class = 'High') THEN 1000 ELSE 500 END AS access_radius_m
    FROM public.stop s
    JOIN public.route_serves_stop rs ON rs.stop_id = s.stop_id
    JOIN public.route r              ON r.route_id = rs.route_id AND r.route_status = 'Active'
    JOIN public.transport_mode m     ON m.mode_id = r.mode_id
    GROUP BY s.stop_id
),
community_access AS (
    SELECT c.community_id,
           EXISTS (SELECT 1
                   FROM active_stop a
                   WHERE ST_DWithin(a.location, ST_SetSRID(ST_MakePoint(c.longitude, c.latitude), 4326)::geography, a.access_radius_m)) AS has_access
    FROM public.community c
)
SELECT CASE WHEN GROUPING(d.age_group) = 0         THEN 'Age group'
            WHEN GROUPING(d.sex) = 0               THEN 'Sex'
            WHEN GROUPING(d.disability_status) = 0 THEN 'Disability'
            ELSE 'Total' END                                              AS breakdown,
       coalesce(d.age_group, d.sex, d.disability_status, 'All residents') AS population_group,
       sum(d.population_count)                                            AS population,
       sum(d.population_count) FILTER (WHERE ca.has_access)               AS with_access,
       round(100.0 * sum(d.population_count) FILTER (WHERE ca.has_access)
                   / sum(d.population_count), 1)                          AS pct_with_access
FROM public.demographic d
JOIN community_access ca ON ca.community_id = d.community_id
GROUP BY GROUPING SETS ((d.age_group), (d.sex), (d.disability_status), ())
ORDER BY GROUPING(d.age_group), GROUPING(d.sex), GROUPING(d.disability_status),
         population_group;