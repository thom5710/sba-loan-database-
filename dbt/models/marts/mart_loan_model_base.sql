-- Starting table for the SBA default model (sba-default-risk repo). One row per disbursed loan
-- approved FY{{ var('star_start_fy') }}+, with ONLY fields known on the approval date,
-- plus the label and censoring info.
--
-- Left out on purpose (known only after approval): first disbursement date,
-- sold-on-secondary-market flag, paid-in-full and charge-off dates/amounts,
-- and term_months: for 7(a) loans SBA appears to rewrite the term after a
-- charge-off (91% of charged-off 7(a) loans have a term that isn't a whole
-- number of years, against 16% of paid-off ones), so it leaks the label.
-- Cancelled and undisbursed loans are left out: they never had a chance to default.
select
    f.loan_key,
    -- features: known at approval
    f.approval_fy,
    d.date_day                       as approval_date,
    p.program,
    p.processing_method,
    f.gross_approval,
    f.sba_guaranteed_approval,
    f.guarantee_share,
    f.third_party_dollars,
    f.initial_interest_rate,
    l.rate_type,
    l.is_revolver,
    l.has_collateral,
    f.jobs_supported,
    b.business_type,
    b.business_stage,
    b.is_new_business,
    b.is_franchise,
    i.naics_code,
    i.sector_code,
    i.sector_title,
    g.project_state,
    g.county_fips,
    g.census_region,
    -- label and censoring
    f.status_code,
    f.is_resolved,
    case when f.is_resolved then f.is_charged_off end                 as label_charged_off,
    date_diff('month', d.date_day, f.as_of_date)                      as months_observed
from {{ ref('fct_loan') }} f
join {{ ref('op_loan') }} l        on l.loan_key = f.loan_key
join {{ ref('dim_date') }} d       on d.date_key = f.approval_date_key
join {{ ref('dim_program') }} p    on p.program_key = f.program_key
join {{ ref('dim_business') }} b   on b.business_key = f.business_key
join {{ ref('dim_industry') }} i   on i.industry_key = f.industry_key
join {{ ref('dim_geography') }} g  on g.geography_key = f.geography_key
where f.is_disbursed
