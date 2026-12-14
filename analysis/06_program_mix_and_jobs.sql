-- What does the program look like now? Loans, dollars and self-reported jobs
-- by program, last five fiscal years. Jobs are lender-reported, unaudited estimates.
select
    f.approval_fy,
    p.program,
    count(*)                                                        as loans,
    round(sum(f.gross_approval) / 1e9, 1)                           as approved_billion,
    round(median(f.gross_approval))                                 as median_loan,
    round(sum(f.jobs_supported) / 1e3)                              as jobs_supported_thousands
from marts.fct_loan f
join marts.dim_program p using (program_key)
where f.approval_fy between 2022 and 2026 and f.status_code <> 'CANCLD'
group by all
order by p.program, f.approval_fy;
