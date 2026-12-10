
{{ config(materialized='view') }}

-- INTERMEDIATE : union des observations météorologiques
-- Sources : Infoclimat, Weather Underground France et Belgique.
-- Toutes les mesures utilisent les unités métriques.
-- Les métadonnées des stations sont conservées.

WITH infoclimat AS (

    SELECT
        airbyte_raw_id,
        extracted_at,
        source_name,

        station_id,
        station_key,
        observed_at,

        -- Métadonnées des stations
        station_name,
        latitude,
        longitude,
        elevation_m,
        city,
        country,
        hardware,
        software,

        -- Mesures météorologiques
        temperature_c,
        dew_point_c,
        humidity_pct,

        wind_speed_kmh,
        wind_gust_kmh,
        wind_direction,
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

    FROM {{ ref('int_infoclimat') }}

),

weather_underground_fr AS (

    SELECT
        airbyte_raw_id,
        extracted_at,
        source_name,

        station_id,
        station_key,
        observed_at,

        -- Métadonnées des stations
        station_name,
        latitude,
        longitude,
        elevation_m,
        city,
        country,
        hardware,
        software,

        -- Mesures météorologiques
        temperature_c,
        dew_point_c,
        humidity_pct,

        wind_speed_kmh,
        wind_gust_kmh,
        wind_direction,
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

    FROM {{ ref('int_weather_underground_fr') }}

),

weather_underground_be AS (

    SELECT
        airbyte_raw_id,
        extracted_at,
        source_name,

        station_id,
        station_key,
        observed_at,

        -- Métadonnées des stations
        station_name,
        latitude,
        longitude,
        elevation_m,
        city,
        country,
        hardware,
        software,

        -- Mesures météorologiques
        temperature_c,
        dew_point_c,
        humidity_pct,

        wind_speed_kmh,
        wind_gust_kmh,
        wind_direction,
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

    FROM {{ ref('int_weather_underground_be') }}

)

-- ETAPE finale : union des trois sources
SELECT * FROM infoclimat

UNION ALL

SELECT * FROM weather_underground_fr

UNION ALL

SELECT * FROM weather_underground_be
