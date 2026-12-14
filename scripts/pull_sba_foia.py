"""
Pull the SBA 7(a) and 504 FOIA loan files and save them as parquet.

Hard rule for this repo: no lender information is ever written to disk.
The CSVs are streamed from data.sba.gov straight into memory, lender and
borrower-identity columns are removed batch by batch, and only the cleaned
batches are written. No raw CSV is saved, not even as a temp file.

Usage:
    python scripts/pull_sba_foia.py            # pull every FOIA file listed on the dataset page
    python scripts/pull_sba_foia.py --limit-rows 50000   # quick sample for development
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

import pyarrow as pa
import pyarrow.compute as pc
import pyarrow.csv as pacsv
import pyarrow.parquet as pq
import requests

# ---------------------------------------------------------------------------
# Columns removed before anything is written. Kept at the top on purpose so a
# reviewer can see exactly what never leaves memory.
# ---------------------------------------------------------------------------
DROP_COLUMNS = {
    # 7(a) lender fields
    "LocationID",            # data dictionary: "SBA's unique lender ID code"
    "BankName", "BankFDICNumber", "BankNCUANumber",
    "BankStreet", "BankCity", "BankState", "BankZip",
    # 504 lender fields (Certified Development Company and third-party lender)
    "CDC_Name", "CDC_Street", "CDC_City", "CDC_State", "CDC_Zip",
    "ThirdPartyLender_Name", "ThirdPartyLender_City", "ThirdPartyLender_State",
    # Borrower identity: used once to build loan_key, then dropped
    "BorrName", "BorrStreet",
}

# Columns allowed through. Anything SBA adds later that is on neither list
# stops the pull, so a new lender field can't slip in after a refresh.
KEEP_COLUMNS = [
    "AsOfDate", "Program", "BorrCity", "BorrState", "BorrZip",
    "GrossApproval", "SBAGuaranteedApproval", "ThirdPartyDollars",
    "ApprovalDate", "ApprovalFY", "FirstDisbursementDate", "ProcessingMethod",
    "InitialInterestRate", "FixedorVariableInterestInd", "TermInMonths",
    "NaicsCode", "NaicsDescription", "FranchiseCode", "FranchiseName",
    "ProjectCounty", "ProjectState", "SBADistrictOffice", "CongressionalDistrict",
    "BusinessType", "BusinessAge", "LoanStatus", "PaidInFullDate", "ChargeOffDate",
    "GrossChargeOffAmount", "RevolverStatus", "JobsSupported", "CollateralInd",
    "SoldSecMrktInd",
]

# There is no loan ID in the public file, so the key is a hash of fields that
# are fixed at approval. Borrower name and street make it unique; they are
# hashed in memory and never stored.
KEY_FIELDS = ["Program", "ApprovalDate", "GrossApproval", "BorrName", "BorrStreet", "BorrZip", "TermInMonths"]

DATASET_PAGE = "https://data.sba.gov/dataset/7a-504-foia"
FILE_PATTERN = re.compile(r'href="(https://data\.sba\.gov/[^"]+/(FOIA_[^"/]+\.csv))"')
DICT_PATTERN = re.compile(r'href="(https://data\.sba\.gov/[^"]+data_dictionary\.xlsx)"')

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"
USER_AGENT = "sba-loan-database portfolio project (python-requests)"


def list_files() -> tuple[list[tuple[str, str]], str | None]:
    html = requests.get(DATASET_PAGE, headers={"User-Agent": USER_AGENT}, timeout=60).text
    files = sorted(set(FILE_PATTERN.findall(html)), key=lambda x: x[1])
    dict_match = DICT_PATTERN.search(html)
    if not files:
        sys.exit(f"No FOIA CSV links found on {DATASET_PAGE}; the page layout may have changed.")
    return files, dict_match.group(1) if dict_match else None


def check_header(columns: list[str], name: str) -> None:
    unknown = [c for c in columns if c not in DROP_COLUMNS and c not in KEEP_COLUMNS]
    if unknown:
        sys.exit(f"{name}: unrecognised columns {unknown}. Classify them as KEEP or DROP before pulling.")


def loan_key(batch: pa.RecordBatch) -> pa.Array:
    """sha256 of the approval-time fields, first 16 hex chars (64 bits)."""
    cols = [batch.column(f) if f in batch.schema.names else pa.nulls(batch.num_rows, pa.string()) for f in KEY_FIELDS]
    joined = pc.binary_join_element_wise(*[pc.fill_null(pc.utf8_trim_whitespace(c), "") for c in cols], "|")
    return pa.array([hashlib.sha256(v.encode()).hexdigest()[:16] for v in joined.to_pylist()], pa.string())


def pull_one(url: str, fname: str, limit_rows: int | None) -> dict:
    stem = fname.removesuffix(".csv")             # e.g. FOIA_7a_FY2010_FY2019_asof_260930
    program = "7a" if "_7a_" in stem else "504"
    asof = stem.split("asof_")[-1]
    out = RAW / f"sba_foia_{stem.lower().removeprefix('foia_')}.parquet"

    # Read just the header line first so unknown columns stop the pull early.
    with requests.get(url, headers={"User-Agent": USER_AGENT, "Range": "bytes=0-8191"}, timeout=60) as r:
        r.raise_for_status()
        first_line = r.content.split(b"\n", 1)[0].decode("utf-8-sig").strip()
    header = next(csv.reader([first_line]))
    check_header(header, fname)

    # Stream the whole file into memory in 16 MB blocks, every column as text.
    # Typing happens in dbt staging, where it is tested.
    resp = requests.get(url, headers={"User-Agent": USER_AGENT}, stream=True, timeout=120)
    resp.raise_for_status()
    resp.raw.decode_content = True
    reader = pacsv.open_csv(
        resp.raw,
        read_options=pacsv.ReadOptions(block_size=16 << 20),
        parse_options=pacsv.ParseOptions(newlines_in_values=True),
        convert_options=pacsv.ConvertOptions(column_types={c: pa.string() for c in header}, strings_can_be_null=True),
    )

    keep = [c for c in KEEP_COLUMNS if c in header]
    writer, rows = None, 0
    for batch in reader:
        if limit_rows and rows >= limit_rows:
            break
        if limit_rows:
            batch = batch.slice(0, limit_rows - rows)
        clean = pa.RecordBatch.from_arrays(
            [loan_key(batch)] + [batch.column(c) for c in keep],
            names=["loan_key"] + keep,
        )
        # Belt and braces: assert nothing from DROP_COLUMNS made it through.
        assert not set(clean.schema.names) & DROP_COLUMNS
        clean = clean.append_column("source_file", pa.array([fname] * clean.num_rows, pa.string()))
        if writer is None:
            writer = pq.ParquetWriter(out, clean.schema, compression="zstd")
        writer.write_batch(clean)
        rows += clean.num_rows
    if writer:
        writer.close()
    resp.close()

    sha = hashlib.sha256(out.read_bytes()).hexdigest()
    print(f"  {fname}: {rows:,} rows -> {out.name} ({out.stat().st_size/1e6:.0f} MB)")
    return {"source_url": url, "program": program, "as_of": asof, "rows": rows,
            "parquet": out.name, "sha256": sha, "dropped_columns": sorted(set(header) & DROP_COLUMNS)}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--limit-rows", type=int, default=None, help="rows per file, for a quick sample")
    args = ap.parse_args()
    RAW.mkdir(parents=True, exist_ok=True)

    files, dict_url = list_files()
    print(f"Found {len(files)} FOIA files on {DATASET_PAGE}")
    manifest = {"pulled_at_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                "dataset_page": DATASET_PAGE, "data_dictionary": dict_url, "files": []}
    for url, fname in files:
        manifest["files"].append(pull_one(url, fname, args.limit_rows))
    (RAW / "manifest.json").write_text(json.dumps(manifest, indent=2))
    print(f"Wrote {RAW/'manifest.json'}")


if __name__ == "__main__":
    main()
