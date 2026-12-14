-- Hard rule: no lender field anywhere in the database.
-- Fails if any table or view has a column that looks like a lender, bank,
-- CDC or third-party-lender field, or SBA's lender ID (LocationID).
select table_schema, table_name, column_name
from information_schema.columns
where regexp_matches(lower(column_name), '(bank|lender|cdc_|fdic|ncua|locationid)')
  and lower(column_name) <> 'third_party_dollars'
