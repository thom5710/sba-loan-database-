-- Charge-off rate by Census region and approval era (7(a), resolved).
-- A program view by region, not a ranking of places to lend.
select
    g.census_region,
    case when f.approval_fy between 2000 and 2004 then 'FY2000-04'
         when f.approval_fy between 2005 and 2008 then 'FY2005-08'
         else 'FY2009-16' end                                       as era,
    count(*)                                                        as resolved_loans,
    round(100.0 * avg(f.is_charged_off::int), 1)                    as chargeoff_rate_pct
from marts.fct_loan f
join marts.dim_program p   using (program_key)
join marts.dim_geography g using (geography_key)
where p.program = '7(a)' and f.approval_fy between 2000 and 2016
  and (f.is_charged_off or f.is_paid_in_full)
  and g.census_region not in ('Unknown')
group by all
order by g.census_region, era;
