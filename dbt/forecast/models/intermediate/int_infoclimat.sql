{{ config(materialized='view') }}

-- INTERMEDIATE : harmonisation des observations Infoclimat
-- Les unités sont déjà métriques.
-- Les valeurs aberrantes sont signalées, jamais supprimées.
-- Le schéma est harmonisé avec Weather Underground.

WITH source AS (

    SELECT *
    FROM {{ ref('stg_infoclimat') }}

),

-- ETAPE 1 : harmonisation des noms et des colonnes
renamed AS (

    SELECT
        airbyte_raw_id,
        extracted_at,

        'infoclimat'::text AS source_name,

        station_id::text AS station_id,
        'infoclimat_' || station_id::text AS station_key,

        observed_at,

        -- Métadonnées disponibles
        station_name,
        latitude,
        longitude,
        elevation AS elevation_m,

        -- Métadonnées non fournies par le modèle Staging actuel
        station_name AS city,
        'France'::text AS country,
        NULL::text AS hardware,
        NULL::text AS software,

        -- Mesures météorologiques déjà métriques
        temperature_c,
        dew_point_c,
        humidity_pct,

        wind_speed_kmh,
        wind_gust_kmh,

        -- Infoclimat fournit déjà la direction en degrés
        wind_direction_deg,

        -- Pas de direction brute cardinale pour cette source
        NULL::text AS wind_direction,

        pressure_hpa,

        precipitation_1h_mm,
        precipitation_3h_mm,

        -- Variables non fournies par Infoclimat dans le modèle actuel
        NULL::numeric AS precipitation_rate_mm_h,
        NULL::numeric AS precipitation_accum_mm,

        NULL::numeric AS uv_index,
        NULL::numeric AS solar_w_m2

    FROM source

),

-- ETAPE 2 : détection des valeurs aberrantes
quality_flags AS (

    SELECT
        *,

        -- Température : plage indicative de -60 à +60 °C
        CASE
            WHEN temperature_c < -60 OR temperature_c > 60
            THEN TRUE ELSE FALSE
        END AS is_temperature_outlier,

        -- Point de rosée : plage indicative de -80 à +40 °C
        CASE
            WHEN dew_point_c < -80 OR dew_point_c > 40
            THEN TRUE ELSE FALSE
        END AS is_dew_point_outlier,

        -- Humidité : de 0 à 100 %
        CASE
            WHEN humidity_pct < 0 OR humidity_pct > 100
            THEN TRUE ELSE FALSE
        END AS is_humidity_outlier,

        -- Vitesse moyenne du vent : de 0 à 300 km/h
        CASE
            WHEN wind_speed_kmh < 0 OR wind_speed_kmh > 300
            THEN TRUE ELSE FALSE
        END AS is_wind_speed_outlier,

        -- Rafales : de 0 à 350 km/h
        CASE
            WHEN wind_gust_kmh < 0 OR wind_gust_kmh > 350
            THEN TRUE ELSE FALSE
        END AS is_wind_gust_outlier,

        -- Direction : de 0 à 360 degrés
        CASE
            WHEN wind_direction_deg < 0
              OR wind_direction_deg > 360
            THEN TRUE ELSE FALSE
        END AS is_wind_direction_outlier,

        -- Pression : de 800 à 1100 hPa
        CASE
            WHEN pressure_hpa < 800 OR pressure_hpa > 1100
            THEN TRUE ELSE FALSE
        END AS is_pressure_outlier,

        -- Précipitations horaires et sur 3 heures
        CASE
            WHEN precipitation_1h_mm < 0
              OR precipitation_1h_mm > 500
              OR precipitation_3h_mm < 0
              OR precipitation_3h_mm > 500
            THEN TRUE ELSE FALSE
        END AS is_precipitation_outlier,

        -- Variables non fournies : aucun contrôle possible
        NULL::boolean AS is_uv_outlier,
        NULL::boolean AS is_solar_outlier

    FROM renamed

)

-- ETAPE 3 : indicateur global de qualité
SELECT
    *,

    (
        COALESCE(is_temperature_outlier, FALSE)
        OR COALESCE(is_dew_point_outlier, FALSE)
        OR COALESCE(is_humidity_outlier, FALSE)
        OR COALESCE(is_wind_speed_outlier, FALSE)
        OR COALESCE(is_wind_gust_outlier, FALSE)
        OR COALESCE(is_wind_direction_outlier, FALSE)
        OR COALESCE(is_pressure_outlier, FALSE)
        OR COALESCE(is_precipitation_outlier, FALSE)
        OR COALESCE(is_uv_outlier, FALSE)
        OR COALESCE(is_solar_outlier, FALSE)
    ) AS is_any_outlier

FROM quality_flags

