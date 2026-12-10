SELECT *
FROM {{ ref('dim_weather_sources') }}
WHERE
    source_key IS NULL
    OR source_name IS NULL
    OR source_label IS NULL