select
    l.location_id                                as geography_key,
    l.borrower_zip5,
    l.borrower_city,
    l.borrower_state,
    l.project_state,
    l.project_county_raw                         as project_county,
    l.county_fips,
    l.congressional_district,
    l.sba_district_office,
    r.state_name,
    coalesce(r.census_region, 'Unknown')         as census_region,
    coalesce(r.census_division, 'Unknown')       as census_division
from {{ ref('op_location') }} l
left join {{ ref('ref_state_region') }} r
  on r.state_abbr = l.project_state
