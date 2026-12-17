{{ config(tags=['marts']) }}

select
    seller_id,
    seller_name,
    city,
    state,
    region,
    created_at as seller_created_date,
    seller_tier
from {{ ref('stg_sellers') }}
