-- One row per loan: what has happened since approval, as of the file date.
-- Replaced every quarter. Everything here is off-limits as a model feature.
select
    s.loan_key,
    s.as_of_date,
    st.status_code,
    s.loan_status_raw,
    s.first_disbursement_date,
    s.paid_in_full_date,
    s.charge_off_date,
    s.gross_charge_off_amount,
    s.sold_secondary_market
from {{ ref('stg_sba__loans_dedup') }} s
left join {{ ref('ref_loan_status') }} st
  on st.raw_status = s.loan_status_raw
