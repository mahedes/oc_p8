SELECT *
FROM {{ ref('dim_date') }}
WHERE
    date_key IS NULL
    OR full_date IS NULL
    OR year IS NULL
    OR month IS NULL
    OR day_of_month IS NULL