{% macro jw_sql_literal(value) -%}
    {# Public API: non-secret string -> SQL string literal; never use for identifiers. #}
    {% if value is not string %}
        {% do exceptions.raise_compiler_error('jw_sql_literal expects a string') %}
    {% endif %}
    '{{ value | replace("'", "''") }}'
{%- endmacro %}

{% macro jw_normalize_text(expression) -%}
    nullif(lower(trim({{ expression }})), '')
{%- endmacro %}

{% macro jw_safe_divide(numerator, denominator) -%}
    {# SQL expressions are trusted project code, not arbitrary user input. #}
    (cast(({{ numerator }}) as number(38, 6)) / nullif(({{ denominator }}), 0))
{%- endmacro %}

{% macro jw_channels() %}
    {# Stable schema contract: adding a channel requires docs/tests and consumer review. #}
    {% do return(['online', 'gate', 'partner']) %}
{% endmacro %}
