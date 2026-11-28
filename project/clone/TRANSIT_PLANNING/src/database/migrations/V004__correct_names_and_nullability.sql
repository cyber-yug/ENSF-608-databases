-- Version: 4   Author: ENSF 608 Group 12   Date: 2026-11-21
-- Purpose: Correct community/proposal stop table names, community area naming,
--          and required-column nullability from the mid-check review.
-- Objects: public.community_route_stop, public.community_stop,
--          public.proposal_route_stop, public.proposal_stop, public.community,
--          public.evaluation, public.provider, public.vehicle, public.rider, public.stop
-- Undo   : U004__correct_names_and_nullability.sql
-- Note   : Run the WHOLE file in pgAdmin. This file stops if any target column
--          contains NULL, so populate those values before applying it.
BEGIN;

SELECT meta.start_migration(4, 'V004__correct_names_and_nullability.sql');

-- Do not tighten nullability until the existing rows have been reviewed/populated.
DO $$
DECLARE
    columns_with_nulls text;
BEGIN
    SELECT string_agg(target, ', ' ORDER BY target)
      INTO columns_with_nulls
    FROM (
        SELECT 'evaluation.accessibility_score' AS target WHERE EXISTS
            (SELECT 1 FROM public.evaluation WHERE accessibility_score IS NULL)
        UNION ALL SELECT 'evaluation.estimated_cost' WHERE EXISTS
            (SELECT 1 FROM public.evaluation WHERE estimated_cost IS NULL)
        UNION ALL SELECT 'evaluation.evaluation_result' WHERE EXISTS
            (SELECT 1 FROM public.evaluation WHERE evaluation_result IS NULL)
        UNION ALL SELECT 'provider.contact_email' WHERE EXISTS
            (SELECT 1 FROM public.provider WHERE contact_email IS NULL)
        UNION ALL SELECT 'provider.street' WHERE EXISTS
            (SELECT 1 FROM public.provider WHERE street IS NULL)
        UNION ALL SELECT 'provider.postal_code' WHERE EXISTS
            (SELECT 1 FROM public.provider WHERE postal_code IS NULL)
        UNION ALL SELECT 'vehicle.model_year' WHERE EXISTS
            (SELECT 1 FROM public.vehicle WHERE model_year IS NULL)
        UNION ALL SELECT 'vehicle.fuel_type' WHERE EXISTS
            (SELECT 1 FROM public.vehicle WHERE fuel_type IS NULL)
        UNION ALL SELECT 'rider.display_name' WHERE EXISTS
            (SELECT 1 FROM public.rider WHERE display_name IS NULL)
        UNION ALL SELECT 'stop.stop_type' WHERE EXISTS
            (SELECT 1 FROM public.stop WHERE stop_type IS NULL)
    ) AS missing_values;

    IF columns_with_nulls IS NOT NULL THEN
        RAISE EXCEPTION 'V004 stopped: populate NULL values in these columns first: %', columns_with_nulls;
    END IF;
END $$;

-- Rename tables and their primary/foreign-key constraints to match the corrected names.
ALTER TABLE public.community_route_stop RENAME TO community_stop;
ALTER TABLE public.community_stop RENAME CONSTRAINT pk_community_route_stop TO pk_community_stop;
ALTER TABLE public.community_stop RENAME CONSTRAINT fk_community_route_stop_community TO fk_community_stop_community;
ALTER TABLE public.community_stop RENAME CONSTRAINT fk_community_route_stop_stop TO fk_community_stop_stop;

ALTER TABLE public.proposal_route_stop RENAME TO proposal_stop;
ALTER TABLE public.proposal_stop RENAME CONSTRAINT pk_proposal_route_stop TO pk_proposal_stop;
ALTER TABLE public.proposal_stop RENAME CONSTRAINT fk_proposal_route_stop_planning_proposal TO fk_proposal_stop_planning_proposal;
ALTER TABLE public.proposal_stop RENAME CONSTRAINT fk_proposal_route_stop_stop TO fk_proposal_stop_stop;

ALTER TABLE public.community RENAME COLUMN area TO area_m2;
ALTER TABLE public.community RENAME CONSTRAINT ck_community_area TO ck_community_area_m2;

-- Required by the reviewed logical model.
ALTER TABLE public.evaluation
    ALTER COLUMN accessibility_score SET NOT NULL,
    ALTER COLUMN estimated_cost SET NOT NULL,
    ALTER COLUMN evaluation_result SET NOT NULL;
ALTER TABLE public.provider
    ALTER COLUMN contact_email SET NOT NULL,
    ALTER COLUMN street SET NOT NULL,
    ALTER COLUMN postal_code SET NOT NULL;
ALTER TABLE public.vehicle
    ALTER COLUMN model_year SET NOT NULL,
    ALTER COLUMN fuel_type SET NOT NULL;
ALTER TABLE public.rider ALTER COLUMN display_name SET NOT NULL;
ALTER TABLE public.stop ALTER COLUMN stop_type SET NOT NULL;

SELECT meta.finish_migration(4, 'V004__correct_names_and_nullability.sql',
       'Renamed community/proposal stop tables and community.area; enforced reviewed NOT NULL columns',
       'public.community_stop, public.proposal_stop, public.community, public.evaluation, public.provider, public.vehicle, public.rider, public.stop');

COMMIT;

-- Read-only: confirm the newest migration record.
SELECT version_label, type, executed_by, executed_at, description, filename, affected_objects
FROM meta.v_migration_history
ORDER BY installed_rank DESC
LIMIT 5;
