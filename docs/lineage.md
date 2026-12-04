# Происхождение данных Seoul Bike Sharing Demand

## Контекст анализа

### Вопрос

Как различается спрос на аренду велосипедов по сезонам и часам суток?

### Выбранное значение метрики

Среднее число аренд с 18:00 до 19:00 за период с 1 декабря 2017 года по 30 ноября 2018 года по всем сезонам — **1 554,02 аренды в час**. В эту часовую группу вошли 365 записей, из которых в расчёт среднего вошли 353 рабочих часа; 12 нерабочих часов исключены. Значение сохранено в выводе раздела 6 [ноутбука расчёта метрик](../notebooks/calculate_metrics.ipynb), в строке `hour = 18` и столбце `avg_rentals`.

### Исходные данные

Первоисточник — набор [Seoul Bike Sharing Demand в UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/560/seoul+bike+sharing+demand). Airflow скачивает ZIP-архив по HTTP, извлекает табличный файл и сохраняет его в `raw` с логической датой загрузки `2026-11-12`:

`s3://raw/seoul_bike/ingested_on=2026-11-12/SeoulBikeData.csv`

Одна строка исходного набора — часовая запись системы велопроката в конкретную дату. Дата загрузки в пути не относится к периоду наблюдений.

## Схема происхождения данных (data lineage)

```mermaid
flowchart TD
    Source["UCI Machine Learning Repository<br/>seoul+bike+sharing+demand.zip"]
    Raw["raw<br/>SeoulBikeData.csv<br/>8 760 строк"]
    Staging["staging<br/>staging.parquet<br/>8 760 строк"]
    Quarantine["staging: карантин<br/>quarantine.parquet<br/>0 строк"]
    Mart["mart<br/>rent.parquet<br/>8 760 строк"]
    Base["DuckDB: временная таблица<br/>analysis_base<br/>8 760 строк"]
    Overall["DuckDB: временная таблица<br/>overall_metrics<br/>1 строка"]
    Hourly["DuckDB: временная таблица<br/>hourly_metrics<br/>24 строки"]
    Segment["DuckDB: временная таблица<br/>segment_metrics<br/>96 строк"]
    Distribution["DuckDB: временная таблица<br/>distribution_values<br/>8 465 строк"]
    Source -->|HTTP, распаковка и перекодирование в UTF-8 при необходимости| Raw
    Raw -->|Проверки качества, сохранение допустимых строк и флага| Staging
    Raw -->|Выделение записей с критическими нарушениями| Quarantine
    Staging -->|Выбор и переименование полей без исключения строк| Mart
    Mart -->|Отбор периода по date| Base
    Base -->|Агрегаты за весь период| Overall
    Base -->|Группировка по hour и доля аренд| Hourly
    Base -->|Группировка по seasons и hour| Segment
    Base -->|Число аренд для каждого рабочего часа| Distribution
```

| Слой | Путь к файлу |
|---|---|
| `raw` | `s3://raw/seoul_bike/ingested_on=2026-11-12/SeoulBikeData.csv` |
| `staging` | `s3://staging/seoul_bike/source_ingested_on=2026-11-12/staging.parquet` |
| `staging`, карантин | `s3://staging/seoul_bike/source_ingested_on=2026-11-12/quarantine.parquet` |
| `mart` | `s3://mart/seoul_bike/source_ingested_on=2026-11-12/rent.parquet` |

| Переход | Реализация и результаты проверок |
|---|---|
| Источник → `raw` | [DAG ingest_raw](../airflow/dags/ingest_raw.py) ожидает HTTP-источник; [load_raw.py](../src/ingestion/load_raw.py) скачивает архив, извлекает первый табличный файл и сохраняет его в `raw`. |
| `raw` → `staging` и карантин | [profile_quality.ipynb](../notebooks/profile_quality.ipynb) проверяет заполненность и уникальность ключа `(Date, Hour)`, диапазон часа, сезон и неотрицательность числа аренд. Критические нарушения направляются в карантин; несогласованность нерабочего часа и положительного числа аренд помечается флагом. В сохранённом выводе баланс: `8 760 = 8 760 + 0`, нарушений и флагов нет. |
| `staging` → `mart` | [build_mart.ipynb](../notebooks/build_mart.ipynb) выбирает и переименовывает поля без фильтрации. Витрина не соединяется со справочниками; ключ `(date, hour)` используется для проверки уникальности и сопоставления флага со `staging`. После сохранения и повторного чтения подтверждены 8 760 строк, отсутствие повторов ключа и точный перенос флага. Полный маппинг полей приведён в [mart.md](mart.md). |
| `mart` → результаты | [calculate_metrics.ipynb](../notebooks/calculate_metrics.ipynb) отбирает даты от `2017-12-01` включительно до `2018-12-01` исключительно. Среднее и выборка отдельных значений используют только рабочие часы; количество записей и сумма аренд учитывают все часы. В разделе 8 обе группировки дают в сумме 8 760 записей, число значений для среднего — 8 465, проверка общего среднего пройдена. Определения метрик приведены в [metrics.md](metrics.md). |

В [отчёте о качестве](data_quality_report.md) описан более ранний снимок с датой загрузки `2026-10-15`; числа на схеме взяты из сохранённых результатов ноутбуков для снимка `2026-11-12`.
