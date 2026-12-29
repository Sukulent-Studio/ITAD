select rented_bike_count
from {{ ref('analysis_base') }}
where functioning_day
