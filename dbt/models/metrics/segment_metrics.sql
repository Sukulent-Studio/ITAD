select
    seasons,
    hour,
    count(*) as records_count,
    count(*) filter (where functioning_day) as working_count,
    sum(rented_bike_count) as total_rentals,
    avg(rented_bike_count) filter (where functioning_day) as avg_rentals
from {{ ref('analysis_base') }}
group by seasons, hour
