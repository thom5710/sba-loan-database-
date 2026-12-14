-- The borrowing business as described at approval. No name or street:
-- those are dropped at pull time.
select distinct
    {{ surrogate_key(['business_type','business_age_raw','naics_code','franchise_code','franchise_name']) }} as business_profile_id,
    business_type,
    business_age_raw,
    naics_code,
    franchise_code,
    franchise_name
from {{ ref('stg_sba__loans_dedup') }}
