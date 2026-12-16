"""Headline graphic for the top of the README (4:5 portrait, sized for LinkedIn).

Reads the tables in analysis/results.md (written by run_showcase_queries.py),
so it runs without rebuilding the database.

Usage: python scripts/headline_card.py
"""
import io
import pathlib
import re

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "outputs" / "figures" / "headline_card.png"

# Light, muted palette shared by all my portfolio headline graphics.
BG, INK, INK2, GRID = "#fafaf7", "#1a1a1a", "#5f5f5a", "#e3e2dc"
WARM, CONTEXT, TRACK = "#c0623a", "#a3a29c", "#e8e7e1"
plt.rcParams["font.family"] = ["Inter", "DejaVu Sans"]


def results_table(name):
    """Pull one markdown table out of analysis/results.md by its section name."""
    text = (ROOT / "analysis" / "results.md").read_text()
    section = re.split(r"^## ", text, flags=re.M)
    body = next(s for s in section if s.startswith(name))
    rows = [ln for ln in body.splitlines() if ln.startswith("|") and not ln.startswith("|:")]
    return rows


def parse(rows):
    clean = "\n".join(r.strip().strip("|") for r in rows)
    return pd.read_csv(io.StringIO(clean), sep=r"\s*\|\s*", engine="python")


def main():
    cohort = parse(results_table("01_chargeoff_rate_by_cohort"))
    cohort = cohort[(cohort["program"] == "7(a)") & cohort["approval_fy"].between(2000, 2016)]
    dollars = parse(results_table("02_dollars_lost_by_cohort"))
    d07 = dollars[dollars["approval_fy"] == 2007].iloc[0]
    size = parse(results_table("05_chargeoff_by_loan_size"))
    r07 = cohort.loc[cohort["approval_fy"] == 2007, "chargeoff_rate_pct"].iat[0]

    fig = plt.figure(figsize=(7.2, 9), dpi=200, facecolor=BG)
    fig.text(0.06, 0.955, "The SBA loans that never got paid back", fontsize=19, color=INK, fontweight="bold")
    fig.text(0.06, 0.925, "SBA 7(a) small business loans, by the fiscal year they were approved", fontsize=10.5, color=INK2)

    fig.text(0.06, 0.845, f"{r07:.0f}%", fontsize=40, color=INK, fontweight="bold")
    fig.text(0.06, 0.825, "of 7(a) loans approved in FY2007\nwere charged off", fontsize=10, color=INK, va="top")
    fig.text(0.54, 0.845, f"${d07['charged_off_billion']:.1f}B", fontsize=40, color=INK, fontweight="bold")
    fig.text(0.54, 0.825, f"charged off out of ${d07['approved_billion']:.1f}B\napproved that year",
             fontsize=10, color=INK, va="top")

    # Main chart: charge-off rate by approval year, the pre-recession years in the warm color.
    fig.text(0.06, 0.745, "Loans approved just before the recession failed the most", fontsize=13, color=INK, fontweight="bold")
    fig.text(0.06, 0.725, "Charge-off rate: charged off ÷ (charged off + paid in full). FY2000–2016, which have mostly finished.",
             fontsize=8.5, color=INK2)
    ax = fig.add_axes([0.08, 0.43, 0.86, 0.27], facecolor=BG)
    fy = cohort["approval_fy"].astype(int)
    rate = cohort["chargeoff_rate_pct"].astype(float)
    colors = [WARM if 2006 <= y <= 2008 else CONTEXT for y in fy]
    ax.bar(fy, rate, color=colors, width=0.72, zorder=2)
    for y, v in zip(fy, rate):
        if y in (2000, 2007, 2016):
            ax.text(y, v + 0.8, f"{v:.0f}%", ha="center", fontsize=8.5, color=INK,
                    fontweight="bold" if y == 2007 else "normal")
    ax.set_ylim(0, 42)
    ax.set_yticks([0, 10, 20, 30, 40], ["0", "10", "20", "30", "40%"])
    ax.set_xticks([2000, 2004, 2008, 2012, 2016])
    ax.tick_params(length=0, labelsize=8.5, colors=INK2)
    ax.grid(axis="y", color=GRID, lw=0.8, zorder=0)
    for s in ("top", "right", "left"):
        ax.spines[s].set_visible(False)
    ax.spines["bottom"].set_color(INK)

    # Bottom: smaller loans failed more often.
    fig.text(0.06, 0.345, "Smaller loans failed more often", fontsize=13, color=INK, fontweight="bold")
    fig.text(0.06, 0.325, "Charge-off rate by loan size, all resolved 7(a) loans", fontsize=8.5, color=INK2)
    bx = fig.add_axes([0.06, 0.08, 0.88, 0.225], facecolor=BG)
    labels = [s.split(". ", 1)[1] for s in size["loan_size"]]
    vals = size["chargeoff_rate_pct"].astype(float).tolist()
    for i, (lab, v) in enumerate(zip(labels, vals)):
        bx.barh(i, 25, color=TRACK, height=0.38, zorder=1)
        bx.barh(i, v, color=WARM if i == 0 else CONTEXT, height=0.38, zorder=2)
        bx.text(0, i - 0.42, lab, fontsize=8.5, color=INK, va="center")
        bx.text(25, i - 0.42, f"{v:.1f}%", fontsize=8.5, color=INK2, va="center", ha="right")
    bx.set_xlim(0, 25)
    bx.set_ylim(len(vals) - 0.5, -0.8)
    bx.axis("off")

    fig.text(0.06, 0.03, "81% of loans under $50K went through SBA Express, which has less SBA review.\n"
             "Source: SBA 7(a) and 504 FOIA loan data. Database and chart: Percy Thomas.", fontsize=7, color=INK2)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(OUT, facecolor=BG)
    print(f"wrote {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
