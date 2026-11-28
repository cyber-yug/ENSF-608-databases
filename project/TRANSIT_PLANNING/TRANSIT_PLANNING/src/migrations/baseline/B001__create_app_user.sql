-- Baseline file: B001 of 034    Table: public.app_user    Date: 2026-11-12
-- Author : ENSF 608 Group 12. Table definition copied unchanged from
--          schema/baseline_from_sqlserver.sql; split into one file per table by Yug Patel.
-- Purpose: Every person who uses the system (supertype of employee and rider).
-- Needs  : nothing (no parent tables)
-- Undo   : undo/UB001__create_app_user.sql
-- Run on : an empty local or test database named neondb, after the earlier B files.
--          Do NOT run on the shared Neon database: its tables already exist and the
--          guard below will stop the script.
BEGIN;

-- 1. Guards: stop before anything is changed if this is the wrong place or the wrong order
DO $$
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
    IF to_regclass('public.app_user') IS NOT NULL THEN
        RAISE EXCEPTION 'Table app_user already exists; B001 has nothing to do.';
    END IF;
END $$;

-- 2. The table (definition unchanged from the baseline)
CREATE TABLE app_user (
    user_id         int GENERATED ALWAYS AS IDENTITY,
    first_name      varchar(50)  NOT NULL,
    last_name       varchar(50)  NOT NULL,
    email           varchar(100) NOT NULL,
    phone           varchar(20)  NULL,
    registered_at   timestamp(0) NOT NULL DEFAULT localtimestamp(0),
    password_hash   varchar(255) NOT NULL,
    CONSTRAINT pk_app_user PRIMARY KEY (user_id),
    CONSTRAINT uq_app_user_email UNIQUE (email),
    CONSTRAINT ck_app_user_email CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT ck_app_user_registered_not_future CHECK (registered_at <= localtimestamp(0))      -- V004
);

-- 3. No log row is written here. The 34 B files together are version 1, and that one
--    row is written by B999__record_baseline.sql after all 34 tables exist.
COMMIT;
