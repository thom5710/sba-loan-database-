# Data

| Path | What | Source | Committed? |
|---|---|---|---|
| `raw/sba_foia_*.parquet` | SBA 7(a) and 504 loan records, one file per SBA CSV, lender and borrower-name fields removed | https://data.sba.gov/dataset/7a-504-foia | No (about 75 MB, rebuilt by `make pull`) |
| `raw/manifest.json` | Pull date, source URLs, row counts, SHA-256 of each parquet, and the columns dropped | written by the pull script | No |
| `reference/national_county2020.txt` | Census 2020 county list | https://www2.census.gov/geo/docs/reference/codes2020/national_county2020.txt | Yes |
| `reference/naics_2022_codes.xlsx` | Census NAICS 2022 code list | https://www.census.gov/naics/ | Yes |
| `sba_loans.duckdb` | The built database | `make build` | No (about 1 GB) |

Last pull: December 14, 2026. SBA files as of September 30, 2026: 2,207,426 rows across six files.
