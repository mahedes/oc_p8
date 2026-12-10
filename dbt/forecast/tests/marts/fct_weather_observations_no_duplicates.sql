SELECT
    station_key,
    observed_at,
    source_name,
    COUNT(*) AS occurrences
FROM {{ ref('fct_weather_observations') }}
GROUP BY
    station_key,
    observed_at,
    source_name
HAVING COUNT(*) > 1