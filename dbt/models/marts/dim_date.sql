-- Calendar with federal fiscal year (Oct 1 start). Role-played in fct_loan
-- as approval date and outcome date.
with d as (
    select unnest(generate_series(date '1990-10-01', date '2027-12-31', interval 1 day))::date as date_day
)
select
    cast(strftime(date_day, '%Y%m%d') as integer)        as date_key,
    date_day,
    year(date_day)                                       as calendar_year,
    quarter(date_day)                                    as calendar_quarter,
    month(date_day)                                      as month_num,
    strftime(date_day, '%b')                             as month_name,
    case when month(date_day) >= 10 then year(date_day) + 1 else year(date_day) end as fiscal_year,
    ((month(date_day) + 2) % 12) // 3 + 1                as fiscal_quarter,
    (year(date_day) // 10) * 10                          as decade
from d
