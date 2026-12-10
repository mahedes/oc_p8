
{{
    config(
        materialized='table',
        indexes=[
            {'columns': ['observed_at']},
            {'columns': ['source_name']},
            {'columns': ['station_key', 'observed_at']},
            {'columns': ['source_key']}
        ],
        post_hook=[
            "ALTER TABLE {{ this }} ADD PRIMARY KEY (observation_key)",
            "ALTER TABLE {{ this }} ADD UNIQUE (station_key, observed_at, source_name)",
            "ALTER TABLE {{ this }} ADD CONSTRAINT fk_fct_weather_station FOREIGN KEY (station_key) REFERENCES {{ ref('dim_weather_stations') }} (station_key)",
            "ALTER TABLE {{ this }} ADD CONSTRAINT fk_fct_weather_date FOREIGN KEY (date_key) REFERENCES {{ ref('dim_date') }} (date_key)",
            "ALTER TABLE {{ this }} ADD CONSTRAINT fk_fct_weather_source FOREIGN KEY (source_key) REFERENCES {{ ref('dim_weather_sources') }} (source_key)",
            "ALTER TABLE {{ this }} ALTER COLUMN station_key SET NOT NULL",
            "ALTER TABLE {{ this }} ALTER COLUMN date_key SET NOT NULL",
            "ALTER TABLE {{ this }} ALTER COLUMN source_key SET NOT NULL",
            "ALTER TABLE {{ this }} ALTER COLUMN observed_at SET NOT NULL",
            "ALTER TABLE {{ this }} ALTER COLUMN source_name SET NOT NULL"
        ]
    )
}}

-- TABLE DE FAITS : observations météorologiques
-- Grain : une station, une source et un instant d'observation.

WITH observations AS (

    SELECT *
    FROM {{ ref('int_weather_all') }}

),

enriched AS (

    SELECT
        o.*,

        TO_CHAR(
            o.observed_at AT TIME ZONE 'UTC',
            'YYYYMMDD'
        )::integer AS date_key

    FROM observations o

)

SELECT

    MD5(
        station_key || '|'
        || source_name || '|'
        || observed_at::text
    ) AS observation_key,

    -- Clés étrangères
    MD5(station_key) AS station_key,
    date_key,
    MD5(source_name) AS source_key,
    source_name,

    -- Informations temporelles
    observed_at,
    extracted_at,

    -- Identifiants d'origine
    airbyte_raw_id,
    station_id,

    -- Mesures météorologiques
    temperature_c,
    dew_point_c,
    humidity_pct,

    wind_speed_kmh,
    wind_gust_kmh,
    wind_direction_deg,

    pressure_hpa,

    precipitation_1h_mm,
    precipitation_3h_mm,
    precipitation_rate_mm_h,
    precipitation_accum_mm,

    uv_index,
    solar_w_m2,

    -- Indicateurs de qualité
    is_temperature_outlier,
    is_dew_point_outlier,
    is_humidity_outlier,
    is_wind_speed_outlier,
    is_wind_gust_outlier,
    is_wind_direction_outlier,
    is_pressure_outlier,
    is_precipitation_outlier,
    is_uv_outlier,
    is_solar_outlier,

    is_any_outlier

FROM enriched

WHERE observed_at IS NOT NULL
  AND station_key IS NOT NULL
  AND source_name IS NOT NULL
