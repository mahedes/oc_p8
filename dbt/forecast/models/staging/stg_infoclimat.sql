
{{ config(materialized='view') }}

-- Une ligne = une observation pour une station à un instant donné

WITH source AS (

    -- ETAPE 1 : récupération du JSON brut Airbyte
    SELECT
        _airbyte_ab_id AS airbyte_raw_id,
        _airbyte_emitted_at AS extracted_at,
        _airbyte_data::jsonb AS payload

    FROM {{ source('raw', 'infoclimat') }}

),

-- ETAPE 2 : extraction des métadonnées des stations
stations AS (

    SELECT
        station.value ->> 'id' AS station_id,
        station.value ->> 'name' AS station_name,

        NULLIF(station.value ->> 'latitude', '')::numeric AS latitude,
        NULLIF(station.value ->> 'longitude', '')::numeric AS longitude,
        NULLIF(station.value ->> 'elevation', '')::numeric AS elevation

    FROM source

    CROSS JOIN LATERAL
        jsonb_array_elements(payload -> 'stations') AS station(value)

),

-- ETAPE 3 : extraction des observations horaires
observations AS (

    SELECT
        source.airbyte_raw_id,
        source.extracted_at,
        station.key AS station_id,
        observation.value AS observation

    FROM source

    CROSS JOIN LATERAL
        jsonb_each(payload -> 'hourly') AS station(key, value)

    CROSS JOIN LATERAL
        jsonb_array_elements(station.value) AS observation(value)

    WHERE station.key <> '_params'

),

-- ETAPE 4 : nettoyage et typage des observations
observations_cleaned AS (

    SELECT
        airbyte_raw_id,
        extracted_at,
        station_id,

        -- Date UTC fournie par Infoclimat
        (observation ->> 'dh_utc')::timestamp
            AT TIME ZONE 'UTC' AS observed_at,

        NULLIF(observation ->> 'humidite', '')::numeric AS humidity_pct,

        NULLIF(observation ->> 'pluie_1h', '')::numeric
            AS precipitation_1h_mm,

        NULLIF(observation ->> 'pluie_3h', '')::numeric
            AS precipitation_3h_mm,

        NULLIF(observation ->> 'pression', '')::numeric AS pressure_hpa,

        NULLIF(observation ->> 'vent_moyen', '')::numeric AS wind_speed_kmh,

        NULLIF(observation ->> 'temperature', '')::numeric AS temperature_c,

        NULLIF(observation ->> 'vent_rafales', '')::numeric AS wind_gust_kmh,

        NULLIF(observation ->> 'point_de_rosee', '')::numeric AS dew_point_c,

        NULLIF(observation ->> 'vent_direction', '')::numeric
            AS wind_direction_deg

    FROM observations

),

-- ETAPE 5 : suppression des lignes sans aucune donnée météorologique
observations_non_empty AS (

    SELECT *
    FROM observations_cleaned

    WHERE
        temperature_c IS NOT NULL
        OR dew_point_c IS NOT NULL
        OR humidity_pct IS NOT NULL
        OR precipitation_1h_mm IS NOT NULL
        OR precipitation_3h_mm IS NOT NULL
        OR pressure_hpa IS NOT NULL
        OR wind_speed_kmh IS NOT NULL
        OR wind_gust_kmh IS NOT NULL
        OR wind_direction_deg IS NOT NULL

),

-- ETAPE 6 : déduplication
-- Une seule observation par station et par instant
-- On conserve la collecte Airbyte la plus récente
observations_deduplicated AS (

    SELECT
        airbyte_raw_id,
        extracted_at,
        station_id,
        observed_at,
        humidity_pct,
        precipitation_1h_mm,
        precipitation_3h_mm,
        pressure_hpa,
        wind_speed_kmh,
        temperature_c,
        wind_gust_kmh,
        dew_point_c,
        wind_direction_deg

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

-- ETAPE 7 : enrichissement avec les métadonnées des stations
SELECT
    c.airbyte_raw_id,
    c.extracted_at,
    c.station_id,
    c.observed_at,

    c.humidity_pct,
    c.precipitation_1h_mm,
    c.precipitation_3h_mm,
    c.pressure_hpa,
    c.wind_speed_kmh,
    c.temperature_c,
    c.wind_gust_kmh,
    c.dew_point_c,
    c.wind_direction_deg,

    s.station_name,
    s.latitude,
    s.longitude,
    s.elevation

FROM observations_deduplicated c

LEFT JOIN stations s
    ON c.station_id = s.station_id
