-- Same rules as norm_county() in scripts/pull_reference.py: upper-case, strip
-- accents and the County/Parish suffix, Saint -> St, then drop every space and
-- punctuation mark, so 'LA PORTE' meets 'LaPorte' and 'DONA ANA' meets 'Doña Ana'.
{% macro norm_county(col) -%}
regexp_replace(
  regexp_replace(
    regexp_replace(
      regexp_replace(
        upper(trim(strip_accents({{ col }}))),
        '\s+(COUNTY|PARISH|BOROUGH|CENSUS AREA|CITY AND BOROUGH|MUNICIPALITY|MUNICIPIO|PLANNING REGION)$', ''),
      '^SAINTE\s', 'STE '),
    '^SAINT\s', 'ST '),
  '[^A-Z0-9]', '', 'g')
{%- endmacro %}
