"""Draw the README chart: charge-off rate by approval year, 7(a) vs 504."""
from pathlib import Path

import duckdb
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]
con = duckdb.connect(str(ROOT / "data" / "sba_loans.duckdb"), read_only=True)
df = con.sql("""
    select f.approval_fy, p.program,
           100.0 * sum(f.is_charged_off::int) / nullif(sum((f.is_charged_off or f.is_paid_in_full)::int), 0) as rate,
           100.0 * avg((not f.is_resolved)::int) as pct_open
    from marts.fct_loan f join marts.dim_program p using (program_key)
    where f.is_disbursed and f.approval_fy between 2000 and 2019
    group by all order by 1
""").df()

fig, ax = plt.subplots(figsize=(9, 4.8), dpi=150)
colors = {"7(a)": "#2a6f97", "504": "#e07a5f"}
for prog in ["7(a)", "504"]:
    g = df[df.program == prog]
    ax.plot(g.approval_fy, g.rate, marker="o", ms=4, lw=2, color=colors[prog], label=prog)
ax.axvspan(2005.5, 2008.5, color="#999", alpha=0.12)
ax.text(2007, 1, "Approved just\nbefore the\n2008 crash", ha="center", va="bottom", fontsize=8, color="#555")
ax.axvline(2016.5, color="#999", lw=1, ls="--")
ax.text(2016.7, 17, "After FY2016 many\nloans are still open,\nso rates are not final", fontsize=8, color="#555")
ax.set_xticks(range(2000, 2020, 2))
ax.set_ylabel("Charged off, % of resolved loans")
ax.set_xlabel("Fiscal year approved")
ax.set_title("SBA-backed loans: charge-off rate by approval year", loc="left", fontsize=12, fontweight="bold")
ax.spines[["top", "right"]].set_visible(False)
ax.grid(axis="y", alpha=0.3)
ax.legend(frameon=False)
fig.text(0.01, 0.01, "Source: SBA 7(a) & 504 FOIA data, as of Sept 30, 2026. Resolved = paid in full or charged off.", fontsize=7, color="#666")
fig.tight_layout(rect=(0, 0.03, 1, 1))
out = ROOT / "outputs" / "figures" / "chargeoff_by_cohort.png"
out.parent.mkdir(parents=True, exist_ok=True)
fig.savefig(out)
print(f"Wrote {out}")
