-- Q13: Stops with the most maintenance orders in the last 6 months
-- Which stops had the most maintenance orders during the last six months, and how many
-- are still open? (Proposal question 5)
-- Tables: maintenance_order, stop
--
-- "Still open" means Open or In Progress. Cancelled orders still count in the total,
-- because the problem was reported.
-- The 6 months run back from 26 Nov 2026, when the seed data was made, so the result
-- doesn't change from day to day. On live data use current_date instead.
-- Vehicle orders have no stop, so they don't show up here.

SELECT s.stop_code,
       s.stop_name,
       s.stop_type,
       count(*)                                                          AS total_orders,
       count(*) FILTER (WHERE o.order_status IN ('Open', 'In Progress')) AS still_open,
       count(*) FILTER (WHERE o.order_status = 'Completed')              AS completed,
       count(*) FILTER (WHERE o.priority IN ('High', 'Urgent'))          AS high_or_urgent,
       max(o.order_date)::date                                           AS latest_order
FROM public.maintenance_order o
JOIN public.stop s ON s.stop_id = o.stop_id
WHERE o.order_date >= DATE '2026-11-26' - INTERVAL '6 months'
  AND o.order_date <  DATE '2026-11-27'
GROUP BY s.stop_id
ORDER BY total_orders DESC, still_open DESC, s.stop_name;
