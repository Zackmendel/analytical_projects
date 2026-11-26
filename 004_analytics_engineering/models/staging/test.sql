SELECT *
FROM {{ source('nytaxi', 'green_tripdata') }}