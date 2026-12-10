SELECT
    station_key,
    COUNT(*) AS occurrences
FROM {{ ref('dim_weather_stations') }}
GROUP BY station_key
HAVING COUNT(*) > 1