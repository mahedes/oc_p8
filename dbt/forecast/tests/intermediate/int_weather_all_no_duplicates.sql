SELECT
    source_name,
    station_id,
    observed_at,
    COUNT(*) AS occurrences

FROM {{ ref('int_weather_all') }}

GROUP BY
    source_name,
    station_id,
    observed_at

HAVING COUNT(*) > 1
