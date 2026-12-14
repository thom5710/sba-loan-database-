-- Which industries' loans are charged off most often? 7(a) loans approved
-- FY2000-2016 (old enough that nearly all have resolved), sectors with 5,000+ loans.
select
    i.sector_title,
    count(*)                                                        as resolved_loans,
    round(100.0 * avg(f.is_charged_off::int), 1)                    as chargeoff_rate_pct,
    round(median(f.gross_approval))                                 as median_loan
from marts.fct_loan f
join marts.dim_program p  using (program_key)
join marts.dim_industry i using (industry_key)
where p.program = '7(a)' and f.approval_fy between 2000 and 2016
  and (f.is_charged_off or f.is_paid_in_full)
  and i.sector_title <> 'Unknown'
group by all
having count(*) >= 5000
order by chargeoff_rate_pct desc;
