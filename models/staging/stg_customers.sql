{{ config(tags=['staging']) }}

select
    cast(customer_id as string) as customer_id,
    trim(cast(city as string)) as city,
    upper(trim(cast(state as string))) as state,
    lower(trim(cast(region as string))) as region,
    safe_cast(signup_date as date) as signup_date
from {{ source('marketplace_raw', 'raw_customers') }}
