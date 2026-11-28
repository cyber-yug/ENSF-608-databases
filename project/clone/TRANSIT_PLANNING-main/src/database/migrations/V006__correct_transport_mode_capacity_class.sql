-- Version: 6   Author: ENSF 608 Group 12   Date: 2026-11-26
-- Purpose: Correct transport_mode.capacity_class to match the SDG 11.2.1 definition and
--          ITPMS_Logical_Model.docx: Bus Rapid Transit (BRT) = Low, Ferry = High.
-- Objects: public.transport_mode (data only: 2 rows, no structure change)
-- Undo   : U006__correct_transport_mode_capacity_class.sql
-- Note   : This is a DATA migration. On a database that already has the seed, it corrects
--          the 2 rows. On an empty database (before the seed) it changes nothing, and
--          seed file 03_network.sql already contains the corrected values.
--          Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
BEGIN;

-- 1. Start: stops if version 6 is already applied or version 5 is missing
SELECT meta.start_migration(6, 'V006__correct_transport_mode_capacity_class.sql');

-- 2. The change. Rows are found by mode_name (unique), not by mode_id.
UPDATE public.transport_mode
SET    capacity_class = 'Low'
WHERE  mode_name = 'Bus Rapid Transit (BRT)' AND capacity_class <> 'Low';

UPDATE public.transport_mode
SET    capacity_class = 'High'
WHERE  mode_name = 'Ferry' AND capacity_class <> 'High';

-- 3. Finish: writes the log row
SELECT meta.finish_migration(6, 'V006__correct_transport_mode_capacity_class.sql',
       'Data: transport_mode capacity_class BRT = Low, Ferry = High (SDG 11.2.1, logical model)',
       'public.transport_mode');

COMMIT;

-- 4. Read-only: the six modes after the change, and the newest rows of the log
SELECT mode_id, mode_name, capacity_class
FROM public.transport_mode
ORDER BY mode_id;

SELECT version_label, type, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;