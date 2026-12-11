select md5(programme_code) as programme_key,
       programme_code, programme_name, sector
from {{ ref('stg_programmes') }}
