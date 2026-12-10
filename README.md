# analytics-engineering-warehouse

**Project 2 of the [Data Engineering Portfolio Course](https://github.com/collins-muchiri/data-engineering-portfolio-course)**

Production Cloud Platforms · Analytics Engineering · AI-Powered Evidence Systems

---

## Status

**Week 1 — scaffolding.** This repository is the build home for the analytics engineering project. Architecture, source code, tests, demo and measured results land here as the course progresses. Build weeks 6–10, release at Week 10 (Gate B). See the [course plan](https://github.com/collins-muchiri/data-engineering-portfolio-course/blob/main/COURSE_PLAN.md) for the full specification.

## Overview

Build a PostgreSQL data warehouse that demonstrates how raw operational data becomes trusted reporting through dimensional modelling, dbt transformations, data-quality controls, historical handling and governed business metrics.

**Business problem.** The same programme-performance domain as the rest of the portfolio: raw service-delivery and indicator data must become governed, testable, reconciled business metrics that decision-makers can trust.

## Architecture

```
Sources (synthetic programme, activity, service-delivery and finance records)
   |  Python ingestion with audit metadata
   v
PostgreSQL raw layer (source-faithful, audited loads)
   v
dbt staging (typed, renamed, 1:1 with sources)
   v
dbt intermediate (business logic, reusable joins)
   v
dbt marts (star schema: facts + dimensions)
   v
Power BI Desktop / SQL-connected BI client
   — at least five measures reconciled to SQL control queries

CI: GitHub Actions — pytest + dbt build/test on every push
Docs: dbt documentation and lineage graph published with the release
```

## Technology stack

| Layer | Choice |
|---|---|
| Warehouse | PostgreSQL (Docker Compose, fully local) |
| Ingestion | Python |
| Transformation | dbt Core (dbt-postgres) |
| Testing | pytest, dbt tests (generic + singular) |
| CI | GitHub Actions |
| BI | Power BI Desktop or another SQL-connected BI client |

## Warehouse layers and dimensional model

**Layers:** raw → staging → intermediate → marts.

**Facts** (each with an explicitly stated grain):
- service-delivery events
- indicator observations

**Dimensions:** date, geography, programme, indicator, partner.

Surrogate keys with documented natural keys; incremental models and snapshots where their semantics are appropriate; historical-change behaviour demonstrated.

## Data-quality framework

- dbt tests: uniqueness, not-null, relationships, accepted values, ranges, freshness, timeliness.
- Custom business-rule tests.
- Source-to-warehouse reconciliation: row counts and control values.
- **Deliberate failure demonstration:** controlled bad records introduced and proven to be caught by each test — the raw-to-trusted story must show the guardrails working.

## Build milestones

- **M1 — Requirements:** business questions and dashboard requirements; precise KPI definitions with acceptance examples.
- **M2 — Model design:** grain statements; star schema and ERD; every model column mapped to a source field and transformation.
- **M3 — Raw layer:** source data loaded into raw PostgreSQL tables with audit metadata.
- **M4 — dbt build:** staging and intermediate models; facts, dimensions and reporting marts.
- **M5 — Quality and history:** dbt tests; snapshots or incremental models where needed; failure demonstrations.
- **M6 — Reporting and release:** business reports; at least five measures reconciled to SQL; dbt documentation, lineage walkthrough and handover runbook.

## Acceptance criteria

- [ ] Repeatable local environment (Docker Compose up produces a working warehouse).
- [ ] Documented grain and metric definitions.
- [ ] Detectable data-quality failures (controlled bad records caught by tests).
- [ ] Correct historical behaviour (snapshot/incremental demonstration).
- [ ] Dashboard metrics reconciled to SQL control queries (at least five measures).
- [ ] Readable dbt lineage and published documentation.

## Deliverables for publication

- [ ] **Architecture** — `docs/ARCHITECTURE.md` with ERD, layer diagram and rationale.
- [ ] **Source code** — dbt project, ingestion scripts, SQL control queries; tagged releases from v0.1.0.
- [ ] **Reproduction instructions** — `docker compose up` to a working warehouse from a clean machine.
- [ ] **Automated tests** — pytest suites and dbt tests in GitHub Actions CI.
- [ ] **Short demonstration** — screenshots of the lineage graph, failing-test demo and reconciled dashboard.
- [ ] **Honest performance results** — `docs/RESULTS.md`: measured build/test outcomes, reconciliation evidence, known limitations.

## Metric governance

Every KPI has exactly one owner definition in code (dbt model + metric dictionary). Dashboard measures are never redefined in the BI layer; they are reconciled to SQL control queries.

## Related

- Course hub: [data-engineering-portfolio-course](https://github.com/collins-muchiri/data-engineering-portfolio-course)
- Sister projects: [cloud-data-platform](https://github.com/collins-muchiri/cloud-data-platform), [ai-evidence-platform](https://github.com/collins-muchiri/ai-evidence-platform)
