# Operational Runbook

This runbook covers common local development and pipeline issues.

## Start or Inspect MinIO

From the repository root:

```powershell
docker-compose up -d
docker-compose ps
docker-compose logs minio
```

Confirm that ports 9000 and 9001 are available. The S3 API uses port 9000; the MinIO Console uses port 9001.

## Configure Credentials

Copy .env.example to .env and replace the example MinIO credentials. Docker Compose reads the file, but Python and dbt commands run in the current host shell and require the variables to be exported there. See the environment setup instructions in the root README.

Never add .env or real credentials to version control.

## Diagnose Ingestion Failures

- Check the generator output in the terminal.
- Confirm MinIO is reachable at the configured endpoint.
- Confirm the landing-zone bucket exists and contains the expected JSONL files.
- Review files in data/dlq/ for uploads that failed after retry attempts.

Run the generators in order so that the transaction generator can read the accounts created by the master data generator:

```powershell
python -m src.generators.master_data
python -m src.generators.transaction_generator
```

## Diagnose dbt Failures

From the repository root:

```powershell
Set-Location dbt_project
dbt deps --profiles-dir .
dbt snapshot --profiles-dir .
dbt run --profiles-dir .
dbt test --profiles-dir .
Set-Location ..
```

Check that the environment contains MINIO_ROOT_USER, MINIO_ROOT_PASSWORD, and MINIO_S3_ENDPOINT. Confirm that the landing-zone objects match the external locations declared in models/staging/sources.yml.

## Diagnose Dashboard Data Issues

The dashboard reads data/luisbank.duckdb. Run the complete pipeline to generate source data and build the dbt models before starting Streamlit:

```powershell
make pipeline
make dashboard
```

If the dashboard cannot find a model, inspect the dbt run output and verify that the expected table or view exists in the DuckDB database.

## Run Python Tests

```powershell
pytest -q
```

The Python tests cover selected generator logic. They do not validate a live MinIO deployment or every dbt model.

## Clean Generated Files

The Makefile clean target stops the Compose stack and removes data/*.jsonl and dbt_project/target. It does not delete data/minio_data or data/luisbank.duckdb. Review those persistent paths separately before removing any local data.
