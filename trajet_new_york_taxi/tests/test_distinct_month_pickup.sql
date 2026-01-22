WITH month as (
    SELECT DISTINCT EXTRACT(MONTH FROM tpep_pickup_datetime) as month
    FROM {{ref('transform')}}
)

SELECT COUNT(*) as nb
FROM month
HAVING nb != 12