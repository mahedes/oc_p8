SELECT *
FROM {{ ref('weather_underground_stations') }}
WHERE latitude < -90
   OR latitude > 90
   OR longitude < -180
   OR longitude > 180