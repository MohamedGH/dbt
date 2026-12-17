{{ config(tags=['intermediate']) }}

with order_items as (
    select * from {{ ref('stg_order_items') }}
),
products as (
    select * from {{ ref('stg_products') }}
),
orders as (
    select * from {{ ref('stg_orders') }}
),
sellers as (
    select * from {{ ref('stg_sellers') }}
),
base as (
    select
        oi.line_item_id,
        oi.order_id,
        o.customer_id,
        oi.product_id,
        oi.seller_id,
        o.created_at as order_created_at,
        date(o.created_at) as order_date,
        o.order_status,
        o.sales_channel,
        o.currency,
        oi.quantity,
        oi.unit_price,
        oi.item_discount,
        coalesce(p.unit_cost, 0) as unit_cost,
        coalesce(p.category, 'unknown') as product_category,
        coalesce(s.region, 'unknown') as seller_region,
        coalesce(o.order_discount, 0) as order_discount,
        oi.quantity * oi.unit_price as gross_item_sales,
        least(greatest(oi.item_discount, 0), oi.quantity * oi.unit_price) as item_discount_applied,
        greatest(
            (oi.quantity * oi.unit_price)
            - least(greatest(oi.item_discount, 0), oi.quantity * oi.unit_price),
            0
        ) as net_item_sales_before_order_discount,
        oi.quantity * coalesce(p.unit_cost, 0) as item_cogs,
        o.order_status in ('paid', 'shipped', 'delivered') as is_revenue_eligible
    from order_items oi
    left join products p using (product_id)
    left join orders o using (order_id)
    left join sellers s using (seller_id)
),
with_order_totals as (
    select
        *,
        sum(net_item_sales_before_order_discount) over (partition by order_id) as order_net_before_header_discount
    from base
)

select
    *,
    case
        when is_revenue_eligible and order_net_before_header_discount > 0
        then least(greatest(order_discount, 0), order_net_before_header_discount)
             * safe_divide(net_item_sales_before_order_discount, order_net_before_header_discount)
        else 0
    end as allocated_order_discount,
    case
        when is_revenue_eligible
        then greatest(
            net_item_sales_before_order_discount
            - case
                when order_net_before_header_discount > 0
                then least(greatest(order_discount, 0), order_net_before_header_discount)
                     * safe_divide(net_item_sales_before_order_discount, order_net_before_header_discount)
                else 0
              end,
            0
        )
        else 0
    end as recognized_item_revenue
from with_order_totals
