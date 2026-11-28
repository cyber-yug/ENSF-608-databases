-- Test T04: PostGIS distance check                             Date: 2026-11-12
-- Author : ENSF 608 Group 12 (written by Yug Patel)
-- Updated: 2026-11-24, works before and after version 4 (community_stop rename).
-- Purpose: The 34 tables do not use any PostGIS data type: locations are stored as plain
--          latitude and longitude numbers. PostGIS is only needed to CALCULATE distances
--          from those numbers, for example for the derived attribute walking_distance.
--          This test checks that such a calculation works where PostGIS is installed.
-- Safe   : READ-ONLY. May be run on any database, including the shared Neon database.
-- Result : read the MESSAGES tab. Each line starts with PASS, FAIL or SKIPPED.
--          SKIPPED means PostGIS is not installed in this database (normal on a laptop).
-- Status : NOT EXECUTED by the author. The local test server has no PostGIS, so this file
--          has only been run there, where it reports SKIPPED. Run it on Neon to get a result.
DO $$
DECLARE
    metres numeric;
    pairs  bigint;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'postgis') THEN
        RAISE NOTICE 'SKIPPED  PostGIS is not installed in database %; nothing was tested.', current_database();
        RETURN;
    END IF;

    -- G01: two points on the same longitude, 0.009 degrees of latitude apart, are about 1 km apart.
    -- ST_MakePoint takes (longitude, latitude), in that order. 4326 is the code for GPS coordinates.
    -- EXECUTE is used so this file still loads in a database without PostGIS.
    EXECUTE $q$
        SELECT round(ST_DistanceSphere(
                   ST_SetSRID(ST_MakePoint(-114.0719, 51.0447), 4326),
                   ST_SetSRID(ST_MakePoint(-114.0719, 51.0537), 4326))::numeric)
    $q$ INTO metres;
    IF metres BETWEEN 990 AND 1010 THEN
        RAISE NOTICE 'PASS  G01 distance between two fixed points is about 1000 m (got % m)', metres;
    ELSE
        RAISE NOTICE 'FAIL  G01 expected about 1000 m, got % m', metres;
    END IF;

    -- G02: the same function works on the latitude/longitude columns of community and stop.
    -- It counts community-stop pairs within 500 m; any number (even 0) means the query ran.
    -- The link table is community_stop from version 4 on, community_route_stop before it.
    EXECUTE format($q$
        SELECT count(*)
        FROM community c
        JOIN %s cs ON cs.community_id = c.community_id
        JOIN stop s ON s.stop_id = cs.stop_id
        WHERE ST_DistanceSphere(
                  ST_SetSRID(ST_MakePoint(c.longitude::float8, c.latitude::float8), 4326),
                  ST_SetSRID(ST_MakePoint(s.longitude::float8, s.latitude::float8), 4326)) <= 500
    $q$, coalesce(to_regclass('public.community_stop'), to_regclass('public.community_route_stop'))) INTO pairs;
    RAISE NOTICE 'PASS  G02 distance query over community and stop ran (% pair(s) within 500 m)', pairs;
END $$;
