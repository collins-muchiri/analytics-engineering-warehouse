# Project 2 — analytics-engineering-warehouse: Completion Plan

**Build window:** Weeks 6–10 · **Release:** Week 10 (Gate B) · **Prerequisite action:** none — start immediately.

Companion file: `CODE_IMPLEMENTATION_GUIDE.md` on this branch contains the full file-by-file code for every task below.

## Task list

| # | Task | Week | Effort | Ends with |
|---|---|---|---|---|
| P2-1 | Merge PR #1 and tag v0.1.0 | 6 (day 1) | 0.5 h | v0.1.0 on `main`, CI green |
| P2-2 | Second fact: indicator observations + `dim_indicator` | 6–7 | 6 h | New seed, staging model, `fct_indicator_observations` in dbt lineage |
| P2-3 | Historical handling: snapshot + demonstration | 7–8 | 5 h | `snap_partners` snapshot, recorded before/after evidence |
| P2-4 | Singular reconciliation tests + custom generic test | 8 | 5 h | `tests/` SQL tests pass in CI |
| P2-5 | Deliberate failure demonstration | 8–9 | 4 h | `docs/FAILURE_DEMO.md` with captured failing-test output |
| P2-6 | Five-measure SQL reconciliation | 9 | 4 h | `analysis/control_queries.sql`, reconciliation evidence in `docs/RESULTS.md` |
| P2-7 | Power BI Desktop connection + screenshots | 10 | 4 h | Dashboard measures matching SQL control queries |
| P2-8 | Results, lineage demo, release v0.2.0 and Gate B | 10 | 4 h | Tagged v0.2.0, `docs/RESULTS.md` filled, Gate B self-assessment passed |

## Detailed steps

### P2-1 — Merge PR #1 and tag v0.1.0 (Week 6, day 1)

1. Open [PR #1](https://github.com/collins-muchiri/analytics-engineering-warehouse/pull/1). Confirm the latest CI run on the PR is green (seed validation → pytest → dbt debug → seed → build → docs generate).
2. Merge with **Squash and merge** (title: `Build v0.1.0 analytics engineering warehouse (#1)`), then delete `implementation/v0.1.0`.
3. Verify locally from a clean clone: `docker compose up -d --wait`, `python scripts/validate_seed_data.py`, `pytest`, `dbt seed --full-refresh`, `dbt build` — all green.
4. Tag the release: `git tag -a v0.1.0 -m "v0.1.0 local PostgreSQL/dbt warehouse baseline"` and push the tag. Publish a GitHub Release from the tag with the six-artifact contract status.
5. Enable branch protection on `main` (require PR + passing CI before merge) — future work always goes through PRs.

### P2-2 — Second fact: indicator observations (Weeks 6–7)

1. Add `seeds/indicators.csv` (`indicator_code`, `indicator_name`, `unit_of_measure`, `target_value`) and `seeds/indicator_observations.csv` (`observation_id`, `indicator_code`, `geography_code`, `observed_date`, `observed_value`). Keep the same synthetic-data policy.
2. Extend `scripts/validate_seed_data.py` with the same checks for the new seed (unique `observation_id`, referential codes, ISO date, numeric value).
3. Add `models/staging/stg_indicators.sql` and `stg_indicator_observations.sql` (typed, trimmed, 1:1 with source — copy the patterns from the existing staging models).
4. Add `models/marts/dim_indicator.sql` (md5 surrogate key over `indicator_code`, same pattern as `dim_programme`) and `models/marts/fct_indicator_observations.sql` (grain: one row per `observation_id`; joins `dim_indicator`, `dim_geography`, `dim_date`).
5. Extend `models/schema.yml` with the same generic-test set (unique/not-null keys, accepted values where applicable, relationships on fact keys).
6. Run `dbt build` and confirm the lineage graph now shows both facts. Merge via PR `feature/indicator-fact`.

### P2-3 — Historical handling: snapshot (Weeks 7–8)

1. Create `snapshots/snap_partners.sql`: dbt snapshot of `stg_partners` with `check` strategy on `partner_name`, `partner_type`; `unique_key = partner_code`; `dbt_valid_to`/`updated_at` metadata columns.
2. Demonstrate change: run `dbt snapshot`, edit `seeds/partners.csv` (change `ORG-03` partner_type from `local_ngo` to `government`), `dbt seed --full-refresh && dbt snapshot` again, query the snapshot table and capture both versions with validity windows.
3. Record the before/after query output into `docs/RESULTS.md` (section: historical behaviour) — this is the acceptance-criteria evidence. Merge via PR `feature/partner-snapshot`.

### P2-4 — Singular reconciliation tests + custom test (Week 8)

1. Add `tests/assert_mart_matches_fact.sql`: recompute `delivery_events`, `completed_events`, `delivered_quantity`, `total_delivery_value`, `completion_rate` directly from `fct_service_delivery` joined to dimensions, full-outer-join against `mart_programme_performance` on programme/region/month, and `select` every row where any measure differs. The test passes when it returns zero rows.
2. Add `tests/assert_no_orphan_facts.sql`: any fact row whose dimension join did not resolve is returned.
3. Add a custom generic test `macros/test_non_negative.sql` and apply it to `quantity`, `unit_cost`, `observed_value`.
4. Add a pytest integration test `tests/test_dbt_build.py` (optional but recommended) that runs `dbt build` against the Docker Postgres and asserts exit code 0, so Python CI and dbt CI share one gate. Merge via PR `feature/singular-tests`.

### P2-5 — Deliberate failure demonstration (Weeks 8–9)

1. Add `scripts/inject_bad_records.py`: copies the seed CSVs to a temp profile, injects (a) a duplicate `delivery_id`, (b) an invalid `status`, (c) an unknown `programme_code`, (d) a negative `quantity`, runs the pipeline, and prints which test catches each defect.
2. Run it once, capture the failing `dbt test` output, and store it in `docs/FAILURE_DEMO.md` with an explanation of which guardrail caught which defect. Reset the seeds afterwards (`git checkout seeds/`) — the failing run is evidence, not the committed state.
3. Note the demo (as the release plan already specifies) in the PR description. Merge via PR `feature/failure-demo`.

### P2-6 — Five-measure SQL reconciliation (Week 9)

1. Write `analysis/control_queries.sql`: five standalone SQL statements computing the metric-dictionary measures (delivery events, completed events, delivered quantity, delivery value, completion rate) **from `stg_service_delivery` only**, plus the equivalent queries against the mart.
2. Execute both sets (psql or dbt), diff the outputs, and store the evidence tables in `docs/RESULTS.md` under "KPI reconciliation" with the actual command used. All five must match exactly. Merge via PR `feature/reconciliation`.

### P2-7 — Power BI Desktop (Week 10)

1. Connect Power BI Desktop to `localhost:5432`, import `mart_programme_performance` and `fct_service_delivery` (Import mode).
2. Build the five measures **only as thin DAX wrappers over the mart columns** (e.g. `Completion Rate = SUM(mart[completed_events]) / SUM(mart[delivery_events])` aggregated at mart grain) — never redefine business logic in DAX.
3. Build one report page (completion rate by region over months, delivery value by programme), screenshot it, and save screenshots under `docs/demo/`.
4. Compare each dashboard measure against the SQL control query at the same filter and record the match in `docs/RESULTS.md`. Merge via PR `feature/power-bi`.

### P2-8 — Results and release (Week 10)

1. Fill every pending row in `docs/RESULTS.md` with measured values and the exact commands/hardware used (per the honest-results policy).
2. Capture dbt lineage screenshot into `docs/demo/lineage.png`.
3. Self-assess Gate B against SYLLABUS.md (grain defence, DAG explanation, failing-data demo, incremental-vs-snapshot decision, KPI reconciliation) and record it in `engineering-notes.md`.
4. Tag v0.2.0, publish the release, update the README status line. Project 2 released one week early; carry the spare time into Project 1's design weeks.

## PR discipline (applies to every task)

One task = one branch `feature/<task>` = one PR. PR description states what changed, how to verify, and which acceptance criterion it serves. CI must be green before merge. Squash-merge with the task ID in the title. No direct pushes to `main` (branch protection from P2-1).
