"""Heat map of a field file written by heat --out (raw little-endian doubles,
(N+1)x(N+1), row-major, row j = line y = y_j, no header).

    python plot_field.py u.bin                         -> u.png
    python plot_field.py u.bin case2.png "Case 2, blocks P=6"
"""
import sys
from pathlib import Path

import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

if len(sys.argv) < 2:
    sys.exit(__doc__)
src = Path(sys.argv[1])
out = Path(sys.argv[2]) if len(sys.argv) > 2 else src.with_suffix(".png")
title = sys.argv[3] if len(sys.argv) > 3 else src.name

u = np.fromfile(src, dtype="<f8")
n = int(round(np.sqrt(u.size)))
if n * n != u.size:
    sys.exit(f"{src}: {u.size} values is not a square (N+1)x(N+1) grid")
u = u.reshape(n, n)  # u[j, i]: row j is y = j*h, i varies fastest

fig, ax = plt.subplots(figsize=(5.2, 4.4))
im = ax.imshow(u, origin="lower", extent=[0, 1, 0, 1], cmap="inferno",
               vmin=min(0.0, u.min()), vmax=max(1.0, u.max()))
fig.colorbar(im, ax=ax, label="temperature u")
ax.set_xlabel("x")
ax.set_ylabel("y")
ax.set_title(f"{title}  (N = {n - 1}, min {u.min():.3g}, max {u.max():.3g})", fontsize=9)
fig.tight_layout()
fig.savefig(out, dpi=150)
print("wrote", out)