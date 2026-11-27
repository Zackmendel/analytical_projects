{{ config(materialized='table') }}

-- models/intermediate/int_trips_unioned.sql
WITH green_data AS (
    SELECT DISTINCT ON (
        vendorid,
        pickup_datetime,
        dropoff_datetime,
        pickup_locationid,
        dropoff_locationid,
        fare_amount,
        trip_distance
    )
        *,
        'Green' AS service_type
    FROM {{ ref('stg_green_tripdata') }}
),

yellow_data AS (
    SELECT DISTINCT ON (
        vendorid,
        pickup_datetime,
        dropoff_datetime,
        pickup_locationid,
        dropoff_locationid,
        fare_amount,
        trip_distance
    )
        *,
        'Yellow' AS service_type
    FROM {{ ref('stg_yellow_tripdata') }}
)

SELECT * FROM green_data

UNION ALL
SELECT * FROM yellow_data