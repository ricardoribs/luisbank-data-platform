# LuisBank dbt Project

This dbt project transforms JSONL files stored in the MinIO landing-zone bucket into DuckDB staging views and analytical models.

## Sources and Configuration

The source declarations are in models/staging/sources.yml. They point to customer, account, and transaction JSONL objects in MinIO. The DuckDB profile is in profiles.yml and reads MinIO credentials and the S3 endpoint from environment variables.

The profile writes the analytical database to data/luisbank.duckdb, relative to the dbt project directory. Ensure the environment variables from the repository root .env file are exported in the shell before running dbt.

## Model Layers

- **Staging:** stg_customers, stg_accounts, and stg_transactions standardize source columns and timestamp types.
- **Snapshot:** dim_customers_snapshot tracks changes to customer identity and risk fields.
- **Core marts:** dim_customers and dim_accounts provide dimensions; fct_transactions joins transaction activity to account and customer keys.
- **Marketing mart:** dm_rfm_segmentation calculates recency, frequency, and monetary scores and assigns customer segments.

The transaction fact model is incremental and uses transaction_id as its unique key. The customer snapshot uses a check strategy over selected identity and risk columns.

## Run the Project

Run these commands from the repository root. The environment variables for MinIO must already be exported:

```powershell
Set-Location dbt_project
dbt deps --profiles-dir .
dbt snapshot --profiles-dir .
dbt run --profiles-dir .
dbt test --profiles-dir .
Set-Location ..
```

The repository Makefile runs the same dbt dependency, snapshot, model, and test steps through make dbt-run or as part of make pipeline.
