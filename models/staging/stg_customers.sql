with source as (
    select * from {{ source('raw', 'customers') }}
)

select
    id          as customer_id,
    name        as customer_name,
    email       as customer_email,
    region,
    created_at
from source
