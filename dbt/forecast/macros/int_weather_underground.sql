
{% macro int_weather_underground(staging_model, source_label) %}

-- INTERMEDIATE : harmonisation des observations Weather Underground
-- Conversion des unités impériales vers les unités métriques.
-- Les valeurs aberrantes sont signalées, jamais supprimées.
-- Les métadonnées des stations amateurs sont conservées.

WITH source AS (

    SELECT *
    FROM {{ ref(staging_model) }}

),

-- ETAPE 1 : harmonisation des noms et conversion des unités
renamed AS (

    SELECT
        airbyte_raw_id,
        extracted_at,

        '{{ source_label }}'::text AS source_name,

        station_id::text AS station_id,
        '{{ source_label }}_' || station_id::text AS station_key,

        observed_at,

        -- Métadonnées de la station
        station_name,
        latitude,
        longitude,
        elevation_m,
        city,
        country,
        hardware,
        software,

        -- Fahrenheit vers Celsius
        ROUND(
            ((temperature_f - 32) * 5.0 / 9.0)::numeric,
            3
        ) AS temperature_c,

        ROUND(
            ((dew_point_f - 32) * 5.0 / 9.0)::numeric,
            3
        ) AS dew_point_c,

        humidity_pct,

        -- mph vers km/h
        ROUND(
            (wind_speed_mph * 1.609344)::numeric,
            3
        ) AS wind_speed_kmh,

        ROUND(
            (wind_gust_mph * 1.609344)::numeric,
            3
        ) AS wind_gust_kmh,

        -- Conservation de la direction originale
        wind_direction,

        -- Conversion de la direction cardinale en degrés
        -- Les directions inconnues (Calm, Variable, VRB, etc.)
        -- sont conservées comme NULL, sans supprimer l'observation.

        CASE UPPER(TRIM(wind_direction))
            WHEN 'N'   THEN 0
            WHEN 'NNE' THEN 22.5
            WHEN 'NE'  THEN 45
            WHEN 'ENE' THEN 67.5
            WHEN 'E'   THEN 90
            WHEN 'ESE' THEN 112.5
            WHEN 'SE'  THEN 135
            WHEN 'SSE' THEN 157.5
            WHEN 'S'   THEN 180
            WHEN 'SSW' THEN 202.5
            WHEN 'SW'  THEN 225
            WHEN 'WSW' THEN 247.5
            WHEN 'W'   THEN 270
            WHEN 'WNW' THEN 292.5
            WHEN 'NW'  THEN 315
            WHEN 'NNW' THEN 337.5
            ELSE NULL
        END::numeric AS wind_direction_deg,

        -- inHg vers hPa
        ROUND(
            (pressure_inhg * 33.8638866667)::numeric,
            3
        ) AS pressure_hpa,

        -- Conversion des précipitations : pouces vers millimètres
        -- Les différentes périodes de mesure restent distinctes.

        NULL::numeric AS precipitation_1h_mm,
        NULL::numeric AS precipitation_3h_mm,

        ROUND(
            (precip_rate_in_h * 25.4)::numeric,
            3
        ) AS precipitation_rate_mm_h,

        ROUND(
            (precip_accum_in * 25.4)::numeric,
            3
        ) AS precipitation_accum_mm,

        uv_index,
        solar_w_m2

    FROM source

),

-- ETAPE 2 : détection des valeurs aberrantes
-- Les valeurs restent présentes dans les données.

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

        -- Précipitations horaires et cumulées
        CASE
            WHEN precipitation_rate_mm_h < 0
              OR precipitation_rate_mm_h > 500
              OR precipitation_accum_mm < 0
              OR precipitation_accum_mm > 2000
            THEN TRUE ELSE FALSE
        END AS is_precipitation_outlier,

        -- Indice UV : de 0 à 20
        CASE
            WHEN uv_index < 0 OR uv_index > 20
            THEN TRUE ELSE FALSE
        END AS is_uv_outlier,

        -- Rayonnement solaire : de 0 à 1600 W/m²
        CASE
            WHEN solar_w_m2 < 0 OR solar_w_m2 > 1600
            THEN TRUE ELSE FALSE
        END AS is_solar_outlier

    FROM renamed

)

-- ETAPE 3 : indicateur global de qualité
SELECT
    *,

    (
        is_temperature_outlier
        OR is_dew_point_outlier
        OR is_humidity_outlier
        OR is_wind_speed_outlier
        OR is_wind_gust_outlier
        OR is_wind_direction_outlier
        OR is_pressure_outlier
        OR is_precipitation_outlier
        OR is_uv_outlier
        OR is_solar_outlier
    ) AS is_any_outlier

FROM quality_flags

{% endmacro %}
