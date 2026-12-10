SHELL := /bin/bash
.PHONY: up down reset install validate seed build test docs

up:
	docker compose up -d --wait

down:
	docker compose down

reset:
	docker compose down -v

install:
	python -m pip install -e ".[dev]" "dbt-postgres>=1.8,<2"

validate:
	python scripts/validate_seed_data.py

seed:
	dbt --profiles-dir . seed --full-refresh

build:
	dbt --profiles-dir . build

test:
	pytest

docs:
	dbt --profiles-dir . docs generate
