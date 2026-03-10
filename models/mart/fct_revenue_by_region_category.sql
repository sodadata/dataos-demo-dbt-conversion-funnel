/*
  Daily revenue breakdown by region and product category.
  Enables drill-down analysis that the flat revenue_daily table cannot provide.
*/

with enriched_orders as (
    select * from {{ ref('int_order_items_enriched') }}
    where order_status in ('completed', 'shipped')
),

customers as (
    select customer_id, region from {{ ref('stg_customers') }}
)

select
    o.ordered_at::date              as date,
    c.region,
    coalesce(o.product_category, 'Unknown') as product_category,
    count(*)                        as order_count,
    sum(o.order_total)              as total_revenue,
    avg(o.order_total)              as avg_order_value
from enriched_orders o
join customers c on o.customer_id = c.customer_id
group by o.ordered_at::date, c.region, coalesce(o.product_category, 'Unknown')
order by date, region
