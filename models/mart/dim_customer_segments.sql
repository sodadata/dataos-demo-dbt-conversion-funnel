/*
  Customer segmentation by lifetime value tier and activity status.
  Deliberately excludes customer_email (PII) — use stg_customers for PII lookups.
*/

with customers as (
    select * from {{ ref('stg_customers') }}
),

orders as (
    select * from {{ ref('stg_orders') }}
),

sessions as (
    select * from {{ ref('int_customer_events_sessionized') }}
),

order_summary as (
    select
        customer_id,
        count(*)                        as total_orders,
        coalesce(sum(order_total), 0)   as lifetime_value,
        min(ordered_at)                 as first_order_at,
        max(ordered_at)                 as last_order_at
    from orders
    group by customer_id
),

session_summary as (
    select
        customer_id,
        count(*)                        as total_sessions,
        max(session_end)                as last_session_at
    from sessions
    group by customer_id
),

combined as (
    select
        c.customer_id,
        c.customer_name,
        c.region,
        coalesce(os.total_orders, 0)        as total_orders,
        coalesce(os.lifetime_value, 0)      as lifetime_value,
        os.first_order_at,
        os.last_order_at,
        coalesce(ss.total_sessions, 0)      as total_sessions,
        ss.last_session_at,
        extract(day from now() - os.last_order_at)::integer as days_since_last_order
    from customers c
    left join order_summary os on c.customer_id = os.customer_id
    left join session_summary ss on c.customer_id = ss.customer_id
),

segmented as (
    select
        *,
        case
            when lifetime_value >= 150 then 'high'
            when lifetime_value >= 50  then 'medium'
            else 'low'
        end as value_segment,
        case
            when days_since_last_order is null      then 'prospect'
            when days_since_last_order <= 14        then 'active'
            when days_since_last_order <= 30        then 'at_risk'
            else 'churned'
        end as activity_status
    from combined
)

select
    customer_id,
    customer_name,
    region,
    total_orders,
    lifetime_value,
    first_order_at,
    last_order_at,
    total_sessions,
    last_session_at,
    days_since_last_order,
    value_segment,
    activity_status,
    value_segment || '_' || activity_status as segment_label
from segmented
