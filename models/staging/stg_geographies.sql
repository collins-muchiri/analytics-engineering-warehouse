select trim(geography_code) as geography_code,
       trim(geography_name) as geography_name,
       trim(region) as region
from {{ source('portfolio_raw', 'geographies') }}
