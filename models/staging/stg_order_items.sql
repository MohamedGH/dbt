{{ config(tags=['staging']) }}

select
    cast(line_item_id as string) as line_item_id,
    cast(order_id as string) as order_id,
    cast(product_id as string) as product_id,
    cast(seller_id as string) as seller_id,
    safe_cast(quantity as int64) as quantity,
    safe_cast(unit_price as numeric) as unit_price,
    coalesce(safe_cast(item_discount as numeric), 0) as item_discount
from {{ source('marketplace_raw', 'raw_order_items') }}
