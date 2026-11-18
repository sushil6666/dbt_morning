{{ config(materialized='view', tags=['column_lineage_demo']) }}

select
    cast(order_id as integer) as order_id,
    cast(order_date as date) as order_date,
    cast(quantity as integer) as quantity,
    cast(unit_price as number(12, 2)) as unit_price
from {{ ref('lineage_demo_orders') }}
