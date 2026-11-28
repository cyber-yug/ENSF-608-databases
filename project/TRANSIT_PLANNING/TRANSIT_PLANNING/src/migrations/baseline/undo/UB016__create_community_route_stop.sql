-- Undo file: UB016 of 034    Reverses: B016__create_community_route_stop.sql    Date: 2026-11-12
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Purpose: Remove table public.community_route_stop again while a baseline build is in progress.
--
-- WARNING: DESTRUCTIVE. DROP TABLE removes the table and everything defined on it.
--          The only way back is to run B016 again.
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
    IF to_regclass('public.community_route_stop') IS NULL THEN
        RAISE EXCEPTION 'Table community_route_stop does not exist; UB016 has nothing to undo.';
    END IF;
    SELECT count(*) INTO n FROM public.community_route_stop;
    IF n > 0 THEN
        RAISE EXCEPTION 'Table community_route_stop holds % row(s). This undo refuses to drop a table that has data.', n;
    END IF;
END $$;

-- 2. The undo. No CASCADE on purpose: if another table or view still depends on
--    this one, PostgreSQL stops with an error. Undo that object first.
DROP TABLE public.community_route_stop;

-- 3. No log row: the B files do not write one either (see README.md).
COMMIT;
