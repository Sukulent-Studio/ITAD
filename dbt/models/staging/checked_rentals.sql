{{ config(materialized='ephemeral') }}

select
    *,
    "Date" is null or "Hour" is null as missing_keys,
    coalesce("Hour" < 0 or "Hour" > 23, false) as bad_hour,
    coalesce("Seasons" not in ('Winter', 'Spring', 'Summer', 'Autumn'), false) as bad_season,
    coalesce("Rented Bike Count" < 0, false) as negative_rents,
    coalesce(not "Functioning Day" and "Rented Bike Count" > 0, false) as inconsistent_day,
    count(*) over (partition by "Date", "Hour") > 1 as key_duplicate,
    missing_keys or bad_hour or bad_season or negative_rents or key_duplicate as has_critical_violation
from {{ source('raw', 'seoul_bike') }}
