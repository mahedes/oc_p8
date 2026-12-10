SELECT
    station_id,
    observed_at,
    COUNT(*) AS nombre_observations

FROM {{ ref('stg_weather_underground_be') }}

GROUP BY station_id, observed_at

HAVING COUNT(*) > 1