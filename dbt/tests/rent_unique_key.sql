select
    date,
    hour,
    count(*) as row_count
from {{ ref('rent') }}
group by date, hour
having count(*) > 1
