"""Собирает модели dbt после загрузки снимка Seoul Bike Sharing."""

from datetime import datetime

from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.sensors.external_task import ExternalTaskSensor


with DAG(
    dag_id="build_seoul_bike",
    description="Обновляет staging, карантин, витрину и метрики велопроката.",
    start_date=datetime(2026, 11, 12),
    end_date=datetime(2026, 11, 12),
    schedule="@daily",
    catchup=True,
    max_active_runs=1,
    tags=["dbt", "seoul-bike"],
    params={
        "period_start": "2017-12-01",
        "period_end": "2018-12-01",
    },
) as dag:
    wait_for_raw = ExternalTaskSensor(
        task_id="wait_for_raw",
        external_dag_id="ingest_raw",
        failed_states=["failed"],
        mode="reschedule",
        poke_interval=5,
        timeout=1200,
    )

    build = BashOperator(
        task_id="dbt_build",
        cwd="/opt/airflow/project/dbt",
        append_env=True,
        env={
            "DBT_BUILD_VARS": (
                "{{ {'source_ingested_on': ds, 'period_start': params.period_start, "
                "'period_end': params.period_end} | tojson }}"
            ),
        },
        bash_command="""
set -euo pipefail
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

cp profiles.yml.example "$work_dir/profiles.yml"
dbt build \
    --profiles-dir "$work_dir" \
    --target-path "$work_dir/target" \
    --log-path "$work_dir/logs" \
    --vars "$DBT_BUILD_VARS"
""",
    )

    wait_for_raw >> build
