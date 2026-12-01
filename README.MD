# LuisBank Data Platform

An end-to-end analytics engineering demonstration for a digital banking domain. The platform generates synthetic customer, account, and transaction records, stores JSONL files in MinIO, transforms them with DuckDB and dbt Core, and presents analytical results in a Streamlit dashboard.

This repository is a local demonstration built with synthetic data. It is not a banking system, a production credit model, or a source of real customer records.

## Executive Overview

| Capability | Implementation |
| --- | --- |
| Data generation | Python, Faker, and Pydantic |
| Object storage | MinIO with an S3-compatible API |
| Data processing | DuckDB |
| Transformation and quality checks | dbt Core |
| Analytics | Dimensional models, customer snapshots, and RFM segmentation |
| Presentation | Streamlit and Plotly |
| Local automation | Makefile and Docker Compose |
| Continuous integration | GitHub Actions |

## Architecture Overview

```mermaid
flowchart LR
    GEN[Python synthetic data generators]
    JSONL[Local JSONL files]
    MINIO[(MinIO object storage)]
    STG_C[Customer staging view]
    STG_A[Account staging view]
    STG_T[Transaction staging view]
    SNAP[Customer profile snapshot]
    DIM_C[Customer dimension]
    DIM_A[Account dimension]
    FACT[Incremental transaction fact]
    RFM[RFM customer segmentation]
    DB[(DuckDB analytics file)]
    APP[Streamlit dashboard]

    GEN --> JSONL
    JSONL --> MINIO
    MINIO --> STG_C
    MINIO --> STG_A
    MINIO --> STG_T
    STG_C --> SNAP
    SNAP --> DIM_C
    STG_C --> DIM_A
    STG_A --> DIM_A
    STG_A --> FACT
    STG_T --> FACT
    FACT --> RFM
    DIM_C --> DB
    DIM_A --> DB
    FACT --> DB
    RFM --> DB
    DB --> APP
```

The Makefile coordinates the local pipeline. Docker Compose starts MinIO and creates the configured buckets; the Python generators, dbt project, and Streamlit dashboard run from the host environment.

## Data Flow

1. **Generate master data:** The customer generator creates 100 synthetic customers and one or two accounts per customer.
2. **Generate transactions:** The transaction generator reads account IDs from MinIO and creates a 60-day transaction history.
3. **Store source files:** Each generator writes JSONL locally under the data directory and uploads the files to the landing-zone bucket under customers, accounts, and transactions prefixes.
4. **Transform with dbt:** DuckDB reads MinIO objects through the external source definitions in dbt_project/models/staging/sources.yml. dbt creates staging views, a customer snapshot, dimensional models, an incremental transaction fact, and the RFM mart in data/luisbank.duckdb.
5. **Explore analytics:** Streamlit reads the DuckDB file and provides financial, audit, and customer segmentation views.

## Analytical Models

| Model | Purpose |
| --- | --- |
| stg_customers, stg_accounts, stg_transactions | Standardize fields from the JSONL source files |
| dim_customers_snapshot | Track changes to customer names, email, and risk profile |
| dim_customers, dim_accounts | Provide customer and account dimensions |
| fct_transactions | Incrementally model transactions and classify inflows and outflows |
| dm_rfm_segmentation | Calculate recency, frequency, and transaction value scores by customer |

RFM scores use quintiles. The resulting labels are Champions, Loyal Customers, Promising, At Risk, Lost/Hibernating, and Standard. These segments are illustrative analytics and are not credit decisions.

The dashboard includes transaction volume, transaction count, average ticket, a high-value transaction indicator, time-series views, transaction type analysis, RFM summaries, and an audit table.

## Repository Structure

```text
.
├── .github/workflows/ci_pipeline.yml  # GitHub Actions CI workflow
├── data/                              # Local JSONL files and DuckDB database
├── dbt_project/                       # dbt sources, snapshots, models, and tests
├── docs/                              # Architecture records, runbook, ERD, and visuals
├── src/generators/                    # Synthetic master data and transaction generators
├── src/dashboard/app.py               # Streamlit application
├── tests/                             # Python unit tests
├── .env.example                       # MinIO and logging configuration template
├── docker-compose.yml                 # Local MinIO services
├── Makefile                           # Local pipeline commands
└── requirements.txt                   # Python dependencies
```

## Prerequisites

- Docker Desktop with Docker Compose
- Python 3.10 or later
- GNU Make
- Git

The Makefile starts MinIO with the docker-compose command, so a compatible Docker Compose CLI must be available in the shell used for make.

## Local Setup

### 1. Create the environment file

From the repository root, copy the example file and replace both change_me values with unique local credentials:

```powershell
Copy-Item .env.example .env
```

Docker Compose reads .env automatically. The Python generators and dbt also run directly in your shell, so export the variables into the current PowerShell session:

```powershell
Get-Content .env |
    Where-Object { $_ -match '^[A-Za-z_][A-Za-z0-9_]*=' } |
    ForEach-Object {
        $name, $value = $_ -split '=', 2
        Set-Item -Path "Env:$name" -Value $value
    }
```

For Bash, load the same settings with:

```bash
set -a
. ./.env
set +a
```

Keep .env private and do not commit real credentials or real customer data.

### 2. Create a Python environment

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
make setup
```

The setup target installs the dependencies from requirements.txt.

### 3. Run the full pipeline

```powershell
make pipeline
```

This target starts MinIO, generates the sample JSONL data, installs dbt packages, creates the customer snapshot, builds the models, and runs dbt tests.

You can also run the stages separately:

```powershell
make infra-up
make data-gen
make dbt-run
```

The MinIO API is available at http://localhost:9000 and the MinIO Console at [http://localhost:9001](http://localhost:9001). Use the MINIO_ROOT_USER and MINIO_ROOT_PASSWORD values from .env.

### 4. Open the dashboard

```powershell
make dashboard
```

Streamlit is available at [http://localhost:8501](http://localhost:8501). Run the pipeline before opening the dashboard so data/luisbank.duckdb contains the dbt models.

## Continuous Integration

The workflow in .github/workflows/ci_pipeline.yml runs on pushes and pull requests targeting main. It starts an ephemeral MinIO service, generates synthetic data, runs Bandit and Flake8, executes the Python tests, installs dbt packages, builds snapshots and models, compiles the dbt project, and runs dbt tests. The Safety scan runs only when the SAFETY_API_KEY repository secret is configured.

README and SQL changes remain local until committed and pushed. Pushing to main or opening a pull request targeting main starts this workflow. The CI configuration has not been changed.

## Security and Data Handling

- Use unique local MinIO credentials instead of the example values.
- Keep .env, credentials, and any real customer data out of version control.
- The generators use Faker to create sample records; outputs are intended for demonstration only.
- The dashboard queries customer email and CPF fields in the synthetic dataset. Apply appropriate access controls and data minimization before adapting this design to sensitive data.
- make clean stops the Compose stack and removes local JSONL files and the dbt target directory. It does not remove the persisted MinIO data directory or the DuckDB database.

## Troubleshooting

| Issue | Checks |
| --- | --- |
| Python generator cannot connect to MinIO | Confirm MinIO is running, port 9000 is available, and environment variables are exported in the current shell. |
| MinIO authentication fails | Check MINIO_ROOT_USER and MINIO_ROOT_PASSWORD in .env and in the current shell. |
| dbt cannot read source objects | Confirm the landing-zone bucket contains JSONL objects and MINIO_S3_ENDPOINT points to the host-reachable MinIO endpoint. |
| dbt reports missing packages | Run dbt deps --profiles-dir . from dbt_project. |
| Dashboard reports missing tables | Run make pipeline and verify that data/luisbank.duckdb exists. |
| make or docker-compose is not found | Install GNU Make and a Docker Compose CLI compatible with the Makefile. |

## Documentation and Visuals

- Design decisions: docs/adr/
- Entity relationship diagram: docs/erd.md
- Operational runbook: docs/runbook.md
- dbt project: dbt_project/

### Executive Dashboard

![LuisBank dashboard overview](docs/dashboard_overview.png)

### RFM Segmentation

![Customer RFM segmentation](docs/rfm_segmentation.svg)

### dbt Lineage

![dbt model lineage](docs/dbt_lineage.png)
