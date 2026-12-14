-- Dollars, not just counts: charged-off balance as a share of dollars approved,
-- 7(a) loans by approval year. Shows the Great Recession cohorts clearly.
select
    f.approval_fy,
    round(sum(f.gross_approval) / 1e9, 2)                           as approved_billion,
    round(sum(f.gross_charge_off_amount) / 1e9, 2)                  as charged_off_billion,
    round(100.0 * sum(f.gross_charge_off_amount) / sum(f.gross_approval), 1) as pct_of_dollars_charged_off
from marts.fct_loan f
join marts.dim_program p using (program_key)
where p.program = '7(a)' and f.is_disbursed and f.approval_fy between 2000 and 2016
group by all
order by f.approval_fy;
