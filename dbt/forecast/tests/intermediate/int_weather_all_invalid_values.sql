SELECT *
FROM {{ ref('int_weather_all') }}
WHERE
    -- Température sous le zéro absolu
    temperature_c < -273.15

    -- Point de rosée sous le zéro absolu
    OR dew_point_c < -273.15

    -- Humidité hors de 0 à 100 %
    OR humidity_pct < 0
    OR humidity_pct > 100

    -- Vitesse du vent négative
    OR wind_speed_kmh < 0

    -- Rafale négative
    OR wind_gust_kmh < 0

    -- Direction du vent hors de 0 à 360°
    OR wind_direction_deg < 0
    OR wind_direction_deg > 360

    -- Pression nulle ou négative
    OR pressure_hpa <= 0

    -- Précipitations négatives
    OR precipitation_1h_mm < 0
    OR precipitation_3h_mm < 0
    OR precipitation_rate_mm_h < 0
    OR precipitation_accum_mm < 0

    -- Indice UV négatif
    OR uv_index < 0

    -- Rayonnement solaire négatif
    OR solar_w_m2 < 0