select trim(programme_code) as programme_code,
       trim(programme_name) as programme_name,
       lower(trim(sector)) as sector
from {{ source('portfolio_raw', 'programmes') }}
