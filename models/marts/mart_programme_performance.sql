select
    p.programme_code,
    p.programme_name,
    g.region,
    d.year,
    d.month,
    count(*) as delivery_events,
    sum(case when f.is_completed then 1 else 0 end) as completed_events,
    sum(f.quantity) as delivered_quantity,
    sum(f.delivery_value) as total_delivery_value,
    round(
        sum(case when f.is_completed then 1.0 else 0.0 end) / nullif(count(*), 0),
        4
    ) as completion_rate
from {{ ref('fct_service_delivery') }} f
join {{ ref('dim_programme') }} p using (programme_key)
join {{ ref('dim_geography') }} g using (geography_key)
join {{ ref('dim_date') }} d using (date_key)
group by 1, 2, 3, 4, 5
