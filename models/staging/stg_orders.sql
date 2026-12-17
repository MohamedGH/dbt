{{ config(tags=['staging']) }}

select
    cast(order_id as string) as order_id,
    cast(customer_id as string) as customer_id,
    lower(trim(cast(order_status as string))) as order_status,
    safe_cast(created_at as timestamp) as created_at,
    safe_cast(paid_at as timestamp) as paid_at,
    safe_cast(delivered_at as timestamp) as delivered_at,
    safe_cast(cancelled_at as timestamp) as cancelled_at,
    safe_cast(estimated_delivery_at as timestamp) as estimated_delivery_at,
    lower(trim(cast(payment_method as string))) as payment_method,
    lower(trim(cast(sales_channel as string))) as sales_channel,
    coalesce(safe_cast(shipping_fee as numeric), 0) as shipping_fee,
    coalesce(safe_cast(order_discount as numeric), 0) as order_discount,
    upper(coalesce(cast(currency as string), 'EUR')) as currency
from {{ source('marketplace_raw', 'raw_orders') }}
