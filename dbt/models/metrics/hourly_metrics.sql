with grouped as (
    select
        hour,
        count(*) as records_count,
        count(*) filter (where functioning_day) as working_count,
        sum(rented_bike_count) as total_rentals,
        avg(rented_bike_count) filter (where functioning_day) as avg_rentals
    from {{ ref('analysis_base') }}
    group by hour
)

select
    *,
    100.0 * total_rentals / nullif(sum(total_rentals) over (), 0) as percent_of_rentals
from grouped
