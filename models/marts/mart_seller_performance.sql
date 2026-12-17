{{ config(tags=['marts']) }}

with seller_metrics as (
    select
        seller_id,
        count(distinct if(is_revenue_eligible, order_id, null)) as eligible_orders_count,
        countif(is_revenue_eligible) as eligible_order_lines_count,
        sum(if(is_revenue_eligible, quantity, 0)) as units_sold,
        sum(recognized_item_revenue) as recognized_item_revenue,
        sum(if(is_revenue_eligible, item_cogs, 0)) as cost_of_goods_sold,
        sum(if(is_revenue_eligible, recognized_item_revenue - item_cogs, 0)) as gross_profit
    from {{ ref('int_order_items_enriched') }}
    group by seller_id
)

select
    s.seller_id,
    s.seller_name,
    s.region,
    s.state,
    s.seller_tier,
    coalesce(m.eligible_orders_count, 0) as eligible_orders_count,
    coalesce(m.eligible_order_lines_count, 0) as eligible_order_lines_count,
    coalesce(m.units_sold, 0) as units_sold,
    coalesce(m.recognized_item_revenue, 0) as recognized_item_revenue,
    coalesce(m.cost_of_goods_sold, 0) as cost_of_goods_sold,
    coalesce(m.gross_profit, 0) as gross_profit,
    safe_divide(m.gross_profit, nullif(m.recognized_item_revenue, 0)) as gross_margin_rate
from {{ ref('dim_sellers') }} s
left join seller_metrics m using (seller_id)
