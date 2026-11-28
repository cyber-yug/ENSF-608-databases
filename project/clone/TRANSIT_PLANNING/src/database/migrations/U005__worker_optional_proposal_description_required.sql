-- Version: 5 (undo)   Author: ENSF 608 Group 12   Date: 2026-11-26
-- Purpose: Reverse V005__worker_optional_proposal_description_required.sql
-- Objects: public.maintenance_order, public.planning_proposal, public.inspection
--
-- WARNING: No data is deleted. The undo REFUSES to run while any maintenance order has no
--          worker, because maintenance_worker_id becomes NOT NULL again. Assign a worker to
--          those orders first (the error names how many).
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
BEGIN;

-- 1. Start: stops if version 5 is not applied, or if a later version is still applied
SELECT meta.start_migration(5, 'U005__worker_optional_proposal_description_required.sql', 'UNDO');

-- 2. Guard: orders without a worker would block SET NOT NULL
DO $$
DECLARE
    n bigint;
BEGIN
    SELECT count(*) INTO n FROM public.maintenance_order WHERE maintenance_worker_id IS NULL;
    IF n > 0 THEN
        RAISE EXCEPTION 'U005 stopped: % maintenance order(s) have no worker. Assign workers before undoing V005.', n;
    END IF;
END $$;

-- 3. The undo, in reverse order of V005. No CASCADE.
ALTER TABLE public.inspection
    ALTER COLUMN overall_condition DROP NOT NULL;

ALTER TABLE public.planning_proposal
    ALTER COLUMN description DROP NOT NULL;

COMMENT ON COLUMN public.maintenance_order.maintenance_worker_id IS NULL;
ALTER TABLE public.maintenance_order
    DROP CONSTRAINT ck_maintenance_order_worker_assigned;
ALTER TABLE public.maintenance_order
    ALTER COLUMN maintenance_worker_id SET NOT NULL;

-- 4. Finish: writes one row of type UNDO
SELECT meta.finish_migration(5, 'U005__worker_optional_proposal_description_required.sql',
       'Undo: worker NOT NULL again; proposal description and inspection overall_condition nullable again',
       'public.maintenance_order, public.planning_proposal, public.inspection',
       NULL, 'UNDO');

COMMIT;

-- 5. Read-only: the newest rows of the log
SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
