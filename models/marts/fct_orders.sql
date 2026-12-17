{{ config(
    tags=['marts'],
    partition_by={"field": "order_date", "data_type": "date"},
    cluster_by=["customer_id", "order_status"]
) }}

with order_items_rollup as (
    select
        order_id,
        count(*) as item_count,
        count(distinct product_id) as distinct_product_count,
        sum(quantity) as total_quantity,
        sum(if(is_revenue_eligible, gross_item_sales, 0)) as gross_merchandise_value,
        sum(if(is_revenue_eligible, item_discount_applied, 0)) as item_discount_amount,
        sum(if(is_revenue_eligible, allocated_order_discount, 0)) as allocated_order_discount,
        sum(if(is_revenue_eligible, recognized_item_revenue, 0)) as net_merchandise_revenue,
        sum(if(is_revenue_eligible, item_cogs, 0)) as cost_of_goods_sold
    from {{ ref('int_order_items_enriched') }}
    group by order_id
)

select
    o.order_id,
    o.customer_id,
    c.region as customer_region,
    date(o.created_at) as order_date,
    o.created_at as order_created_at,
    o.paid_at,
    o.delivered_at,
    o.cancelled_at,
    o.estimated_delivery_at,
    o.order_status,
    o.payment_method,
    o.sales_channel,
    o.currency,
    coalesce(i.item_count, 0) as item_count,
    coalesce(i.distinct_product_count, 0) as distinct_product_count,
    coalesce(i.total_quantity, 0) as total_quantity,
    coalesce(i.gross_merchandise_value, 0) as gross_merchandise_value,
    coalesce(i.item_discount_amount, 0) as item_discount_amount,
    coalesce(i.allocated_order_discount, 0) as order_discount_amount,
    coalesce(i.item_discount_amount, 0) + coalesce(i.allocated_order_discount, 0) as total_discount_amount,
    coalesce(i.net_merchandise_revenue, 0) as net_merchandise_revenue,
    if(o.order_status in ('paid', 'shipped', 'delivered'), o.shipping_fee, 0) as recognized_shipping_revenue,
    coalesce(i.net_merchandise_revenue, 0)
      + if(o.order_status in ('paid', 'shipped', 'delivered'), o.shipping_fee, 0) as recognized_revenue,
    coalesce(i.cost_of_goods_sold, 0) as cost_of_goods_sold,
    coalesce(i.net_merchandise_revenue, 0) - coalesce(i.cost_of_goods_sold, 0) as gross_profit,
    o.order_status in ('paid', 'shipped', 'delivered') as is_revenue_eligible
from {{ ref('stg_orders') }} o
left join order_items_rollup i using (order_id)
left join {{ ref('dim_customers') }} c using (customer_id)
