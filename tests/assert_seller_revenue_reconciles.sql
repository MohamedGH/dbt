with seller_total as (
    select sum(recognized_item_revenue) as revenue
    from {{ ref('mart_seller_performance') }}
),
line_total as (
    select sum(recognized_item_revenue) as revenue
    from {{ ref('fct_order_items') }}
)

select
    seller_total.revenue as seller_revenue,
    line_total.revenue as line_revenue
from seller_total
cross join line_total
where abs(coalesce(seller_total.revenue, 0) - coalesce(line_total.revenue, 0)) > 0.01
