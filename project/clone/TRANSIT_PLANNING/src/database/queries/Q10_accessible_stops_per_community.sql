-- Q10: Share of accessible stops per community
-- What percentage of stops in each community have at least one accessibility feature?
-- Tables: community, community_stop, stop_feature, feature_type
--
-- An accessibility feature is any feature with is_accessibility = true (ramp, elevator,
-- tactile paving, audio announcements, braille signage).
-- Worst communities first, since those need upgrades the most.

WITH accessible_stop AS (
    SELECT DISTINCT sf.stop_id
    FROM public.stop_feature sf
    JOIN public.feature_type ft ON ft.feature_type_id = sf.feature_type_id
    WHERE ft.is_accessibility
)
SELECT c.community_name,
       count(cs.stop_id)                                                 AS stops,
       count(a.stop_id)                                                  AS accessible_stops,
       count(cs.stop_id) - count(a.stop_id)                              AS stops_to_upgrade,
       round(100.0 * count(a.stop_id) / nullif(count(cs.stop_id), 0), 1) AS pct_accessible
FROM public.community c
LEFT JOIN public.community_stop cs ON cs.community_id = c.community_id
LEFT JOIN accessible_stop a        ON a.stop_id = cs.stop_id
GROUP BY c.community_id
ORDER BY pct_accessible NULLS FIRST, stops_to_upgrade DESC;
