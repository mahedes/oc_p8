SELECT *
FROM {{ ref('dim_date') }}
WHERE date_key IS DISTINCT FROM TO_CHAR(
    full_date,
    'YYYYMMDD'
)::integer