{{ config(severity="warn") }}
-- A charge-off can't exceed the loan amount (allowing a little for accrued items).
select loan_key, gross_approval, gross_charge_off_amount
from {{ ref('fct_loan') }}
where gross_charge_off_amount > gross_approval * 1.10
