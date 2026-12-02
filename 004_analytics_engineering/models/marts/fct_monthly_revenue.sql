{{ config(materialized='table') }}

SELECT
    CAST(DATE_TRUNC('month', pickup_datetime) AS DATE) AS revenue_month,
    service_type,
    vendor_name,
    pickup_zone,
    pickup_service_zone,

    -- Volume
    COUNT(*) AS total_trips,
    CAST(SUM(COALESCE(passenger_count, 0)) AS BIGINT) AS total_passengers,
    SUM(COALESCE(trip_distance, 0)) AS total_trip_distance,

    -- Revenue components (additive)
    SUM(COALESCE(fare_amount, 0)) AS fare_revenue,
    SUM(COALESCE(extra, 0)) AS extra_revenue,
    SUM(COALESCE(mta_tax, 0)) AS mta_tax_revenue,
    SUM(COALESCE(tip_amount, 0)) AS tip_revenue,
    SUM(COALESCE(tolls_amount, 0)) AS tolls_revenue,
    SUM(COALESCE(ehail_fee, 0)) AS ehail_revenue,
    SUM(COALESCE(improvement_surcharge, 0)) AS improvement_surcharge_revenue,
    SUM(COALESCE(total_amount, 0)) AS total_revenue

FROM {{ ref('int_trips_enriched') }}
WHERE pickup_datetime >= '2019-01-01'
  AND pickup_datetime < '2021-01-01'
GROUP BY 1, 2, 3, 4, 5