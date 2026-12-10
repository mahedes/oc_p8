SELECT *
FROM {{ ref('dim_weather_sources') }}
WHERE source_key IS DISTINCT FROM MD5(source_name)