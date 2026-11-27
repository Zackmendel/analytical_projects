WITH trips AS (
    SELECT *
    FROM {{ ref('int_trips_unioned') }}
),

vendors AS (
    SELECT DISTINCT
        vendorid,
        {{ get_vendor_data('vendorid') }} as vendor_name
    FROM trips
)

SELECT *
FROM vendors
