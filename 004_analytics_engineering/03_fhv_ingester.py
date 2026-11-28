import argparse
import logging
from pathlib import Path

import duckdb
import requests

# https://github.com/DataTalksClub/nyc-tlc-data/releases/download/fhv/fhv_tripdata_2019-01.csv.gz

BASE_URL = "https://github.com/DataTalksClub/nyc-tlc-data/releases/download"
DATA_DIR = Path("data")
DB_PATH = DATA_DIR / "taxi_rides_ny.duckdb"
LOG_PATH = Path("logs/ingester.log")

COLORS = ("fhv",)
YEARS = (2019, 2020)
MONTHS = range(1, 13)


def setup_logging(level: int = logging.INFO) -> logging.Logger:
    """Configure console and file logging for the ingestion pipeline."""
    LOG_PATH.parent.mkdir(parents=True, exist_ok=True)
    logging.basicConfig(
        level=level,
        format="%(asctime)s | %(levelname)-8s | %(message)s",
        datefmt="%Y-%m-%d %H:%M:%S",
        handlers=[
            logging.StreamHandler(),
            logging.FileHandler(LOG_PATH, encoding="utf-8"),
        ],
    )
    return logging.getLogger(__name__)


def download_and_convert(
    con: duckdb.DuckDBPyConnection,
    color: str,
    year: int,
    month: int,
    logger: logging.Logger,
    *,
    force: bool = False,
) -> Path:
    """Stream a monthly CSV.gz to disk and convert it to Parquet via DuckDB."""
    outdir = DATA_DIR / color
    outdir.mkdir(parents=True, exist_ok=True)

    filename = f"{color}_tripdata_{year}-{month:02d}"
    parquet_path = outdir / f"{filename}.parquet"

    if parquet_path.exists() and not force:
        logger.info("Skipping %s (already exists)", parquet_path)
        return parquet_path

    csv_url = f"{BASE_URL}/{color}/{filename}.csv.gz"
    csv_gz_path = outdir / f"{filename}.csv.gz"
    tmp_parquet_path = parquet_path.with_suffix(".parquet.tmp")

    try:
        logger.info("Downloading %s", csv_url)
        with requests.get(csv_url, stream=True, timeout=60) as response:
            response.raise_for_status()
            with open(csv_gz_path, "wb") as f:
                for chunk in response.iter_content(chunk_size=1024 * 64):
                    if chunk:
                        f.write(chunk)

        logger.info("Converting %s to %s via DuckDB", csv_gz_path.name, parquet_path)
        con.execute(
            f"""
            COPY (SELECT * FROM read_csv_auto('{csv_gz_path}'))
            TO '{tmp_parquet_path}' (FORMAT PARQUET)
            """
        )
        tmp_parquet_path.replace(parquet_path)
        logger.info("Completed %s", parquet_path)
        return parquet_path
    finally:
        csv_gz_path.unlink(missing_ok=True)
        tmp_parquet_path.unlink(missing_ok=True)


def load_to_duckdb(colors: tuple[str, ...], logger: logging.Logger) -> None:
    """Load all Parquet files per taxi color into DuckDB prod.<color>_tripdata."""
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    logger.info("Connecting to DuckDB at %s", DB_PATH)

    with duckdb.connect(str(DB_PATH)) as con:
        con.execute("CREATE SCHEMA IF NOT EXISTS prod")

        for color in colors:
            parquet_glob = DATA_DIR / color / "*.parquet"
            files = sorted((DATA_DIR / color).glob("*.parquet"))
            if not files:
                logger.warning("No Parquet files found for %s; skipping table load", color)
                continue

            table_name = f"prod.{color}_tripdata"
            logger.info("Loading %d Parquet file(s) into %s", len(files), table_name)
            con.execute(
                f"""
                CREATE OR REPLACE TABLE {table_name} AS
                SELECT * FROM read_parquet('{parquet_glob}', union_by_name=true)
                """
            )
            count = con.execute(f"SELECT COUNT(*) FROM {table_name}").fetchone()[0]
            logger.info("Loaded %d total rows into %s", count, table_name)


def parse_args() -> argparse.Namespace:
    """Parse CLI flags for the ingester."""
    parser = argparse.ArgumentParser(description="Ingest NYC TLC FHV data using DuckDB.")
    parser.add_argument(
        "--force",
        action="store_true",
        help="Re-download and overwrite existing Parquet files.",
    )
    parser.add_argument(
        "--skip-download",
        action="store_true",
        help="Skip downloading CSVs and only load existing Parquet files into DuckDB.",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    logger = setup_logging()
    failures: list[str] = []

    if not args.skip_download:
        with duckdb.connect() as con:
            for color in COLORS:
                for year in YEARS:
                    for month in MONTHS:
                        label = f"{color} {year}-{month:02d}"
                        try:
                            download_and_convert(
                                con, color, year, month, logger, force=args.force
                            )
                        except Exception:
                            logger.exception("Failed processing %s", label)
                            failures.append(label)

    load_to_duckdb(COLORS, logger)

    if failures:
        logger.error("Finished with %d failure(s): %s", len(failures), ", ".join(failures))
        return 1

    logger.info("Ingestion completed successfully.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
