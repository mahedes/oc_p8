SELECT
    f.*
FROM {{ ref('fct_weather_observations') }} f

INNER JOIN {{ ref('dim_weather_stations') }} s
    ON f.station_key = s.station_key

WHERE f.observation_key IS DISTINCT FROM MD5(
    s.station_natural_key || '|'
    || f.source_name || '|'
    || f.observed_at::text
)
