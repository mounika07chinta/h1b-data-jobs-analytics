-- Role dimension: one row per data role family, with a fixed sort order for charts.

select distinct
    role_family,
    case role_family
        when 'Data Analyst / BI'                then 1
        when 'Data Engineer'                    then 2
        when 'Data Scientist'                   then 3
        when 'Machine Learning / AI'            then 4
        when 'Statistics / Operations Research' then 5
    end as role_sort_order
from {{ ref('fct_lca_applications') }}