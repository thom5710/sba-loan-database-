# Design notes (why I built it this way)

**Why split `loan` from `loan_outcome`?**
They change at different speeds. Approval facts are fixed; status changes every quarter. Splitting them means a refresh only touches one table, and it draws a hard line for modeling: features from `loan`, the label from `loan_outcome`.

**Why build my own loan key?**
SBA's public file has no loan number. After dropping the lender ID and borrower name there's nothing left that's unique. I hash the approval-time fields, including the name and street, inside the pull script, then drop the name and street. The key is reproducible on the next refresh, and the name is never stored.

**Why are some keys duplicated, and what did I do?**
About 0.5% of keys repeat. Most are a cancelled approval re-entered the same day, probably moved to a different lender, which I can't see by design. I drop the cancelled copy when a funded one exists, and keep both when two funded loans share a key (same borrower, same day, same amount happens). The de-dup model is a table, not a view, because a view re-ran the window function in each downstream model and ties broke differently each time. A foreign-key test caught it.

**Why an allowlist and a drop list in the pull script?**
The drop list documents what was removed. The allowlist is the real safety: anything new SBA adds is excluded by default, and the script stops so I have to classify it. A dbt test also scans every column in the database for lender-looking names.

**Why is `EXEMPT` important?**
SBA withholds the status of open loans under FOIA Exemption 4. Treating EXEMPT as "unknown" or dropping it would make recent years look safer than they are. It's censored data: the loan hasn't failed yet, but it still could.

**Why match counties by name instead of ZIP?**
SBA already gives the project county. The usual ZIP-to-county crosswalk (HUD) now needs an account, and ZIPs cross county lines anyway. Name matching with normalization gets 99.93% of loans.

**Why start the star schema at FY2000?**
NAICS codes are mostly missing before then, and older status and business-age fields are less reliable. The operational layer keeps every year.

**Why isn't term in the model table?**
It looks like an approval-time field, but for 7(a) it isn't. Charged-off loans almost all carry odd terms (42, 54, 59, 61 months) while paid-off loans carry standard ones (84, 120, 300). On its own, term predicted charge-off with an ROC-AUC of 0.79. SBA appears to update the term when a loan is charged off. The modeling project caught this, and I took the column out of the hand-off table. Lesson: check every "approval" field against the label before trusting it.

**What's deliberately missing?**
Any lender table, field or analysis. The question is about a federal program and the businesses it serves.
