-- md5 of the columns joined with '|'. Nulls become '~' first: concat_ws skips
-- nulls, which would let ('A', null) and (null, 'A') hash to the same key.
{% macro surrogate_key(cols) -%}
md5(concat_ws('|'{% for c in cols %}, coalesce(cast({{ c }} as varchar), '~'){% endfor %}))
{%- endmacro %}
