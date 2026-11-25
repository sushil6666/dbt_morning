{% macro jw_inspect_mart() %}
    {# ref remains visible during parsing. This operation is read-only. #}
    {% set relation = ref('jw_mart_daily_revenue') %}
    {% if execute %}
        {% set sql %}
            select count(*) as day_count, sum(net_revenue) as net_revenue
            from {{ relation }}
        {% endset %}
        {% set result = run_query(sql) %}
        {% if result is not none and result.rows | length > 0 %}
            {% do log('Workshop mart ' ~ relation ~ ': days=' ~ result.rows[0][0]
                ~ ', revenue=' ~ result.rows[0][1], info=true) %}
        {% endif %}
    {% endif %}
{% endmacro %}
