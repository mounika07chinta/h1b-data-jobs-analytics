-- Staging: one row per LCA case. Rename columns, fix types, standardize formats.
-- No business logic here; that happens in the intermediate layer.

with source as (
    select *
    from read_parquet('../data/parquet/*.parquet', union_by_name = true, filename = true)
),

renamed as (
    select
        trim(CASE_NUMBER)                                   as case_number,
        trim(CASE_STATUS)                                   as case_status,
        trim(VISA_CLASS)                                    as visa_class,

        -- Dates arrive as Excel serial numbers stored as text (e.g. 46204 = 2026-07-01)
        coalesce(date '1899-12-30' + try_cast(RECEIVED_DATE as integer),
                 try_cast(RECEIVED_DATE as date))           as received_date,
        coalesce(date '1899-12-30' + try_cast(DECISION_DATE as integer),
                 try_cast(DECISION_DATE as date))           as decision_date,

        trim(JOB_TITLE)                                     as job_title,
        -- Standardize SOC codes: '15-2051' -> '15-2051.00'
        case
            when regexp_matches(trim(SOC_CODE), '^\d\d-\d\d\d\d$') then trim(SOC_CODE) || '.00'
            else trim(SOC_CODE)
        end                                                 as soc_code,
        trim(SOC_TITLE)                                     as soc_title_raw,
        FULL_TIME_POSITION in ('Y', 'Yes')                  as is_full_time,
        try_cast(TOTAL_WORKER_POSITIONS as integer)         as worker_positions,

        trim(EMPLOYER_NAME)                                 as employer_name_raw,
        upper(trim(EMPLOYER_STATE))                         as employer_state,
        trim(NAICS_CODE)                                    as naics_code,
        trim(WORKSITE_CITY)                                 as worksite_city,
        upper(trim(WORKSITE_STATE))                         as worksite_state,

        -- Wages: strip "$" and "," before converting to numbers
        try_cast(replace(replace(WAGE_RATE_OF_PAY_FROM, '$', ''), ',', '') as double) as wage_from,
        try_cast(replace(replace(WAGE_RATE_OF_PAY_TO, '$', ''), ',', '') as double)   as wage_to,
        trim(WAGE_UNIT_OF_PAY)                              as wage_unit,
        try_cast(replace(replace(PREVAILING_WAGE, '$', ''), ',', '') as double)       as prevailing_wage,
        trim(PW_UNIT_OF_PAY)                                as pw_unit,
        -- Keep missing wage levels visible as 'Unknown' instead of dropping them
        coalesce(nullif(trim(PW_WAGE_LEVEL), 'N/A'), 'Unknown') as pw_wage_level,

        H_1B_DEPENDENT in ('Y', 'Yes')                      as is_h1b_dependent,
        WILLFUL_VIOLATOR in ('Y', 'Yes')                    as is_willful_violator,
        regexp_extract(filename, 'FY\d\d\d\d_Q\d')          as source_file
    from source
)

select * from renamed