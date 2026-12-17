{{ config(tags=['staging']) }}

select
    cast(seller_id as string) as seller_id,
    trim(cast(seller_name as string)) as seller_name,
    trim(cast(city as string)) as city,
    upper(trim(cast(state as string))) as state,
    lower(trim(cast(region as string))) as region,
    safe_cast(created_at as date) as created_at,
    lower(trim(cast(seller_tier as string))) as seller_tier
from {{ source('marketplace_raw', 'raw_sellers') }}
