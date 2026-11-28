-- Q18: Accessibility reports from wheelchair users
-- Which riders with a wheelchair need reported accessibility incidents, and were they
-- resolved?
-- Tables: rider_accessibility_need, rider, app_user, incident_report, stop, trip,
--         schedule, route
--
-- days_open counts from the report to 26 Nov 2026 (when the seed data was made) and is
-- only shown for reports that are not Resolved or Rejected yet.
-- Unresolved reports come first, oldest at the top.

SELECT u.first_name || ' ' || u.last_name                  AS rider,
       r.display_name,
       i.incident_id,
       i.reported_at::date                                 AS reported_on,
       coalesce(s.stop_name, 'Route ' || rt.route_number)  AS location,
       i.description,
       i.report_status,
       i.report_status = 'Resolved'                        AS resolved,
       CASE WHEN i.report_status NOT IN ('Resolved', 'Rejected')
            THEN DATE '2026-11-26' - i.reported_at::date END AS days_open
FROM public.rider_accessibility_need ran
JOIN public.rider r           ON r.user_id = ran.rider_id
JOIN public.app_user u        ON u.user_id = r.user_id
JOIN public.incident_report i ON i.rider_id = r.user_id
LEFT JOIN public.stop s       ON s.stop_id = i.stop_id
LEFT JOIN public.trip t       ON t.trip_id = i.trip_id
LEFT JOIN public.schedule sc  ON sc.schedule_id = t.schedule_id
LEFT JOIN public.route rt     ON rt.route_id = coalesce(i.route_id, sc.route_id)
WHERE ran.accessibility_need = 'Wheelchair'
  AND i.incident_category = 'Accessibility'
ORDER BY resolved, days_open DESC NULLS LAST, i.reported_at;
