{{ config(materialized='view', tags=['column_lineage_demo']) }}

select
    cast(refund_id as integer) as refund_id,
    cast(order_id as integer) as order_id,
    cast(refund_amount as number(12, 2)) as refund_amount
from {{ ref('lineage_demo_refunds') }}
