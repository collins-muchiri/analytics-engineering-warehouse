with source as (
    select * from {{ source('portfolio_raw', 'service_delivery') }}
)
select
    trim(delivery_id) as delivery_id,
    trim(programme_code) as programme_code,
    trim(geography_code) as geography_code,
    trim(partner_code) as partner_code,
    cast(delivered_date as date) as delivered_date,
    lower(trim(service_type)) as service_type,
    cast(quantity as integer) as quantity,
    cast(unit_cost as numeric(12, 2)) as unit_cost,
    lower(trim(status)) as status,
    cast(quantity as integer) * cast(unit_cost as numeric(12, 2)) as delivery_value
from source
