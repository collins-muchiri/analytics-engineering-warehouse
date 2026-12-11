select md5(geography_code) as geography_key,
       geography_code, geography_name, region
from {{ ref('stg_geographies') }}
