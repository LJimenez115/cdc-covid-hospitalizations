-- Produce one portable export. Each worksheet filters the chart column to
-- keep pooled weekly rates and individual service-area rates distinct.
WITH florida_peaks AS (
    SELECT DISTINCT ON (hsa_id)
           hsa_id, hsa_name, week_ending, admissions, hsa_population, admissions_per_100k
    FROM covid.hsa_week
    WHERE serves_florida AND admissions_per_100k IS NOT NULL
    ORDER BY hsa_id, admissions_per_100k DESC, week_ending
), top_peaks AS (
    SELECT *
    FROM florida_peaks
    ORDER BY admissions_per_100k DESC, hsa_id
    LIMIT 8
)
SELECT 'Pooled trend' AS chart, week_ending, scope AS series,
       rate_per_100k, admissions, covered_population, reporting_areas
FROM covid.weekly_rates
UNION ALL
SELECT 'South Florida trend', week_ending,
       CASE hsa_id
           WHEN 200 THEN 'Miami-Dade / Broward area'
           WHEN 221 THEN 'Palm Beach / St. Lucie area'
       END,
       admissions_per_100k, admissions::bigint, hsa_population, 1
FROM covid.hsa_week
WHERE hsa_id IN (200, 221)
UNION ALL
SELECT 'Florida area peaks', week_ending,
       lpad(row_number() OVER (ORDER BY admissions_per_100k DESC, hsa_id)::text, 2, '0')
       || '. ' || replace(regexp_replace(hsa_name, ' \([^)]*\)', '', 'g'), ', FL', ''),
       admissions_per_100k, admissions::bigint, hsa_population, 1
FROM top_peaks
ORDER BY chart, series, week_ending;
