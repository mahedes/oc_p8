{{ config(materialized='view') }}
{{ stg_weather_underground('weather_underground_be', 'IICHTE19') }}