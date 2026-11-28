-- Q17: Inspections done with an expired certificate
-- Which inspections were done by an inspector whose certificate had already expired?
-- Tables: inspection, inspector, app_user, stop
--
-- A CHECK can't catch this because the dates are in two different tables, so we look
-- for it with a query instead. The certificate is still valid on its expiry date.
-- The seed data has one case on purpose (inspection 11).

SELECT n.inspection_id,
       n.inspection_date::date                            AS inspected_on,
       n.inspection_type,
       u.first_name || ' ' || u.last_name                 AS inspector,
       i.certification_number,
       i.certification_expiry,
       n.inspection_date::date - i.certification_expiry   AS days_after_expiry,
       s.stop_code,
       s.stop_name
FROM public.inspection n
JOIN public.inspector i ON i.user_id = n.inspector_id
JOIN public.app_user u  ON u.user_id = i.user_id
JOIN public.stop s      ON s.stop_id = n.stop_id
WHERE n.inspection_date::date > i.certification_expiry
ORDER BY days_after_expiry DESC, n.inspection_date;
