"""Export the dbt mart tables from DuckDB to Parquet (and CSV backup) for Power BI."""
from pathlib import Path

import duckdb

TABLES = [
    "fct_lca_applications",
    "dim_employer",
    "dim_role",
    "dim_location",
    "mart_employer_scorecard",
]

OUT = Path("data/powerbi")
OUT.mkdir(parents=True, exist_ok=True)

con = duckdb.connect("data/h1b.duckdb", read_only=True)

for table in TABLES:
    parquet_path = (OUT / f"{table}.parquet").as_posix()
    csv_path = (OUT / f"{table}.csv").as_posix()
    con.execute(f"COPY {table} TO '{parquet_path}' (FORMAT parquet)")
    con.execute(f"COPY {table} TO '{csv_path}' (HEADER, DELIMITER ',')")
    rows = con.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
    print(f"{table:<26} {rows:>8,} rows  ->  {parquet_path}")

con.close()
print("\nDone. Files are in data/powerbi/ (git-ignored).")