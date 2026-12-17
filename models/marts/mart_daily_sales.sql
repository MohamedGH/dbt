{{ config(
    tags=['marts'],
    partition_by={"field": "order_date", "data_type": "date"},
    cluster_by=["customer_region", "sales_channel"]
) }}

select
    order_date,
    coalesce(customer_region, 'unknown') as customer_region,
    coalesce(sales_channel, 'unknown') as sales_channel,
    count(*) as all_orders_count,
    countif(is_revenue_eligible) as eligible_orders_count,
    countif(order_status = 'cancelled') as cancelled_orders_count,
    countif(order_status = 'refunded') as refunded_orders_count,
    sum(gross_merchandise_value) as gross_merchandise_value,
    sum(total_discount_amount) as total_discount_amount,
    sum(net_merchandise_revenue) as net_merchandise_revenue,
    sum(recognized_shipping_revenue) as recognized_shipping_revenue,
    sum(recognized_revenue) as recognized_revenue,
    sum(cost_of_goods_sold) as cost_of_goods_sold,
    sum(gross_profit) as gross_profit,
    safe_divide(sum(gross_profit), nullif(sum(net_merchandise_revenue), 0)) as gross_margin_rate
from {{ ref('fct_orders') }}
group by 1, 2, 3
