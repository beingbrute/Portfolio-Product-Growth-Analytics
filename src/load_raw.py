"""
Load the synthetic CSVs into PostgreSQL (database: foliomate, schema: raw).

Run:  python src/load_raw.py
It asks for your PostgreSQL password once (never stored), creates the
database if needed, rebuilds the raw tables and copies every CSV in.
"""
import argparse
from pathlib import Path

from db import add_connection_args, connect, ensure_database, run_sql_file

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "synthetic"
TABLES = ["users", "events", "portfolios", "subscriptions", "payments",
          "campaigns_daily", "email_ab_test"]


def main():
    parser = argparse.ArgumentParser()
    add_connection_args(parser)
    args = parser.parse_args()

    ensure_database(args)
    conn = connect(args)
    run_sql_file(conn, ROOT / "sql" / "product_metrics" / "01_raw_tables.sql")

    with conn.cursor() as cur:
        for t in TABLES:
            with open(DATA / f"{t}.csv", encoding="utf-8") as f:
                cur.copy_expert(f"COPY raw.{t} FROM STDIN WITH (FORMAT csv, HEADER true)", f)
            cur.execute(f"SELECT count(*) FROM raw.{t}")
            print(f"raw.{t:16s} {cur.fetchone()[0]:>9,} rows")
    conn.commit()
    conn.close()
    print("Done.")


if __name__ == "__main__":
    main()
