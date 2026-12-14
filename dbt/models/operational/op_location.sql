-- Where the loan was used: borrower city/state/ZIP plus the project county,
-- matched to a Census county FIPS code by normalized name. Connecticut's 2022
-- planning regions, which SBA uses for recent loans, come from a small alias seed.
with loc as (
    select distinct
        borrower_zip5, borrower_city, borrower_state,
        project_county_raw, project_state,
        congressional_district, sba_district_office
    from {{ ref('stg_sba__loans_dedup') }}
)
select
    {{ surrogate_key(['borrower_zip5','borrower_city','borrower_state','project_county_raw','project_state','congressional_district','sba_district_office']) }} as location_id,
    loc.*,
    coalesce(c.county_fips, a.county_fips) as county_fips
from loc
left join {{ ref('op_county') }} c
  on c.state_abbr = loc.project_state
 and c.county_name_norm = {{ norm_county('loc.project_county_raw') }}
left join {{ ref('ref_county_alias') }} a
  on a.state_abbr = loc.project_state
 and a.sba_county_name = loc.project_county_raw
