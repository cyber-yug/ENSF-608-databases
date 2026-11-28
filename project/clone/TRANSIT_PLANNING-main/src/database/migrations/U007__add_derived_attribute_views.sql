-- Version: 7 (undo)   Author: Fernando Javier Rios Lucia   Date: 2026-11-27
-- Purpose: Reverse V007__add_derived_attribute_views.sql
-- Objects: public.v_community, public.v_transport_mode, public.v_stop, public.v_vehicle,
--          public.v_route, public.v_community_stop, public.v_planning_proposal
--
-- WARNING: Nothing is lost. A view stores no data. The PostGIS extension is kept, because
--          Q01 and Q02 use it too.
-- Note   : Run the WHOLE file, from BEGIN to COMMIT, with NO text selected in pgAdmin.
BEGIN;

-- 1. Start: stops if version 7 is not applied, or if a later version is still applied
SELECT meta.start_migration(7, 'U007__add_derived_attribute_views.sql', 'UNDO');

-- 2. The undo, in reverse order. No CASCADE: if another object uses a view, this stops.
DROP VIEW public.v_planning_proposal;
DROP VIEW public.v_community_stop;
DROP VIEW public.v_route;
DROP VIEW public.v_vehicle;
DROP VIEW public.v_stop;
DROP VIEW public.v_transport_mode;
DROP VIEW public.v_community;

-- 3. Finish: writes one row of type UNDO
SELECT meta.finish_migration(7, 'U007__add_derived_attribute_views.sql',
       'Undo: removed the 7 derived attribute views',
       'public.v_community, public.v_transport_mode, public.v_stop, public.v_vehicle, public.v_route, public.v_community_stop, public.v_planning_proposal',
       NULL, 'UNDO');

COMMIT;

-- 4. Read-only: the newest rows of the log
SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
