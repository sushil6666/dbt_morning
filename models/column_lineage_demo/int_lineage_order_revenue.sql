{{ config(materialized='view', tags=['column_lineage_demo']) }}

select
    order_id,
    order_date,
    quantity,
    unit_price,
    cast(quantity * unit_price as number(14, 2)) as gross_revenue
from {{ ref('stg_lineage_orders') }}
