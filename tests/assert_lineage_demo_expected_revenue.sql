{{ config(tags=['column_lineage_demo']) }}

-- Fixed expected values validate partial refunds, full refunds, and absent refunds.
with expected as (
    select
        column1::integer as order_id,
        column2::number(14, 2) as gross_revenue,
        column3::number(14, 2) as refund_amount,
        column4::number(14, 2) as net_revenue
    from values
        (1001, 100.00, 30.00, 70.00),
        (1002, 75.00, 75.00, 0.00),
        (1003, 80.00, 0.00, 80.00),
        (1004, 120.00, 0.00, 120.00)
),

actual as (
    select
        order_id,
        gross_revenue,
        refund_amount,
        net_revenue
    from {{ ref('fct_lineage_net_revenue') }}
)

select
    coalesce(expected.order_id, actual.order_id) as order_id
from expected
full outer join actual
    on expected.order_id = actual.order_id
where expected.order_id is null
    or actual.order_id is null
    or actual.gross_revenue is distinct from expected.gross_revenue
    or actual.refund_amount is distinct from expected.refund_amount
    or actual.net_revenue is distinct from expected.net_revenue
