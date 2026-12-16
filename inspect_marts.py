"""Quick look at the marts: table sizes and the top employers by sponsorship + pay."""
import duckdb

con = duckdb.connect("data/h1b.duckdb", read_only=True)

print("Employers by sponsor size band:")
con.sql("""
    SELECT sponsor_size_band,
           COUNT(*) AS employers,
           SUM(data_role_applications) AS applications
    FROM dim_employer
    GROUP BY sponsor_size_band
    ORDER BY MIN(data_role_applications) DESC
""").show()

print("Top 15 employers by sponsorship + pay score (min 10 certified applications):")
con.sql("""
    SELECT employer_name,
           certified_applications,
           certification_rate,
           median_salary::INTEGER AS median_salary,
           median_pct_above_prevailing,
           sponsor_pay_score
    FROM mart_employer_scorecard
    WHERE meets_min_volume
    ORDER BY sponsor_pay_score DESC
    LIMIT 15
""").show(max_rows=15)

con.close()