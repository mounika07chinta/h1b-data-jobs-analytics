"""Quick look at the intermediate model: role counts, median wages, top employers."""
import duckdb

con = duckdb.connect("data/h1b.duckdb", read_only=True)

print("Applications by role and how they were classified:")
print(con.sql("""
    SELECT role_family, classification_method, COUNT(*) AS applications
    FROM int_lca_enriched
    WHERE is_data_role
    GROUP BY ALL
    ORDER BY role_family, applications DESC
"""))

print("Median offered salary by role (certified, no outliers):")
print(con.sql("""
    SELECT role_family,
           COUNT(*) AS applications,
           MEDIAN(annual_wage)::INTEGER AS median_salary
    FROM int_lca_enriched
    WHERE is_data_role AND case_status = 'Certified' AND NOT is_wage_outlier
    GROUP BY role_family
    ORDER BY median_salary DESC
"""))

print("Top 25 employers for data roles (after Level 1 name cleaning):")
con.sql("""
    SELECT employer_name_clean, COUNT(*) AS applications
    FROM int_lca_enriched
    WHERE is_data_role
    GROUP BY employer_name_clean
    ORDER BY applications DESC
    LIMIT 25
""").show(max_rows=25)

con.close()  # release the database file so dbt can write to it again