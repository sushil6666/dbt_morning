{{ config(materialized='view', tags=['column_lineage_demo']) }}

-- Aggregate before joining to orders so multiple refunds cannot multiply revenue.
select
    order_id,
    cast(sum(refund_amount) as number(14, 2)) as refund_amount
from {{ ref('stg_lineage_refunds') }}
group by order_id
