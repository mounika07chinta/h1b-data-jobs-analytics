-- One row per employer: how much they sponsor data roles and how well they pay.
-- Answers: which employers give international data grads the best mix of sponsorship and pay?

with fct as (
    select * from {{ ref('fct_lca_applications') }}
),

by_employer as (
    select
        employer_name,
        count(*)                                                    as applications,
        count(*) filter (where is_certified)                        as certified_applications,
        count(*) filter (where is_denied)                           as denied_applications,
        round(count(*) filter (where is_certified)
              / nullif(count(*) filter (where is_certified or is_denied), 0), 3)
                                                                    as certification_rate,
        count(distinct role_family)                                 as roles_sponsored,
        count(distinct location_key)                                as locations,
        round(median(annual_wage)
              filter (where is_certified and not is_wage_outlier), 0)
                                                                    as median_salary,
        round(median(pct_above_prevailing)
              filter (where is_certified and not is_wage_outlier), 3)
                                                                    as median_pct_above_prevailing,
        -- Data-quality flag: share of applications where offered wage = prevailing wage.
        -- High values mean "% above prevailing" isn't comparable for this employer.
        round(avg(case when annual_wage = annual_prevailing_wage then 1.0 else 0 end)
              filter (where is_certified and not is_wage_outlier), 3)
                                                                    as share_wage_equals_pw,
        round(avg(case when pw_wage_level in ('III', 'IV') then 1.0 else 0 end)
              filter (where is_certified), 3)                       as share_senior_levels
    from fct
    group by employer_name
),

-- Rank only employers with enough volume, so one $300K application doesn't top the list
eligible as (
    select
        employer_name,
        percent_rank() over (order by certified_applications)       as volume_percentile,
        percent_rank() over (order by median_salary)                as pay_percentile
    from by_employer
    where certified_applications >= 10
      and median_salary is not null
)

select
    b.*,
    e.employer_name is not null                                     as meets_min_volume,
    round(e.volume_percentile, 3)                                   as volume_percentile,
    round(e.pay_percentile, 3)                                      as pay_percentile,
    round((e.volume_percentile + e.pay_percentile) / 2, 3)          as sponsor_pay_score
from by_employer b
left join eligible e
    on b.employer_name = e.employer_name