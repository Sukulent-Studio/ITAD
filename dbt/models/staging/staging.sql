select
    * exclude (missing_keys, bad_hour, bad_season, negative_rents, inconsistent_day,
        key_duplicate, has_critical_violation),
    inconsistent_day as quality_functioning_day_consistency_violated
from {{ ref('checked_rentals') }}
where not has_critical_violation
