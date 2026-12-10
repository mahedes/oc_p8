SELECT *
FROM {{ ref('dim_weather_stations') }}
WHERE
    station_key IS NULL
    OR station_natural_key IS NULL
    OR station_id IS NULL
    OR source_name IS NULL