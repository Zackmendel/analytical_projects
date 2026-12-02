WITH tripdata AS (
    SELECT *
    FROM {{ source('staging','fhv_tripdata') }}
),

renamed AS (
    SELECT 
        CAST(dispatching_base_num    AS VARCHAR)    AS dispatching_base_num,
        CAST(pulocationid            AS INTEGER)    AS pickup_location_id,
        CAST(dolocationid            AS INTEGER)    AS dropoff_location_id,
        CAST(pickup_datetime         AS TIMESTAMP)  AS pickup_datetime,
        CAST(dropoff_datetime        AS TIMESTAMP)  AS dropoff_datetime,
        CAST(sr_flag                 AS INTEGER)    AS sr_flag,
        CAST(affiliated_base_number  AS VARCHAR)    AS affiliated_base_number
    FROM tripdata
    WHERE dispatching_base_num IS NOT NULL
)

SELECT * FROM renamed
