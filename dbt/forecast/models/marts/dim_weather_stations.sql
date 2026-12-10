{{
    config(
        materialized='table',
        indexes=[
            {'columns': ['station_id']},
            {'columns': ['station_name']}
        ],
        post_hook=[
            "ALTER TABLE {{ this }} ADD PRIMARY KEY (station_key)"
        ]
    )
}}

-- DIMENSION : stations météorologiques
-- Intègre les métadonnées des stations amateurs Weather Underground
-- et les informations disponibles pour les stations Infoclimat.

WITH source AS (

    SELECT
        station_key,
        station_id,
        source_name,
        station_name,
        latitude,
        longitude,
        elevation_m,
        city,
        country,
        hardware,
        software,
        extracted_at

    FROM {{ ref('int_weather_all') }}

),

-- Une seule ligne de référence par station
stations_ranked AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY station_key
            ORDER BY extracted_at DESC NULLS LAST
        ) AS row_num

    FROM source

)

SELECT
    MD5(station_key) AS station_key,

    station_key AS station_natural_key,
    station_id,
    source_name,

    station_name,
    latitude,
    longitude,
    elevation_m,

    city,
    country,

    -- Métadonnées spécifiques aux stations amateurs
    hardware,
    software,

    CASE
        WHEN source_name LIKE 'weather_underground%'
        THEN 'Amateur'
        ELSE 'Unknown'
    END AS station_type

FROM stations_ranked

WHERE row_num = 1
