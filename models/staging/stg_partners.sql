select trim(partner_code) as partner_code,
       trim(partner_name) as partner_name,
       lower(trim(partner_type)) as partner_type
from {{ source('portfolio_raw', 'partners') }}
