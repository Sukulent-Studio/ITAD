with row_counts as (
    select
        (select count(*) from {{ source('raw', 'seoul_bike') }}) as raw_rows,
        (select count(*) from {{ ref('staging') }}) as staging_rows,
        (select count(*) from {{ ref('quarantine') }}) as quarantine_rows
)

select *
from row_counts
where raw_rows <> staging_rows + quarantine_rows
