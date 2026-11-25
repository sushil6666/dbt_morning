{{ config(materialized='view', tags=['jinja_workshop']) }}

{% set amount_expressions = [
    ('quantity * unit_price', 'gross_revenue'),
    ('quantity * unit_price * discount_pct / 100.0', 'discount_amount'),
    ('quantity * unit_price * (1 - discount_pct / 100.0)', 'net_revenue')
] %}

select
    ticket_id,
    visit_date,
    channel,
    quantity,
    unit_price,
    discount_pct,
    status,
    {% for expression, alias in amount_expressions %}
    cast({{ expression }} as number(14, 2)) as {{ alias }}{% if not loop.last %},{% endif %}
    {% endfor %}
from {{ ref('jw_stg_tickets') }}
where status = 'paid'
