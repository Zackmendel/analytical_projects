-- Check primary key candidates and categorical/foreign key columns
SELECT
    COUNT(*) AS total_rows,

    -- Primary Key Candidate
    COUNT(vendorid) AS non_null_vendorid,
    COUNT(DISTINCT vendorid) AS distinct_vendorid,

    COUNT(ratecodeid) AS non_null_ratecodeid,
    COUNT(DISTINCT ratecodeid) AS distinct_ratecodeid,

    COUNT(pickup_locationid) AS non_null_pickup_locationid,
    COUNT(DISTINCT pickup_locationid) AS distinct_pickup_locationid,

    COUNT(dropoff_locationid) AS non_null_dropoff_locationid,
    COUNT(DISTINCT dropoff_locationid) AS distinct_dropoff_locationid,

    -- Categorical / Foreign Key Columns
    COUNT(payment_type) AS non_null_payment_type,
    COUNT(DISTINCT payment_type) AS distinct_payment_type,

    -- Numeric / Metric Columns (Check nulls + negative/zero anomalies)
    COUNT(fare_amount) AS non_null_fare,
    COUNT(CASE WHEN fare_amount <= 0 THEN 1 END) AS zero_or_negative_fares,
    MIN(fare_amount) AS min_fare,
    MAX(fare_amount) AS max_fare
FROM dev.int_trips_unioned;


-- Check for composite key uniqueness
-- 

SELECT
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    vendorid,
    ratecodeid,
    pickup_locationid,
    dropoff_locationid,
    COUNT(*) AS duplicate_count
FROM dev.int_trips_unioned
GROUP BY
    tpep_pickup_datetime,
    tpep_dropoff_datetime,
    vendorid,
    ratecodeid,
    pickup_locationid,
    dropoff_locationid
HAVING COUNT(*) > 1;


-- Check for general/business anomalies
SELECT
    COUNT(CASE WHEN dropoff_datetime < pickup_datetime THEN 1 END) AS negative_duration_trips,
    COUNT(CASE WHEN trip_distance = 0 AND fare_amount > 0 THEN 1 END) AS zero_distance_paid_trips,
    COUNT(CASE WHEN total_amount < fare_amount THEN 1 END) AS total_less_than_base_fare
FROM dev.int_trips_unioned;