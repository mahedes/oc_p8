SELECT *
FROM {{ ref('fct_weather_observations') }}
WHERE
    observation_key IS NULL
    OR station_key IS NULL
    OR date_key IS NULL
    OR source_key IS NULL
    OR source_name IS NULL
    OR observed_at IS NULL