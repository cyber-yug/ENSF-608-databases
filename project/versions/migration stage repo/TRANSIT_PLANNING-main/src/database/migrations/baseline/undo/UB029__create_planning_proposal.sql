-- Undo file: UB029 of 034    Reverses: B029__create_planning_proposal.sql    Date: 2026-11-12
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Purpose: Remove table public.planning_proposal again while a baseline build is in progress.
--
-- WARNING: DESTRUCTIVE. DROP TABLE removes the table and everything defined on it.
--          The only way back is to run B029 again.
-- Run on : your own local or test database only, in REVERSE order (UB034 first, UB001 last).
--          Never on the shared Neon database. Never run it "to see what happens".
BEGIN;

-- 1. Guards: refuse in every situation where dropping would lose something
DO $$
DECLARE
    n bigint;
BEGIN
    IF current_database() <> 'neondb' THEN
        RAISE EXCEPTION 'Wrong database: connect to neondb (currently connected to %).', current_database();
    END IF;
    IF to_regclass('meta.schema_history') IS NOT NULL THEN
        IF (SELECT type FROM meta.schema_history WHERE version = 1 AND success
            ORDER BY installed_rank DESC LIMIT 1) = 'BASELINE' THEN
            RAISE EXCEPTION 'The baseline (version 1) is recorded as applied. Undo files only work during a baseline build, before B999.';
        END IF;
    END IF;
    IF to_regclass('public.planning_proposal') IS NULL THEN
        RAISE EXCEPTION 'Table planning_proposal does not exist; UB029 has nothing to undo.';
    END IF;
    SELECT count(*) INTO n FROM public.planning_proposal;
    IF n > 0 THEN
        RAISE EXCEPTION 'Table planning_proposal holds % row(s). This undo refuses to drop a table that has data.', n;
    END IF;
END $$;

-- 2. The undo. No CASCADE on purpose: if another table or view still depends on
--    this one, PostgreSQL stops with an error. Undo that object first.
DROP TABLE public.planning_proposal;

-- 3. No log row: the B files do not write one either (see README.md).
COMMIT;
