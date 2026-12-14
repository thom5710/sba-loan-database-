-- How often do SBA-backed loans end up charged off, by the fiscal year they
-- were approved? Rate = charged off / (charged off + paid in full), so open
-- loans don't drag the rate down. For cohorts that are still mostly open this
-- rate is biased UP: loans that fail early resolve first. The last column
-- (charged off / all disbursed) is a floor that can only rise over time.
select
    f.approval_fy,
    p.program,
    count(*)                                                        as disbursed_loans,
    round(100.0 * avg((not f.is_resolved)::int), 1)                 as pct_still_open,
    round(100.0 * sum(f.is_charged_off::int)
          / nullif(sum((f.is_charged_off or f.is_paid_in_full)::int), 0), 1) as chargeoff_rate_pct,
    round(100.0 * avg(f.is_charged_off::int), 1)                    as chargeoff_pct_of_all_disbursed
from marts.fct_loan f
join marts.dim_program p using (program_key)
where f.is_disbursed
group by all
order by p.program, f.approval_fy;
