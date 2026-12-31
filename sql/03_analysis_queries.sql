-- Exploratory data analysis for CDC COVID-19 hospital admissions.
-- Run the build first. These queries only read the source and cleaned views.

-- Establish the source grain, date coverage and available metrics.
SELECT count(*) AS source_rows,
       count(DISTINCT fips_code) AS counties_and_equivalents,
       count(DISTINCT hsa_id) AS service_areas,
       min(week_ending) AS first_week,
       max(week_ending) AS last_week,
       count(*) FILTER (WHERE admissions IS NULL) AS rows_missing_admissions,
       count(*) FILTER (WHERE icu_bed_pct IS NULL) AS rows_missing_icu_occupancy
FROM covid.county_week;

-- A county and week should identify one source row. Confirm where the
-- duplicates occur and preserve those records for review.
WITH county_keys AS (
    SELECT fips_code, week_ending, count(*) AS source_rows
    FROM covid.county_week
    GROUP BY fips_code, week_ending
)
SELECT week_ending, count(*) AS duplicated_county_keys
FROM county_keys
WHERE source_rows > 1
GROUP BY week_ending
ORDER BY week_ending;

-- Check whether repeated county rows carry the same service-area metrics.
-- Comparing combinations also detects a missing value paired with a value.
WITH area_keys AS (
    SELECT hsa_id, week_ending,
           count(DISTINCT (hsa_population, admissions, admissions_per_100k,
                           inpatient_bed_pct, icu_bed_pct)) AS metric_versions
    FROM covid.county_week
    GROUP BY hsa_id, week_ending
)
SELECT week_ending, count(*) AS service_areas_with_conflicts
FROM area_keys
WHERE metric_versions > 1
GROUP BY week_ending
ORDER BY week_ending;

-- Profile label variants before using service-area IDs as the analysis key.
SELECT hsa_id, count(DISTINCT hsa_name) AS labels
FROM covid.county_week
GROUP BY hsa_id
HAVING count(DISTINCT hsa_name) > 1
ORDER BY hsa_id;

-- Measure coverage after switching from county rows to service-area weeks.
SELECT count(*) AS area_week_rows,
       count(DISTINCT week_ending) AS analyzed_weeks,
       count(DISTINCT hsa_id) AS service_areas,
       count(DISTINCT hsa_id) FILTER (WHERE serves_florida) AS florida_service_areas,
       count(*) FILTER (WHERE admissions IS NULL) AS area_weeks_missing_admissions
FROM covid.hsa_week;

-- Find the peak pooled rate in each group across the included weeks.
SELECT DISTINCT ON (scope)
       scope, week_ending, admissions, covered_population, rate_per_100k, reporting_areas
FROM covid.weekly_rates
ORDER BY scope, rate_per_100k DESC, week_ending;

-- Rank Florida-serving areas by each area's highest reported weekly rate.
WITH area_peaks AS (
    SELECT DISTINCT ON (hsa_id)
           hsa_id, hsa_name, week_ending, admissions_per_100k
    FROM covid.hsa_week
    WHERE serves_florida AND admissions_per_100k IS NOT NULL
    ORDER BY hsa_id, admissions_per_100k DESC, week_ending
)
SELECT hsa_name, week_ending, admissions_per_100k
FROM area_peaks
ORDER BY admissions_per_100k DESC, hsa_id
LIMIT 8;

-- Compare the two service areas that serve Broward, Miami-Dade and Palm Beach.
SELECT DISTINCT ON (hsa_id)
       hsa_id, hsa_name, week_ending, admissions_per_100k, admissions
FROM covid.hsa_week
WHERE hsa_id IN (200, 221) AND admissions_per_100k IS NOT NULL
ORDER BY hsa_id, admissions_per_100k DESC, week_ending;

-- Questions answered by the Tableau dashboard
--
-- 1. When did the pooled weekly rates peak?
--    Pooled weekly admissions shows 11.76 per 100,000 for areas serving
--    Florida (Sep 2, 2023) and 10.79 for reporting U.S. areas (Jan 6, 2024).
--
-- 2. Which Florida-serving area had the highest weekly rate?
--    Florida area peaks shows Sarasota–Charlotte at 18.6 on Sep 2, 2023.
--
-- 3. How did the two South Florida service areas compare?
--    South Florida weekly admissions shows a peak of 13.1 on Aug 19 for
--    Palm Beach–St. Lucie and 10.1 on Sep 2 for Miami-Dade–Broward.
--
-- 4. Why does the dashboard end on April 20, 2024?
--    The next week has 3,224 duplicate county keys and 38 conflicting
--    service-area metric records. The full source remains available for QA.
