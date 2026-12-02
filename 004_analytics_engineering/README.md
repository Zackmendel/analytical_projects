# NYC Taxi Analytics Engineering (DuckDB + dbt + BigQuery)

A local-first analytics engineering project that ingests NYC TLC trip data (Yellow, Green, and FHV for 2019–2020), transforms and tests it locally in **DuckDB** using **dbt**, and exports the aggregated monthly revenue mart to **Google BigQuery** for **Looker Studio** reporting.

Keeping raw ingestion and 100M+ row transformations in local DuckDB avoids cloud query costs during development, while pushing only the compact aggregated mart (`fct_monthly_revenue`) to BigQuery for BI consumption.

---

## Architecture & Data Flow

```text
NYC TLC CSV.gz Releases
   │
   ├─► 01_ingester.py / 02_my_ingester.py (Yellow & Green)
   └─► 03_fhv_ingester.py (FHV)
         │
         ▼ (Parquet files in data/<color>/ → DuckDB prod.* tables)
   data/taxi_rides_ny.duckdb
         │
         ▼ (dbt build: staging → intermediate → marts)
   dev.fct_monthly_revenue
         │
         ▼ (dbt run-operation export_monthly_revenue_to_bq)
   BigQuery (zoomcamp.fct_monthly_revenue) ──► Looker Studio
```

---

## Project Structure

```text
004_analytics_engineering/
├── 01_ingester.py                  # DuckDB-based Yellow & Green taxi ingester (streaming CSV.gz → Parquet → DuckDB)
├── 02_my_ingester.py               # Pandas-based Yellow & Green ingester with logging & atomic writes
├── 03_fhv_ingester.py              # Streaming DuckDB ingester for FHV trip data
├── dbt_project.yml                 # dbt project config (name: analytics_engineering)
├── profiles.yml                    # Project-local DuckDB (dev/prod) & optional BigQuery (bq_dev) profiles
├── pyproject.toml                  # Python dependencies managed with uv (dbt-duckdb, duckdb==1.5.5)
├── analyses/
│   ├── monthly_zone_revenue.sql
│   └── sample_check.sql
├── macros/
│   ├── export_to_bq.sql            # Exports fct_monthly_revenue from DuckDB to BigQuery
│   ├── generate_surrogate_key.sql  # MD5 surrogate key macro
│   ├── get_payment_type_description.sql
│   ├── get_vendor_data.sql
│   └── schema.yml                  # Macro documentation
├── models/
│   ├── schema.yml                  # Model & column documentation + tests
│   ├── staging/
│   │   ├── _sources.yml            # Points to taxi_rides_ny.prod source tables
│   │   ├── stg_green_tripdata.sql
│   │   ├── stg_yellow_tripdata.sql
│   │   └── stg_fhv_tripdata.sql
│   ├── intermediate/
│   │   ├── int_trips_unioned.sql   # Deduplicates Green & Yellow via DISTINCT ON before UNION ALL
│   │   └── int_trips_enriched.sql  # Enriches trips with zone & vendor dimensions
│   └── marts/
│       ├── dim_zones.sql
│       ├── dim_vendors.sql
│       ├── fct_trips.sql
│       └── fct_monthly_revenue.sql # Monthly revenue & trip metrics mart for BI
└── seeds/
    └── taxi_zone_lookup.csv        # NYC TLC taxi zone lookup table
```

---

## Prerequisites

- **Python** `>= 3.14` and **[uv](https://docs.astral.sh/uv/)**
- **DuckDB** (`1.5.5` pinned in `pyproject.toml` for compatibility across `.venv`, CLI, and the VS Code dbt extension)
- **GCP Service Account JSON key** (only needed for exporting to BigQuery) with:
  - `BigQuery Data Editor`
  - `BigQuery Job User`
- A BigQuery dataset named `zoomcamp` created in your GCP project.

---

## Setup & Recreation Guide

### 1. Install Dependencies
```bash
uv sync
```

### 2. Configure Environment Variables (Secrets)
Create a `.env` file in the project root (already gitignored—**never commit `.env` or key files**):

```dotenv
GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/to/your/service-account-key.json
GCP_PROJECT_ID=<your-gcp-project-id>
DBT_PROFILES_DIR=/absolute/path/to/004_analytics_engineering
```

> **Note:** Keep your service account JSON in a gitignored directory (such as `../keys/`), and never commit `*.duckdb`, `data/`, `logs/`, or `target/`.

### 3. Ingest Raw Data into Local DuckDB
Download 2019–2020 Yellow & Green trips (and optionally FHV trips) into `data/taxi_rides_ny.duckdb` (`prod` schema):

```bash
# Yellow & Green (streaming DuckDB converter — lowest memory usage)
uv run python 01_ingester.py

# Or FHV
uv run python 03_fhv_ingester.py
```

*(If your `01_ingester.py` writes to root `taxi_rides_ny.duckdb`, ensure `profiles.yml` and your ingester point to the same `data/taxi_rides_ny.duckdb` path.)*

### 4. Verify dbt Configuration
```bash
uv run dbt debug
```

### 5. Build & Test Models Locally
```bash
uv run dbt build
```
This loads `seeds/taxi_zone_lookup.csv`, builds staging views, intermediate models, and mart tables (`dim_zones`, `dim_vendors`, `fct_trips`, `fct_monthly_revenue`), and runs schema tests.

> **Memory tip:** DuckDB is configured in `profiles.yml` with `threads: 1`, `preserve_insertion_order: false`, `memory_limit: '4GB'`, and `config_options.temp_directory: 'data/duckdb_tmp'` so large transformations spill to disk cleanly on ~8 GB RAM machines.

### 6. Export `fct_monthly_revenue` to BigQuery
Push **only** the aggregated `fct_monthly_revenue` mart table to BigQuery (`bq.zoomcamp.fct_monthly_revenue`):

```bash
uv run --env-file .env dbt run-operation export_monthly_revenue_to_bq
```

### 7. Connect Looker Studio
In **Looker Studio**, add **BigQuery** as a data source and select `<your-gcp-project-id>` → `zoomcamp` → `fct_monthly_revenue`.
