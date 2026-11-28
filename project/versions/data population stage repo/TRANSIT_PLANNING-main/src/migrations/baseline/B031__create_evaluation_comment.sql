-- Baseline file: B031 of 034    Table: public.evaluation_comment    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Comments of an evaluation (multivalued attribute).
-- Needs  : B030 (evaluation)
-- Undo   : undo/UB031__create_evaluation_comment.sql
-- Run on : an empty local or test database named neondb, after the earlier B files.
--          Do NOT run on the shared Neon database: its tables already exist and the
--          guard below will stop the script.
BEGIN;

-- 1. Guards: stop before anything is changed if this is the wrong place or the wrong order
DO $$
DECLARE
    parent text;
BEGIN
    IF current_database() <> 'neondb' THEN
        RAISE EXCEPTION 'Wrong database: connect to neondb (currently connected to %).', current_database();
    END IF;
    IF to_regclass('meta.schema_history') IS NULL THEN
        RAISE EXCEPTION 'meta.schema_history is missing: run B000__create_schema_history.sql first.';
    END IF;
    IF (SELECT type FROM meta.schema_history WHERE version = 1 AND success
        ORDER BY installed_rank DESC LIMIT 1) = 'BASELINE' THEN
        RAISE EXCEPTION 'The baseline (version 1) is already applied in this database. Do not run the B files here.';
    END IF;
    IF to_regclass('public.evaluation_comment') IS NOT NULL THEN
        RAISE EXCEPTION 'Table evaluation_comment already exists; B031 has nothing to do.';
    END IF;
    FOREACH parent IN ARRAY ARRAY['evaluation'] LOOP
        IF to_regclass('public.' || parent) IS NULL THEN
            RAISE EXCEPTION 'Parent table % is missing: run the earlier B files first.', parent;
        END IF;
    END LOOP;
END $$;

-- 2. The table (definition unchanged from the baseline)
-- Multivalued attribute of EVALUATION
CREATE TABLE evaluation_comment (
    evaluation_id   int          NOT NULL,
    comment_text    varchar(500) NOT NULL,
    CONSTRAINT pk_evaluation_comment PRIMARY KEY (evaluation_id, comment_text),
    CONSTRAINT fk_evaluation_comment_evaluation FOREIGN KEY (evaluation_id)
        REFERENCES evaluation (evaluation_id) ON DELETE CASCADE
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
