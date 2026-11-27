WITH trips AS (
    SELECT * 
    FROM {{ ref('int_trips_unioned') }}
),

vendors AS (
    SELECT DISTINCT
        vendor_id,
        {{ get_vendor_data('vendor_id') }} as vendor_name
    FROM trips
)

SELECT * 
FROM vendors