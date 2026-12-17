# Data model and business rules

## Grain and relationships

| Model | Grain | Primary key | Main relationships |
| --- | --- | --- | --- |
| `dim_customers` | One row per customer | `customer_id` | One-to-many with `fct_orders` |
| `dim_products` | One row per product | `product_id` | One-to-many with `fct_order_items` |
| `dim_sellers` | One row per seller | `seller_id` | One-to-many with `fct_order_items` |
| `fct_orders` | One row per order | `order_id` | Customer dimension |
| `fct_order_items` | One row per order line | `line_item_id` | Orders, products and sellers |
| `mart_daily_sales` | Date × customer region × channel | Composite grain | Aggregates `fct_orders` |
| `mart_seller_performance` | One row per seller | `seller_id` | Aggregates `fct_order_items` |
| `mart_product_performance` | One row per product | `product_id` | Aggregates `fct_order_items` |

An order may contain items supplied by multiple sellers. Therefore `seller_id` belongs to the order-item fact, not to the order header.

## Metric definitions

- `gross_merchandise_value`: quantity × unit price for revenue-eligible order lines, before discounts.
- `item_discount_amount`: item-level discount, capped at the line gross value.
- `order_discount_amount`: order-header discount, applied once at order grain. In the line fact, it is allocated proportionally to each line's net item value so seller / product revenue reconciles.
- `net_merchandise_revenue`: eligible GMV less item and order discounts, floored at zero.
- `recognized_revenue`: net merchandise revenue plus the order shipping fee.
- `cost_of_goods_sold`: quantity × product unit cost for eligible order lines.
- `gross_profit`: net merchandise revenue less COGS. Shipping costs are not present in the sample and are not estimated.

## Recognition policy

Statuses `paid`, `shipped` and `delivered` are treated as revenue eligible. `pending`, `processing`, `cancelled` and `refunded` are retained for operational reporting but contribute zero recognized revenue. This simplified policy should be replaced by the accounting policy of a real business before production use.

## Data quality

Generic schema tests validate keys, accepted statuses and referential integrity. Singular tests check non-negative revenue / quantities and reconcile daily order revenue, seller item revenue and product item revenue. The seeds are small fixtures designed for repeatable local development, not statistically representative data.
