-- Q04: Many seniors or people with a disability, but below-average service
-- Which communities have a high share of seniors (65+) or people with a disability,
-- but below-average service?
-- Tables: community, demographic, community_stop, route_serves_stop, route, schedule, trip
--
-- "High" and "below average" are compared with the average of our 12 communities.
-- Service is weekday trips per 1,000 residents, counted the same way as in Q03.
-- Disability numbers are an estimate (see seed/README.md).

WITH profile AS (
    SELECT community_id,
           sum(population_count)                                                      AS residents,
           sum(population_count) FILTER (WHERE age_group = '65+')                     AS seniors,
           sum(population_count) FILTER (WHERE disability_status = 'With Disability') AS with_disability
    FROM public.demographic
    GROUP BY community_id
    HAVING sum(population_count) > 0
),
community_route AS (
    SELECT DISTINCT cs.community_id, rs.route_id
    FROM public.community_stop cs
    JOIN public.route_serves_stop rs ON rs.stop_id = cs.stop_id
),
route_trips AS (
    SELECT s.route_id, count(*) AS trips
    FROM public.trip t
    JOIN public.schedule s ON s.schedule_id = t.schedule_id
    WHERE t.service_date = DATE '2026-11-09'
      AND t.trip_status <> 'Cancelled'
    GROUP BY s.route_id
),
community_trips AS (
    SELECT cr.community_id, sum(rt.trips) AS trips
    FROM community_route cr
    JOIN route_trips rt ON rt.route_id = cr.route_id
    GROUP BY cr.community_id
),
scored AS (
    SELECT c.community_name,
           p.residents,
           100.0  * p.seniors         / p.residents         AS pct_seniors,
           100.0  * p.with_disability / p.residents         AS pct_disability,
           1000.0 * coalesce(ct.trips, 0) / p.residents     AS trips_per_1000
    FROM public.community c
    JOIN profile p              ON p.community_id = c.community_id
    LEFT JOIN community_trips ct ON ct.community_id = c.community_id
),
averages AS (
    SELECT avg(pct_seniors)    AS avg_seniors,
           avg(pct_disability) AS avg_disability,
           avg(trips_per_1000) AS avg_trips
    FROM scored
)
SELECT s.community_name,
       s.residents,
       round(s.pct_seniors, 1)     AS pct_seniors,
       round(s.pct_disability, 1)  AS pct_disability,
       round(s.trips_per_1000, 1)  AS trips_per_1000,
       round(a.avg_trips, 1)       AS avg_trips_per_1000,
       concat_ws(' and ',
                 CASE WHEN s.pct_seniors    > a.avg_seniors    THEN 'more seniors' END,
                 CASE WHEN s.pct_disability > a.avg_disability THEN 'more people with a disability' END
                ) || ' than average' AS reason
FROM scored s
CROSS JOIN averages a
WHERE s.trips_per_1000 < a.avg_trips
  AND (s.pct_seniors > a.avg_seniors OR s.pct_disability > a.avg_disability)
ORDER BY s.trips_per_1000;
