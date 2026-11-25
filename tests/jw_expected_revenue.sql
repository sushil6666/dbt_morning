{{ config(tags=['jinja_workshop']) }}

with expected as (
    select
        column1::date as visit_date,
        column2::integer as paid_ticket_count,
        column3::integer as admissions,
        column4::number(14, 2) as gross_revenue,
        column5::number(14, 2) as discount_amount,
        column6::number(14, 2) as net_revenue,
        column7::number(14, 2) as online_revenue,
        column8::number(14, 2) as gate_revenue,
        column9::number(14, 2) as partner_revenue
    from values
        ('2025-10-01', 3, 6, 230, 10, 220, 90, 40, 90),
        ('2025-10-02', 3, 4, 130, 35, 95, 45, 50, 0)
), actual as (
    select * from {{ ref('jw_mart_daily_revenue') }}
)
select coalesce(e.visit_date, a.visit_date) as failing_date
from expected e
full outer join actual a on e.visit_date = a.visit_date
where e.visit_date is null or a.visit_date is null
   or a.paid_ticket_count is distinct from e.paid_ticket_count
   or a.admissions is distinct from e.admissions
   or a.gross_revenue is distinct from e.gross_revenue
   or a.discount_amount is distinct from e.discount_amount
   or a.net_revenue is distinct from e.net_revenue
   or a.online_revenue is distinct from e.online_revenue
   or a.gate_revenue is distinct from e.gate_revenue
   or a.partner_revenue is distinct from e.partner_revenue
   or abs(a.revenue_per_admission - e.net_revenue / nullif(e.admissions, 0)) > 0.00001
   or a.revenue_per_admission is null
   or a.currency_code is distinct from {{ jw_sql_literal(var('jw_currency', 'USD')) }}
   or a.deployment_label is distinct from {{ jw_sql_literal(env_var('DBT_JW_DEPLOYMENT', 'workshop')) }}
