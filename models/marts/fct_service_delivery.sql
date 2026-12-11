select
    md5(s.delivery_id) as service_delivery_key,
    s.delivery_id,
    d.date_key,
    p.programme_key,
    g.geography_key,
    r.partner_key,
    s.service_type,
    s.quantity,
    s.unit_cost,
    s.delivery_value,
    s.status,
    (s.status = 'completed') as is_completed
from {{ ref('stg_service_delivery') }} s
join {{ ref('dim_date') }} d on d.date_day = s.delivered_date
join {{ ref('dim_programme') }} p on p.programme_code = s.programme_code
join {{ ref('dim_geography') }} g on g.geography_code = s.geography_code
join {{ ref('dim_partner') }} r on r.partner_code = s.partner_code
