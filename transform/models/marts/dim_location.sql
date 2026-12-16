-- Location dimension: one row per worksite city + state.

select distinct
    location_key,
    regexp_replace(location_key, ', [^,]*$', '')       as worksite_city,
    regexp_extract(location_key, ', ([^,]*)$', 1)      as worksite_state
from {{ ref('fct_lca_applications') }}