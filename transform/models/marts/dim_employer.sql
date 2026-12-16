-- Employer dimension: one row per employer (after parent-company mapping).

select
    employer_name,
    count(*)                                    as data_role_applications,
    case
        when count(*) >= 500 then '500+'
        when count(*) >= 100 then '100-499'
        when count(*) >= 10  then '10-99'
        else '1-9'
    end                                         as sponsor_size_band
from {{ ref('fct_lca_applications') }}
group by employer_name