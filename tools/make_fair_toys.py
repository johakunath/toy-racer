"""The toys of the fairground at the Riesenrunde: carousel horses, the dragon roller coaster's cars, a giant
ice cream and a bag of popcorn. Built like the dinosaurs (soft shapes that melt together): see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_fair_toys.py [--only horse_cream,popcorn]

Writes assets/models/fair/<name>.glb. Metres, looking along +Z. Horses hang on a pole through (0, y, 0);
the cars' wheels stand on the rails at y = 0. FairLife moves them.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, belly, line, rgb, smile, spots

OUT = os.path.join(soft.ROOT, "assets", "models", "fair")


def horse(coat, mane, saddle, trim):
    p = Part("body", res=120, tris=7000)
    p.ball((0, 1.45, -0.05), (0.42, 0.44, 0.82), coat, 0.2).ball((0, 1.5, 0.5), (0.36, 0.42, 0.42), coat, 0.2).ball((0, 1.5, -0.6), (0.42, 0.44, 0.44), coat, 0.2)
    p.tube([(0, 1.65, 0.62), (0, 2.05, 0.95), (0, 2.38, 1.08)], [0.34, 0.25, 0.23], coat, 0.18)
    p.ball((0, 2.45, 1.2), (0.23, 0.25, 0.3), coat, 0.12).ball((0, 2.27, 1.48), (0.17, 0.18, 0.26), "ffe3d0", 0.12)
    for s in (1, -1):
        p.cone((s * 0.13, 2.66, 1.06), (s * 0.17, 2.9, 1.05), 0.085, 0.03, coat, 0.05)
        p.eye((s * 0.185, 2.53, 1.29), 0.095, (s * 0.85, 0.05, 0.55))
        # Front legs jump, hind legs push.
        p.tube([(s * 0.24, 1.3, 0.6), (s * 0.25, 1.0, 0.98 + 0.1 * s), (s * 0.25, 0.72, 0.78 + 0.1 * s)], [0.2, 0.14, 0.12], coat, 0.12)
        p.ball((s * 0.25, 0.6, 0.76 + 0.1 * s), (0.14, 0.13, 0.17), trim, 0.03)
        p.tube([(s * 0.26, 1.3, -0.68), (s * 0.27, 0.92, -0.72 - 0.08 * s), (s * 0.27, 0.62, -1.08 - 0.08 * s)], [0.24, 0.16, 0.12], coat, 0.12)
        p.ball((s * 0.27, 0.52, -1.18 - 0.08 * s), (0.14, 0.13, 0.17), trim, 0.03)
    for k in range(7):                              # mane
        u = k / 6
        y, z = 2.78 - 1.0 * u, 1.02 - 0.42 * u - 0.12 * np.sin(u * 3.1)
        p.ball((0.06 * (-1) ** k, y, z - 0.14), (0.13, 0.17, 0.17), mane, 0.06)
    p.ball((0, 2.76, 1.2), (0.1, 0.12, 0.17), mane, 0.06)
    p.tube([(0, 1.75, -0.95), (0, 1.9, -1.3), (0.1, 1.5, -1.6), (0.02, 1.02, -1.55)], [0.12, 0.2, 0.2, 0.06], mane, 0.08)
    p.ball((0, 1.8, -0.08), (0.36, 0.13, 0.42), saddle, 0.05).ball((0, 1.95, -0.44), (0.25, 0.14, 0.09), saddle, 0.06)
    p.tube([(0, 1.96, 0.24), (0, 2.06, 0.26)], [0.08, 0.09], trim, 0.03)

    def tack(q, n, cols):
        body = np.abs(cols - rgb(coat)).sum(1) < 0.12
        cloth = body & (np.abs(q[:, 2] + 0.08) < 0.36) & (q[:, 1] > 1.32)
        edge = cloth & ((np.abs(np.abs(q[:, 2] + 0.08) - 0.31) < 0.045) | (q[:, 1] < 1.4))
        cols[cloth] = rgb(saddle)
        cols[edge] = rgb(trim)
        cols[body & (np.abs(q[:, 2] + 0.08) < 0.07) & (q[:, 1] < 1.32)] = rgb(trim)
        cols[body & (np.abs(q[:, 2] - 1.34 + 0.25 * (q[:, 1] - 2.4)) < 0.03) & (q[:, 1] > 2.1)] = rgb(saddle)
        chest = body & (np.abs(q[:, 1] - 1.62 + 0.25 * q[:, 2]) < 0.045) & (q[:, 2] > 0.26)
        cols[chest] = rgb(saddle)
        return cols
    p.paint = [tack, spots("ff9fa8", [(0.2, 2.36, 1.33), (-0.2, 2.36, 1.33)], [0.06, 0.06])]
    smile(p, [(0.12, 2.2, 1.66), (0.06, 2.17, 1.72), (0, 2.16, 1.735)], 0.016, "7a3a2a")
    return [p]


def horse_cream():
    return horse("fff3dc", "ff8fc0", "8a5cf0", "ffc62e")


def horse_caramel():
    return horse("e0913f", "fff3dc", "1f8fe8", "ffc62e")


def horse_mint():
    return horse("8fe3cf", "fff9ec", "ff5f5f", "ffc62e")


G, GD, Y = "52c234", "2f8f2a", "ffd23c"


def hull(p, back=True):
    """An open seat, 2 m wide and 3.4 m long."""
    p.ball((0, 1.0, 0), (1.15, 0.85, 1.75), G, 0.25).ball((0, 0.62, 0), (0.95, 0.42, 1.5), Y, 0.15)
    p.cut((0, 1.75, 0.05), (0.8, 0.95, 1.12), "7a3fc0", 0.12)
    for s in (1, -1):
        for z in (-0.95, 0.95):
            p.ball((s * 0.85, 0.3, z), (0.2, 0.32, 0.32), "39406a", 0.03).ball((s * 1.02, 0.3, z), (0.08, 0.15, 0.15), Y, 0.02)
    return p


def dragon_head():
    p = Part("body", res=140, tris=9000)
    hull(p)
    p.tube([(0, 1.1, 1.35), (0, 1.9, 2.05), (0, 2.6, 2.35)], [0.75, 0.55, 0.52], G, 0.35)
    p.ball((0, 3.0, 2.55), (0.82, 0.72, 0.8), G, 0.3).ball((0, 2.78, 3.25), (0.66, 0.44, 0.68), G, 0.28)
    p.cut((0, 2.58, 3.62), (0.5, 0.1, 0.46), "b0262e", 0.06)
    for s in (1, -1):
        p.ball((s * 0.3, 3.12, 3.72), (0.17, 0.15, 0.17), G, 0.12).cut((s * 0.31, 3.17, 3.87), (0.065, 0.065, 0.09), "20601c", 0.03)
        p.ball((s * 0.44, 3.5, 2.78), 0.38, G, 0.15).eye((s * 0.46, 3.56, 2.98), 0.31, (s * 0.12, 0.0, 1), G)
        p.tube([(s * 0.45, 3.6, 2.2), (s * 0.75, 4.05, 1.95), (s * 0.7, 4.4, 2.1)], [0.17, 0.12, 0.05], Y, 0.06)
        p.ball((s * 0.86, 3.05, 2.2), (0.12, 0.3, 0.26), GD, 0.08)
        p.spike((s * 0.26, 2.66, 3.75), (s * 0.27, 2.42, 3.82), 0.075, "ffffff")
    for k in range(5):
        u = k / 4
        p.spike((0, 3.6 - 1.75 * u, 2.15 - 0.72 * u - 0.1 * np.sin(u * 3)), (0, 4.0 - 1.75 * u, 1.8 - 0.8 * u), 0.22, "ff7a1e")
    p.paint = [belly("ffe98a", -0.05, 0.4, lambda q: ((q[:, 2] > 1.5) & (q[:, 1] < 2.75)).astype(float)),
               spots("ff9a9a", [(0.62, 2.95, 3.2), (-0.62, 2.95, 3.2)], [0.17, 0.17])]
    return [p]


def dragon_car():
    p = Part("body", res=110, tris=5000)
    hull(p)
    for s in (1, -1):
        p.ball((s * 1.05, 1.5, -0.2), (0.12, 0.42, 0.75), "ff7a1e", 0.05, (0.35, 0, 0))
    p.paint = [spots(GD, [(s * 1.12, 1.0 + 0.12 * (k % 2), z) for s in (1, -1) for k, z in enumerate((-1.0, -0.4, 0.25, 0.85))], [0.17] * 8)]
    return [p]


def dragon_tail():
    p = Part("body", res=120, tris=6000)
    hull(p)
    p.tube([(0, 1.05, -1.4), (0, 1.2, -2.2), (0.1, 1.7, -2.9), (0.0, 2.5, -3.2)], [0.72, 0.5, 0.34, 0.16], G, 0.3)
    p.spike((0, 2.35, -3.15), (0, 3.25, -3.35), 0.34, "ff7a1e", sides=4)
    for k in range(3):
        p.spike((0, 1.72 - 0.05 * k, -1.7 - 0.42 * k), (0, 2.15 + 0.1 * k, -2.0 - 0.45 * k), 0.2 - 0.03 * k, "ff7a1e")
    return [p]


def ice_cream():
    """A cone as tall as a house, with three scoops and a cherry."""
    p = Part("body", res=140, tris=9000)
    p.cone((0, 0.3, 0), (0, 3.6, 0), 0.22, 1.35, "f0b35c", 0.05)
    p.ball((0, 3.72, 0), (1.5, 0.36, 1.5), "f7c77e", 0.05)
    for y, r, c in ((4.45, 1.38, "ff8fc0"), (5.75, 1.18, "fff1c9"), (6.85, 0.95, "7a4528")):
        p.ball((0, y, 0), (r, r * 0.92, r), c, 0.05)
        for k in range(9):
            a = 2 * np.pi * k / 9 + y
            p.ball((np.cos(a) * r * 0.88, y - r * 0.52, np.sin(a) * r * 0.88), r * 0.27, c, 0.16)
    p.ball((0, 7.85, 0), 0.36, "e3182c", 0.02).tube([(0, 8.1, 0), (0.1, 8.5, 0), (0.35, 8.75, 0)], [0.05] * 3, "4a8f2c", 0.02)

    def waffle(q, n, cols):
        cone = q[:, 1] < 3.45
        a = np.arctan2(q[:, 2], q[:, 0]) / (2 * np.pi) * 14
        u, w = a + q[:, 1] * 1.1, a - q[:, 1] * 1.1
        groove = np.minimum(np.abs(u % 1 - 0.5), np.abs(w % 1 - 0.5)) < 0.07
        cols[cone & groove] = rgb("c47f33")
        return cols
    rng = np.random.default_rng(4)
    dots = []
    for k in range(46):
        a, e = rng.uniform(0, 6.28), rng.uniform(0.1, 1.2)
        dots.append((0.95 * np.cos(a) * np.cos(e), 6.85 + 0.88 * np.sin(e), 0.95 * np.sin(a) * np.cos(e)))
    p.paint = [waffle] + [spots(c, dots[i::4], [0.085] * len(dots[i::4])) for i, c in enumerate(("ff5f8a", "ffd23c", "4fc3f7", "ffffff"))]
    return [p]


def popcorn():
    """A striped paper bag full of popcorn, with a happy face."""
    p = Part("body", res=140, tris=9000)
    p.cone((0, 0.9, 0), (0, 3.4, 0), 1.15, 1.5, "ffffff", 0.05)
    p.ball((0, 0.5, 0), (1.15, 0.5, 1.15), "ffffff", 0.3)
    rng = np.random.default_rng(9)
    for k in range(64):                            # popcorn all over the round top
        up = 1 - 0.86 * (k + 0.5) / 64
        a, r = k * 2.39996, 1.62 * np.sqrt(1 - up * up)
        at = np.array([np.cos(a) * r, 3.35 + 1.62 * up, np.sin(a) * r])
        for j in range(3):
            d = rng.normal(size=3)
            d *= 0.17 / np.linalg.norm(d)
            p.ball(at + d, rng.uniform(0.22, 0.31), "fff3b8" if j else "ffd968", 0.05)
    for s in (1, -1):
        p.eye((s * 0.45, 2.45, 1.32), 0.24, (s * 0.1, 0, 1))
    smile(p, [(0.35, 1.95, 1.36), (0.18, 1.8, 1.36), (0, 1.75, 1.36)], 0.055, "7a1420")

    def stripes(q, n, cols):
        paper = np.abs(cols - rgb("ffffff")).sum(1) < 0.05
        a = np.arctan2(q[:, 0], q[:, 2]) / (2 * np.pi) * 12
        cols[paper & ((a + 0.25) % 1 < 0.5) & (q[:, 1] < 3.62)] = rgb("e8283c")
        return cols
    p.paint = [stripes] + p.paint + [spots("ff9a9a", [(0.8, 2.05, 1.15), (-0.8, 2.05, 1.15)], [0.18, 0.18])]
    return [p]


ALL = {f.__name__: f for f in (horse_cream, horse_caramel, horse_mint, dragon_head, dragon_car, dragon_tail, ice_cream, popcorn)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            soft.write(name, make(), OUT)
