SELECT *
FROM {{ ref('weather_underground_stations') }}
WHERE elevation_m < -500
   OR elevation_m > 9000