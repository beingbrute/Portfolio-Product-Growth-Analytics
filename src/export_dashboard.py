"""Export the dash.* tables to CSV files in dashboard/data/ for Looker Studio.

Run after sql/product_metrics/07_dashboard_tables.sql:
    python src/export_dashboard.py            (asks for the PostgreSQL password)
"""
import argparse
from pathlib import Path

from db import add_connection_args, connect

TABLES = ["funnel_daily", "uploads_daily", "marketing_daily", "revenue_daily", "retention_weekly"]
OUT = Path(__file__).resolve().parent.parent / "dashboard" / "data"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    add_connection_args(parser)
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    conn = connect(args)
    with conn, conn.cursor() as cur:
        for t in TABLES:
            path = OUT / f"{t}.csv"
            with open(path, "w", encoding="utf-8", newline="") as f:
                cur.copy_expert(f"COPY (SELECT * FROM dash.{t} ORDER BY 1, 2, 3) TO STDOUT WITH CSV HEADER", f)
            rows = sum(1 for _ in open(path, encoding="utf-8")) - 1
            print(f"{path.name:24s} {rows:>7,} rows")
    print("Done.")


if __name__ == "__main__":
    main()
