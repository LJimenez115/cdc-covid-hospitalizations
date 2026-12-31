-- Keep all source dates for the audit. Convert numeric fields and preserve
-- empty values as NULL so missing observations cannot become zero admissions.
CREATE OR REPLACE VIEW covid.county_week AS
SELECT state,
       county,
       fips_code,
       health_sa_number::integer AS hsa_id,
       health_sa_name AS hsa_name,
       replace(health_sa_population, ',', '')::integer AS hsa_population,
       report_date::timestamp::date AS report_date,
       week_end_date::timestamp::date AS week_ending,
       replace(nullif(total_adm_all_covid_confirmed_past_7days, ''), ',', '')::numeric AS admissions,
       nullif(total_adm_all_covid_confirmed_past_7days_per_100k, '')::numeric AS admissions_per_100k,
       nullif(avg_percent_inpatient_beds_used_confirmed_covid, '')::numeric AS inpatient_bed_pct,
       nullif(avg_percent_staff_icu_beds_covid, '')::numeric AS icu_bed_pct
FROM covid.raw_county_week;

-- Every county has two rows for the final week in this snapshot. Some metric
-- values disagree even though both copies have the same report date. Retain
-- that week for auditing and stop the analysis at April 20, 2024.
-- Group by CDC's ID because two area IDs have more than one source label.
-- MIN picks a consistent display label within each area week.
CREATE OR REPLACE VIEW covid.hsa_week AS
SELECT hsa_id,
       min(hsa_name) AS hsa_name,
       week_ending,
       min(hsa_population) AS hsa_population,
       min(admissions) AS admissions,
       min(admissions_per_100k) AS admissions_per_100k,
       min(inpatient_bed_pct) AS inpatient_bed_pct,
       min(icu_bed_pct) AS icu_bed_pct,
       bool_or(state = 'Florida') AS serves_florida,
       count(*) AS county_rows
FROM covid.county_week
WHERE week_ending BETWEEN DATE '2023-05-06' AND DATE '2024-04-20'
-- CDC repeats service-area metrics on every county row. The build checks
-- that the values agree before MIN selects the single repeated value.
GROUP BY hsa_id, week_ending;

-- Recalculate pooled rates using admissions and matching populations.
-- The coverage count makes changes in the reporting denominator visible.
CREATE OR REPLACE VIEW covid.weekly_rates AS
WITH reporting_areas AS (
    SELECT *
    FROM covid.hsa_week
    WHERE admissions IS NOT NULL AND hsa_population > 0
)
SELECT 'Reporting U.S. areas' AS scope,
       week_ending,
       count(*) AS reporting_areas,
       sum(admissions)::bigint AS admissions,
       sum(hsa_population) AS covered_population,
       round(sum(admissions) * 100000 / sum(hsa_population), 2) AS rate_per_100k
FROM reporting_areas
GROUP BY week_ending
UNION ALL
SELECT 'Areas serving Florida',
       week_ending,
       count(*),
       sum(admissions)::bigint,
       sum(hsa_population),
       round(sum(admissions) * 100000 / sum(hsa_population), 2)
FROM reporting_areas
WHERE serves_florida
GROUP BY week_ending;
