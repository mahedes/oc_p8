SELECT *
FROM {{ ref('dim_weather_stations') }}
WHERE station_key IS DISTINCT FROM MD5(station_natural_key)