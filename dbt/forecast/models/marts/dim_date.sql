{{
    config(
        materialized='table',
        indexes=[
            {'columns': ['full_date'], 'unique': True}
        ],
        post_hook=[
            "ALTER TABLE {{ this }} ADD PRIMARY KEY (date_key)"
        ]
    )
}}

-- DIMENSION : calendrier
-- Génère une ligne par jour entre la première et la dernière observation.

WITH date_limits AS (

    SELECT
        MIN((observed_at AT TIME ZONE 'UTC')::date) AS min_date,
        MAX((observed_at AT TIME ZONE 'UTC')::date) AS max_date

    FROM {{ ref('int_weather_all') }}

),

calendar AS (

    SELECT
        generate_series(
            min_date::timestamp,
            max_date::timestamp,
            INTERVAL '1 day'
        )::date AS full_date

    FROM date_limits

    WHERE min_date IS NOT NULL
      AND max_date IS NOT NULL

)

SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::integer AS date_key,

    full_date,

    EXTRACT(YEAR FROM full_date)::integer AS year,
    EXTRACT(QUARTER FROM full_date)::integer AS quarter,
    EXTRACT(MONTH FROM full_date)::integer AS month,

    TO_CHAR(full_date, 'TMMonth') AS month_name,

    EXTRACT(WEEK FROM full_date)::integer AS week_of_year,

    EXTRACT(DAY FROM full_date)::integer AS day_of_month,

    EXTRACT(ISODOW FROM full_date)::integer AS day_of_week,

    TO_CHAR(full_date, 'TMDay') AS day_name,

    CASE
        WHEN EXTRACT(ISODOW FROM full_date) IN (6, 7)
        THEN TRUE
        ELSE FALSE
    END AS is_weekend,

    CASE
        WHEN EXTRACT(MONTH FROM full_date) IN (12, 1, 2)
        THEN 'Winter'
        WHEN EXTRACT(MONTH FROM full_date) IN (3, 4, 5)
        THEN 'Spring'
        WHEN EXTRACT(MONTH FROM full_date) IN (6, 7, 8)
        THEN 'Summer'
        ELSE 'Autumn'
    END AS season

FROM calendar
