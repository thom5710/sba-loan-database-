-- Grain: one loan approved in FY{{ var('star_start_fy') }} or later.
-- Older loans stay in the operational layer; their industry codes are too sparse.
with l as (select * from {{ ref('op_loan') }} where approval_fy >= {{ var('star_start_fy') }}),
     o as (select * from {{ ref('op_loan_outcome') }}),
     bp as (select * from {{ ref('op_business_profile') }}),
     st as (select * from {{ ref('op_loan_status') }})
select
    l.loan_key,
    -- keys
    cast(strftime(l.approval_date, '%Y%m%d') as integer)                 as approval_date_key,
    cast(strftime(coalesce(o.charge_off_date, o.paid_in_full_date), '%Y%m%d') as integer) as outcome_date_key,
    l.location_id                                                        as geography_key,
    coalesce(bp.naics_code, 'UNKNOWN')                                   as industry_key,
    {{ surrogate_key(['bp.business_type','bp.business_age_raw',"(bp.franchise_code is not null and bp.franchise_code not in ('0', '00000'))"]) }} as business_key,
    l.program_id                                                         as program_key,
    o.status_code,
    -- approval-time measures
    l.approval_fy,
    l.gross_approval,
    l.sba_guaranteed_approval,
    l.sba_guaranteed_approval / nullif(l.gross_approval, 0)              as guarantee_share,
    l.third_party_dollars,
    l.term_months,
    l.initial_interest_rate,
    l.jobs_supported,
    -- outcome measures (as of the file date)
    o.as_of_date,
    st.is_disbursed,
    st.is_resolved,
    (o.status_code = 'CHGOFF')                                           as is_charged_off,
    (o.status_code = 'PIF')                                              as is_paid_in_full,
    coalesce(o.gross_charge_off_amount, 0)                               as gross_charge_off_amount,
    date_diff('month', l.approval_date, coalesce(o.charge_off_date, o.paid_in_full_date)) as months_to_outcome
from l
join o  on o.loan_key = l.loan_key
join bp on bp.business_profile_id = l.business_profile_id
left join st on st.status_code = o.status_code
