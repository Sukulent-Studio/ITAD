select
    "Date" as date,
    "Hour" as hour,
    "Seasons" as seasons,
    "Rented Bike Count" as rented_bike_count,
    "Functioning Day" as functioning_day,
    quality_functioning_day_consistency_violated as functioning_day_violation
from {{ ref('staging') }}
