-- Intermediate: business logic on top of staging.
--   1) classify data roles (job title keywords first, SOC code as fallback)
--   2) convert offered and prevailing wages to annual amounts
--   3) standardize employer names (Level 1: case, punctuation, legal suffixes)
--   4) group subsidiaries under a parent company (Level 2: seed mapping)

with stg as (
    select * from {{ ref('stg_lca') }}
),

roles as (
    select
        *,
        -- Job titles are checked first: our exploration showed many Data Engineer
        -- and ML jobs are filed under the "Software Developers" SOC code.
        case
            when regexp_matches(upper(job_title),
                'MACHINE LEARNING|DEEP LEARNING|ARTIFICIAL INTELLIGENCE|\bML\b|\bAI\b|MLOPS|APPLIED SCIENTIST|COMPUTER VISION|NATURAL LANGUAGE|\bNLP\b')
                then 'Machine Learning / AI'
            when regexp_matches(upper(job_title),
                'DATA ENGINEER|ANALYTICS ENGINEER|DATA PLATFORM|DATA ARCHITECT|DATA WAREHOUSE|BIG DATA|\bETL\b')
                then 'Data Engineer'
            when regexp_matches(upper(job_title), 'DATA SCIENTIST|DATA SCIENCE')
                then 'Data Scientist'
            when regexp_matches(upper(job_title),
                'DATA ANALYST|BUSINESS INTELLIGENCE|\bBI\b|ANALYTICS|REPORTING ANALYST')
                then 'Data Analyst / BI'
            when regexp_matches(upper(job_title),
                'STATISTICIAN|BIOSTATISTIC|OPERATIONS RESEARCH|QUANTITATIVE ANALYST')
                then 'Statistics / Operations Research'
        end as role_from_title,

        -- Fallback: official occupation (SOC) code
        case
            when soc_code = '15-2051.00' then 'Data Scientist'
            when soc_code = '15-2051.01' then 'Data Analyst / BI'
            when soc_code = '15-1243.01' then 'Data Engineer'
            when soc_code like '15-2041%' or soc_code like '15-2031%'
                then 'Statistics / Operations Research'
        end as role_from_soc,

        -- Factors to convert each pay unit to a yearly amount
        case wage_unit
            when 'Year' then 1 when 'Hour' then 2080 when 'Week' then 52
            when 'Bi-Weekly' then 26 when 'Month' then 12
        end as wage_factor,
        case pw_unit
            when 'Year' then 1 when 'Hour' then 2080 when 'Week' then 52
            when 'Bi-Weekly' then 26 when 'Month' then 12
        end as pw_factor
    from stg
),

enriched as (
    select
        case_number,
        case_status,
        visa_class,
        received_date,
        decision_date,
        source_file,

        job_title,
        soc_code,
        coalesce(role_from_title, role_from_soc, 'Other')       as role_family,
        case
            when role_from_title is not null then 'Job title'
            when role_from_soc is not null then 'SOC code'
            else 'Not a data role'
        end                                                     as classification_method,
        role_family != 'Other'                                  as is_data_role,

        employer_name_raw,
        -- Level 1 cleaning: uppercase, & -> AND, drop punctuation,
        -- remove legal endings (INC, LLC, CORP, "AND CO"...), collapse extra spaces
        trim(regexp_replace(
            regexp_replace(
                regexp_replace(upper(replace(employer_name_raw, '&', ' AND ')), '[^A-Z0-9 ]', ' ', 'g'),
                '(\s+(AND|INC|INCORPORATED|LLC|LLP|LP|CORP|CORPORATION|CO|COMPANY|LTD|LIMITED|PLLC|PC))+\s*$', '', 'g'),
            '\s+', ' ', 'g'))                                   as employer_name_clean,

        worksite_city,
        worksite_state,
        is_full_time,
        worker_positions,
        is_h1b_dependent,
        is_willful_violator,

        wage_unit,
        round(wage_from * wage_factor, 0)                       as annual_wage,
        round(prevailing_wage * pw_factor, 0)                   as annual_prevailing_wage,
        round(wage_from * wage_factor / nullif(prevailing_wage * pw_factor, 0) - 1, 3)
                                                                as pct_above_prevailing,
        pw_wage_level,
        -- Flag (don't delete) unrealistic yearly wages, e.g. data-entry errors
        coalesce(wage_from * wage_factor not between 30000 and 1000000, true)
                                                                as is_wage_outlier
    from roles
),

parents as (
    select * from {{ ref('employer_parents') }}
),

final as (
    select
        e.*,
        -- Level 2: group subsidiaries under one parent; otherwise keep the Level 1 name
        coalesce(p.employer_parent, e.employer_name_clean)      as employer_name,
        p.employer_parent is not null                           as is_parent_mapped
    from enriched e
    left join parents p
        on regexp_matches(e.employer_name_clean, p.pattern)
)

select * from final