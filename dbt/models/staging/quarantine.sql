select
    * exclude (missing_keys, bad_hour, bad_season, negative_rents, inconsistent_day,
        key_duplicate, has_critical_violation),
    concat(
        case when missing_keys then 'date_and_hour_present;' else '' end,
        case when bad_hour then 'valid_hour_range;' else '' end,
        case when bad_season then 'valid_seasons_category;' else '' end,
        case when negative_rents then 'non_negative_rented_bike_count;' else '' end,
        case when key_duplicate then 'no_duplicate_business_key;' else '' end
    ) as quality_rule_ids,
    concat(
        case when missing_keys then 'Не заполнены дата или час; ' else '' end,
        case when bad_hour then 'Час вне диапазона 0-23; ' else '' end,
        case when bad_season then 'Сезон вне справочника; ' else '' end,
        case when negative_rents then 'Отрицательное число аренд; ' else '' end,
        case when key_duplicate then 'Дубликат бизнес-ключа (Date, Hour); ' else '' end
    ) as quarantine_reason
from {{ ref('checked_rentals') }}
where has_critical_violation
