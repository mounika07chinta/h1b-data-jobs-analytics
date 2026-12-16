"""Check: do some employers report the same number as offered wage and prevailing wage?"""
import duckdb

con = duckdb.connect("data/h1b.duckdb", read_only=True)

base = "FROM fct_lca_applications WHERE is_certified AND NOT is_wage_outlier"

print("All certified data-role applications:")
con.sql(f"""
    SELECT COUNT(*) AS applications,
           ROUND(AVG(CASE WHEN annual_wage = annual_prevailing_wage THEN 1.0 ELSE 0 END), 3)
               AS share_wage_equals_pw
    {base}
""").show()

print("Selected employers:")
con.sql(f"""
    SELECT employer_name,
           COUNT(*) AS applications,
           ROUND(AVG(CASE WHEN annual_wage = annual_prevailing_wage THEN 1.0 ELSE 0 END), 3)
               AS share_wage_equals_pw,
           MEDIAN(annual_wage)::INTEGER            AS median_wage,
           MEDIAN(annual_prevailing_wage)::INTEGER AS median_pw
    {base}
      AND employer_name IN ('NETFLIX', 'APPLE', 'LINKEDIN', 'META', 'GOOGLE', 'AMAZON')
    GROUP BY employer_name
    ORDER BY share_wage_equals_pw DESC
""").show()

con.close()