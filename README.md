# COVID-19 Hospital Admissions | CDC, PostgreSQL, Tableau

When did weekly COVID-19 hospital admissions peak in areas serving Florida compared with reporting U.S. areas? I used PostgreSQL to explore **170,846 archived CDC county-week records** and built a Tableau dashboard comparing admission rates across 51 weeks.

[Download the packaged Tableau workbook](tableau/CDC_COVID_19_Hospital_Admissions.twbx) and open it in Tableau Public Desktop. The workbook contains three worksheets and its own data extract.

## What I found

| Reporting group | Peak weekly admissions per 100,000 | Week ending |
| --- | ---: | --- |
| Health service areas serving Florida | 11.76 | September 2, 2023 |
| Reporting U.S. health service areas | 10.79 | January 6, 2024 |

- **Sarasota–Charlotte** had the highest individual weekly rate among Florida-serving areas, at **18.6 per 100,000** for the week ending September 2, 2023.
- In South Florida, **Palm Beach–St. Lucie** peaked at **13.1 per 100,000** for the week ending August 19, 2023. **Miami-Dade–Broward** peaked at **10.1 per 100,000** for the week ending September 2, 2023.

## How I analyzed it

1. **Profiled the source.** Checked dates, missing values, duplicate county-week keys, and disagreement across copies of the same service-area metric. [Exploratory SQL](sql/03_analysis_queries.sql)
2. **Set the correct level of detail.** CDC calculates hospital metrics for a **health service area**, then repeats those values for each county it serves. I grouped by CDC service-area ID and week so an area contributed its admissions and population once. Two area IDs had alternative source labels. The metrics agreed for those IDs in the analysis window. [Cleaning and aggregation SQL](sql/02_clean_data.sql)
3. **Calculated and visualized rates.** For pooled comparisons, I divided total admissions by the total 2019 population of areas with reported admissions, then multiplied by 100,000. I used CDC's published rates for individual areas. The dashboard shows pooled trends, the eight Florida-serving areas with the highest weekly peaks, and two South Florida area trends. [Tableau SQL](sql/04_tableau_chart_data.sql) · [Chart data](tableau/covid_chart_data.csv)

## Coverage and interpretation

The source has 52 weeks from May 6, 2023 through April 27, 2024. The final week had two records for each of 3,224 county identifiers under the same release date and conflicting metrics for 38 service areas. I kept it in the source table for review and used the **51 weeks ending May 6, 2023 through April 20, 2024** in the dashboard.

The included period has 41,182 service-area weeks. Of these, 153 have missing admissions. Pooled rates use the reporting population each week and include all reporting U.S. areas in the archive, including territories. The 17 areas serving Florida are a subset of the U.S. group and include any area with at least one Florida county. Admissions cover patients with laboratory-confirmed COVID-19 at reporting hospitals. The counts describe historical hospital use under CDC’s reporting definitions.

## Source

CDC Division of Healthcare Quality Promotion, National Healthcare Safety Network. *Weekly United States COVID-19 Hospitalization Metrics by County (Historical) – ARCHIVED*. [CDC dataset and methodology](https://data.cdc.gov/d/82ci-krud) · [Official CSV export](https://data.cdc.gov/api/v3/views/82ci-krud/export.csv) · [Snapshot details and checksum](data/source_snapshot.json)

## Optional reproduction

Open the packaged workbook directly to review the charts. To rebuild the analysis with PostgreSQL 18, run the commands below from the project folder. The original CDC export belongs at `data/raw/cdc_82ci_krud.csv`. The first command is needed once.

```sh
psql -d postgres -v ON_ERROR_STOP=1 -f sql/00_create_database.sql
psql -d cdc_covid_hospitalizations -f build.psql
psql -d cdc_covid_hospitalizations -v ON_ERROR_STOP=1 -f sql/03_analysis_queries.sql
psql -d cdc_covid_hospitalizations -v ON_ERROR_STOP=1 --csv \
  -f sql/04_tableau_chart_data.sql > tableau/covid_chart_data.csv
```

In DataGrip, select the `covid` schema in the `cdc_covid_hospitalizations` database and open [the EDA script](sql/03_analysis_queries.sql). The last section lists the questions and the matching Tableau results.
