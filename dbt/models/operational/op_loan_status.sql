select distinct status_code, status_label, outcome_group, is_disbursed, is_resolved
from {{ ref('ref_loan_status') }}
