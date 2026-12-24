"""The animals of the farm round the Kurvenkurs: cow, sheep, pig, hen, horse. Built like the dinosaurs
(soft shapes that melt together): see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_farm_toys.py [--only cow]

Writes assets/models/farm/<name>.glb. Metres, feet at y = 0, looking along +Z. The "head" is a node of
its own; FarmLife turns it after the karts.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, back_spots, belly, rgb, smile, spots, v

OUT = os.path.join(soft.ROOT, "assets", "models", "farm")


def legs(body, spots_at, top, radius, color, hoof, k=0.35):
    for x, z in spots_at:
        body.tube([(x * 0.92, top, z), (x, top * 0.5, z), (x, 0.3, z)], [radius * 1.25, radius, radius * 0.95], color, k)
        body.ball((x, 0.2, z + 0.03), (radius * 1.08, 0.22, radius * 1.16), hoof, 0.04)


def patches(color, seed, count, box, size):
    """Big wobbly patches all round (a cow's coat)."""
    rng = np.random.default_rng(seed)
    lo, hi = v(*box[0]), v(*box[1])
    dots = []
    for _ in range(3000):
        q = lo + rng.random(3) * (hi - lo)
        r = rng.uniform(*size)
        if all(np.linalg.norm(q - a) > (r + b) * 1.12 for a, b in dots):
            dots.append((q, r))
        if len(dots) >= count:
            break
    c = rgb(color)

    def f(p, n, cols):
        w = np.zeros(len(p))
        wob = 0.16 * np.sin(p[:, 0] * 4.1 + 1.0) * np.cos(p[:, 1] * 3.7) + 0.12 * np.sin(p[:, 2] * 4.6)
        for q, r in dots:
            w = np.maximum(w, np.clip((r + wob * r - np.linalg.norm(p - q, axis=1)) / (r * 0.08) + 0.5, 0, 1))
        return cols * (1 - w[:, None]) + c * w[:, None]
    return f


def cow():
    """3.6 m tall, white with brown patches, a pink muzzle and a golden bell."""
    A, B, P = "fffaf0", "6b4028", "ffb3b8"
    body = Part("body", res=120, tris=5000)
    body.ball((0, 2.05, -0.25), (1.12, 1.08, 1.75), A, 0.5).ball((0, 2.2, 0.95), (0.95, 0.98, 0.9), A, 0.6)
    legs(body, [(0.62, 0.95), (-0.62, 0.95), (0.62, -1.25), (-0.62, -1.25)], 1.5, 0.3, A, "4a2f22")
    body.ball((0, 1.08, -0.85), (0.46, 0.3, 0.44), P, 0.2)
    body.tube([(0, 2.6, -1.85), (0.1, 2.3, -2.25), (0.15, 1.5, -2.3)], [0.13, 0.09, 0.08], A, 0.15)
    body.ball((0.15, 1.35, -2.3), (0.17, 0.26, 0.17), B, 0.05)
    body.paint = [patches(B, 11, 9, ((-1.2, 1.2, -2.0), (1.2, 3.2, 1.4)), (0.45, 0.85)), spots(P, [(0, 1.0, -0.85)], [0.5])]
    head = Part("head", (0, 2.75, 1.35), res=120, tris=4800)
    head.ball((0, 3.0, 1.75), (0.72, 0.7, 0.72), A, 0.4).ball((0, 2.7, 2.35), (0.62, 0.46, 0.5), P, 0.35)
    head.tube([(0, 2.55, 1.0), (0, 2.8, 1.5)], [0.62, 0.55], A, 0.4)
    for s in (1, -1):
        head.tube([(s * 0.5, 3.2, 1.55), (s * 0.95, 3.2, 1.5), (s * 1.25, 3.0, 1.48)], [0.2, 0.24, 0.1], B if s > 0 else A, 0.12)
        head.spike((s * 0.36, 3.55, 1.65), (s * 0.62, 3.98, 1.72), 0.15, "f6e3b4", 12, (s * 0.06, 0, 0))
        head.eye((s * 0.36, 3.16, 2.26), 0.2, (s * 0.28, 0.08, 0.95), A)
        head.cut((s * 0.22, 2.82, 2.82), (0.08, 0.1, 0.12), "c85a6a", 0.04)
    head.ball((0, 3.68, 1.75), (0.26, 0.2, 0.24), B, 0.2)
    head.paint = [spots(B, [(0.52, 3.2, 1.95)], [0.5]), spots("ff8f9f", [(0.55, 2.62, 2.55), (-0.55, 2.62, 2.55)], [0.13, 0.13])]
    smile(head, [(0.36, 2.55, 2.72), (0.2, 2.44, 2.8), (0.0, 2.42, 2.83)], 0.035, "9c3f50")
    bell = Part("bell", (0, 2.0, 1.95), res=60, tris=1200, parent="head")
    bell.cone((0, 2.02, 1.95), (0, 1.72, 1.98), 0.12, 0.23, "ffc21e", 0.05).ball((0, 1.58, 1.98), 0.09, "c98a10", 0.02)
    return [body, head, bell]


def sheep():
    """2.4 m tall: a woolly cloud on four dark legs."""
    W, D = "fffaf0", "4b3c3a"
    body = Part("body", res=130, tris=5500)
    body.ball((0, 1.42, -0.1), (0.85, 0.75, 1.15), W, 0.2)
    rng = np.random.default_rng(5)
    for k in range(46):
        y = 1 - 2 * (k + 0.5) / 46
        a = k * 2.39996
        r = np.sqrt(1 - y * y)
        d = v(np.cos(a) * r, y, np.sin(a) * r)
        if d[1] > -0.75:
            body.ball(v(0, 1.45, -0.1) + d * v(0.86, 0.76, 1.16), rng.uniform(0.26, 0.34), W, 0.07)
    legs(body, [(0.42, 0.55), (-0.42, 0.55), (0.42, -0.75), (-0.42, -0.75)], 1.0, 0.17, D, "2c2322", 0.1)
    body.ball((0, 1.55, -1.4), (0.22, 0.24, 0.26), W, 0.1)
    head = Part("head", (0, 1.75, 0.85), res=110, tris=4000)
    head.ball((0, 1.95, 1.2), (0.42, 0.48, 0.5), D, 0.2).ball((0, 1.78, 1.52), (0.33, 0.3, 0.32), D, 0.2)
    for x, y, z, r in ((0, 2.42, 1.05, 0.3), (0.26, 2.32, 1.0, 0.24), (-0.26, 2.32, 1.0, 0.24), (0, 2.36, 1.3, 0.2), (0.3, 2.05, 0.8, 0.26), (-0.3, 2.05, 0.8, 0.26), (0, 1.95, 0.72, 0.36)):
        head.ball((x, y, z), r, W, 0.05)
    for s in (1, -1):
        head.tube([(s * 0.34, 2.1, 1.1), (s * 0.62, 2.02, 1.08), (s * 0.8, 1.86, 1.08)], [0.12, 0.14, 0.06], D, 0.06)
        head.eye((s * 0.22, 2.06, 1.6), 0.14, (s * 0.25, 0.08, 0.95))
    head.paint = [spots("ff9fa8", [(0.33, 1.78, 1.62), (-0.33, 1.78, 1.62)], [0.1, 0.1])]
    smile(head, [(0.17, 1.72, 1.82), (0.09, 1.65, 1.84), (0.0, 1.635, 1.85)], 0.022, "ff9fa8")
    return [body, head]


def pig():
    """1.9 m tall, pink and round, with a curly tail."""
    A, B = "ff9fb4", "ff7f9c"
    body = Part("body", res=120, tris=4800)
    body.ball((0, 1.1, -0.15), (0.9, 0.82, 1.25), A, 0.4)
    legs(body, [(0.5, 0.6), (-0.5, 0.6), (0.5, -0.85), (-0.5, -0.85)], 0.7, 0.22, A, "c9566f", 0.2)
    curl = [(0.16 * np.cos(q) * (1 - q / 16), 1.35 + 0.16 * np.sin(q) * (1 - q / 16), -1.35 - q * 0.045) for q in np.linspace(0, 10.5, 16)]
    body.tube(curl, [0.075] * 14 + [0.06, 0.04], B, 0.02, 2)
    body.paint = [back_spots("ffb9c8", 3, 7, ((-0.9, 1.0, -1.3), (0.9, 2.0, 0.9)), (0.2, 0.36), 0.0)]
    head = Part("head", (0, 1.35, 0.85), res=115, tris=4500)
    head.ball((0, 1.42, 1.15), (0.68, 0.64, 0.62), A, 0.3).ball((0, 1.3, 1.72), (0.33, 0.27, 0.22), B, 0.12)
    for s in (1, -1):
        head.tube([(s * 0.38, 1.9, 1.05), (s * 0.5, 2.18, 1.12), (s * 0.5, 2.12, 1.42)], [0.2, 0.18, 0.06], B, 0.1)
        head.eye((s * 0.32, 1.6, 1.66), 0.155, (s * 0.25, 0.1, 0.95), A)
        head.cut((s * 0.12, 1.31, 1.95), (0.06, 0.09, 0.09), "a83f58", 0.03)
    head.paint = [spots("ff6f8c", [(0.55, 1.22, 1.5), (-0.55, 1.22, 1.5)], [0.16, 0.16])]
    smile(head, [(0.36, 1.1, 1.6), (0.2, 0.98, 1.68), (0.0, 0.95, 1.71)], 0.03, "a83f58")
    return [body, head]


def hen():
    """1.5 m tall, white, with a red comb; the wings are painted-on softness."""
    A, R, Y = "fffaf0", "e8302a", "ffae1a"
    body = Part("body", res=110, tris=3500)
    body.ball((0, 0.78, 0), (0.52, 0.5, 0.66), A, 0.25)
    for k, (x, y) in enumerate(((0, 1.42), (0.13, 1.3), (-0.13, 1.3), (0.2, 1.14), (-0.2, 1.14))):
        body.tube([(x * 0.6, 0.9, -0.45), (x, y - 0.1, -0.8), (x * 1.1, y, -0.95)], [0.24, 0.15, 0.07], "e9d6b8" if k % 2 else "c98a5a", 0.1)
    for s in (1, -1):
        body.ball((s * 0.5, 0.82, -0.08), (0.12, 0.3, 0.44), "ecd9bd", 0.06, (-16, s * -6, 0))
        body.tube([(s * 0.2, 0.42, 0.05), (s * 0.2, 0.08, 0.06)], [0.06, 0.055], Y, 0.05)
        for q in (-0.1, 0.0, 0.1):
            body.tube([(s * 0.2, 0.06, 0.05), (s * 0.2 + q * 1.4, 0.05, 0.28 - abs(q))], [0.05, 0.035], Y, 0.04)
    head = Part("head", (0, 1.05, 0.38), res=110, tris=3500)
    head.tube([(0, 0.95, 0.35), (0, 1.25, 0.5)], [0.32, 0.27], A, 0.2).ball((0, 1.36, 0.54), (0.28, 0.27, 0.28), A, 0.15)
    for z, r in ((0.72, 0.09), (0.58, 0.12), (0.42, 0.1)):
        head.ball((0, 1.66, z), (0.05, r * 1.2, r), R, 0.05)
    head.spike((0, 1.33, 0.76), (0, 1.27, 1.05), 0.11, Y, 14)
    for s in (1, -1):
        head.extra.append(soft.sphere(v(s * 0.06, 1.12, 0.84), 0.075, rgb(R)))
        head.eye((s * 0.17, 1.43, 0.74), 0.085, (s * 0.55, 0.05, 0.8))
    return [body, head]


def horse():
    """4.2 m tall, chestnut, with a cream mane and a white blaze."""
    A, M = "b8683a", "ffe9b8"
    body = Part("body", res=125, tris=5000)
    body.ball((0, 2.2, -0.3), (0.86, 0.9, 1.55), A, 0.4).ball((0, 2.35, 0.8), (0.78, 0.9, 0.75), A, 0.5)
    legs(body, [(0.46, 0.95), (-0.46, 0.95), (0.46, -1.25), (-0.46, -1.25)], 1.75, 0.23, A, "4a2f22")
    for x, z in ((0.46, 0.95), (-0.46, 0.95), (0.46, -1.25), (-0.46, -1.25)):
        body.ball((x, 0.55, z), (0.27, 0.24, 0.29), "fff6e8", 0.06)
    body.tube([(0, 2.75, -1.6), (0, 2.6, -2.15), (0, 1.8, -2.4), (0, 1.0, -2.3)], [0.2, 0.3, 0.32, 0.08], M, 0.12)
    head = Part("head", (0, 2.7, 1.1), res=130, tris=5000)
    head.tube([(0, 2.4, 0.9), (0, 3.1, 1.4), (0, 3.6, 1.6)], [0.68, 0.5, 0.42], A, 0.3)
    head.ball((0, 3.75, 1.75), (0.45, 0.45, 0.5), A, 0.3).tube([(0, 3.7, 1.95), (0, 3.4, 2.5), (0, 3.28, 2.7)], [0.38, 0.32, 0.31], A, 0.3)
    head.ball((0, 3.24, 2.78), (0.32, 0.27, 0.24), "ffdcc0", 0.15)
    for k in range(6):
        u = k / 5
        head.ball((0, 4.22 - u * 1.35, 1.45 - u * 0.75 - 0.12 * np.sin(u * 3)), (0.17, 0.3, 0.27), M, 0.1)
    head.ball((0, 4.2, 1.85), (0.17, 0.2, 0.26), M, 0.1)
    for s in (1, -1):
        head.tube([(s * 0.24, 4.05, 1.6), (s * 0.3, 4.42, 1.6)], [0.14, 0.05], A, 0.06)
        head.eye((s * 0.4, 3.86, 2.0), 0.19, (s * 0.72, 0.06, 0.7), A)
        head.cut((s * 0.13, 3.3, 3.0), (0.055, 0.07, 0.08), "9a5a3a", 0.03)
    head.paint = [spots("fff6e8", [(0, 3.92, 2.2), (0, 3.72, 2.35), (0, 3.55, 2.55)], [0.16, 0.15, 0.13]), spots("ff9f8a", [(0.3, 3.2, 2.6), (-0.3, 3.2, 2.6)], [0.12, 0.12])]
    smile(head, [(0.22, 3.14, 2.86), (0.12, 3.06, 2.95), (0.0, 3.05, 2.98)], 0.026, "7a3f22")
    return [body, head]


ALL = {f.__name__: f for f in (cow, sheep, pig, hen, horse)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            soft.write(name, make(), OUT)
