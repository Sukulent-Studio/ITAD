# ITAD Labs — Seoul Bike Sharing Demand

Учебный проект курса «Информационные технологии анализа данных». Исследуем спрос на велопрокат в Сеуле по сезонам и часам суток за период с декабря 2017 года по ноябрь 2018 года.

Airflow загружает исходный CSV и запускает dbt. DuckDB выполняет преобразования и проверки качества данных, а SeaweedFS хранит исходные данные, очищенные записи, карантин, витрину и метрики.

[Итоговый отчёт](docs/final_report.md) · [Происхождение данных](docs/lineage.md)

## Настройка окружения

Для запуска инфраструктуры понадобятся Docker и Docker Compose. Для локальной документации dbt установите `uv` с Python 3.12.

При первом запуске скопируйте шаблон [`.env.example`](.env.example) в `.env`.

```bash
cp .env.example .env
```

Содержимое `.env` для локального запуска.

```dotenv
S3_ACCESS_KEY=s3admin
S3_SECRET_KEY=s3admin123
S3_ENDPOINT=localhost:8333

POSTGRES_DB=airflow
POSTGRES_USER=airflow
POSTGRES_PASSWORD=airflow
AIRFLOW_ADMIN_USERNAME=airflow
AIRFLOW_ADMIN_PASSWORD=airflow
AIRFLOW_FERNET_KEY=o2ulj8fvthAKpcBPL2dfAcy0e6HpYz16GDUYd2I0zAE=

AIRFLOW_CONN_S3_CONN={"conn_type":"aws","login":"s3admin","password":"s3admin123","extra":{"endpoint_url":"http://seaweedfs:8333","region_name":"us-east-1"}}
AIRFLOW_CONN_SOURCE_HTTP_CONN={"conn_type":"http","host":"https://archive.ics.uci.edu"}
```

При изменении ключей доступа к S3 обновите также `AIRFLOW_CONN_S3_CONN`.

## Запуск проекта

Выполните команды из корня репозитория.

```bash
docker compose up --build -d
docker compose ps
```

После запуска контейнеров откройте [Airflow](http://localhost:8080) и войдите с учётными данными из `.env` (по умолчанию `airflow` / `airflow`). Включите оба DAG.

- `ingest_raw` — загрузка исходного CSV в бакет `raw`.
- `build_seoul_bike` — сборка staging, карантина, витрины и метрик после завершения загрузки.

Запуски запланированы на логическую дату `2026-11-12`. Для повторной обработки этого снимка выберите существующий запуск за указанную дату и нажмите **Clear → Clear existing tasks**. Сначала выполните загрузку, затем сборку.

## Документация dbt

При первом запуске документации скопируйте профиль.

```bash
cp dbt/profiles.yml.example dbt/profiles.yml
```

Сгенерируйте граф зависимостей моделей и запустите сервер документации из корня проекта.

```bash
uv run --env-file .env dbt parse --project-dir dbt --profiles-dir dbt --vars '{source_ingested_on: "2026-11-12", period_start: "2017-12-01", period_end: "2018-12-01"}'
uv run --env-file .env dbt docs generate --project-dir dbt --profiles-dir dbt --vars '{source_ingested_on: "2026-11-12", period_start: "2017-12-01", period_end: "2018-12-01"}' --no-compile --empty-catalog
uv run --env-file .env dbt docs serve --project-dir dbt --profiles-dir dbt --host 127.0.0.1 --port 8081 --no-browser
```

## Адреса сервисов

| Сервис | Адрес |
| --- | --- |
| Airflow — запуски и состояние DAG | [localhost:8080](http://localhost:8080) |
| SeaweedFS — содержимое бакетов | [localhost:8888/buckets/](http://localhost:8888/buckets/) |
| dbt Docs — документация моделей (после запуска сервера dbt) | [localhost:8081](http://localhost:8081) |

## Остановка

Для остановки сервера dbt Docs нажмите `Ctrl+C` в его терминале. Для остановки контейнеров выполните следующую команду.

```bash
docker compose down
```
