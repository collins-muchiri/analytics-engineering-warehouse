select *
from {{ ref('fct_service_delivery') }}
where quantity < 0
   or unit_cost < 0
   or delivery_value < 0
