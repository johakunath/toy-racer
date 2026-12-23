"""Renders big fluffy summer clouds into sky panoramas (assets/surfaces/clouds_day.webp, clouds_evening.webp).

A small volume renderer: every cloud is a heap of soft balls with a flat base, roughened by
noise; light is marched from the sun through the cloud, so the clouds have bright rims, soft
bellies and depth. Picture = the sky from the horizon (bottom) to the zenith (top), all the way
round. Red = sunlight on the cloud, green = light from the sky, alpha = how thick it is. The sky
shader (assets/shaders/sky.gdshader) adds the colours of the hour.
Run: tools/.venv/Scripts/python.exe tools/make_clouds.py      (a few minutes, numpy and scipy)
"""
import math
import pathlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "surfaces"
WIDTH, HEIGHT = 4096, 1024          # 360 degrees round, 90 degrees up


def tile_noise(rng: np.random.Generator, size: int = 96) -> np.ndarray:
    """Billowy 3D noise that repeats, 0..1 (high = puffy)."""
    f = np.fft.fftfreq(size) * size
    k = np.sqrt(f[:, None, None] ** 2 + f[None, :, None] ** 2 + f[None, None, :] ** 2)
    total = np.zeros((size,) * 3)
    for low, high, amount in ((3, 7, 1.0), (7, 14, 0.55), (14, 28, 0.3), (28, 48, 0.16)):
        band = (k >= low) & (k < high)
        n = np.real(np.fft.ifftn(np.fft.fftn(rng.standard_normal((size,) * 3)) * band))
        total += amount * (1.0 - np.abs(n / n.std()) * 0.8)
    total -= total.min()
    return total / total.max()


def render(job: tuple) -> tuple:
    """One cloud: returns its picture (sun, sky, alpha) and where it goes."""
    seed, width, height, sun, steps = job
    rng = np.random.default_rng(seed)
    noise = tile_noise(rng)
    # A heap of balls on a flat base: tall in the middle, small ones at the rim.
    aspect = width / height
    balls = []
    towers = rng.integers(3, 6)
    for t in range(towers):
        tx = (t + rng.uniform(0.2, 0.8)) / towers * 1.7 - 0.85
        tall = rng.uniform(0.45, 1.0) * (1.0 - abs(tx) ** 2 * 0.65)
        for level in range(6):
            f = level / 5.0
            r = (0.34 - 0.17 * f) * rng.uniform(0.8, 1.15)
            balls.append((tx * aspect * 0.5 * 0.92 + rng.uniform(-0.18, 0.18), 0.12 + f * tall * 0.72, rng.uniform(-0.25, 0.25), r))
    for _ in range(14):
        bx = rng.uniform(-0.95, 0.95)
        balls.append((bx * aspect * 0.5 * 0.95, rng.uniform(0.08, 0.2), rng.uniform(-0.3, 0.3), rng.uniform(0.1, 0.22)))

    # The cloud as a block of density.
    nx, ny, nz = int(128 * aspect), 128, 64
    x = np.linspace(-aspect * 0.5 - 0.3, aspect * 0.5 + 0.3, nx)
    y = np.linspace(-0.08, 1.12, ny)
    z = np.linspace(-0.62, 0.62, nz)
    gx, gy, gz = np.meshgrid(x, y, z, indexing="ij")
    shape = np.full_like(gx, -3.0)
    for bx, by, bz, r in balls:
        d = np.sqrt((gx - bx) ** 2 + ((gy - by) * 1.08) ** 2 + (gz - bz) ** 2) / r
        shape = np.maximum(shape, 1.0 - d)
    coords = np.stack([(gx * 80.0) % 96, (gy * 80.0) % 96, (gz * 80.0) % 96])
    puff = map_coordinates(noise, coords, order=1, mode="grid-wrap")
    density = np.clip((shape + (puff - puff.mean()) * 1.15 - 0.04) * 7.0, 0.0, 1.0)
    density *= np.clip((gy - 0.02 + (puff - puff.mean()) * 0.12) * 14.0, 0.0, 1.0)  # flat base
    density = gaussian_filter(density, 0.5)
    step = y[1] - y[0]

    # Light reaching every spot: march from it toward the sun, and straight up for the sky.
    def shade(direction: np.ndarray, count: int, stride: float) -> np.ndarray:
        depth = np.zeros_like(density)
        cell = np.array([x[1] - x[0], step, z[1] - z[0]])
        move = direction / cell * stride
        ii, jj, kk = np.meshgrid(np.arange(nx), np.arange(ny), np.arange(nz), indexing="ij")
        for s in range(1, count + 1):
            depth += map_coordinates(density, [ii + move[0] * s, jj + move[1] * s, kk + move[2] * s], order=1, mode="constant") * stride
        return depth

    to_sun = np.array(sun) / np.linalg.norm(sun)
    sun_depth = shade(to_sun, 14, 0.045)
    sky_depth = shade(np.array([0.0, 1.0, 0.0]), 10, 0.05)
    sunlit = np.exp(-sun_depth * 8.5) * 0.72 + np.exp(-sun_depth * 1.9) * 0.28
    skylit = np.exp(-sky_depth * 2.6)

    # Look through the block along z.
    transparent = np.ones((nx, ny))
    colour_sun = np.zeros((nx, ny))
    colour_sky = np.zeros((nx, ny))
    dz = z[1] - z[0]
    for k in range(nz):
        a = 1.0 - np.exp(-density[:, :, k] * dz * 26.0)
        colour_sun += transparent * a * sunlit[:, :, k]
        colour_sky += transparent * a * skylit[:, :, k]
        transparent *= 1.0 - a
    alpha = 1.0 - transparent
    safe = np.maximum(alpha, 1e-3)
    picture = np.dstack([colour_sun / safe, colour_sky / safe, alpha])
    picture = picture.transpose(1, 0, 2)[::-1]
    # To its size in the panorama.
    h, w = picture.shape[:2]
    rows, cols = np.mgrid[0:height, 0:width]
    out = np.dstack([map_coordinates(picture[:, :, c], [rows * (h - 1) / (height - 1), cols * (w - 1) / (width - 1)], order=3, mode="nearest") for c in range(3)])
    return np.clip(out, 0.0, 1.0)


def panorama(name: str, sun_elevation: float, sun_azimuth: float, seed: int, amount: float) -> None:
    rng = np.random.default_rng(seed)
    jobs, places = [], []
    # Three rows: small ones far away over the horizon, large ones higher up.
    rows = [(12, (0.045, 0.12), (150, 300)), (10, (0.14, 0.27), (300, 560)), (6, (0.33, 0.52), (520, 860))]
    for count, band, widths in rows:
        count = max(1, int(count * amount))
        for i in range(count):
            u = (i + rng.uniform(0.1, 0.9)) / count
            v = rng.uniform(*band)
            w = int(rng.uniform(*widths))
            h = int(w * rng.uniform(0.3, 0.46))
            # Where the sun is, seen from this cloud: x to the right of the picture, z away from us.
            turn = math.radians(sun_azimuth) - (u * 2.0 - 1.0) * math.pi
            e = math.radians(sun_elevation)
            sun = (math.sin(turn) * math.cos(e), math.sin(e) + 0.15, math.cos(turn) * math.cos(e) * 0.8)
            jobs.append((int(rng.integers(1 << 30)), w, h, sun, 0))
            places.append((int(u * WIDTH), int((1.0 - v) * HEIGHT), w, h))
    sheet = np.zeros((HEIGHT, WIDTH, 3))
    with ProcessPoolExecutor(4) as pool:
        pictures = list(pool.map(render, jobs))
    for (cx, base, w, h), picture in zip(places, pictures):
        xs = (np.arange(w) + cx - w // 2) % WIDTH
        ys = np.arange(h) + base - h
        keep = (ys >= 0) & (ys < HEIGHT)
        target = sheet[np.ix_(ys[keep], xs)]
        a = picture[keep][:, :, 2:3]
        total = a + target[:, :, 2:3] * (1.0 - a)
        target[:, :, :2] = (picture[keep][:, :, :2] * a + target[:, :, :2] * target[:, :, 2:3] * (1.0 - a)) / np.maximum(total, 1e-4)
        target[:, :, 2:3] = total
        sheet[np.ix_(ys[keep], xs)] = target
    # Thin high streaks behind the heaps.
    f_y = np.fft.fftfreq(HEIGHT)[:, None] * HEIGHT
    f_x = np.fft.fftfreq(WIDTH)[None, :] * WIDTH
    k = np.hypot(f_x * 1.0, f_y * 1.6)
    band = np.where(k > 2, 1.0 / np.maximum(k, 1.0) ** 1.75, 0.0)
    wisp = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((HEIGHT, WIDTH))) * band))
    wisp = np.clip((wisp / wisp.std() - 0.6) * 0.4, 0.0, 1.0)
    up = np.linspace(1.0, 0.0, HEIGHT)[:, None]
    wisp = np.clip(wisp, 0, 1) * 0.5 * np.clip((up - 0.12) * 4.0, 0.0, 1.0)
    a = sheet[:, :, 2]
    total = a + wisp * (1.0 - a)
    for c in (0, 1):
        sheet[:, :, c] = (sheet[:, :, c] * a + 0.9 * wisp * (1.0 - a)) / np.maximum(total, 1e-4)
    # Colours run on under the clear parts, so the rims stay clean.
    for c in (0, 1):
        blur_a = gaussian_filter(total, 6, mode=("nearest", "wrap")) + 1e-3
        blur = gaussian_filter(sheet[:, :, c] * total, 6, mode=("nearest", "wrap")) / blur_a
        sheet[:, :, c] = np.where(total > 0.04, sheet[:, :, c], blur)
    rgba = np.dstack([sheet[:, :, 0], sheet[:, :, 1], np.zeros((HEIGHT, WIDTH)), total])
    Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA").save(OUT / f"{name}.webp", quality=90, method=6, exact=True)
    print(name)


if __name__ == "__main__":
    panorama("clouds_day", 47.0, 0.0, 11, 1.0)
    panorama("clouds_evening", 25.0, 0.0, 23, 0.8)
