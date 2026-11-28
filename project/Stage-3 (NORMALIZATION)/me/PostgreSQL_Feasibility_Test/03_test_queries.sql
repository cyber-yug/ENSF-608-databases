-- PostgreSQL feasibility test: checks for the three-table example.
-- Open in pgAdmin Query Tool connected to transit_feasibility or
-- transit_restore_test.
-- The active statements below only read data and can be run again.
-- Highlight one statement or block at a time to inspect its result.
-- Optional tests that change data are inside comments at the bottom.
-- This file does not claim that a Mac restart has already been tested.

-- 1. Confirm the server version, database, and connected user.
SELECT
    version(),
    current_database(),
    current_user;

-- 2. Check the sample totals.
-- Expected: communities = 2, stops = 2, connections = 3.
SELECT
    current_database() AS database_name,
    (SELECT COUNT(*) FROM public.community) AS communities,
    (SELECT COUNT(*) FROM public.stop) AS stops,
    (SELECT COUNT(*) FROM public.community_route_stop) AS connections;

-- 3. Read each table separately.
SELECT * FROM public.community ORDER BY community_id;
SELECT * FROM public.stop ORDER BY stop_id;
SELECT * FROM public.community_route_stop ORDER BY community_id, stop_id;

-- 4. Join the communities with their stops.
-- Expected rows, in this order:
-- Test Community A | TEST-101 | Test Station
-- Test Community A | TEST-102 | Test Library Stop
-- Test Community B | TEST-101 | Test Station
SELECT
    c.community_name,
    s.stop_code,
    s.stop_name
FROM public.community_route_stop AS crs
JOIN public.community AS c
    ON crs.community_id = c.community_id
JOIN public.stop AS s
    ON crs.stop_id = s.stop_id
ORDER BY c.community_id, s.stop_id;

-- OPTIONAL ERROR TESTS
-- These tests are commented out so running the entire file above only reads data.
-- To repeat an error test, copy ONE statement into another Query Tool tab,
-- remove its surrounding comment markers, and execute it with Auto-commit on.
-- An error is the EXPECTED outcome. Capture each error separately.
-- If a transaction becomes aborted, execute ROLLBACK; separately before retrying.

/*
-- 5. Duplicate community-stop pair.
-- Expected: duplicate key / primary key violation (SQLSTATE 23505).
INSERT INTO public.community_route_stop (community_id, stop_id)
VALUES (1, 101);
*/

/*
-- 6. Community 999 does not exist.
-- Expected: foreign key violation (SQLSTATE 23503).
INSERT INTO public.community_route_stop (community_id, stop_id)
VALUES (999, 101);
*/

/*
-- 7. A community must have a name.
-- Expected: not-null violation (SQLSTATE 23502).
INSERT INTO public.community (community_id, community_name)
VALUES (3, NULL);
*/

-- OPTIONAL INSERT, UPDATE, AND DELETE DEMONSTRATION
-- Copy the whole block below into another Query Tool tab and remove
-- the surrounding comment markers to run it. Assumes community_id 3 is unused.
-- The final ROLLBACK cancels the whole demonstration.
-- Your original two communities remain after this complete block.

/*
BEGIN;

INSERT INTO public.community (community_id, community_name)
VALUES (3, 'Temporary Community')
RETURNING *;

UPDATE public.community
SET community_name = 'Updated Temporary Community'
WHERE community_id = 3
RETURNING *;

DELETE FROM public.community
WHERE community_id = 3
RETURNING *;

ROLLBACK;
*/

-- FINAL PERSISTENCE CHECK
-- Save your open work and restart your Mac.
-- Reconnect to transit_restore_test and run check 2 again.
-- Expected totals remain 2, 2, 3. Record the actual outcome after doing it.
