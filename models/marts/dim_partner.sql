select md5(partner_code) as partner_key,
       partner_code, partner_name, partner_type
from {{ ref('stg_partners') }}
