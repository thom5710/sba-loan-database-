-- One row per loan record across all six FOIA files, typed and cleaned.
-- Lender columns were already removed by scripts/pull_sba_foia.py.
with src as (
    select *, regexp_replace(coalesce(BorrZip, ''), '[^0-9]', '', 'g') as zip_digits
    from read_parquet('{{ var("raw_glob") }}', union_by_name = true)
),

typed as (
    select
        loan_key,
        source_file,
        try_cast(AsOfDate as date)                               as as_of_date,
        case when trim(Program) = '7A' then '7(a)' else trim(Program) end as program,
        nullif(trim(ProcessingMethod), '')                       as processing_method,

        -- approval-time facts
        try_cast(ApprovalDate as date)                           as approval_date,
        try_cast(ApprovalFY as integer)                          as approval_fy,
        try_cast(GrossApproval as double)                        as gross_approval,
        try_cast(SBAGuaranteedApproval as double)                as sba_guaranteed_approval,   -- 7(a) only
        try_cast(ThirdPartyDollars as double)                    as third_party_dollars,       -- 504 only
        try_cast(TermInMonths as double)::integer                as term_months,
        try_cast(InitialInterestRate as double)                  as initial_interest_rate,     -- 7(a) only
        nullif(upper(trim(FixedorVariableInterestInd)), '')      as rate_type,
        case upper(trim(RevolverStatus)) when '1' then true when 'Y' then true
                                         when '0' then false when 'N' then false end as is_revolver,
        case upper(trim(CollateralInd)) when 'Y' then true when 'N' then false end as has_collateral,
        try_cast(JobsSupported as double)::integer               as jobs_supported,

        -- business
        nullif(upper(trim(BusinessType)), '')                    as business_type,
        coalesce(nullif(trim(BusinessAge), ''), 'Unanswered')    as business_age_raw,
        case when regexp_matches(trim(NaicsCode), '^[0-9]{6}$') then trim(NaicsCode) end as naics_code,
        nullif(trim(NaicsDescription), '')                       as naics_description_sba,
        nullif(trim(FranchiseCode), '')                          as franchise_code,
        nullif(trim(FranchiseName), '')                          as franchise_name,

        -- location: borrower address (city/state/ZIP only) and project county
        nullif(upper(trim(BorrCity)), '')                        as borrower_city,
        nullif(upper(trim(BorrState)), '')                       as borrower_state,
        -- ZIPs arrive as 5 or 9 digits, sometimes with the leading zero lost
        -- (e.g. 2134 for 02134). Pad back to 5 or 9, then keep the first 5.
        case
            when length(zip_digits) between 3 and 5 then lpad(zip_digits, 5, '0')
            when length(zip_digits) between 8 and 9 then left(lpad(zip_digits, 9, '0'), 5)
        end                                                      as borrower_zip5,
        nullif(upper(trim(ProjectCounty)), '')                   as project_county_raw,
        nullif(upper(trim(ProjectState)), '')                    as project_state,
        nullif(upper(trim(SBADistrictOffice)), '')               as sba_district_office,
        nullif(trim(CongressionalDistrict), '')                  as congressional_district,

        -- outcome (changes every quarterly refresh)
        upper(trim(LoanStatus))                                  as loan_status_raw,
        try_cast(PaidInFullDate as date)                         as paid_in_full_date,
        try_cast(ChargeOffDate as date)                          as charge_off_date,
        try_cast(GrossChargeOffAmount as double)                 as gross_charge_off_amount,
        try_cast(FirstDisbursementDate as date)                  as first_disbursement_date,
        case upper(trim(SoldSecMrktInd)) when 'Y' then true else false end as sold_secondary_market
    from src
)

select * from typed
