with daily_total as (
    select sum(recognized_revenue) as revenue
    from {{ ref('mart_daily_sales') }}
),
orders_total as (
    select sum(recognized_revenue) as revenue
    from {{ ref('fct_orders') }}
)

select
    daily_total.revenue as daily_revenue,
    orders_total.revenue as order_revenue
from daily_total
cross join orders_total
where abs(coalesce(daily_total.revenue, 0) - coalesce(orders_total.revenue, 0)) > 0.01
