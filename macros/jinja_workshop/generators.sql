{% macro jw_staging_projection() -%}
    {# Closed, reviewed mapping: expressions are code; aliases are identifiers. #}
    {% set columns = [
        ('cast(ticket_id as varchar)', 'ticket_id'),
        ('cast(visit_date as date)', 'visit_date'),
        (jw_normalize_text('channel'), 'channel'),
        ('cast(quantity as integer)', 'quantity'),
        ('cast(unit_price as number(12, 2))', 'unit_price'),
        ('cast(discount_pct as number(5, 2))', 'discount_pct'),
        (jw_normalize_text('status'), 'status')
    ] %}
    {% for expression, alias in columns %}
        {{ expression }} as {{ alias }}{% if not loop.last %},{% endif %}
    {% endfor %}
{%- endmacro %}

{% macro jw_channel_revenue(amount_expression, channel_expression='channel', channels=none) -%}
    {% set selected_channels = jw_channels() if channels is none else channels %}
    {% if selected_channels is string or selected_channels is not sequence or selected_channels | length == 0 %}
        {% do exceptions.raise_compiler_error('jw_channel_revenue expects a nonempty list of supported channels') %}
    {% endif %}
    {% if selected_channels | unique | list | length != selected_channels | length %}
        {% do exceptions.raise_compiler_error('jw_channel_revenue channels must be unique') %}
    {% endif %}
    {% for channel in selected_channels %}
        {% if channel not in jw_channels() %}
            {% do exceptions.raise_compiler_error('Unsupported jw_channel_revenue channel: ' ~ channel) %}
        {% endif %}
        sum(case when {{ channel_expression }} = {{ jw_sql_literal(channel) }}
            then {{ amount_expression }} else 0 end) as {{ channel }}_revenue{% if not loop.last %},{% endif %}
    {% endfor %}
{%- endmacro %}
