{{
    config(
        materialized='table',
        indexes=[
            {'columns': ['source_name'], 'unique': True}
        ],
        post_hook=[
            "ALTER TABLE {{ this }} ADD PRIMARY KEY (source_key)"
        ]
    )
}}

-- DIMENSION : sources météorologiques

WITH sources AS (

    SELECT DISTINCT
        source_name

    FROM {{ ref('int_weather_all') }}

)

SELECT
    MD5(source_name) AS source_key,
    source_name,

    CASE
        WHEN source_name = 'infoclimat'
        THEN 'Infoclimat'

        WHEN source_name = 'weather_underground_fr'
        THEN 'Weather Underground France'

        WHEN source_name = 'weather_underground_be'
        THEN 'Weather Underground Belgique'

        ELSE source_name
    END AS source_label

FROM sources
