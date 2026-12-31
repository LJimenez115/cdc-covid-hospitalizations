CREATE SCHEMA IF NOT EXISTS covid;

-- Preserve the source header and formatting. CDC publishes identifiers with
-- leading zeros, numbers with commas, and blanks for unavailable metrics.
CREATE TABLE IF NOT EXISTS covid.raw_county_week (
    state text,
    county text,
    fips_code text,
    county_population text,
    health_sa_name text,
    health_sa_number text,
    health_sa_population text,
    report_date text,
    week_end_date text,
    mmwr_report_week text,
    mmwr_report_year text,
    total_adm_all_covid_confirmed_past_7days text,
    total_adm_all_covid_confirmed_past_7days_per_100k text,
    total_adm_all_covid_confirmed_past_7days_per_100k_level text,
    admissions_covid_confirmed_week_over_week_percent_change text,
    admissions_covid_confirmed_week_over_week_percent_change_level text,
    avg_percent_inpatient_beds_used_confirmed_covid text,
    avg_percent_inpatient_beds_used_confirmed_covid_level text,
    abs_chg_avg_percent_inpatient_beds_occupied_covid_confirmed text,
    avg_percent_staff_icu_beds_covid text,
    avg_percent_staff_icu_beds_covid_level text,
    abs_chg_avg_percent_staff_icu_beds_covid text
);
