-- Q16: Planning proposals with evaluation, population and cost per resident
-- For each proposal, what is its status, best evaluation score, cost, the population
-- it affects, and the cost per resident?
-- Tables: planning_proposal, app_user, evaluation, proposal_community, demographic
--
-- Population and evaluations are added up separately and joined afterwards. Joining
-- both straight to the proposal would count each community once per evaluation, and
-- proposal 2 has two evaluations, so its population would double.
-- Cost and result come from the latest evaluation, since it replaces the older one.
-- Proposals without an evaluation yet (Draft, Submitted) are still listed.

WITH affected AS (
    SELECT pc.proposal_id, sum(d.population_count) AS residents
    FROM public.proposal_community pc
    JOIN public.demographic d ON d.community_id = pc.community_id
    GROUP BY pc.proposal_id
),
eval_stats AS (
    SELECT proposal_id,
           count(*)                 AS evaluations,
           max(accessibility_score) AS best_score
    FROM public.evaluation
    GROUP BY proposal_id
),
latest_eval AS (
    SELECT DISTINCT ON (proposal_id)
           proposal_id, estimated_cost, evaluation_result
    FROM public.evaluation
    ORDER BY proposal_id, evaluation_date DESC, evaluation_id DESC
)
SELECT p.proposal_id,
       p.title,
       p.proposal_type,
       p.proposal_status,
       u.first_name || ' ' || u.last_name                  AS planner,
       coalesce(es.evaluations, 0)                         AS evaluations,
       es.best_score,
       le.evaluation_result                                AS latest_result,
       le.estimated_cost                                   AS latest_cost,
       a.residents                                         AS residents_affected,
       round(le.estimated_cost / nullif(a.residents, 0), 2) AS cost_per_resident
FROM public.planning_proposal p
JOIN public.app_user u      ON u.user_id = p.planner_id
LEFT JOIN affected a        ON a.proposal_id = p.proposal_id
LEFT JOIN eval_stats es     ON es.proposal_id = p.proposal_id
LEFT JOIN latest_eval le    ON le.proposal_id = p.proposal_id
ORDER BY es.best_score DESC NULLS LAST, cost_per_resident, p.proposal_id;
