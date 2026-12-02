SELECT
    t.vendorid,
    v.vendor_name,
    pz.zone as pickup_zone,
    dz.zone as dropoff_zone,
    pz.service_zone as pickup_service_zone,
    dz.service_zone as dropoff_service_zone,
    t.pickup_datetime,
    t.dropoff_datetime,
    t.passenger_count,
    t.trip_distance,
    t.fare_amount,
    t.extra,
    t.mta_tax,
    t.tip_amount,
    t.tolls_amount,
    t.ehail_fee,
    t.improvement_surcharge,
    t.trip_type,
    t.service_type,
    t.total_amount
FROM {{ ref('fct_trips') }} t
LEFT JOIN {{ ref('dim_zones') }} pz
    ON t.pickup_locationid = pz.location_id
LEFT JOIN {{ ref('dim_zones') }} dz
    ON t.dropoff_locationid = dz.location_id
LEFT JOIN {{ ref('dim_vendors') }} v
    ON t.vendorid = v.vendorid
