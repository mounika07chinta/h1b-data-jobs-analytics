-- Fact table: one row per H-1B LCA application for a data role.
-- Keys link to dim_employer (employer_name), dim_role (role_family), dim_location (location_key).

with base as (
    select * from {{ ref('int_lca_enriched') }}
    where is_data_role
      and visa_class = 'H-1B'
)

select
    case_number,
    cast(regexp_extract(source_file, 'FY(\d{4})', 1) as integer)   as fiscal_year,
    cast(regexp_extract(source_file, 'Q(\d)', 1) as integer)       as fiscal_quarter,
    received_date,
    decision_date,
    case_status,
    case_status in ('Certified', 'Certified - Withdrawn')           as is_certified,
    case_status = 'Denied'                                          as is_denied,

    employer_name,
    role_family,
    coalesce(upper(trim(worksite_city)), 'UNKNOWN') || ', '
        || coalesce(worksite_state, 'UNKNOWN')                      as location_key,

    job_title,
    classification_method,
    worker_positions,
    is_full_time,
    is_h1b_dependent,
    annual_wage,
    annual_prevailing_wage,
    pct_above_prevailing,
    pw_wage_level,
    is_wage_outlier
from base