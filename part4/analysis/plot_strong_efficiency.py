"""Strong scaling efficiency E(P) = S(P)/P, from the existing table.

Reads part4/results/consolidated/strong_scaling.csv and writes
part4/plots/strong_scaling_efficiency.png. Nothing else is changed.
"""
import csv
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[2]
CSV = ROOT / "part4" / "results" / "consolidated" / "strong_scaling.csv"
OUT = ROOT / "part4" / "plots" / "strong_scaling_efficiency.png"
COLOR = {"strips": "#2a78d6", "blocks": "#eb6834"}  # same palette as consolidate.py
INK, INK2, GRID = "#0b0b0b", "#52514e", "#e4e3df"

rows = list(csv.DictReader(open(CSV, newline="")))
fig, axes = plt.subplots(1, 3, figsize=(11, 3.8), sharey=True)
for ax, N in zip(axes, ("512", "2048", "8192")):
    ax.axvspan(2.5, 6.5, color=GRID, alpha=0.5, lw=0)
    for method in ("strips", "blocks"):
        r = sorted((x for x in rows if x["method"] == method and x["N"] == N),
                   key=lambda x: int(x["P"]))
        P = [int(x["P"]) for x in r]
        ax.plot(P, [float(x["efficiency_pct"]) for x in r], marker="o", linewidth=2,
                color=COLOR[method], label=f"{method} measured")
        ax.plot(P, [100 * float(x["predicted_speedup"]) / int(x["P"]) for x in r],
                linestyle="--", linewidth=1.5, alpha=0.7, color=COLOR[method],
                label=f"{method} model")
    ax.axhline(100, color=INK2, linewidth=1, linestyle=":", label="ideal")
    ax.set_yscale("log")
    ax.set_xticks(range(1, 7))
    ax.set_xlim(0.5, 6.5)
    ax.set_title(f"N = {N}", color=INK, fontsize=11, loc="left")
    ax.set_xlabel("processes P", color=INK2)
    ax.grid(True, color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.yaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f"{v:g}"))
axes[0].set_ylabel("efficiency E = S/P, % (log)", color=INK2)
axes[0].legend(frameon=False, fontsize=8, loc="lower left")
fig.suptitle("Strong scaling efficiency, slot placement; shaded: P ≥ 3 cross-VM on the hotspot",
             color=INK, fontsize=11, x=0.01, ha="left")
fig.tight_layout()
OUT.parent.mkdir(parents=True, exist_ok=True)
fig.savefig(OUT, dpi=160)
print("wrote", OUT)