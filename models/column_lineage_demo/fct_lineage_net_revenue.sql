{{ config(materialized='table', tags=['column_lineage_demo']) }}

with orders as (
    select
        order_id,
        order_date,
        quantity,
        unit_price,
        gross_revenue
    from {{ ref('int_lineage_order_revenue') }}
),

refunds as (
    select
        order_id,
        refund_amount
    from {{ ref('int_lineage_refunds_by_order') }}
)

select
    orders.order_id,
    orders.order_date,
    orders.quantity,
    orders.unit_price,
    orders.gross_revenue,
    cast(coalesce(refunds.refund_amount, 0) as number(14, 2)) as refund_amount,
    cast(
        orders.gross_revenue - coalesce(refunds.refund_amount, 0)
        as number(14, 2)
    ) as net_revenue
from orders
left join refunds
    on orders.order_id = refunds.order_id
