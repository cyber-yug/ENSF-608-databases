-- Q14: Full story of each incident
-- What is the full story of each incident, from rider report to inspection, findings,
-- work order and its status?
-- Tables: incident_report, rider, stop, trip, schedule, route, inspection_incident,
--         inspection, inspection_finding, feature_type, maintenance_order, app_user
--
-- One row per incident, inspection and finding. LEFT JOINs keep the reports nobody has
-- inspected yet; their inspection columns stay empty.
-- Good one for the demo: incident 1 (8 Street SW elevator) goes to inspections 2 and 3,
-- and the findings lead to order 1, which is Completed.

SELECT i.incident_id,
       i.reported_at::date                                  AS reported_on,
       i.incident_category                                  AS category,
       rd.display_name                                      AS reported_by,
       coalesce(st.stop_name, 'Route ' || rt.route_number)  AS location,
       i.report_status,
       n.inspection_id,
       n.inspection_date::date                              AS inspected_on,
       n.inspection_type,
       iu.first_name || ' ' || iu.last_name                 AS inspector,
       f.finding_number,
       f.description                                        AS finding,
       f.severity,
       ft.feature_name                                      AS feature,
       o.order_id,
       o.priority,
       o.order_status,
       wu.first_name || ' ' || wu.last_name                 AS worker,
       o.date_completed::date                               AS completed_on
FROM public.incident_report i
JOIN public.rider rd                    ON rd.user_id = i.rider_id
LEFT JOIN public.stop st                ON st.stop_id = i.stop_id
LEFT JOIN public.trip t                 ON t.trip_id = i.trip_id
LEFT JOIN public.schedule sc            ON sc.schedule_id = t.schedule_id
LEFT JOIN public.route rt               ON rt.route_id = coalesce(i.route_id, sc.route_id)
LEFT JOIN public.inspection_incident ii ON ii.incident_id = i.incident_id
LEFT JOIN public.inspection n           ON n.inspection_id = ii.inspection_id
LEFT JOIN public.app_user iu            ON iu.user_id = n.inspector_id
LEFT JOIN public.inspection_finding f   ON f.inspection_id = n.inspection_id
LEFT JOIN public.feature_type ft        ON ft.feature_type_id = f.feature_type_id
LEFT JOIN public.maintenance_order o    ON o.order_id = f.order_id
LEFT JOIN public.app_user wu            ON wu.user_id = o.maintenance_worker_id
ORDER BY i.incident_id, n.inspection_date, f.finding_number;
