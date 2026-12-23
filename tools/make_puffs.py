"""Makes assets/fx/puffs.png: four soft smoke puffs (2 x 2) for tyre smoke and dust (KartFx).

Built from random balls lit from above; own work, no licence needed. Needs numpy, scipy, Pillow.
Run:  python tools/make_puffs.py
"""
import pathlib

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "fx" / "puffs.png"
N = 256
rng = np.random.default_rng(4)
out = np.zeros((N * 2, N * 2, 4))
yy, xx = np.mgrid[0:N, 0:N] / N * 2 - 1
for q in range(4):
    h = np.zeros((N, N))
    for _ in range(26):
        a = rng.uniform(0, 6.28)
        r = rng.uniform(0, 0.42)
        rad = rng.uniform(0.22, 0.4) * (1 - 0.4 * r)
        d = ((xx - np.cos(a) * r) ** 2 + (yy - np.sin(a) * r) ** 2) / rad ** 2
        h = np.maximum(h, np.sqrt(np.clip(1 - d, 0, 1)) * rad + 0.12 * (d < 1))
    h = gaussian_filter(h, 3)
    noise = sum(gaussian_filter(rng.standard_normal((N, N)), s) * s for s in (4, 9, 18))
    noise /= abs(noise).max()
    gy, gx = np.gradient(gaussian_filter(h + noise * 0.05, 2) * N / 2)
    light = np.clip(0.82 - 0.154 * gy + 0.066 * gx, 0.45, 1)
    alpha = np.clip((h + noise * 0.05 - 0.06) * 3.2, 0, 1) * np.clip((1 - np.hypot(xx, yy)) * 4, 0, 1)
    y, x = (q // 2) * N, (q % 2) * N
    out[y:y + N, x:x + N, :3] = light[..., None]
    out[y:y + N, x:x + N, 3] = gaussian_filter(alpha, 2.5)
Image.fromarray((out * 255).astype("uint8")).save(OUT, optimize=True)
