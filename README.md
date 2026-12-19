# Where do international data grads get sponsored — and paid best?

**An end-to-end analytics project on U.S. Department of Labor H-1B data (FY2026):**
Python + DuckDB ingestion → dbt transformations with 23 data tests → Power BI star-schema dashboard.

![Overview dashboard](dashboard/overview.png)

---

## The question

As an international data science student, I wanted a data-backed answer to:

> **Which employers and cities give international data graduates the best mix of H-1B sponsorship and pay?**

Job boards don't show which companies actually sponsor visas, or what they pay. The U.S. Department of Labor does: every employer that wants to hire an H-1B worker must file a **Labor Condition Application (LCA)** that lists the job title, worksite and offered wage. This project turns 553,859 of those filings into answers.

**Scope of v1:** fiscal year 2026 (Oct 1, 2025 – Sep 30, 2026), H-1B visa class, data roles only.

---

## Key findings

**1. Sponsorship is not just big tech.**
- 67,158 H-1B LCAs for data roles were filed by **13,969 employers**.
- The 10 largest sponsors filed only **16%** of them.
- **13,018 small employers** (1–9 filings each) filed **41%** of all data-role LCAs.

**2. Role matters more than employer for pay.** Median offered salary (certified LCAs):

| Role | Median salary |
|---|---|
| Machine Learning / AI | $175K |
| Data Scientist | $138K |
| Data Engineer | $130K |
| Statistics / Operations Research | $118K |
| Data Analyst / BI | $115K |

**3. Best mix of sponsorship and pay:** Meta, TikTok / ByteDance, Netflix, Google and Salesforce top a combined score (volume percentile + pay percentile, among employers with 10+ certified LCAs).

**4. Five states account for ~59% of filings:** California (13.9K), Texas (9.9K), New York (6.7K), Washington (5.3K) and New Jersey (3.7K).

**5. Cities split into clear groups:**
- **Most jobs:** New York (5,438 LCAs, $156,800 median), Seattle (2,505, $161,400)
- **Best mix of volume and pay:** San Francisco (2,206, $187,200), San Jose (1,741, $190,000)
- **Highest pay, fewer jobs:** Palo Alto ($200,000), Menlo Park ($200,720)
- **Lower pay:** Plano ($113,823), Atlanta ($116,000)
- The top 25 cities account for ~47% of all data-role LCAs.

**6. Seniority signal for new grads:** the share of an employer's filings at prevailing-wage Level III–IV varies widely, e.g. Netflix 79% and Salesforce 73% vs. Citadel 12%. A lower senior share suggests more entry-level sponsorship.

![City volume vs. salary](dashboard/city_scatter.png)

---

## Architecture

```mermaid
flowchart LR
    A[DOL OFLC LCA files<br/>4 quarterly .xlsx] -->|convert.py<br/>DuckDB| B[Parquet]
    B --> C[dbt staging<br/>stg_lca]
    C --> D[dbt intermediate<br/>int_lca_enriched]
    S[seed<br/>employer_parents.csv] --> D
    D --> E[dbt marts<br/>fact + 3 dims + scorecard]
    E -->|export_powerbi.py| F[Parquet exports]
    F --> G[Power BI dashboard<br/>3 pages]
```

| Layer | What it does |
|---|---|
| **Ingestion** (`convert.py`, `check.py`) | Converts 4 quarterly Excel files (553,859 rows, 98 columns) to Parquet with DuckDB; checks date coverage and duplicates |
| **Staging** (`stg_lca`) | Renames columns, converts Excel serial dates, standardizes SOC codes, cleans wage text into numbers |
| **Intermediate** (`int_lca_enriched`) | Classifies data roles, converts all wages to annual, cleans employer names, maps subsidiaries to parent companies |
| **Marts** | Star schema for Power BI: `fct_lca_applications`, `dim_employer`, `dim_role`, `dim_location`, plus `mart_employer_scorecard` |
| **Dashboard** | Overview, Locations and Employer Explorer pages |

### Data model (star schema)

![Power BI model](dashboard/model_view.png)

---

## Methodology decisions

**Job title first, SOC code second.** Exploration showed that Data Engineer and ML jobs are mostly filed under generic codes like "Software Developers". A SOC-code-only analysis would have **missed ~98% of Data Engineer filings** (13,461 of 13,747 were found by title) and **all 11,740 ML/AI filings**. About 75% of data roles were classified by title. Each row records which method was used (`classification_method`).

**Annualized wages.** Hourly, weekly, bi-weekly and monthly wages are converted to yearly amounts. Unrealistic values (below $30K or above $1M per year) are **flagged, not deleted** (`is_wage_outlier`).

**Two-level employer cleaning.**
- *Level 1:* uppercase, remove punctuation and legal suffixes (INC, LLC, CORP, "& CO").
- *Level 2:* a dbt seed maps subsidiaries to parents with regex patterns. For example, Amazon.com Services, Amazon Web Services and Amazon Development Center become **AMAZON** (3,919 filings), and two Capital One entities combine into the **#2 sponsor** of data roles.

**Minimum volume for rankings.** The scorecard ranks only employers with 10+ certified LCAs, so a single high-paying filing can't top the list.

---

## Data quality

- **23 dbt tests** across staging, intermediate and marts: uniqueness, not-null, accepted values and **relationships** (every fact row links to its dimensions).
- Full pipeline: `dbt build` → **PASS=31** (1 seed, 7 models, 23 tests).
- Verified: the 4 quarterly files cover Oct 1, 2025 – Sep 30, 2026 with no gaps or overlaps, and no duplicate case numbers.

### Issues found and handled
| Issue | What I found | How I handled it |
|---|---|---|
| Offered wage = prevailing wage | 31% of filings report the same number for both (Netflix 84%, LinkedIn 77%, Apple 70%, Google 0.3%) | "% above prevailing wage" isn't comparable across employers, so the score uses actual salary; a `share_wage_equals_pw` flag is kept in the scorecard |
| Certification rate ≈ 100% | DOL mostly checks completeness, so almost all LCAs are certified | Not used to rank employers |
| Messy worksite cities | Some filings put a street address, floor or ZIP code in the city field | Rare (1 filing each); top-N city views are filtered on city + state |
| Top-N by city name | Filtering on city name alone merged different states (e.g. Chicago IL + Chicago TX) | Filter on `location_key` (city + state) |

---

## Caveats

- **An LCA is not a hire.** It's a required step before an H-1B petition; some LCAs never lead to a visa, and one LCA can cover several positions.
- **Offered wage** uses the lower bound of the wage range on the filing.
- **No cost-of-living adjustment:** $157K in New York is not the same as $120K in Charlotte.
- **Role classification** uses keyword rules on job titles and can misclassify unusual titles.
- **Parent-company mapping** covers the largest multi-entity employers (27 patterns), not every company.

---

## Dashboard

| Page | Answers |
|---|---|
| **Overview** | Headline numbers, top 15 employers by sponsorship + pay score, salary by role (filterable by role and state) |
| **Locations** | Top states, city volume vs. salary, top 25 cities |
| **Employer Explorer** | Search any employer with 10+ certified LCAs: volume, median salary, senior share, roles, locations, score |

| Locations | Employer Explorer |
|---|---|
| ![Locations](dashboard/locations.png) | ![Employer Explorer](dashboard/employer_explorer.png) |

---

## How to run it

**Requirements:** Python 3.11+, Power BI Desktop (Windows) to open the dashboard.

```powershell
# 1. Set up
git clone https://github.com/mounika07chinta/h1b-data-jobs-analytics.git
cd h1b-data-jobs-analytics
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt

# 2. Download the FY2026 LCA disclosure files (Q1-Q4, .xlsx) from the
#    DOL Office of Foreign Labor Certification performance data page
#    and save them in data/raw/

# 3. Ingest and check
python convert.py
python check.py

# 4. Transform and test
cd transform
dbt build
cd ..

# 5. Export for Power BI
python export_powerbi.py
```

Then open `dashboard/h1b_dashboard.pbix`. If Power BI can't find the data, go to **Transform data → Data source settings** and point each source to your `data/powerbi/` folder.

---

## Project structure

```
h1b-data-jobs-analytics/
├── convert.py                 # Excel → Parquet (DuckDB)
├── check.py                   # coverage and duplicate checks
├── export_powerbi.py          # marts → Parquet/CSV for Power BI
├── inspect_roles.py           # sanity checks on the intermediate model
├── inspect_marts.py           # sanity checks on the marts
├── check_pw.py                # offered wage vs. prevailing wage check
├── notebooks/
│   └── 01_explore.ipynb       # exploration that shaped the dbt logic
├── transform/                 # dbt project
│   ├── models/
│   │   ├── staging/           # stg_lca
│   │   ├── intermediate/      # int_lca_enriched
│   │   └── marts/             # fact, dimensions, scorecard
│   └── seeds/
│       └── employer_parents.csv
├── dashboard/                 # Power BI file + screenshots
└── data/                      # raw and processed data (git-ignored)
```

---

## Next steps

- **Add FY2020–FY2025** to show how sponsorship and pay have changed over time (the pipeline already reads every Parquet file in the folder).
- Adjust salaries for cost of living by metro area.
- Expand the parent-company mapping.

---

## Data source

U.S. Department of Labor, Office of Foreign Labor Certification (OFLC), LCA Programs (H-1B, H-1B1, E-3) Disclosure Data, FY2026 Q1–Q4. Public data.

**Author:** Mounika Chinta · M.S. Data Science, Worcester Polytechnic Institute