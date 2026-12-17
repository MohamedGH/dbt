{{ config(tags=['marts']) }}

with product_metrics as (
    select
        product_id,
        count(distinct if(is_revenue_eligible, order_id, null)) as eligible_orders_count,
        countif(is_revenue_eligible) as eligible_order_lines_count,
        sum(if(is_revenue_eligible, quantity, 0)) as units_sold,
        sum(if(is_revenue_eligible, gross_item_sales, 0)) as gross_merchandise_value,
        sum(if(is_revenue_eligible, item_discount_amount, 0)) as item_discount_amount,
        sum(if(is_revenue_eligible, allocated_order_discount, 0)) as allocated_order_discount,
        sum(recognized_item_revenue) as recognized_item_revenue,
        sum(cost_of_goods_sold) as cost_of_goods_sold,
        sum(gross_profit) as gross_profit
    from {{ ref('fct_order_items') }}
    group by product_id
)

select
    p.product_id,
    p.product_name,
    p.category,
    p.brand,
    p.is_active,
    coalesce(m.eligible_orders_count, 0) as eligible_orders_count,
    coalesce(m.eligible_order_lines_count, 0) as eligible_order_lines_count,
    coalesce(m.units_sold, 0) as units_sold,
    coalesce(m.gross_merchandise_value, 0) as gross_merchandise_value,
    coalesce(m.item_discount_amount, 0) + coalesce(m.allocated_order_discount, 0) as total_discount_amount,
    coalesce(m.recognized_item_revenue, 0) as recognized_item_revenue,
    coalesce(m.cost_of_goods_sold, 0) as cost_of_goods_sold,
    coalesce(m.gross_profit, 0) as gross_profit,
    safe_divide(m.gross_profit, nullif(m.recognized_item_revenue, 0)) as gross_margin_rate
from {{ ref('dim_products') }} p
left join product_metrics m using (product_id)
