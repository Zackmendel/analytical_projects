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
FROM dev.fct_trips t
JOIN dev.dim_zones pz
    ON t.pickup_locationid = pz.location_id
JOIN dev.dim_zones dz
    ON t.dropoff_locationid = dz.location_id
JOIN dev.dim_vendors v
    ON t.vendorid = v.vendorid
LIMIT 10;


/*
┌────────────┬──────────────────────────┐
│ table_name │       column_name        │
│  varchar   │         varchar          │
├────────────┼──────────────────────────┤
│ fct_trips  │ trip_id                  │
│ fct_trips  │ vendorid                 │
│ fct_trips  │ ratecodeid               │
│ fct_trips  │ pickup_locationid        │
│ fct_trips  │ dropoff_locationid       │
│ fct_trips  │ pickup_datetime          │
│ fct_trips  │ dropoff_datetime         │
│ fct_trips  │ store_and_fwd_flag       │
│ fct_trips  │ passenger_count          │
│ fct_trips  │ trip_distance            │
│ fct_trips  │ trip_type                │
│ fct_trips  │ fare_amount              │
│ fct_trips  │ extra                    │
│ fct_trips  │ mta_tax                  │
│ fct_trips  │ tip_amount               │
│ fct_trips  │ tolls_amount             │
│ fct_trips  │ ehail_fee                │
│ fct_trips  │ improvement_surcharge    │
│ fct_trips  │ total_amount             │
│ fct_trips  │ payment_type             │
│ fct_trips  │ payment_type_description │
│
fct_trips  │ service_type             │
│ dim_zones  │ location_id              │
│ dim_zones  │ Borough                  │
│ dim_zones  │ Zone                     │
│ dim_zones  │ service_zone             │
└────────────┴──────────────────────────┘
*/
