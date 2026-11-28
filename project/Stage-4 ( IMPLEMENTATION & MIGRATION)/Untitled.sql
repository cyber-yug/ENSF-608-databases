-- Version: <next number>   Author: <your name>   Date: <yyyy-mm-dd>
-- Purpose: <one sentence>
BEGIN;

-- 1. The change goes here

-- 2. Log it (replace the number, description and file name)
INSERT INTO meta.schema_history (version, description, type, script, notes, execution_time_ms, success)
VALUES (0, 'What this script changes', 'SQL',
        'V000__short_name.sql', NULL,
        (extract(epoch FROM clock_timestamp() - now()) * 1000)::int, true);

COMMIT;