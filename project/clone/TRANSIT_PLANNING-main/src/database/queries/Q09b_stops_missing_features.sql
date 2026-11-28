-- Q09b: List of stops missing key features
-- Same question as Q09a, but one row per stop, with the residents of its community.
-- Tables: stop, stop_feature, feature_type, community_stop, community, demographic
--
-- A stop is listed if it has no shelter, no lighting or no accessibility feature.
-- Stops outside our 12 communities show "Outside study area" and no residents.
-- Biggest communities come first, since a gap there affects the most people.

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
SELECT s.stop_code,
       s.stop_name,
       s.stop_type,
       coalesce(c.community_name, 'Outside study area')   AS community_name,
       r.residents                                        AS community_residents,
       concat_ws(', ',
                 CASE WHEN h.has_shelter       IS NOT TRUE THEN 'shelter' END,
                 CASE WHEN h.has_lighting      IS NOT TRUE THEN 'lighting' END,
                 CASE WHEN h.has_accessibility IS NOT TRUE THEN 'accessibility feature' END
                )                                         AS missing
FROM public.stop s
LEFT JOIN stop_has h               ON h.stop_id = s.stop_id
LEFT JOIN public.community_stop cs ON cs.stop_id = s.stop_id
LEFT JOIN public.community c       ON c.community_id = cs.community_id
LEFT JOIN residents r              ON r.community_id = cs.community_id
WHERE h.has_shelter IS NOT TRUE
   OR h.has_lighting IS NOT TRUE
   OR h.has_accessibility IS NOT TRUE
ORDER BY r.residents DESC NULLS LAST, s.stop_name;
