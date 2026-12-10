SELECT f.*
FROM {{ ref('fct_weather_observations') }} f
LEFT JOIN {{ ref('dim_weather_stations') }} s
    ON f.station_key = s.station_key
WHERE s.station_key IS NULL