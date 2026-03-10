/*
  Sessionize customer events using a 30-minute inactivity gap.
  For each session, track which funnel steps were reached:
    1. page_view  →  2. add_to_cart  →  3. purchase
*/

with events as (
    select * from {{ ref('stg_events') }}
    where customer_id is not null
),

with_previous as (
    select
        *,
        lag(occurred_at) over (
            partition by customer_id order by occurred_at
        ) as prev_occurred_at
    from events
),

with_session_boundary as (
    select
        *,
        case
            when prev_occurred_at is null then 1
            when occurred_at - prev_occurred_at > interval '30 minutes' then 1
            else 0
        end as is_new_session
    from with_previous
),

with_session_id as (
    select
        *,
        sum(is_new_session) over (
            partition by customer_id
            order by occurred_at
            rows unbounded preceding
        ) as session_seq
    from with_session_boundary
),

sessions as (
    select
        customer_id,
        session_seq                                          as session_number,
        min(occurred_at)                                     as session_start,
        max(occurred_at)                                     as session_end,
        count(*)                                             as events_in_session,
        bool_or(event_type = 'page_view')                    as reached_page_view,
        bool_or(event_type = 'add_to_cart')                  as reached_add_to_cart,
        bool_or(event_type = 'purchase')                     as reached_purchase
    from with_session_id
    group by customer_id, session_seq
)

select
    {{ dbt_utils.generate_surrogate_key(['customer_id', 'session_number']) }} as session_id,
    customer_id,
    session_number,
    session_start,
    session_end,
    events_in_session,
    reached_page_view,
    reached_add_to_cart,
    reached_purchase
from sessions
