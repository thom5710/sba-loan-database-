-- Industry codes used by SBA loans. Titles come from the Census 2022 list;
-- older codes that 2022 retired keep SBA's own description.
with used as (
    select naics_code, mode(naics_description_sba) as sba_title
    from {{ ref('stg_sba__loans_dedup') }}
    where naics_code is not null
    group by 1
)
select
    u.naics_code,
    coalesce(n.naics_title, u.sba_title)      as naics_title,
    n.naics_code is not null                  as in_naics_2022,
    left(u.naics_code, 2)                     as sector_code
from used u
left join {{ ref('ref_naics_2022') }} n
  on n.naics_code = u.naics_code
