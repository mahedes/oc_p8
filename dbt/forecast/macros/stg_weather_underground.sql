
{% macro stg_weather_underground(table_name, station_id) %}

-- ETAPE 1 : récupération du JSON brut Airbyte
WITH source AS (
 
    SELECT
        _airbyte_ab_id AS airbyte_raw_id,
        _airbyte_emitted_at AS extracted_at,
        _airbyte_data::jsonb AS payload

    FROM {{ source('raw', table_name) }}

),

-- ETAPE 2 : récupération des métadonnées des stations
stations AS (

    SELECT
        station_id::text AS station_id,
        station_name,
        latitude::numeric AS latitude,
        longitude::numeric AS longitude,
        elevation_m::numeric AS elevation_m,
        city,
        hardware,
        software,
        country

    FROM {{ ref('weather_underground_stations') }}

),

-- ETAPE 3 : extraction des journées depuis le JSON
-- Une clé JSON = un jour (format DDMMYY)
days AS (

    SELECT
        s.airbyte_raw_id,
        s.extracted_at,
        d.day_key,
        d.readings

    FROM source s

    CROSS JOIN LATERAL
        jsonb_each(s.payload) AS d(day_key, readings)

    -- On conserve uniquement les clés correspondant à une date
    WHERE d.day_key ~ '^[0-9]{6}$'

),

-- ETAPE 4 : extraction de chaque observation
-- Un élément du tableau = un relevé (toutes les 5 minutes)
readings AS (

    SELECT
        days.airbyte_raw_id,
        days.day_key,
        days.extracted_at,
        r.reading

    FROM days

    CROSS JOIN LATERAL
        jsonb_array_elements(days.readings) AS r(reading)

),

-- ETAPE 5 : typage et renommage des observations
observations AS (

    SELECT
        r.airbyte_raw_id,
        '{{ station_id }}'::text AS station_id,
        r.extracted_at,

        -- Heure locale Europe/Paris convertie en timestamptz
        (
            to_date(r.day_key, 'DDMMYY')
            + (r.reading ->> 'Time')::time
        ) AT TIME ZONE 'Europe/Paris' AS observed_at,

        -- Données météorologiques (unités impériales conservées)
        {{ parse_num("r.reading ->> 'Temperature'") }} AS temperature_f,
        {{ parse_num("r.reading ->> 'Dew Point'") }} AS dew_point_f,
        {{ parse_num("r.reading ->> 'Humidity'") }} AS humidity_pct,

        NULLIF(trim(r.reading ->> 'Wind'), '') AS wind_direction,

        {{ parse_num("r.reading ->> 'Speed'") }} AS wind_speed_mph,
        {{ parse_num("r.reading ->> 'Gust'") }} AS wind_gust_mph,
        {{ parse_num("r.reading ->> 'Pressure'") }} AS pressure_inhg,
        {{ parse_num("r.reading ->> 'Precip. Rate.'") }} AS precip_rate_in_h,
        {{ parse_num("r.reading ->> 'Precip. Accum.'") }} AS precip_accum_in,
        {{ parse_num("r.reading ->> 'UV'") }} AS uv_index,
        {{ parse_num("r.reading ->> 'Solar'") }} AS solar_w_m2

    FROM readings r

),

-- ETAPE 6 : suppression des lignes sans aucune donnée météorologique
observations_non_empty AS (

    SELECT *
    FROM observations

    WHERE
        temperature_f IS NOT NULL
        OR dew_point_f IS NOT NULL
        OR humidity_pct IS NOT NULL
        OR wind_direction IS NOT NULL
        OR wind_speed_mph IS NOT NULL
        OR wind_gust_mph IS NOT NULL
        OR pressure_inhg IS NOT NULL
        OR precip_rate_in_h IS NOT NULL
        OR precip_accum_in IS NOT NULL
        OR uv_index IS NOT NULL
        OR solar_w_m2 IS NOT NULL

),

-- ETAPE 7 : déduplication
-- Une seule observation par station et par instant
-- On conserve la collecte Airbyte la plus récente
observations_deduplicated AS (

    SELECT
        airbyte_raw_id,
        station_id,
        extracted_at,
        observed_at,
        temperature_f,
        dew_point_f,
        humidity_pct,
        wind_direction,
        wind_speed_mph,
        wind_gust_mph,
        pressure_inhg,
        precip_rate_in_h,
        precip_accum_in,
        uv_index,
        solar_w_m2

    FROM (

        SELECT
            *,

            ROW_NUMBER() OVER (
                PARTITION BY station_id, observed_at
                ORDER BY
                    extracted_at DESC NULLS LAST,
                    airbyte_raw_id DESC
            ) AS row_num

        FROM observations_non_empty

    ) ranked

    WHERE row_num = 1

)

-- ETAPE 8 : enrichissement avec les métadonnées des stations
SELECT
    o.airbyte_raw_id,
    o.station_id,
    o.extracted_at,
    o.observed_at,

    o.temperature_f,
    o.dew_point_f,
    o.humidity_pct,
    o.wind_direction,
    o.wind_speed_mph,
    o.wind_gust_mph,
    o.pressure_inhg,
    o.precip_rate_in_h,
    o.precip_accum_in,
    o.uv_index,
    o.solar_w_m2,

    s.station_name,
    s.latitude,
    s.longitude,
    s.elevation_m,
    s.city,
    s.hardware,
    s.software,
    s.country

FROM observations_deduplicated o

LEFT JOIN stations s
    ON s.station_id = o.station_id

{% endmacro %}
