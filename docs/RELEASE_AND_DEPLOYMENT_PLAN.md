# Analytics Engineering Warehouse: Release and Deployment Plan

**Release target:** v0.1.0 local PostgreSQL/dbt warehouse; v0.2.0 BI-ready validated mart; v1.0.0 reproducible stakeholder reporting.

## Outcome
A new developer can clone the repository, start PostgreSQL, load synthetic sources, build dbt models, run tests and reproduce the published KPI query. A reviewer can trace every metric from the mart to its fact grain and source row.

## Architecture and grain
Synthetic CSV seeds -> PostgreSQL raw/seed layer -> dbt staging -> conformed dimensions and service-delivery fact -> monthly programme performance mart -> BI. The fact grain is one row per source delivery_id. The mart grain is programme, region and calendar month.

## Milestones and acceptance gates
1. **M0, clean-room setup:** Docker Compose health check, Python/dbt install, profiles configuration and dbt debug from a clean clone.
2. **M1, source controls:** validate seed schema, natural keys, referential integrity, allowed status values and non-negative numeric measures.
3. **M2, dimensional correctness:** inspect fact grain, dimension keys, relationship tests, date coverage and duplicate handling.
4. **M3, dbt build:** run seed, build and docs generation; capture test results and compiled SQL.
5. **M4, reconciliation:** independently calculate completed events, delivered quantity, delivery value and completion rate from the raw records; compare to mart output at every programme/region/month grain.
6. **M5, performance and operations:** measure build duration at documented row volumes; inspect query plans and indexes; document incremental strategy only if justified by volume.
7. **M6, reporting:** connect Power BI to the mart; use the SQL metric dictionary as the single source of truth; validate filters and totals.
8. **M7, release:** second operator reproduces the build; publish architecture, ERD, dbt docs, demo, test report and tagged release.

## Reproduction
```bash
cp .env.example .env
docker compose up -d --wait
python -m pip install -e ".[dev]" "dbt-postgres>=1.8,<2"
cp profiles.yml.example profiles.yml
python scripts/validate_seed_data.py
pytest
dbt --profiles-dir . debug
dbt --profiles-dir . seed --full-refresh
dbt --profiles-dir . build
dbt --profiles-dir . docs generate
```
Use local-only credentials. Never expose PostgreSQL publicly or load identifiable programme/beneficiary records into the public demo.

## Quality gates
Unique/non-null natural keys, foreign-key relationships, accepted status values, non-negative metrics, no orphan facts, date dimension coverage, reconciliation equality and deterministic rebuilds. Include negative tests by injecting a duplicate delivery_id and an invalid status, then prove CI fails.

## Demonstration
A 5-7 minute walkthrough: raw CSV -> source validation -> dbt lineage -> fact/dimension tables -> KPI mart -> independent SQL reconciliation -> BI page. Publish synthetic data, ERD, metric dictionary, compiled model SQL, test report and measured build timings. Clearly disclose row count and hardware.

## Roles
Maintainer: warehouse engineering and release. Product owner: metric definitions and user acceptance. QA: data contracts, tests and reconciliation. Analyst: dashboard validation. Technical writer: runbook, lineage and metric dictionary. A second operator verifies reproducibility.

## Release decision
Do not call the warehouse production-ready until clean-room reproduction, all dbt tests, KPI reconciliation, backup/restore rehearsal, access-control review and BI validation pass.
