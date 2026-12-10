{{ config(materialized='view') }}

{{ int_weather_underground(
    staging_model='stg_weather_underground_fr',
    source_label='weather_underground_fr'
) }}
