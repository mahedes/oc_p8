SELECT
    station_id,
    observed_at,
    COUNT(*) AS nombre_observations

FROM {{ ref('stg_infoclimat') }}

GROUP BY station_id, observed_at

HAVING COUNT(*) > 1