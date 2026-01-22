-- On vérifie qu'il y a des valeurs < 0
SELECT *
FROM {{ref('transform')}}
WHERE trip_distance <=0