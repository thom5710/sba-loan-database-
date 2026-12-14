-- Do franchise borrowers default less than independent businesses?
-- 7(a), FY2010-2016, resolved loans, split by business stage. Starts at FY2010
-- because business age looks backfilled with a default value in older files.
select
    b.business_stage,
    case when b.is_franchise then 'Franchise' else 'Independent' end as franchise,
    count(*)                                                        as resolved_loans,
    round(100.0 * avg(f.is_charged_off::int), 1)                    as chargeoff_rate_pct
from marts.fct_loan f
join marts.dim_program p  using (program_key)
join marts.dim_business b using (business_key)
where p.program = '7(a)' and f.approval_fy between 2010 and 2016
  and (f.is_charged_off or f.is_paid_in_full)
  and b.business_stage <> 'Unknown'
group by all
order by b.business_stage, franchise;
