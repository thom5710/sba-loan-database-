-- Data-quality facts worth knowing before using the data.
select 'Raw rows pulled' as check_name, (select count(*) from staging.stg_sba__loans)::varchar as result
union all select 'Loans after de-duplication', (select count(*) from operational.op_loan)::varchar
union all select 'Funded loans sharing a key (kept, suffixed)', (select count(*) from operational.op_loan where loan_key like '%-%')::varchar
union all select 'Loans matched to a county FIPS (%)',
    (select round(100.0 * avg((l2.county_fips is not null)::int), 2) from operational.op_loan l join operational.op_location l2 using (location_id))::varchar
union all select 'Loans with a valid 6-digit NAICS, FY2000+ (%)',
    (select round(100.0 * avg((industry_key <> 'UNKNOWN')::int), 1) from marts.fct_loan)::varchar
union all select 'Charge-off amount > 110% of loan (flagged, kept)',
    (select count(*) from marts.fct_loan where gross_charge_off_amount > gross_approval * 1.1)::varchar
union all select '504 loans FY2010+ with status withheld (EXEMPT, %)',
    (select round(100.0 * avg((f.status_code = 'EXEMPT')::int), 1) from marts.fct_loan f join marts.dim_program p using (program_key) where p.program = '504' and f.approval_fy >= 2010 and f.is_disbursed)::varchar;
