-- Reference: every U.S. county and county-equivalent (Census 2020), plus
-- Connecticut's 2022 planning regions.
select county_fips, state_abbr, county_name, county_name_norm, is_independent_city
from {{ ref('ref_county_fips') }}
union all
select county_fips, state_abbr, county_name, null, false
from {{ ref('ref_county_alias') }}
