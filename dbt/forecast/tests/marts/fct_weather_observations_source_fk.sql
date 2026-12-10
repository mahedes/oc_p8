SELECT f.*
FROM {{ ref('fct_weather_observations') }} f
LEFT JOIN {{ ref('dim_weather_sources') }} s
    ON f.source_key = s.source_key
WHERE s.source_key IS NULL