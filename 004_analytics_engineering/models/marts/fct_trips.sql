-- models/marts/fct_trips.sql
SELECT
    {{ generate_surrogate_key([
        'vendorid',
        'pickup_datetime',
        'dropoff_datetime',
        'pickup_locationid',
        'dropoff_locationid',
        'fare_amount',
        'trip_distance',
        'service_type'
    ]) }} AS trip_id,
    *
FROM {{ ref('int_trips_unioned') }}
