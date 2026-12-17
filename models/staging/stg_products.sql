{{ config(tags=['staging']) }}

select
    cast(product_id as string) as product_id,
    trim(cast(product_name as string)) as product_name,
    lower(trim(cast(category as string))) as category,
    lower(trim(cast(brand as string))) as brand,
    safe_cast(unit_cost as numeric) as unit_cost,
    safe_cast(list_price as numeric) as list_price,
    safe_cast(is_active as bool) as is_active
from {{ source('marketplace_raw', 'raw_products') }}
