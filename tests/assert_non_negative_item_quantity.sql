select
    line_item_id,
    quantity
from {{ ref('fct_order_items') }}
where quantity < 0
