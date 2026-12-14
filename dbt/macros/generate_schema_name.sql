-- Use the folder's schema name as-is (staging, operational, marts) instead of
-- dbt's default "<target>_<schema>" prefix, so the database reads cleanly.
{% macro generate_schema_name(custom_schema_name, node) -%}
    {{ custom_schema_name if custom_schema_name else target.schema }}
{%- endmacro %}
