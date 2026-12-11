# analytics-engineering-warehouse — Code Implementation Guide (v0.1.0 → v0.2.0 scope)

Applies **after** P2-1 (merge PR #1, tag v0.1.0). Every file below is complete and consistent with the patterns already merged in PR #1 (md5 surrogate keys, dbt seeds, custom `generate_schema_name` macro, `staging`/`marts` schemas). Work each section as its own `feature/*` branch and PR, as specified in `COMPLETION_PLAN.md`.

## A1 — Second fact: indicator observations (PR `feature/indicator-fact`)

### `seeds/indicators.csv` (new)

```csv
indicator_code,indicator_name,unit_of_measure,target_value
IND-01,Children reached with nutrition services,children,5000
IND-02,Households receiving cash transfers,households,1200
IND-03,Community health workers trained,workers,300
```

### `seeds/indicator_observations.csv` (new)

```csv
observation_id,indicator_code,geography_code,observed_date,observed_value
OBS-0001,IND-01,KE-NAI,2026-01-15,410
OBS-0002,IND-01,KE-NAK,2026-01-18,255
OBS-0003,IND-02,KE-KSM,2026-01-22,95
OBS-0004,IND-03,KE-NAI,2026-02-05,28
OBS-0005,IND-01,KE-NAI,2026-02-15,452
OBS-0006,IND-02,KE-NAK,2026-02-20,110
```

### `models/staging/stg_indicators.sql` (new)

```sql
select
    trim(indicator_code) as indicator_code,
    trim(indicator_name) as indicator_name,
    trim(unit_of_measure) as unit_of_measure,
    cast(target_value as numeric(14, 2)) as target_value
from {{ source('portfolio_raw', 'indicators') }}
```

### `models/staging/stg_indicator_observations.sql` (new)

```sql
select
    trim(observation_id) as observation_id,
    trim(indicator_code) as indicator_code,
    trim(geography_code) as geography_code,
    cast(observed_date as date) as observed_date,
    cast(observed_value as numeric(14, 2)) as observed_value
from {{ source('portfolio_raw', 'indicator_observations') }}
```

### `models/marts/dim_indicator.sql` (new)

```sql
select
    md5(indicator_code) as indicator_key,
    indicator_code,
    indicator_name,
    unit_of_measure,
    target_value
from {{ ref('stg_indicators') }}
```

### `models/marts/fct_indicator_observations.sql` (new)

```sql
-- Grain: one row per source observation_id.
select
    md5(o.observation_id) as indicator_observation_key,
    o.observation_id,
    i.indicator_key,
    g.geography_key,
    d.date_key,
    o.observed_value,
    i.target_value,
    (o.observed_value >= i.target_value) as meets_target
from {{ ref('stg_indicator_observations') }} o
join {{ ref('dim_indicator') }} i on i.indicator_code = o.indicator_code
join {{ ref('dim_geography') }} g on g.geography_code = o.geography_code
join {{ ref('dim_date') }} d on d.date_day = o.observed_date
```

### `models/sources.yml` (replace)

```yaml
version: 2

sources:
  - name: portfolio_raw
    description: Synthetic programme service records used for this portfolio.
    schema: "{{ target.schema }}"
    tables:
      - name: service_delivery
      - name: programmes
      - name: geographies
      - name: partners
      - name: indicators
      - name: indicator_observations
```

### `models/schema.yml` (append under `models:`)

```yaml
  - name: stg_indicator_observations
    columns:
      - name: observation_id
        tests: [not_null, unique]
      - name: observed_value
        tests:
          - not_null
          - non_negative
  - name: dim_indicator
    columns:
      - name: indicator_key
        tests: [not_null, unique]
      - name: indicator_code
        tests: [not_null, unique]
  - name: fct_indicator_observations
    columns:
      - name: indicator_observation_key
        tests: [not_null, unique]
      - name: indicator_key
        tests:
          - relationships:
              to: ref('dim_indicator')
              field: indicator_key
      - name: geography_key
        tests:
          - relationships:
              to: ref('dim_geography')
              field: geography_key
      - name: date_key
        tests:
          - relationships:
              to: ref('dim_date')
              field: date_key
```

### `scripts/validate_seed_data.py` (extend — add inside `validate()` before `return errors`)

```python
    indicators = {r["indicator_code"] for r in read_csv("indicators.csv")}
    seen_observations: set[str] = set()
    for line, row in enumerate(read_csv("indicator_observations.csv"), start=2):
        key = row["observation_id"]
        if key in seen_observations:
            errors.append(f"line {line}: duplicate observation_id {key}")
        seen_observations.add(key)
        if row["indicator_code"] not in indicators:
            errors.append(f"line {line}: unknown indicator {row['indicator_code']}")
        if row["geography_code"] not in geographies:
            errors.append(f"line {line}: unknown geography {row['geography_code']}")
        try:
            float(row["observed_value"])
        except ValueError:
            errors.append(f"line {line}: observed_value must be numeric")
        try:
            date.fromisoformat(row["observed_date"])
        except ValueError:
            errors.append(f"line {line}: observed_date must be ISO YYYY-MM-DD")
```

(Commit both new seeds in the same PR so seed validation is always total.)

### `macros/test_non_negative.sql` (new — required by the schema above)

```sql
{% test non_negative(model, column_name) %}

select
    *
from {{ model }}
where {{ column_name }} < 0

{% endtest %}
```

Also apply `non_negative` to the existing fact: in `models/schema.yml` under `fct_service_delivery` add `tests: [not_null, non_negative]` on `quantity` and `unit_cost`.

## A2 — Historical handling: snapshot (PR `feature/partner-snapshot`)

### `snapshots/snap_partners.sql` (new)

```sql
{% snapshot snap_partners %}

{{
    config(
        target_schema = 'snapshots',
        unique_key = 'partner_code',
        strategy = 'check',
        check_cols = ['partner_name', 'partner_type'],
        invalidate_hard_deletes = True
    )
}}

select
    partner_code,
    partner_name,
    partner_type
from {{ ref('stg_partners') }}

{% endsnapshot %}
```

### Demonstration procedure (run locally; capture output into `docs/RESULTS.md`)

```bash
dbt snapshot                                  # first run: ORG-03 partner_type = local_ngo
psql "$DATABASE_URL" -c "select partner_code, partner_type, dbt_valid_from, dbt_valid_to from snapshots.snap_partners order by partner_code;"
# edit seeds/partners.csv: change ORG-03 partner_type to government, then:
dbt seed --full-refresh && dbt snapshot       # second run closes the old row, opens a new one
psql "$DATABASE_URL" -c "select partner_code, partner_type, dbt_valid_from, dbt_valid_to from snapshots.snap_partners where partner_code = 'ORG-03' order by dbt_valid_from;"
git checkout seeds/partners.csv && dbt seed --full-refresh && dbt snapshot   # restore committed state
```

The two rows for `ORG-03` (one closed with `dbt_valid_to`, one open) are the historical-behaviour evidence for the acceptance criteria.

## A3 — Singular tests (PR `feature/singular-tests`)

### `tests/assert_mart_matches_fact.sql` (new)

```sql
-- Passes when the monthly mart equals the fact-level recomputation for every measure.
with recomputed as (
    select
        p.programme_code,
        g.region,
        d.year,
        d.month,
        count(*) as delivery_events,
        sum(case when f.is_completed then 1 else 0 end) as completed_events,
        sum(f.quantity) as delivered_quantity,
        sum(f.delivery_value) as total_delivery_value,
        round(
            sum(case when f.is_completed then 1.0 else 0.0 end) / nullif(count(*), 0),
            4
        ) as completion_rate
    from {{ ref('fct_service_delivery') }} f
    join {{ ref('dim_programme') }} p using (programme_key)
    join {{ ref('dim_geography') }} g using (geography_key)
    join {{ ref('dim_date') }} d using (date_key)
    group by 1, 2, 3, 4
)
select
    coalesce(r.programme_code, m.programme_code) as programme_code,
    coalesce(r.region, m.region) as region,
    coalesce(r.year, m.year) as year,
    coalesce(r.month, m.month) as month,
    r.delivery_events as recomputed_events,   m.delivery_events as mart_events,
    r.completed_events as recomputed_completed, m.completed_events as mart_completed,
    r.delivered_quantity as recomputed_quantity, m.delivered_quantity as mart_quantity,
    r.total_delivery_value as recomputed_value, m.total_delivery_value as mart_value,
    r.completion_rate as recomputed_rate,      m.completion_rate as mart_rate
from recomputed r
full outer join {{ ref('mart_programme_performance') }} m
    on m.programme_code = r.programme_code
   and m.region = r.region
   and m.year = r.year
   and m.month = r.month
where r.programme_code is null
   or m.programme_code is null
   or r.delivery_events    is distinct from m.delivery_events
   or r.completed_events   is distinct from m.completed_events
   or r.delivered_quantity is distinct from m.delivered_quantity
   or r.total_delivery_value is distinct from m.total_delivery_value
   or r.completion_rate    is distinct from m.completion_rate
```

### `tests/assert_no_orphan_facts.sql` (new)

```sql
select
    f.delivery_id
from {{ ref('fct_service_delivery') }} f
left join {{ ref('dim_programme') }} p on p.programme_key = f.programme_key
left join {{ ref('dim_geography') }} g on g.geography_key = f.geography_key
left join {{ ref('dim_partner') }} r on r.partner_key = f.partner_key
left join {{ ref('dim_date') }} d on d.date_key = f.date_key
where p.programme_key is null
   or g.geography_key is null
   or r.partner_key is null
   or d.date_key is null
```

### `tests/test_reconciliation.py` (new — automated KPI reconciliation in CI)

```python
from __future__ import annotations

import os

import psycopg

CONTROL_QUERIES = {
    "delivery_events": """
        select programme_code, geography_code,
               date_trunc('month', delivered_date) as reporting_month,
               count(*) as value
        from staging.stg_service_delivery
        group by 1, 2, 3
    """,
    "completed_events": """
        select programme_code, geography_code,
               date_trunc('month', delivered_date) as reporting_month,
               sum(case when status = 'completed' then 1 else 0 end) as value
        from staging.stg_service_delivery
        group by 1, 2, 3
    """,
    "delivered_quantity": """
        select programme_code, geography_code,
               date_trunc('month', delivered_date) as reporting_month,
               sum(quantity) as value
        from staging.stg_service_delivery
        group by 1, 2, 3
    """,
    "total_delivery_value": """
        select programme_code, geography_code,
               date_trunc('month', delivered_date) as reporting_month,
               sum(cast(quantity as integer) * cast(unit_cost as numeric(12, 2))) as value
        from staging.stg_service_delivery
        group by 1, 2, 3
    """,
}


def _connection() -> psycopg.Connection:
    return psycopg.connect(
        host=os.environ.get("POSTGRES_HOST", "localhost"),
        port=int(os.environ.get("POSTGRES_PORT", "5432")),
        user=os.environ.get("POSTGRES_USER", "portfolio"),
        password=os.environ.get("POSTGRES_PASSWORD", "local_only_change_me"),
        dbname=os.environ.get("POSTGRES_DB", "portfolio"),
    )


def _control_totals(query: str) -> dict[tuple, float]:
    with _connection() as conn, conn.cursor() as cur:
        cur.execute(query)
        return {(row[0], row[1], row[2].strftime("%Y-%m")): float(row[3]) for row in cur.fetchall()}


def _mart_totals(column: str) -> dict[tuple, float]:
    with _connection() as conn, conn.cursor() as cur:
        cur.execute(
            f"select programme_code, region, concat(year, '-', lpad(month::text, 2, '0')), "
            f"sum({column}) from marts.mart_programme_performance group by 1, 2, 3"
        )
        return {(row[0], row[1], row[2]): float(row[3]) for row in cur.fetchall()}


def test_every_control_measure_reconciles_to_the_mart() -> None:
    for name, query in CONTROL_QUERIES.items():
        control = _control_totals(query)
        column = {"delivery_events": "delivery_events", "completed_events": "completed_events",
                  "delivered_quantity": "delivered_quantity",
                  "total_delivery_value": "total_delivery_value"}[name]
        mart = _mart_totals(column)
        assert control.keys() == mart.keys(), f"{name}: key mismatch"
        for key, expected in control.items():
            assert abs(mart[key] - expected) < 0.0001, f"{name} mismatch at {key}"


def test_completion_rate_reconciles_to_the_mart() -> None:
    with _connection() as conn, conn.cursor() as cur:
        cur.execute("""
            select programme_code, geography_code,
                   date_trunc('month', delivered_date) as reporting_month,
                   round(sum(case when status = 'completed' then 1.0 else 0.0 end)
                         / nullif(count(*), 0), 4)
            from staging.stg_service_delivery
            group by 1, 2, 3
        """)
        control = {(r[0], r[1], r[2].strftime("%Y-%m")): float(r[3]) for r in cur.fetchall()}
        cur.execute(
            "select programme_code, region, concat(year, '-', lpad(month::text, 2, '0')), "
            "max(completion_rate) from marts.mart_programme_performance group by 1, 2, 3"
        )
        mart = {(r[0], r[1], r[2]): float(r[3]) for r in cur.fetchall()}
    assert control.keys() == mart.keys()
    for key, expected in control.items():
        assert abs(mart[key] - expected) < 0.0001, f"completion_rate mismatch at {key}"
```

### `.github/workflows/ci.yml` (replace — order the pipeline so the DB is built before pytest)

```yaml
name: warehouse-ci
on:
  push:
    branches: [main, "implementation/**", "feature/**"]
  pull_request:
  workflow_dispatch:

jobs:
  validate-and-build:
    runs-on: ubuntu-latest
    services:
      postgres:
        image: postgres:16
        env:
          POSTGRES_DB: portfolio
          POSTGRES_USER: portfolio
          POSTGRES_PASSWORD: local_only_change_me
        ports:
          - 5432:5432
        options: >-
          --health-cmd "pg_isready -U portfolio -d portfolio"
          --health-interval 5s
          --health-timeout 5s
          --health-retries 15
    env:
      POSTGRES_DB: portfolio
      POSTGRES_USER: portfolio
      POSTGRES_PASSWORD: local_only_change_me
      POSTGRES_HOST: localhost
      POSTGRES_PORT: 5432
      DBT_PROFILES_DIR: .
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.11"
          cache: pip
      - run: python -m pip install -e ".[dev]" "dbt-postgres>=1.8,<2"
      - run: python scripts/validate_seed_data.py
      - run: cp profiles.yml.example profiles.yml
      - run: dbt debug
      - run: dbt seed --full-refresh
      - run: dbt snapshot
      - run: dbt build
      - run: pytest
      - run: dbt docs generate
```

## A4 — Deliberate failure demonstration (PR `feature/failure-demo`)

### `scripts/inject_bad_records.py` (new)

```python
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SEED = ROOT / "seeds" / "service_delivery.csv"
VALID_ROW = ("D-DEMO-1,EDU-01,KE-NAI,ORG-01,2026-03-10,training,2,12.5,completed\n")

DEFECTS = {
    "duplicate_delivery_id": ("append", "D-1"),          # duplicate of an existing id
    "invalid_status": ("append", "D-DEMO-2,EDU-01,KE-NAI,ORG-01,2026-03-10,training,2,12.5,finished\n"),
    "unknown_programme": ("append", "D-DEMO-3,EDU-99,KE-NAI,ORG-01,2026-03-10,training,2,12.5,completed\n"),
    "negative_quantity": ("append", "D-DEMO-4,EDU-01,KE-NAI,ORG-01,2026-03-10,training,-5,12.5,completed\n"),
}


def restore() -> None:
    subprocess.run(["git", "checkout", "--", "seeds/"], cwd=ROOT, check=False)


def main() -> int:
    parser = argparse.ArgumentParser(description="Prove each quality guardrail catches its defect.")
    parser.add_argument("defect", choices=sorted(DEFECTS))
    parser.add_argument("--keep", action="store_true", help="do not restore seeds afterwards")
    args = parser.parse_args()

    text = SEED.read_text(encoding="utf-8")
    mode, payload = DEFECTS[args.defect]
    SEED.write_text(text + (payload if mode == "append" else "") + (VALID_ROW if mode == "append" and args.defect == "duplicate_delivery_id" else ""), encoding="utf-8")

    seed_run = subprocess.run(["dbt", "seed", "--full-refresh"], cwd=ROOT, capture_output=True, text=True)
    build_run = subprocess.run(["dbt", "build"], cwd=ROOT, capture_output=True, text=True)
    caught = [line.strip() for line in (seed_run.stdout + build_run.stdout + build_run.stderr).splitlines()
              if "Fail" in line or "Error" in line or "failed" in line.lower()]
    print(f"defect: {args.defect}")
    print("guardrail output (failing checks):")
    for line in caught[:10]:
        print(f"  {line}")
    if build_run.returncode == 0:
        print("NOT CAUGHT — the guardrail did not detect this defect; fix the tests.", file=sys.stderr)
        code = 1
    else:
        print("CAUGHT — dbt build failed as intended.")
        code = 0

    if not args.keep:
        restore()
        subprocess.run(["dbt", "seed", "--full-refresh"], cwd=ROOT, check=False)
        subprocess.run(["dbt", "build"], cwd=ROOT, check=False)
    return code


if __name__ == "__main__":
    raise SystemExit(main())
```

Run once per defect (`python scripts/inject_bad_records.py duplicate_delivery_id`, etc.), paste the captured output into `docs/FAILURE_DEMO.md`, and note for each defect which guardrail caught it: `validate_seed_data.py` (source layer), seed validation / `non_negative` test (contract layer), `unique`/`accepted_values`/`relationships` tests (warehouse layer), `assert_mart_matches_fact` (reconciliation layer). The committed state must remain clean — the script restores the seeds automatically.

## A5 — SQL control queries for Power BI reconciliation (PR `feature/reconciliation`)

### `analysis/control_queries.sql` (new — run in psql; save outputs to `docs/RESULTS.md`)

```sql
-- Control measure 1..4 computed from the staging layer only (the mart is never referenced).
-- 1. Delivery events
select programme_code, geography_code,
       date_trunc('month', delivered_date) as reporting_month,
       count(*) as delivery_events
from staging.stg_service_delivery
group by 1, 2, 3
order by 1, 2, 3;

-- 2. Completed events
select programme_code, geography_code,
       date_trunc('month', delivered_date) as reporting_month,
       sum(case when status = 'completed' then 1 else 0 end) as completed_events
from staging.stg_service_delivery
group by 1, 2, 3
order by 1, 2, 3;

-- 3. Delivered quantity
select programme_code, geography_code,
       date_trunc('month', delivered_date) as reporting_month,
       sum(quantity) as delivered_quantity
from staging.stg_service_delivery
group by 1, 2, 3
order by 1, 2, 3;

-- 4. Total delivery value
select programme_code, geography_code,
       date_trunc('month', delivered_date) as reporting_month,
       sum(cast(quantity as integer) * cast(unit_cost as numeric(12, 2))) as total_delivery_value
from staging.stg_service_delivery
group by 1, 2, 3
order by 1, 2, 3;

-- 5. Completion rate
select programme_code, geography_code,
       date_trunc('month', delivered_date) as reporting_month,
       round(sum(case when status = 'completed' then 1.0 else 0.0 end) / nullif(count(*), 0), 4) as completion_rate
from staging.stg_service_delivery
group by 1, 2, 3
order by 1, 2, 3;

-- Mart-side equivalents (what the dashboard must reproduce):
select * from marts.mart_programme_performance order by programme_code, region, year, month;
```

In Power BI Desktop, define the five measures as thin DAX over the mart columns (`Delivery Events = SUM(mart_programme_performance[delivery_events])`, `Completion Rate = DIVIDE(SUM(...[completed_events]), SUM(...[delivery_events]))`, and so on), apply the same filters as a control query, and compare — record each comparison in `docs/RESULTS.md`. Never recompute business logic in DAX.

## A6 — Release

1. After all PRs above are merged and `docs/RESULTS.md`, `docs/FAILURE_DEMO.md`, and `docs/demo/` screenshots are committed, tag `v0.2.0` and publish the GitHub Release.
2. Update the README status line and the course-hub repository map. Gate B self-assessment is recorded in `engineering-notes.md`.
