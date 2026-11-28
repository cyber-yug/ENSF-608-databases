-- Version: 4 (undo)   Author: ENSF 608 Group 12   Date: 2026-11-21
-- Purpose: Restore the previous names and nullable definitions from V004.
-- Objects: public.community_stop, public.proposal_stop, public.community,
--          public.evaluation, public.provider, public.vehicle, public.rider, public.stop
-- Undo of: V004__correct_names_and_nullability.sql
-- Note   : This restores schema only; it does not alter row values.
BEGIN;

SELECT meta.start_migration(4, 'U004__correct_names_and_nullability.sql', 'UNDO');

ALTER TABLE public.evaluation
    ALTER COLUMN accessibility_score DROP NOT NULL,
    ALTER COLUMN estimated_cost DROP NOT NULL,
    ALTER COLUMN evaluation_result DROP NOT NULL;
ALTER TABLE public.provider
    ALTER COLUMN contact_email DROP NOT NULL,
    ALTER COLUMN street DROP NOT NULL,
    ALTER COLUMN postal_code DROP NOT NULL;
ALTER TABLE public.vehicle
    ALTER COLUMN model_year DROP NOT NULL,
    ALTER COLUMN fuel_type DROP NOT NULL;
ALTER TABLE public.rider ALTER COLUMN display_name DROP NOT NULL;
ALTER TABLE public.stop ALTER COLUMN stop_type DROP NOT NULL;

ALTER TABLE public.community RENAME CONSTRAINT ck_community_area_m2 TO ck_community_area;
ALTER TABLE public.community RENAME COLUMN area_m2 TO area;

ALTER TABLE public.proposal_stop RENAME CONSTRAINT fk_proposal_stop_stop TO fk_proposal_route_stop_stop;
ALTER TABLE public.proposal_stop RENAME CONSTRAINT fk_proposal_stop_planning_proposal TO fk_proposal_route_stop_planning_proposal;
ALTER TABLE public.proposal_stop RENAME CONSTRAINT pk_proposal_stop TO pk_proposal_route_stop;
ALTER TABLE public.proposal_stop RENAME TO proposal_route_stop;

ALTER TABLE public.community_stop RENAME CONSTRAINT fk_community_stop_stop TO fk_community_route_stop_stop;
ALTER TABLE public.community_stop RENAME CONSTRAINT fk_community_stop_community TO fk_community_route_stop_community;
ALTER TABLE public.community_stop RENAME CONSTRAINT pk_community_stop TO pk_community_route_stop;
ALTER TABLE public.community_stop RENAME TO community_route_stop;

SELECT meta.finish_migration(4, 'U004__correct_names_and_nullability.sql',
       'Undo: restored prior table/column names and nullable definitions',
       'public.community_route_stop, public.proposal_route_stop, public.community, public.evaluation, public.provider, public.vehicle, public.rider, public.stop',
       NULL, 'UNDO');

COMMIT;

SELECT version_label, type, executed_by, executed_at, description, filename, version_in_force
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
