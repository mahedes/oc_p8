{% macro parse_num(expr) -%}
nullif(substring({{ expr }} from '^-?[0-9]+(?:\.[0-9]+)?'), '')::numeric
{%- endmacro %}