/*
  Daily conversion funnel metrics.
  Shows how many sessions reached each step of the funnel and conversion rates.
*/

with sessions as (
    select * from {{ ref('int_customer_events_sessionized') }}
),

daily as (
    select
        session_start::date                              as date,
        count(*)                                         as total_sessions,
        count(*) filter (where reached_page_view)        as sessions_with_page_view,
        count(*) filter (where reached_add_to_cart)      as sessions_with_add_to_cart,
        count(*) filter (where reached_purchase)         as sessions_with_purchase
    from sessions
    group by session_start::date
)

select
    date,
    total_sessions,
    sessions_with_page_view,
    sessions_with_add_to_cart,
    sessions_with_purchase,
    case
        when sessions_with_page_view > 0
        then round(sessions_with_add_to_cart::numeric / sessions_with_page_view, 4)
        else 0
    end as view_to_cart_rate,
    case
        when sessions_with_add_to_cart > 0
        then round(sessions_with_purchase::numeric / sessions_with_add_to_cart, 4)
        else 0
    end as cart_to_purchase_rate
from daily
order by date
