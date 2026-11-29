# Heat maps for the heat solver's output files.
# Usage: python3 plot.py N file1.bin [file2.bin ...]
#   - prints centre / min / max of each file
#   - saves a PNG next to each file
#   - with 2+ files, also saves <prefix>_animation.gif (prefix = name before first "_")
# File format: (N+1)x(N+1) raw little-endian doubles, row-major, row j = line y_j.
import os
import sys

import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.animation import FuncAnimation, PillowWriter

N = int(sys.argv[1])
files = sys.argv[2:]
frames = []

for f in files:
    u = np.fromfile(f, dtype="<f8")
    if u.size != (N + 1) ** 2:
        sys.exit(f"{f}: has {u.size} values, expected {(N + 1) ** 2} for N={N}")
    u = u.reshape(N + 1, N + 1)
    frames.append(u)
    c = u[N // 2, N // 2]
    print(f"{os.path.basename(f)}: centre={c:.4f}  min={u.min():.4f}  max={u.max():.4f}")

    plt.figure(figsize=(5, 4))
    plt.imshow(u, origin="lower", extent=[0, 1, 0, 1], cmap="inferno", vmin=0, vmax=1)
    plt.colorbar(label="u")
    plt.xlabel("x")
    plt.ylabel("y")
    plt.title(f"{os.path.basename(f)}   centre = {c:.3f}")
    png = os.path.splitext(f)[0] + ".png"
    plt.savefig(png, dpi=120, bbox_inches="tight")
    plt.close()
    print(f"  saved {png}")

if len(frames) > 1:
    fig, ax = plt.subplots(figsize=(5, 4))
    im = ax.imshow(frames[0], origin="lower", extent=[0, 1, 0, 1], cmap="inferno", vmin=0, vmax=1)
    fig.colorbar(im, label="u")
    ax.set_xlabel("x")
    ax.set_ylabel("y")

    def update(k):
        im.set_data(frames[k])
        ax.set_title(os.path.basename(files[k]))
        return [im]

    prefix = os.path.basename(files[0]).split("_")[0]
    gif = os.path.join(os.path.dirname(files[0]) or ".", f"{prefix}_animation.gif")
    FuncAnimation(fig, update, frames=len(frames), interval=800).save(gif, writer=PillowWriter(fps=1.25))
    print(f"  saved {gif}")
