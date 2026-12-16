"""Validate the quarterly files: date range and rows per quarter, and duplicate cases."""
import duckdb

FILES = "data/parquet/*.parquet"

print("Rows and decision-date range per file:")
print(duckdb.sql(f"""
    SELECT
        filename,
        COUNT(*) AS rows,
        DATE '1899-12-30' + MIN(TRY_CAST(DECISION_DATE AS INTEGER)) AS first_decision,
        DATE '1899-12-30' + MAX(TRY_CAST(DECISION_DATE AS INTEGER)) AS last_decision
    FROM read_parquet('{FILES}', filename = true, union_by_name = true)
    GROUP BY filename
    ORDER BY filename
"""))

print("Duplicate check across quarters:")
print(duckdb.sql(f"""
    SELECT COUNT(*) AS total_rows, COUNT(DISTINCT CASE_NUMBER) AS unique_cases
    FROM read_parquet('{FILES}', union_by_name = true)
"""))