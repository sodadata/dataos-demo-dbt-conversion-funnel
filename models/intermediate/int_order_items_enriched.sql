/*
  Enrich orders with product category by linking through purchase events.
  A purchase event carries an order_id and is associated with the customer's
  most recent add_to_cart event (which carries a product_id).
*/

with orders as (
    select * from {{ ref('stg_orders') }}
),

purchase_events as (
    select
        customer_id,
        order_id,
        occurred_at as purchase_event_at
    from {{ ref('stg_events') }}
    where event_type = 'purchase'
      and order_id is not null
),

cart_events as (
    select
        customer_id,
        product_id,
        occurred_at as cart_event_at
    from {{ ref('stg_events') }}
    where event_type = 'add_to_cart'
      and product_id is not null
),

-- Match each purchase to the most recent add_to_cart for the same customer
purchase_with_product as (
    select
        p.order_id,
        p.customer_id,
        c.product_id,
        row_number() over (
            partition by p.order_id
            order by c.cart_event_at desc
        ) as rn
    from purchase_events p
    left join cart_events c
        on p.customer_id = c.customer_id
       and c.cart_event_at <= p.purchase_event_at
),

best_match as (
    select order_id, customer_id, product_id
    from purchase_with_product
    where rn = 1
),

products as (
    select * from {{ ref('stg_products') }}
)

select
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_total,
    o.ordered_at,
    pr.category as product_category
from orders o
left join best_match bm on o.order_id = bm.order_id
left join products pr   on bm.product_id = pr.product_id
