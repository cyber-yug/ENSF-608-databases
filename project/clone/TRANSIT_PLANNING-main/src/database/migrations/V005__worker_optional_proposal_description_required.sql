-- Version: 5   Author: ENSF 608 Group 12   Date: 2026-11-26
-- Purpose: Align three columns with ITPMS_Logical_Model.docx:
--          1. maintenance_order.maintenance_worker_id becomes optional, so an order can exist
--             before a worker is assigned. A worker is still required once the order is
--             In Progress or Completed (new CHECK ck_maintenance_order_worker_assigned).
--          2. planning_proposal.description becomes required (NOT NULL).
--          3. inspection.overall_condition becomes required (NOT NULL).
-- Objects: public.maintenance_order, public.planning_proposal, public.inspection
-- Undo   : U005__worker_optional_proposal_description_required.sql
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
--          The file stops if a proposal has no description or an inspection has no
--          overall_condition; fill those first.
BEGIN;

-- 1. Start: stops if version 5 is already applied or version 4 is missing
SELECT meta.start_migration(5, 'V005__worker_optional_proposal_description_required.sql');

-- 2. Guard: SET NOT NULL fails on existing NULLs, so name them clearly first
DO $$
DECLARE
    n bigint;
BEGIN
    SELECT count(*) INTO n FROM public.planning_proposal WHERE description IS NULL;
    IF n > 0 THEN
        RAISE EXCEPTION 'V005 stopped: % planning_proposal row(s) have no description. Fill them before applying V005.', n;
    END IF;
    SELECT count(*) INTO n FROM public.inspection WHERE overall_condition IS NULL;
    IF n > 0 THEN
        RAISE EXCEPTION 'V005 stopped: % inspection row(s) have no overall_condition. Fill them before applying V005.', n;
    END IF;
END $$;

-- 3. Worker optional while the order is Open or Cancelled; required once work has started.
--    ('Open' with a worker = assigned, so no separate 'Assigned' status is needed.)
ALTER TABLE public.maintenance_order
    ALTER COLUMN maintenance_worker_id DROP NOT NULL;
ALTER TABLE public.maintenance_order
    ADD CONSTRAINT ck_maintenance_order_worker_assigned
    CHECK (maintenance_worker_id IS NOT NULL OR order_status IN ('Open', 'Cancelled'));
COMMENT ON COLUMN public.maintenance_order.maintenance_worker_id IS
    'NULL = not assigned yet. Allowed only while the order is Open or Cancelled (V005).';

-- 4. A proposal must describe what it proposes
ALTER TABLE public.planning_proposal
    ALTER COLUMN description SET NOT NULL;

-- 5. Every inspection records the stop's overall condition
ALTER TABLE public.inspection
    ALTER COLUMN overall_condition SET NOT NULL;

-- 6. Finish: writes the log row
SELECT meta.finish_migration(5, 'V005__worker_optional_proposal_description_required.sql',
       'Worker optional while order Open/Cancelled; proposal description and inspection overall_condition NOT NULL',
       'public.maintenance_order, public.planning_proposal, public.inspection');

COMMIT;

-- 7. Read-only: the newest rows of the log. Your row should be on top.
SELECT version_label, type, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
