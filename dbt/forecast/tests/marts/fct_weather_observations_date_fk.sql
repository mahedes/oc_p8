SELECT f.*
FROM {{ ref('fct_weather_observations') }} f
LEFT JOIN {{ ref('dim_date') }} d
    ON f.date_key = d.date_key
WHERE d.date_key IS NULL