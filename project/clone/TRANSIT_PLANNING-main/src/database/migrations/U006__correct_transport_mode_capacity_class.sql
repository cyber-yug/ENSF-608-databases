-- Version: 6 (undo)   Author: ENSF 608 Group 12   Date: 2026-11-26
-- Purpose: Reverse V006__correct_transport_mode_capacity_class.sql
-- Objects: public.transport_mode (data only: 2 rows)
--
-- WARNING: Nothing is deleted. This puts back the OLD values (BRT = High, Ferry = Low), which
--          do not match the SDG 11.2.1 definition or the logical model. It sets them even if
--          the new values came from the seed rather than from V006.
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
BEGIN;

-- 1. Start: stops if version 6 is not applied, or if a later version is still applied
SELECT meta.start_migration(6, 'U006__correct_transport_mode_capacity_class.sql', 'UNDO');

-- 2. The undo: the old values
UPDATE public.transport_mode
SET    capacity_class = 'High'
WHERE  mode_name = 'Bus Rapid Transit (BRT)' AND capacity_class <> 'High';

UPDATE public.transport_mode
SET    capacity_class = 'Low'
WHERE  mode_name = 'Ferry' AND capacity_class <> 'Low';

-- 3. Finish: writes one row of type UNDO
SELECT meta.finish_migration(6, 'U006__correct_transport_mode_capacity_class.sql',
       'Undo data: transport_mode capacity_class back to BRT = High, Ferry = Low',
       'public.transport_mode',
       NULL, 'UNDO');

COMMIT;

-- 4. Read-only: the six modes after the undo, and the newest rows of the log
SELECT mode_id, mode_name, capacity_class
FROM public.transport_mode
ORDER BY mode_id;

SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;