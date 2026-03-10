with source as (
    select * from {{ source('raw', 'orders') }}
)

select
    id            as order_id,
    customer_id,
    status        as order_status,
    total         as order_total,
    ordered_at
from source
