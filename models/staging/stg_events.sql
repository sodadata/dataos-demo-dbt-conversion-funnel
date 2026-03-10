with source as (
    select * from {{ source('raw', 'events') }}
)

select
    id                                        as event_id,
    event_type,
    user_id                                   as customer_id,
    properties ->> 'page'                     as page,
    (properties ->> 'product_id')::integer    as product_id,
    (properties ->> 'order_id')::integer      as order_id,
    occurred_at
from source
