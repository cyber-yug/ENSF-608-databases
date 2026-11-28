-- DEMO: one INSERT, one UPDATE and one DELETE
-- Tables: incident_report, stop, maintenance_order, inspection_finding, inspection_incident
--
-- Everything runs in one transaction that ends with ROLLBACK, so nothing is saved.
-- Please don't change it to COMMIT on Neon; data changes there go through the team too.
-- The only thing ROLLBACK can't undo is the id counter, so every run skips one
-- incident_id. That's normal in PostgreSQL.
-- In pgAdmin run the whole file with F5. The last grid shows all the changes, and the
-- Messages tab shows the CHECK error from step 2a.

BEGIN;

-- 1. INSERT
-- Amara Nwosu (rider 29, visual impairment) reports a problem at an Evanston stop.
-- We look the stop up by its public stop code like the app would, and let reported_at
-- take its default (now).
INSERT INTO public.incident_report (incident_category, description, report_status, rider_id, stop_id)
SELECT 'Accessibility',
       'No tactile paving at the boarding pad; hard to find the stop with a cane',
       'Submitted',
       29,
       s.stop_id
FROM public.stop s
WHERE s.stop_code = '2089'
RETURNING incident_id, reported_at, incident_category, report_status, stop_id;

-- 2. UPDATE
-- The new elevator motor at 8 Street SW Station is in, so order 2 is finished.

-- 2a. First the wrong way: Completed with no completion date. The CHECK
--     ck_maintenance_order_completion stops it. The DO block catches the error so the
--     rest of the file keeps going.
DO $$
BEGIN
    UPDATE public.maintenance_order SET order_status = 'Completed' WHERE order_id = 2;
    RAISE NOTICE 'Unexpected: the update without date_completed went through.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'Refused as expected: %', SQLERRM;
END $$;

-- 2b. The right way: close the order, then the finding it fixed, then the two rider
--     reports behind that inspection. All in the same transaction.
UPDATE public.maintenance_order
SET    order_status   = 'Completed',
       date_completed = localtimestamp(0)
WHERE  order_id = 2
  AND  order_status = 'In Progress';

UPDATE public.inspection_finding
SET    finding_status = 'Resolved'
WHERE  order_id = 2
  AND  finding_status = 'Open';

UPDATE public.incident_report i
SET    report_status = 'Resolved'
FROM   public.inspection_incident ii
JOIN   public.inspection_finding f ON f.inspection_id = ii.inspection_id
WHERE  ii.incident_id = i.incident_id
  AND  f.order_id = 2
  AND  i.report_status = 'Under Review';

-- 3. DELETE
-- Incident 7 was rejected as a duplicate of a staff report. No inspection points to
-- it, so deleting it leaves nothing behind. (A linked incident would also lose its
-- inspection_incident rows through ON DELETE CASCADE.)
DELETE FROM public.incident_report i
WHERE  i.incident_id = 7
  AND  i.report_status = 'Rejected'
  AND  NOT EXISTS (SELECT 1 FROM public.inspection_incident ii WHERE ii.incident_id = i.incident_id)
RETURNING i.incident_id, i.incident_category, i.description;

-- 4. Show the three changes together (this is the grid pgAdmin shows)
SELECT 'INSERT' AS operation, 'incident ' || i.incident_id AS row_changed,
       i.report_status || ' at stop ' || s.stop_code AS new_state
FROM public.incident_report i
JOIN public.stop s ON s.stop_id = i.stop_id
WHERE i.incident_id = (SELECT max(incident_id) FROM public.incident_report)
UNION ALL
SELECT 'UPDATE', 'order ' || o.order_id, o.order_status || ' on ' || o.date_completed
FROM public.maintenance_order o
WHERE o.order_id = 2
UNION ALL
SELECT 'UPDATE', 'finding ' || f.inspection_id || '.' || f.finding_number, f.finding_status
FROM public.inspection_finding f
WHERE f.order_id = 2
UNION ALL
SELECT 'UPDATE', 'incident ' || i.incident_id, i.report_status
FROM public.incident_report i
WHERE i.incident_id IN (2, 23)
UNION ALL
SELECT 'DELETE', 'incident 7',
       CASE WHEN EXISTS (SELECT 1 FROM public.incident_report WHERE incident_id = 7)
            THEN 'still there' ELSE 'deleted' END;

-- 5. Put everything back
ROLLBACK;
