# Data dictionary

Source field names in parentheses. Every field is from the SBA 7(a) & 504 FOIA files unless noted.

## operational.op_loan (one row per loan; fixed at approval)

| Column | Meaning |
|---|---|
| loan_key | Built key: first 16 hex characters of a SHA-256 of program, approval date, amount, borrower name, street, ZIP and term. `-2`, `-3` suffix when funded loans share a key |
| program_id | FK to op_program |
| business_profile_id | FK to op_business_profile |
| location_id | FK to op_location |
| approval_date, approval_fy | Date and federal fiscal year approved (ApprovalDate, ApprovalFY) |
| gross_approval | Total loan amount (GrossApproval). For 504, the SBA/CDC portion |
| sba_guaranteed_approval | Amount SBA guarantees (SBAGuaranteedApproval). 7(a) only |
| third_party_dollars | Third-party lender's portion of a 504 project (ThirdPartyDollars). 504 only |
| term_months | Loan term (TermInMonths). **Not safe as a model feature for 7(a):** it appears to be rewritten after a charge-off. 91% of charged-off 7(a) loans have a term that isn't a whole number of years, against 16% of paid-off loans. Looks clean for 504 |
| initial_interest_rate | Rate at approval, base plus spread (InitialInterestRate). 7(a) only |
| rate_type | F = fixed, V = variable (FixedorVariableInterestInd) |
| is_revolver | Line of credit rather than term loan (RevolverStatus) |
| has_collateral | Lender reported the loan is backed by collateral (CollateralInd) |
| jobs_supported | Jobs created plus retained, self-reported by the lender, unaudited (JobsSupported) |

## operational.op_loan_outcome (one row per loan; replaced each quarter)

| Column | Meaning |
|---|---|
| as_of_date | Date of the SBA file (AsOfDate) |
| status_code | PIF, CHGOFF, CANCLD, UNDISB, EXEMPT (open, status withheld), CLOSED (legacy 504) |
| loan_status_raw | Status exactly as SBA wrote it |
| first_disbursement_date | First disbursement (FirstDisbursementDate). Happens after approval |
| paid_in_full_date, charge_off_date | (PaidInFullDate, ChargeOffDate) |
| gross_charge_off_amount | Balance charged off, guaranteed and unguaranteed portions (GrossChargeOffAmount) |
| sold_secondary_market | Guaranteed portion sold on the secondary market (SoldSecMrktInd). Happens after approval |

## Other operational tables

- **op_program**: program (7(a) or 504) and processing method, such as SBA Express or 504 Basic.
- **op_business_profile**: business type (corporation, individual, partnership), business age as SBA wrote it, NAICS code, franchise code and name.
- **op_location**: borrower ZIP5, city and state; project county and state; county FIPS (matched); congressional district; SBA district office.
- **op_naics**: industry title (Census 2022, or SBA's description for retired codes) and 2-digit sector.
- **op_county**: Census 2020 counties plus Connecticut planning regions.
- **op_loan_status**: status codes with is_disbursed and is_resolved flags.

## Star schema (marts)

- **fct_loan**: one row per loan approved FY2000+. Keys to every dimension, approval-time measures, outcome flags, charge-off amount, months from approval to outcome.
- **dim_date**: calendar and federal fiscal year (October start). Used for approval and outcome dates.
- **dim_geography**: location plus Census region and division.
- **dim_industry**: NAICS 6-digit with subsector (3-digit) and sector (2-digit) titles.
- **dim_business**: business type, business stage (startup, new, existing, change of ownership), franchise flag.
- **dim_program**, **dim_loan_status**.
- **mart_loan_model_base**: disbursed loans FY2000+, approval-time fields only, plus `label_charged_off` (true / false / null while open), `is_resolved` and `months_observed`. Post-approval fields are left out on purpose, and so is term_months (see op_loan).

## Dropped at pull time (never stored)

LocationID (SBA lender ID), BankName, BankFDICNumber, BankNCUANumber, BankStreet, BankCity, BankState, BankZip, CDC_Name, CDC_Street, CDC_City, CDC_State, CDC_Zip, ThirdPartyLender_Name, ThirdPartyLender_City, ThirdPartyLender_State, BorrName, BorrStreet.
