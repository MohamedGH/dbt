{{ config(
    tags=['marts'],
    partition_by={"field": "order_date", "data_type": "date"},
    cluster_by=["seller_id", "product_id"]
) }}

select
    line_item_id,
    order_id,
    customer_id,
    product_id,
    seller_id,
    order_date,
    order_status,
    sales_channel,
    seller_region,
    product_category,
    currency,
    quantity,
    unit_price,
    gross_item_sales,
    item_discount_applied as item_discount_amount,
    allocated_order_discount,
    recognized_item_revenue,
    if(is_revenue_eligible, item_cogs, 0) as cost_of_goods_sold,
    recognized_item_revenue - if(is_revenue_eligible, item_cogs, 0) as gross_profit,
    is_revenue_eligible
from {{ ref('int_order_items_enriched') }}
