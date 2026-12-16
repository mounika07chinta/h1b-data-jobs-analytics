"""Convert DOL LCA Excel files to Parquet once, so later steps load in seconds."""
import time
from pathlib import Path

import duckdb

RAW = Path("data/raw")
PARQUET = Path("data/parquet")


def convert(con, xlsx):
    """Read one Excel file (every column as text) and save it as Parquet."""
    out = PARQUET / (xlsx.stem + ".parquet")
    start = time.time()
    con.execute(
        f"COPY (SELECT * FROM read_xlsx('{xlsx.as_posix()}', all_varchar = true)) "
        f"TO '{out.as_posix()}' (FORMAT parquet)"
    )
    print(f"Converted {xlsx.name} -> {out} in {time.time() - start:.0f}s")
    return out


def summarize(con, parquet_file):
    """Print the size, columns and a few quick counts."""
    path = parquet_file.as_posix()
    rows = con.execute(f"SELECT COUNT(*) FROM '{path}'").fetchone()[0]
    columns = [row[0] for row in con.execute(f"DESCRIBE SELECT * FROM '{path}'").fetchall()]
    print(f"\nRows: {rows:,}   Columns: {len(columns)}")
    print("\nColumn names:\n" + ", ".join(columns))

    for column in ["CASE_STATUS", "SOC_TITLE"]:
        if column in columns:
            print(f"\nTop values of {column}:")
            top = con.execute(
                f"SELECT {column}, COUNT(*) AS n FROM '{path}' "
                f"GROUP BY {column} ORDER BY n DESC LIMIT 10"
            ).fetchall()
            for value, n in top:
                print(f"  {n:>8,}  {value}")


if __name__ == "__main__":
    PARQUET.mkdir(parents=True, exist_ok=True)
    con = duckdb.connect()
    con.execute("INSTALL excel; LOAD excel;")
    for xlsx in sorted(RAW.glob("*.xlsx")):
        summarize(con, convert(con, xlsx))