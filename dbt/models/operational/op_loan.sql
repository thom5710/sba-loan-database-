-- One row per loan: facts fixed on the day the loan was approved.
-- Nothing here changes on a quarterly refresh, which is why outcomes live
-- in op_loan_outcome. The default model takes features from this table only.
-- Exception: term_months appears to be rewritten after a 7(a) charge-off, so
-- it is not safe as a feature (see mart_loan_model_base).
select
    s.loan_key,
    {{ surrogate_key(['s.program','s.processing_method']) }} as program_id,
    {{ surrogate_key(['s.business_type','s.business_age_raw','s.naics_code','s.franchise_code','s.franchise_name']) }} as business_profile_id,
    {{ surrogate_key(['s.borrower_zip5','s.borrower_city','s.borrower_state','s.project_county_raw','s.project_state','s.congressional_district','s.sba_district_office']) }} as location_id,
    s.approval_date,
    s.approval_fy,
    s.gross_approval,
    s.sba_guaranteed_approval,
    s.third_party_dollars,
    s.term_months,
    s.initial_interest_rate,
    s.rate_type,
    s.is_revolver,
    s.has_collateral,
    s.jobs_supported,
    s.source_file
from {{ ref('stg_sba__loans_dedup') }} s
