-- NAICS 6-digit up to sector. Includes an 'Unknown' row for loans with no code
-- (mostly pre-2000).
with codes as (
    select * from {{ ref('op_naics') }}
)
select
    c.naics_code                                         as industry_key,
    c.naics_code,
    c.naics_title,
    c.in_naics_2022,
    left(c.naics_code, 3)                                as subsector_code,
    sub.naics_title                                      as subsector_title,
    c.sector_code,
    sec.naics_title                                      as sector_title
from codes c
left join {{ ref('ref_naics_2022') }} sub on sub.naics_code = left(c.naics_code, 3)
left join {{ ref('ref_naics_2022') }} sec on sec.naics_code = c.sector_code
union all
select 'UNKNOWN', null, 'Unknown', false, null, null, null, 'Unknown'
