with product_total as (
    select sum(recognized_item_revenue) as revenue
    from {{ ref('mart_product_performance') }}
),
line_total as (
    select sum(recognized_item_revenue) as revenue
    from {{ ref('fct_order_items') }}
)

select
    product_total.revenue as product_revenue,
    line_total.revenue as line_revenue
from product_total
cross join line_total
where abs(coalesce(product_total.revenue, 0) - coalesce(line_total.revenue, 0)) > 0.01
