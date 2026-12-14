select
    program_id         as program_key,
    program,
    coalesce(processing_method, 'Unknown') as processing_method
from {{ ref('op_program') }}
