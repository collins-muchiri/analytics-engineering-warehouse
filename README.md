# Enterprise Analytics Engineering Warehouse

PostgreSQL + dbt project demonstrating how synthetic programme service-delivery records become trusted, tested and reconciled reporting.

**Implementation:** v0.1.0 baseline on `implementation/v0.1.0`. CI is configured to validate the seed data and build the dbt project against PostgreSQL 16. Check the Actions run before treating the build as verified.

## What this demonstrates
- PostgreSQL local warehouse using Docker Compose.
- Synthetic raw source data and referential validation.
- Typed dbt staging models and dimensional marts.
- Explicit fact grain and governed KPI definitions.
- dbt uniqueness, not-null, accepted-value, relationship and custom business-rule tests.
- Monthly programme-performance mart suitable for BI.

## Quickstart
Requirements: Python 3.11+, Docker Compose v2, and dbt-postgres.

```bash
cp .env.example .env
docker compose up -d --wait
python -m pip install -e ".[dev]" "dbt-postgres>=1.8,<2"
cp profiles.yml.example profiles.yml
python scripts/validate_seed_data.py
dbt --profiles-dir . debug
dbt --profiles-dir . seed --full-refresh
dbt --profiles-dir . build
dbt --profiles-dir . docs generate
```

The local database listens at `localhost:5432`. Default credentials are for local development only; do not expose this service or reuse the password in production.

## Example reporting query
```sql
select programme_name, region, year, month, delivery_events,
       completed_events, delivered_quantity, total_delivery_value, completion_rate
from marts.mart_programme_performance
order by year, month, programme_name, region;
```

## Repository map
- `seeds/`: synthetic source records.
- `models/staging/`: source-aligned typed views.
- `models/marts/`: dimensions, fact table and reporting mart.
- `tests/`: dbt singular tests and Python seed validation.
- `docs/`: architecture, metric definitions and results log.

## Verification
```bash
python scripts/validate_seed_data.py
pytest
dbt --profiles-dir . build
```

## Evidence policy
No performance numbers are claimed until measured. See [docs/RESULTS.md](docs/RESULTS.md). All committed records are synthetic and are not official programme statistics.
