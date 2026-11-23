# Module 03: Data Warehouse with BigQuery & BigQuery ML

This repository contains the code, benchmarks, and workflows for **Module 03 (Data Warehouse)** of the Data Engineering Zoomcamp. It covers Google Cloud BigQuery architecture, table optimization strategies (partitioning and clustering), performance/cost benchmarks, machine learning with BigQuery ML (BQML), model artifact export to Google Cloud Storage (GCS), and serving with TensorFlow Serving via Docker.

---

## Architecture & Workflow

```mermaid
flowchart TD
    subgraph Storage ["Google Cloud Storage (GCS)"]
        CSV["Green Taxi CSVs<br/>(2019 - 2021)"]
        GCS_MODEL["Exported Model<br/>gs://zoomcamp-zackmendel/tip_model"]
    end

    subgraph BigQuery ["Google Cloud BigQuery (Dataset: zoomcamp)"]
        EXT["External Table<br/>green_tripdata_external"]
        UNP["Unpartitioned Table<br/>green_tripdata_un_partitioned"]
        PART["Partitioned Table<br/>(by lpep_pickup_datetime)"]
        PART_CLUS["Partitioned & Clustered Table<br/>(Partition: Date | Cluster: VendorID)"]
        ML_TAB["ML Feature Table<br/>green_tripdata_ml"]
        BQML["BQML Model<br/>tip_model (Linear Regression)"]
    end

    subgraph Serving ["Local Deployment"]
        DOCKER["TensorFlow Serving Container<br/>(Port 8501)"]
        CLIENT["REST Client / Predictions"]
    end

    CSV -->|Federated Query| EXT
    EXT --> UNP
    EXT --> PART
    EXT --> PART_CLUS
    PART --> ML_TAB
    ML_TAB -->|Train & Evaluate| BQML
    BQML -->|bq extract| GCS_MODEL
    GCS_MODEL -->|gsutil / gcloud storage| DOCKER
    DOCKER --> CLIENT
```

---

## Project Structure

```text
003_data_warehouse/
├── 01_create_tables.SQL       # External, unpartitioned, partitioned & clustered tables
├── 02_limit_usage.sql          # Columnar scan & LIMIT behavior exploration
├── 03_date_filter.sql          # Partition pruning & cost reduction benchmarks
├── 04_predictive_model.sql     # BQML model training, evaluation, explainability & tuning
├── tips.md                     # BigQuery cost optimization & performance best practices
├── serving_dir/                # Local staging directory for TensorFlow Serving (git-ignored)
│   └── tip_model/
│       └── 1/                  # Model version 1 (SavedModel assets & variables)
├── pyproject.toml              # Python project & dependencies (uv managed)
├── uv.lock                     # Locked dependencies
├── .env-example                # Environment variables template
└── .gitignore                  # Git ignore rules (binaries, data, credentials)
```

---

## 1. Table Optimization & Design (`01_create_tables.SQL`)

Four variations of the NYC Green Taxi dataset (2019–2021) were implemented to compare storage and query efficiency:

1. **External Table (`green_tripdata_external`)**:
   - Queries raw CSV files directly from Google Cloud Storage (`gs://zoomcamp-zackmendel/green_tripdata_*.csv`).
   - Costs zero BigQuery storage, but queries incur reading overhead from GCS.
2. **Unpartitioned Table (`green_tripdata_un_partitioned`)**:
   - Standard managed internal table stored in BigQuery's columnar storage format (Capacitor).
3. **Partitioned Table (`green_tripdata_partitioned_non_clusterred`)**:
   - Partitioned by `DATE(lpep_pickup_datetime)`.
   - Divides the table into daily segments, allowing BigQuery to prune unneeded partitions during date-filtered queries.
4. **Partitioned & Clustered Table (`green_tripdata_partioned_and_clusterred`)**:
   - Partitioned by `DATE(lpep_pickup_datetime)` and clustered by `VendorID`.
   - Organizes data within each partition by `VendorID`, optimizing multi-attribute filter queries.

---

## 2. Performance & Cost Benchmarks

BigQuery charges primarily for the **number of bytes scanned** by queries.

### A. Columnar Storage Behavior (`02_limit_usage.sql`)

Running `SELECT * ... LIMIT 10` without a `WHERE` clause:
* **External Table**: Scans ~1.00 GB
* **Internal Tables (Unpartitioned, Partitioned, Clustered)**: Scans **1.07 GB**

> **Takeaway**: `LIMIT 10` does **not** reduce the amount of data scanned in BigQuery. BigQuery reads entire columns across all rows before truncating output. Avoid `SELECT *`.

### B. Partition Pruning Efficiency (`03_date_filter.sql`)

Querying a specific 1-month date range (`2019-06-01` to `2019-06-30`):

| Table Type | Data Processed | Cost Reduction vs External | Cost Reduction vs Unpartitioned |
| :--- | :--- | :--- | :--- |
| **External Table** | **728.00 MB** | Baseline | — |
| **Unpartitioned Internal** | **118.30 MB** | 83.7% reduction | Baseline |
| **Partitioned Table** | **7.19 MB** | **99.0% reduction** | **93.9% reduction** |
| **Partitioned & Clustered** | **7.19 MB** | **99.0% reduction** | **93.9% reduction** |

> **Takeaway**: Partitioning by date reduced query data processed from **118.3 MB down to 7.19 MB**, drastically cutting query execution time and costs.

---

## 3. BigQuery ML (BQML) Pipeline (`04_predictive_model.sql`)

A machine learning pipeline built directly inside BigQuery using SQL to predict passenger `tip_amount`.

### Workflow Steps:
1. **Feature Engineering (`green_tripdata_ml`)**:
   - Categorical features (`PULocationID`, `DOLocationID`, `payment_type`) cast to `STRING` so BQML automatically applies one-hot encoding.
   - Filtered out non-zero fares (`fare_amount != 0`).
2. **Model Training (`tip_model`)**:
   - Model Type: Linear Regression (`model_type='linear_reg'`).
   - Split: `DATA_SPLIT_METHOD='AUTO_SPLIT'`.
3. **Model Evaluation & Explainability**:
   - `ML.EVALUATE`: Evaluates $R^2$, MAE, and MSE.
   - `ML.FEATURE_INFO`: Inspects feature distributions and weights.
   - `ML.EXPLAIN_PREDICT`: Inspects top feature attributions (`PULocationID` and `DOLocationID` identified as the dominant drivers of tip amount).
4. **Hyperparameter Tuning (`tip_hyperparam_model`)**:
   - Tuned $L_1$ and $L_2$ regularization parameters using `hparam_range` and `hparam_candidates` across 5 trials.

---

## 4. Model Export & Local Serving

BQML supports exporting trained models as standard **TensorFlow SavedModel** artifacts.

### Step 1: Export Model from BigQuery to GCS
```bash
bq --project_id=data-engineering-gcp-514411 extract \
  -m zoomcamp.tip_model \
  gs://zoomcamp-zackmendel/tip_model
```
*BigQuery writes `saved_model.pb`, `variables/`, and `assets/` to your GCS bucket.*

### Step 2: Download Model Artifacts Locally
TensorFlow Serving expects a versioned directory structure (`<model_name>/<version_number>/`):
```bash
# Create versioned serving directory
mkdir -p serving_dir/tip_model/1

# Copy model assets from GCS
gsutil cp -r gs://zoomcamp-zackmendel/tip_model/* serving_dir/tip_model/1/
```

### Step 3: Serve Model with Docker & TensorFlow Serving
Run the official TensorFlow Serving container, binding your local model directory:
```bash
docker pull tensorflow/serving

docker run -d \
  -p 8501:8501 \
  --name tf_serving_tip_model \
  --mount type=bind,source="$(pwd)/serving_dir/tip_model",target=/models/tip_model \
  -e MODEL_NAME=tip_model \
  tensorflow/serving
```

### Step 4: Verify Deployment & Make Predictions
Check model status:
```bash
curl http://localhost:8501/v1/models/tip_model
```

Send a sample prediction request:
```bash
curl -X POST http://localhost:8501/v1/models/tip_model:predict \
  -H "Content-Type: application/json" \
  -d '{
    "instances": [
      {
        "passenger_count": 1,
        "trip_distance": 2.5,
        "PULocationID": "66",
        "DOLocationID": "76",
        "payment_type": "1",
        "fare_amount": 12.0,
        "tolls_amount": 0.0
      }
    ]
  }'
```

---

## 5. Development & Dependencies

This module uses [`uv`](https://docs.astral.sh/uv/) for high-performance Python package and environment management.

### Setup:
```bash
# Install dependencies into virtual environment
uv sync

# Run Python scripts with project environment
uv run python <script.py>
```
Key packages include `google-cloud-storage`, `pandas`, `pyarrow`, and `requests`.
