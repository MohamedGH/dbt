select
    order_id,
    recognized_revenue
from {{ ref('fct_orders') }}
where recognized_revenue < 0
