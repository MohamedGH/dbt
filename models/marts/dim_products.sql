{{ config(tags=['marts']) }}

select
    product_id,
    product_name,
    category,
    brand,
    unit_cost,
    list_price,
    safe_divide(list_price - unit_cost, nullif(list_price, 0)) as expected_unit_margin_rate,
    is_active
from {{ ref('stg_products') }}
