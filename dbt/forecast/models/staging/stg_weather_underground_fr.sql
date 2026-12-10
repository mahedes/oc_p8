{{ config(materialized='view') }}
{{ stg_weather_underground('weather_underground_fr', 'ILAMAD25') }}