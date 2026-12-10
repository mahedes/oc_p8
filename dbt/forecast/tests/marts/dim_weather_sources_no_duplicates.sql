SELECT
    source_name,
    COUNT(*) AS occurrences
FROM {{ ref('dim_weather_sources') }}
GROUP BY source_name
HAVING COUNT(*) > 1