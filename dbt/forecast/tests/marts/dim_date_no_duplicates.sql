SELECT
    full_date,
    COUNT(*) AS occurrences
FROM {{ ref('dim_date') }}
GROUP BY full_date
HAVING COUNT(*) > 1