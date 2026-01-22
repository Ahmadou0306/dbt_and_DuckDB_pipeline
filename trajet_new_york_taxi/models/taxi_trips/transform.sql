{{config(
    materilized='external',
    location='output/trips_2024_transformed.parquet',
    format='parquet'
)}}

-- CTE pour stocker la source de données
WITH source_data AS (
    SELECT * EXCLUDE(VendorID, RatecodeID)
    FROM {{source("tlc_taxi_trips","raw_yellow_trip_data")}}
),


-- CTE permettant de filtrer des données
filtered_data AS (
    SELECT * FROM source_data

    WHERE passenger_count > 0  -- Supprime automatiquement les valeurs manquante, null et négatif
    AND trip_distance > 0 -- Supprime les trip_distance dont <= 0 ou null  
    AND total_amount > 0 -- Supprime les total_amount dont <= 0 ou null  
    AND tpep_pickup_datetime < tpep_dropoff_datetime  
    AND store_and_fwd_flag IN ('N', 'Y')
    AND tip_amount >= 0
    AND payment_type IN (1,2) -- Nous prenons en compte que les payments de type 1, 2 (Pas de 0, 3, 4, 6et 5)
),


-- CTE des transformations
transformed_data AS (
    SELECT 
        CAST(passenger_count AS BIGINT) as passenger_count, -- on s'assure que les id sont bien des INT

        CASE 
            WHEN payment_type = 1 THEN 'Credit card'
            WHEN payment_type = 2 THEN 'Cash'
        END AS payment_method,


        DATEDIFF('minute',tpep_pickup_datetime, tpep_dropoff_datetime) AS trip_duration_minutes,

        * EXCLUDE(passenger_count, payment_type)

    FROM filtered_data
),

final_data AS (
    SELECT *,
        CAST(tpep_pickup_datetime AS DATE) as tpep_pickup_date,
        CAST(tpep_dropoff_datetime AS DATE) as tpep_dropoff_date,
    FROM transformed_data
    WHERE tpep_pickup_date >= '2024-01-01' AND tpep_pickup_date <= '2024-12-31'
    AND tpep_dropoff_date >= '2024-01-01' AND tpep_dropoff_date <= '2024-12-31'
)

SELECT * EXCLUDE(tpep_pickup_date, tpep_dropoff_date) 
FROM final_data