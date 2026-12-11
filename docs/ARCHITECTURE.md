# Warehouse architecture

## Grain
- `fct_service_delivery`: one row per source `delivery_id`.
- `mart_programme_performance`: one row per programme, region and calendar month.
- Dimension natural keys: programme_code, geography_code, partner_code and date_day.

## Flow
CSV seeds (raw source simulation) -> staging views (typed and standardized) -> dimensional marts -> governed reporting table.

## Reproduction
1. Copy `.env.example` to `.env` and set a local password.
2. Run `docker compose up -d --wait`.
3. Install dependencies with `python -m pip install -e ".[dev]" "dbt-postgres>=1.8,<2"`.
4. Copy `profiles.yml.example` to `profiles.yml`.
5. Run seed validation, `dbt seed --full-refresh`, then `dbt build`.

## Data policy
All committed rows are synthetic. Never add personal data or production records.
