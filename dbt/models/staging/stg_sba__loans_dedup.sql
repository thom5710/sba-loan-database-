-- Materialized as a table so every downstream model sees the same pick.
{{ config(materialized='table') }}

-- The public file has no loan ID, so loan_key is a hash of approval-time
-- fields (see the pull script). About 0.5% of keys repeat. Almost all of
-- those are a cancelled approval that was re-entered and funded the same day
-- (most likely a lender change, which we can't see because lender fields are
-- dropped). Rules:
--   1. Cancelled/undisbursed copies are dropped when a funded record shares the key.
--   2. Two or more funded records with the same key are kept as separate loans
--      (same borrower, same day, same amount is possible), suffixed -2, -3 ...
--   3. If every copy is cancelled, one is kept.
with ranked as (
    select
        *,
        loan_status_raw not in ('CANCLD', 'COMMIT', 'NOT FUNDED') as is_funded,
        row_number() over (
            partition by loan_key
            order by
                case when loan_status_raw in ('CANCLD', 'COMMIT', 'NOT FUNDED') then 1 else 0 end,
                first_disbursement_date nulls last,
                paid_in_full_date nulls last,
                charge_off_date nulls last,
                gross_charge_off_amount nulls last,
                source_file,
                loan_status_raw,
                -- remaining tie-breakers so the pick is the same on every run
                borrower_city, project_county_raw, naics_code, business_age_raw, jobs_supported, processing_method
        ) as key_seq
    from {{ ref('stg_sba__loans') }}
)
select
    case when key_seq = 1 then loan_key else loan_key || '-' || key_seq end as loan_key,
    loan_key as loan_key_base,
    * exclude (loan_key, is_funded, key_seq)
from ranked
where key_seq = 1 or is_funded
