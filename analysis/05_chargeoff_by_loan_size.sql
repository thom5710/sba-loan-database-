-- Small loans vs. large loans. 7(a), FY2000-2016, resolved.
select
    case
        when f.gross_approval <   50000 then '1. Under $50K'
        when f.gross_approval <  150000 then '2. $50K-150K'
        when f.gross_approval <  350000 then '3. $150K-350K'
        when f.gross_approval < 1000000 then '4. $350K-1M'
        else                                 '5. $1M+'
    end                                                             as loan_size,
    count(*)                                                        as resolved_loans,
    round(100.0 * avg(f.is_charged_off::int), 1)                    as chargeoff_rate_pct,
    round(100.0 * avg((p.processing_method = 'SBA Express Program')::int), 1) as pct_sba_express
from marts.fct_loan f
join marts.dim_program p using (program_key)
where p.program = '7(a)' and f.approval_fy between 2000 and 2016
  and (f.is_charged_off or f.is_paid_in_full)
group by all
order by loan_size;
