# SBA Loan Database

SBA publishes a record for every 7(a) and 504 loan it has guaranteed since 1991, about 2.2 million of them. I loaded all of it into a DuckDB database with dbt, in two layers: a normalized model and a star schema. This was my MIS 531 (Enterprise Data Management) project, and it also feeds my SBA default model.

## 1. The question

The SBA data comes as six wide CSV files. They have no loan ID, and the status codes change from one file to the next. Could I turn them into a database that answers questions about the program quickly and gives a default model a starting table that doesn't leak the outcome?

## 2. Data

| | |
|---|---|
| Source | [SBA 7(a) & 504 FOIA data](https://data.sba.gov/dataset/7a-504-foia) |
| Coverage | Loans approved FY1991 to FY2026, with status as of September 30, 2026 |
| Pulled | December 14, 2026 |
| Size | 6 CSVs, about 1 GB. 2,207,426 rows, or 2,202,451 loans after removing duplicates |
| Also used | Census 2020 county list (for FIPS codes) and the Census NAICS 2022 code list |

I left lender data out on purpose. The pull script streams each CSV into memory and drops every lender field before it writes anything to disk. That includes bank names, addresses, FDIC and NCUA numbers, the 504 CDC and third-party lender fields, and `LocationID`, which SBA's data dictionary says is its lender ID. Borrower names and street addresses are dropped too. If SBA ever adds a column the script doesn't recognize, the script stops, and a dbt test fails if anything that looks like a lender column ends up in the database. My question is about the program and the businesses it serves, not about which banks made the loans.

## 3. Approach

```
scripts/pull_sba_foia.py -> parquet files (no lender fields)
dbt staging              -> types, cleanup, status codes, duplicates
operational layer (3NF)  -> loan, loan_outcome, program, business_profile, location, naics, county
star schema              -> fct_loan with date, geography, industry, business, program and status dimensions
mart_loan_model_base     -> starting table for the default model
```

The design decisions I'd point to:

- I kept origination and outcome in separate tables. Things set at approval, like amount, rate and industry, don't change. Status, payoff dates and charge-offs change every quarter. With the split, a refresh only rewrites `loan_outcome`, and model features come from `loan` while the label comes from `loan_outcome`.
- I had to build my own loan key. The public file has no loan ID, and after dropping the lender ID and borrower name nothing else is unique. The pull script hashes approval-time fields, including the borrower's name and street, and then drops the name and street. About 0.5% of keys repeat. Almost all of those are an approval that was cancelled and re-entered on the same day, so I drop the cancelled copy. When two funded loans share a key, I keep both.
- I mapped status codes in a seed file. `P I F` and `PIF` mean the same thing, and so do `COMMIT` and `NOT FUNDED`. `EXEMPT` means the loan is still open and SBA has withheld its status under FOIA Exemption 4. Since 60% of 504 loans approved since FY2010 are EXEMPT, I treat them as open loans, not missing data.
- I matched counties by name instead of by ZIP. SBA already gives the project county and state, so I cleaned the names and joined them to Census FIPS codes. That also meant adding Connecticut's 2022 planning regions, which SBA uses for recent loans. 99.93% of loans matched.
- The star schema starts at FY2000. Before that, most loans have no industry code. Older loans are still in the operational layer.
- There are 83 dbt tests. They check keys, relationships, accepted values and row counts against the pull manifest, plus the no-lender-columns rule.

The ERDs are in [docs/erd_operational.png](docs/erd_operational.png) and [docs/erd_star.png](docs/erd_star.png), and column definitions are in [docs/data_dictionary.md](docs/data_dictionary.md).

## 4. Three key findings

These come from the [showcase queries](analysis/results.md). By charge-off rate I mean charged-off loans divided by charged-off plus paid-in-full loans, for 7(a) loans approved by FY2016, which have mostly finished.

1. When a loan was approved mattered more than almost anything else. 37% of 7(a) loans approved in FY2007 were charged off, compared with 13 to 15% for FY2000 to 2003 and 6 to 8% for FY2011 to 2016. In dollars, $3.0 billion of the $12.6 billion approved in FY2007 was charged off. For FY2011 to 2016, the figure was about 3% a year.
2. Franchise startups failed more often than independent startups: 12.1% against 8.4% for 7(a) loans approved FY2010 to 2016. For established businesses it went the other way, with franchises at 5.3% and independents at 6.6%. I only used FY2010 and later here because business age isn't reliable in the older files.
3. Small loans failed more often. Loans under $50,000 had a 21.7% charge-off rate, and loans over $1 million had 11.7%. 81% of the small loans went through SBA Express, which is faster and has less SBA review.

## 5. Chart

![Charge-off rate by approval year](outputs/figures/chargeoff_by_cohort.png)

## 6. How to run it

You need Python 3.10 or newer and about 2 GB of free disk space.

```bash
git clone https://github.com/thom5710/sba-loan-database.git
cd sba-loan-database
make setup     # virtual environment and requirements
make pull      # about 4 minutes: SBA files and Census reference files
make build     # about 1 minute: builds and tests every model
make analyze   # showcase queries to analysis/results.md, chart to outputs/figures/
make docs      # dbt docs site with the lineage graph
```

To query the database directly, run `duckdb data/sba_loans.duckdb`, then for example `select * from marts.fct_loan limit 10;`.

## 7. Limitations and what I'd do next

- Open loans push recent rates up. Loans that fail early also resolve early, so a cohort that's still mostly open looks worse than it will end up. Query 01 shows a floor (charged off divided by all disbursed loans) next to the main rate. A survival model would handle recent cohorts better.
- Business age looks backfilled in older files. "Less than 4 years old but at least 3" is the answer for 83% of 504 loans and 56% of 7(a) loans approved before FY2010, but only 3.5% after. That looks like a default value.
- Loan term leaks the outcome for 7(a) loans. SBA seems to rewrite `TermInMonths` after a charge-off: 91% of charged-off 7(a) loans have a term that isn't a whole number of years, compared with 16% of paid-off loans. I kept term in `op_loan` for reference, but it's not in the model table. My default model caught this when term alone predicted charge-offs far too well.
- 4,113 loans show a charge-off of more than 110% of the approved amount, and most of those are lines of credit. I kept them and flagged them with a warning test.
- Jobs supported is an estimate the lender reports on the application. SBA doesn't check it.
- The hashed key only stays stable if SBA doesn't edit a borrower's name, street or loan amount. Next, I'd load each quarterly file as a snapshot and track how outcomes change over time.
