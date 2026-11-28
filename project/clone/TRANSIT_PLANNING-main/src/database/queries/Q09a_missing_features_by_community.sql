-- Q09a: Stops missing key features, summed up per community
-- Which stops are missing key features (shelter, lighting, any accessibility feature),
-- and how many residents live in the communities they serve? (Proposal question 3)
-- Tables: stop_feature, feature_type, community_stop, community, demographic
-- Q09b lists the stops one by one.
--
-- Features are matched by name and by is_accessibility, not by feature_type_id, because
-- ids can be different in another database. 'Heated Shelter' is our only shelter type.
-- Stops outside our 12 communities (712 of 1,184) are not in this summary.

WITH stop_has AS (
    SELECT sf.stop_id,
           bool_or(ft.feature_name = 'Heated Shelter')    AS has_shelter,
           bool_or(ft.feature_name = 'Platform Lighting') AS has_lighting,
           bool_or(ft.is_accessibility)                   AS has_accessibility
    FROM public.stop_feature sf
    JOIN public.feature_type ft ON ft.feature_type_id = sf.feature_type_id
    GROUP BY sf.stop_id
),
residents AS (
    SELECT community_id, sum(population_count) AS residents
    FROM public.demographic
    GROUP BY community_id
)
SELECT c.community_name,
       r.residents,
       count(*)                                                   AS stops,
       count(*) FILTER (WHERE h.has_shelter IS NOT TRUE)          AS without_shelter,
       count(*) FILTER (WHERE h.has_lighting IS NOT TRUE)         AS without_lighting,
       count(*) FILTER (WHERE h.has_accessibility IS NOT TRUE)    AS without_accessibility,
       count(*) FILTER (WHERE h.has_shelter IS NOT TRUE
                          AND h.has_lighting IS NOT TRUE
                          AND h.has_accessibility IS NOT TRUE)    AS missing_all_three,
       round(100.0 * count(*) FILTER (WHERE h.has_accessibility IS NOT TRUE)
                   / count(*), 1)                                 AS pct_without_accessibility
FROM public.community_stop cs
JOIN public.community c ON c.community_id = cs.community_id
JOIN residents r        ON r.community_id = cs.community_id
LEFT JOIN stop_has h    ON h.stop_id = cs.stop_id
GROUP BY c.community_id, r.residents
ORDER BY pct_without_accessibility DESC, r.residents DESC;
