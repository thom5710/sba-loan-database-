-- Program and delivery method (e.g. 7(a) / SBA Express, 504 / Basic).
-- Describes how the loan was processed, not who made it.
select distinct
    {{ surrogate_key(['program','processing_method']) }} as program_id,
    program,
    processing_method
from {{ ref('stg_sba__loans_dedup') }}
