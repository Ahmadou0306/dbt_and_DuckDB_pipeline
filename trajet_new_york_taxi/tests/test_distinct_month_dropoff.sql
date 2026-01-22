WITH month as (
    SELECT DISTINCT EXTRACT(MONTH FROM tpep_dropoff_datetime)
    FROM {{ref('transform')}}
)

SELECT COUNT(*) as nb
FROM month
HAVING nb <> 12