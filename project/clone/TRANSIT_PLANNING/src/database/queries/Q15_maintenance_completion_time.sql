-- Q15: Time to complete a maintenance order, by priority
-- What is the average time to complete a maintenance order, by priority?
-- Tables: maintenance_order
--
-- Days to complete = date_completed - order_date. Only Completed orders have a
-- date_completed (a CHECK makes sure), so only they are in the averages.
-- The median is next to the average because one slow job can pull the average up.
-- open_orders is the backlog that is still waiting.

SELECT priority,
       count(days_to_complete)                                                    AS completed_orders,
       round(avg(days_to_complete), 1)                                            AS avg_days,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY days_to_complete)::numeric, 1) AS median_days,
       round(max(days_to_complete), 1)                                            AS slowest_days,
       count(*) FILTER (WHERE order_status IN ('Open', 'In Progress'))            AS open_orders
FROM (
    SELECT priority,
           order_status,
           extract(epoch FROM date_completed - order_date) / 86400 AS days_to_complete
    FROM public.maintenance_order
) AS o
GROUP BY priority
ORDER BY CASE priority WHEN 'Urgent' THEN 1 WHEN 'High' THEN 2 WHEN 'Medium' THEN 3 ELSE 4 END;
