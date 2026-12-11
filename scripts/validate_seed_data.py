from __future__ import annotations

import csv
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SEEDS = ROOT / "seeds"


def read_csv(name: str) -> list[dict[str, str]]:
    with (SEEDS / name).open(newline="", encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


def validate() -> list[str]:
    errors: list[str] = []
    programmes = {r["programme_code"] for r in read_csv("programmes.csv")}
    geographies = {r["geography_code"] for r in read_csv("geographies.csv")}
    partners = {r["partner_code"] for r in read_csv("partners.csv")}
    seen: set[str] = set()
    for line, row in enumerate(read_csv("service_delivery.csv"), start=2):
        key = row["delivery_id"]
        if key in seen:
            errors.append(f"line {line}: duplicate delivery_id {key}")
        seen.add(key)
        if row["programme_code"] not in programmes:
            errors.append(f"line {line}: unknown programme {row['programme_code']}")
        if row["geography_code"] not in geographies:
            errors.append(f"line {line}: unknown geography {row['geography_code']}")
        if row["partner_code"] not in partners:
            errors.append(f"line {line}: unknown partner {row['partner_code']}")
        if row["status"] not in {"completed", "delayed", "planned"}:
            errors.append(f"line {line}: invalid status {row['status']}")
        try:
            if int(row["quantity"]) < 0 or float(row["unit_cost"]) < 0:
                errors.append(f"line {line}: quantity and unit_cost must be non-negative")
        except ValueError:
            errors.append(f"line {line}: quantity/unit_cost must be numeric")
        try:
            date.fromisoformat(row["delivered_date"])
        except ValueError:
            errors.append(f"line {line}: delivered_date must be ISO YYYY-MM-DD")
    return errors


if __name__ == "__main__":
    problems = validate()
    if problems:
        print("\n".join(problems))
        raise SystemExit(1)
    print("Seed validation passed.")
