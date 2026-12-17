{{ config(tags=['marts']) }}

select
    customer_id,
    city,
    state,
    region,
    signup_date
from {{ ref('stg_customers') }}
