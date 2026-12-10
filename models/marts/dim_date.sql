with dates as (
    select distinct delivered_date as date_day
    from {{ ref('stg_service_delivery') }}
)
select
    cast(to_char(date_day, 'YYYYMMDD') as integer) as date_key,
    date_day,
    extract(year from date_day)::integer as year,
    extract(month from date_day)::integer as month,
    to_char(date_day, 'Mon') as month_name,
    extract(quarter from date_day)::integer as quarter
from dates
