"""Weak scaling: run time per step as P grows with fixed work per process.

Reads part4/results/consolidated/weak_scaling.csv (written by consolidate.py)
and writes part4/plots/weak_scaling_time.png. It only reads the existing
table: no measurement or other output is changed.
"""
import csv
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[2]
CSV = ROOT / "part4" / "results" / "consolidated" / "weak_scaling.csv"
OUT = ROOT / "part4" / "plots" / "weak_scaling_time.png"
STEPS = 10  # every weak-scaling run used --steps 10

COLOR = {"strips": "#2a78d6", "blocks": "#eb6834"}  # same palette as consolidate.py
INK, INK2, GRID = "#0b0b0b", "#52514e", "#e4e3df"

rows = list(csv.DictReader(open(CSV, newline="")))
ms = lambda v: 1000.0 * float(v) / STEPS  # seconds per run -> ms per step

fig, ax = plt.subplots(figsize=(6.5, 4))
ax.axvspan(2.5, 6.5, color=GRID, alpha=0.5, lw=0)
ax.text(2.6, 0.32, "cross-VM, phone hotspot", color=INK2, fontsize=8)
ax.text(0.6, 0.32, "one VM", color=INK2, fontsize=8)

for method in ("strips", "blocks"):
    r = sorted((x for x in rows if x["method"] == method), key=lambda x: int(x["P"]))
    P = [int(x["P"]) for x in r]
    med = [ms(x["median_s"]) for x in r]
    lo = [m - ms(x["min_s"]) for m, x in zip(med, r)]
    hi = [ms(x["max_s"]) - m for m, x in zip(med, r)]
    ax.errorbar(P, med, yerr=[lo, hi], marker="o", markersize=6, linewidth=2,
                capsize=3, color=COLOR[method], label=f"{method} measured (median, min-max)")
    ax.plot(P, [ms(x["predicted_s"]) for x in r], linestyle="--", linewidth=1.5,
            color=COLOR[method], alpha=0.7, label=f"{method} model")
    if method == "strips":
        ax.axhline(med[0], color=INK2, linewidth=1, linestyle=":",
                   label="ideal: constant (P = 1 time)")
        Ns = [x["N"] for x in r]

ax.set_yscale("log")
ax.set_xticks(range(1, 7))
ax.set_xticklabels([f"{p}\nN={n}" for p, n in zip(range(1, 7), Ns)])
ax.set_xlim(0.5, 6.5)
ax.set_title("Weak scaling: time per step, ~511² points per process", color=INK,
             fontsize=11, loc="left")
ax.set_xlabel("processes P (grid grows as N ≈ 512·√P)", color=INK2)
ax.set_ylabel("time per step, ms (log)", color=INK2)
ax.grid(True, color=GRID, linewidth=0.8)
ax.set_axisbelow(True)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
ax.tick_params(colors=INK2)
ax.yaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f"{v:g}"))
ax.legend(frameon=False, fontsize=8, loc="center right")
fig.tight_layout()
OUT.parent.mkdir(parents=True, exist_ok=True)
fig.savefig(OUT, dpi=160)
print("wrote", OUT)