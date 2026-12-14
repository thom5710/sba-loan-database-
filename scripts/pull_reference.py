"""
Download the small Census reference files and turn them into dbt seeds.

- Census 2020 county list (state + county name -> 5-digit county FIPS)
- Census NAICS 2022 code list (2- to 6-digit titles)

Both are public, small and stable, so the seeds they produce are committed.
"""
from __future__ import annotations

import csv
import io
import re
import unicodedata
from pathlib import Path

import openpyxl
import requests

ROOT = Path(__file__).resolve().parents[1]
REF = ROOT / "data" / "reference"
SEEDS = ROOT / "dbt" / "seeds"
COUNTY_URL = "https://www2.census.gov/geo/docs/reference/codes2020/national_county2020.txt"
NAICS_URL = "https://www.census.gov/naics/2022NAICS/2-6%20digit_2022_Codes.xlsx"

# Words Census appends to county names that SBA usually leaves off.
COUNTY_SUFFIXES = r"\s+(county|parish|borough|census area|city and borough|municipality|municipio|planning region)$"


def norm_county(name: str) -> str:
    """Upper-case, strip accents and the 'County'/'Parish' suffix, Saint -> St,
    then drop every space and punctuation mark (so 'La Porte' = 'LaPorte' and
    'Doña Ana' = 'DONA ANA'). Must match the norm_county dbt macro."""
    n = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode().upper().strip()
    n = re.sub(COUNTY_SUFFIXES, "", n, flags=re.I)
    n = re.sub(r"^SAINTE\s", "STE ", n)
    n = re.sub(r"^SAINT\s", "ST ", n)
    return re.sub(r"[^A-Z0-9]", "", n)


def counties() -> None:
    raw = REF / "national_county2020.txt"
    if not raw.exists():
        raw.write_bytes(requests.get(COUNTY_URL, timeout=60).content)
    data = raw.read_bytes()
    try:
        text = data.decode("utf-8")
    except UnicodeDecodeError:
        text = data.decode("latin-1")
    rows = list(csv.DictReader(io.StringIO(text), delimiter="|"))
    with open(SEEDS / "ref_county_fips.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["state_abbr", "county_fips", "county_name", "county_name_norm", "is_independent_city"])
        for r in rows:
            name = r["COUNTYNAME"]
            # Virginia & co. have independent cities that share a name with a county
            # (e.g. Fairfax County vs Fairfax city). Keep the "CITY" word for those.
            is_city = name.lower().endswith(" city")
            w.writerow([r["STATE"], r["STATEFP"] + r["COUNTYFP"], name, norm_county(name), is_city])
    print(f"ref_county_fips.csv: {len(rows)} counties")


def naics() -> None:
    raw = REF / "naics_2022_codes.xlsx"
    if not raw.exists():
        raw.write_bytes(requests.get(NAICS_URL, timeout=60).content)
    ws = openpyxl.load_workbook(raw, read_only=True).active
    out = []
    for row in ws.iter_rows(min_row=3, values_only=True):
        code, title = row[1], row[2]
        if code is None or title is None:
            continue
        code = str(code).strip()
        title = str(title).strip()
        if "-" in code:   # sector ranges like 31-33, 44-45, 48-49
            lo, hi = code.split("-")
            for c in range(int(lo), int(hi) + 1):
                out.append((str(c), title, 2))
        else:
            out.append((code, title, len(code)))
    with open(SEEDS / "ref_naics_2022.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["naics_code", "naics_title", "naics_level"])
        w.writerows(out)
    print(f"ref_naics_2022.csv: {len(out)} codes")


if __name__ == "__main__":
    SEEDS.mkdir(parents=True, exist_ok=True)
    counties()
    naics()
