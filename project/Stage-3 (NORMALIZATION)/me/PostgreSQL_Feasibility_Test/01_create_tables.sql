-- PostgreSQL feasibility test: create the three sample tables.
-- This is a small demonstration based on the transit project diagram.
-- Run in an EMPTY test database, then run 02_sample_data.sql.
-- Your existing transit_feasibility and transit_restore_test databases
-- already contain these tables; open this file there for reference only.
-- IDs are entered manually to make the first test easy to follow.

BEGIN;

CREATE TABLE public.community (
    community_id INTEGER PRIMARY KEY,
    community_name VARCHAR(100) NOT NULL
);

CREATE TABLE public.stop (
    stop_id INTEGER PRIMARY KEY,
    stop_code VARCHAR(30) NOT NULL UNIQUE,
    stop_name VARCHAR(100) NOT NULL
);

CREATE TABLE public.community_route_stop (
    community_id INTEGER NOT NULL,
    stop_id INTEGER NOT NULL,

    PRIMARY KEY (community_id, stop_id),

    FOREIGN KEY (community_id)
        REFERENCES public.community (community_id),

    FOREIGN KEY (stop_id)
        REFERENCES public.stop (stop_id)
);

COMMIT;

-- Expected: three tables under Schemas > public > Tables.
-- PRIMARY KEY prevents duplicate IDs or duplicate community-stop pairs.
-- FOREIGN KEY requires a referenced community or stop to exist.
-- NOT NULL requires a value; UNIQUE prevents a repeated stop code.
