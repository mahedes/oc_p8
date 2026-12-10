SELECT *
FROM {{ ref('fct_weather_observations') }}
WHERE
    station_key IS DISTINCT FROM MD5(
        (
            SELECT station_natural_key
            FROM {{ ref('dim_weather_stations') }} s
            WHERE s.station_key =
                fct_weather_observations.station_key
        )
    )
    OR source_key IS DISTINCT FROM MD5(source_name)
    OR date_key IS DISTINCT FROM TO_CHAR(
        observed_at AT TIME ZONE 'UTC',
        'YYYYMMDD'
    )::integer

