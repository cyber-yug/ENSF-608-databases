-- Q11: Stop features in Poor or Critical condition
-- Which stop features are in Poor or Critical condition, grouped by feature and community?
-- Tables: stop_feature, feature_type, community_stop, community
--
-- Features with no condition yet (NULL) are not counted.
-- quantity is added up, so two broken benches at one stop count as 2 units.
-- Stops outside our 12 communities are grouped as "Outside study area".

SELECT ft.feature_name,
       ft.category,
       coalesce(c.community_name, 'Outside study area')                                AS community_name,
       count(DISTINCT sf.stop_id)                                                      AS stops_affected,
       coalesce(sum(sf.quantity) FILTER (WHERE sf.feature_condition = 'Critical'), 0)  AS critical_units,
       coalesce(sum(sf.quantity) FILTER (WHERE sf.feature_condition = 'Poor'), 0)      AS poor_units,
       min(sf.last_updated)::date                                                      AS oldest_report
FROM public.stop_feature sf
JOIN public.feature_type ft        ON ft.feature_type_id = sf.feature_type_id
LEFT JOIN public.community_stop cs ON cs.stop_id = sf.stop_id
LEFT JOIN public.community c       ON c.community_id = cs.community_id
WHERE sf.feature_condition IN ('Poor', 'Critical')
GROUP BY ft.feature_type_id, c.community_id
ORDER BY critical_units DESC, poor_units DESC, ft.feature_name, community_name;
