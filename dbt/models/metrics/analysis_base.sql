{{ config(materialized='ephemeral') }}

select *
from {{ ref('rent') }}
where date >= date '{{ var("period_start") }}'
  and date < date '{{ var("period_end") }}'
