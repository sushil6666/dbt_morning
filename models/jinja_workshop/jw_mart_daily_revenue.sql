{{ config(materialized='table', tags=['jinja_workshop']) }}

{# Only non-sensitive labels belong in generated SQL and warehouse columns. #}
{% set currency = var('jw_currency', 'USD') %}
{% set deployment = env_var('DBT_JW_DEPLOYMENT', 'workshop') %}

select
    visit_date,
    count(*) as paid_ticket_count,
    sum(quantity) as admissions,
    sum(gross_revenue) as gross_revenue,
    sum(discount_amount) as discount_amount,
    sum(net_revenue) as net_revenue,
    {{ jw_channel_revenue('net_revenue') }},
    {{ jw_safe_divide('sum(net_revenue)', 'sum(quantity)') }} as revenue_per_admission,
    {{ jw_sql_literal(currency) }} as currency_code,
    {{ jw_sql_literal(deployment) }} as deployment_label
from {{ ref('jw_int_ticket_revenue') }}
group by visit_date
