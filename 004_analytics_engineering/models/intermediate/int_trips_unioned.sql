WITH green_data AS (
    SELECT
        *,
        'Green' AS service_type
    FROM {{ ref('stg_green_tripdata') }}
),

yellow_data AS (
    SELECT
        *,
        'Yellow' AS service_type
    FROM {{ ref('stg_yellow_tripdata') }}
),

trips_unioned AS (
    SELECT * FROM green_data
    UNION ALL
    SELECT * FROM yellow_data
)

SELECT *
FROM trips_unioned
