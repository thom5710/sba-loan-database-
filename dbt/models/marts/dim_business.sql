-- Business type, age and franchise flag. Industry has its own dimension.
with b as (
    select distinct business_type, business_age_raw,
           (franchise_code is not null and franchise_code not in ('0', '00000')) as is_franchise
    from {{ ref('op_business_profile') }}
)
select
    {{ surrogate_key(['b.business_type','b.business_age_raw','b.is_franchise']) }} as business_key,
    coalesce(b.business_type, 'UNKNOWN')        as business_type,
    b.business_age_raw,
    coalesce(a.business_stage, 'Unknown')       as business_stage,
    a.is_new_business,
    b.is_franchise
from b
left join {{ ref('ref_business_age') }} a on a.business_age_raw = b.business_age_raw
