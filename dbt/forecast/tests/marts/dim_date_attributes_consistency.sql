SELECT *
FROM {{ ref('dim_date') }}
WHERE
    year IS DISTINCT FROM EXTRACT(YEAR FROM full_date)::integer
    OR month IS DISTINCT FROM EXTRACT(MONTH FROM full_date)::integer
    OR quarter IS DISTINCT FROM EXTRACT(QUARTER FROM full_date)::integer
    OR day_of_month IS DISTINCT FROM EXTRACT(DAY FROM full_date)::integer
    OR day_of_week IS DISTINCT FROM EXTRACT(ISODOW FROM full_date)::integer
    OR is_weekend IS DISTINCT FROM (
        EXTRACT(ISODOW FROM full_date) IN (6, 7)
    )