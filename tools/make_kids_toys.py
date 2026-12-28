"""The toys of the "Kinderzimmer", built like the dinosaurs (soft shapes that melt together): see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_kids_toys.py [--only crown,monster]

Writes assets/models/finds/<name>.glb (its eight lost things) and assets/models/kids/<name>.glb (the friendly
monster under the bed, dust bunnies, a teddy on the beanbag, a rocking horse). Metres, on y = 0, looking along +Z.
Pictures for the Fundkiste: tools/find_icons.gd.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, belly, rgb, smile, spots, v

KIDS = os.path.join(soft.ROOT, "assets", "models", "kids")
FINDS = os.path.join(soft.ROOT, "assets", "models", "finds")


def ring(n, start=0.0):
    return [start + 2 * np.pi * k / n for k in range(n)]


def block(p, at, half, soft_edge, color, k=0.05, turn=None):
    """A box with round edges (the soft shapes know only balls and cones)."""
    at, half = v(*at), v(*half)
    m = np.eye(3) if turn is None else soft.rotation(*turn)
    reach = np.linalg.norm(half)

    def f(q):
        d = np.abs((q - at) @ m) - (half - soft_edge)
        return np.linalg.norm(np.maximum(d, 0), axis=-1) + np.minimum(d.max(-1), 0) - soft_edge
    p.shapes.append((f, rgb(color), k, at - reach, at + reach))
    return p


def can(p, at, r, half, soft_edge, color, k=0.05, turn=None):
    """A cylinder standing on y with round edges."""
    at = v(*at)
    m = np.eye(3) if turn is None else soft.rotation(*turn)
    reach = np.hypot(r, half)

    def f(q):
        w = (q - at) @ m
        d = np.stack([np.hypot(w[..., 0], w[..., 2]) - r + soft_edge, np.abs(w[..., 1]) - half + soft_edge], -1)
        return np.linalg.norm(np.maximum(d, 0), axis=-1) + np.minimum(d.max(-1), 0) - soft_edge
    p.shapes.append((f, rgb(color), k, at - reach, at + reach))
    return p


# --- The lost things -------------------------------------------------------------------------

def slipper():
    """A bunny slipper: ears, eyes and a pink nose on the toe."""
    p = Part("body", res=130, tris=8000)
    B, W = "8fd0ff", "fffaf0"
    p.ball((0, 0.22, 0.1), (1.05, 0.24, 2.0), "3f7fd0", 0.05)
    p.ball((0, 0.85, 0.85), (1.12, 0.82, 1.2), B, 0.3).ball((0, 0.6, -0.9), (1.0, 0.55, 1.0), B, 0.3)
    p.cut((0, 1.3, -0.75), (0.76, 0.85, 1.05), W, 0.12)
    for a in ring(13):
        x, z = np.cos(a) * 0.88, -0.75 + np.sin(a) * 1.08
        p.ball((x, 0.98 + 0.28 * max(0.0, np.sin(a)), z), 0.26, W, 0.16)
    for s in (1, -1):
        p.tube([(s * 0.42, 1.45, 0.8), (s * 0.62, 2.35, 0.65), (s * 0.95, 3.0, 0.3)], [0.24, 0.3, 0.14], B, 0.12)
        p.ball((s * 0.64, 2.35, 0.86), (0.13, 0.5, 0.1), "ffb0c8", 0.05, (-12, 0, -s * 18))
        p.eye((s * 0.42, 1.25, 1.75), 0.2, (s * 0.15, 0.25, 1), None)
        p.tube([(s * 0.3, 0.86, 2.02), (s * 0.75, 0.92, 1.95)], [0.03, 0.02], "3a4a66", 0.01)
    p.ball((0, 0.98, 2.03), (0.17, 0.12, 0.12), "ff6f9c", 0.02)
    return [p]


def dice():
    """A big foam dice standing on a corner side, dots in all colours, leaning a little."""
    p = Part("body", res=110, tris=7000)
    turn = (0, 28, 0)
    c = v(0, 1.45, 0)
    block(p, c, (1.45, 1.45, 1.45), 0.42, "ff4a3d", 0.02, turn)
    m = soft.rotation(*turn)
    dots = []
    d = 0.68
    faces = {(0, 0, 1): [(0, 0), (d, d), (-d, -d), (d, -d), (-d, d)], (0, 1, 0): [(d, d), (-d, -d), (d, -d), (-d, d), (d, 0), (-d, 0)],
             (1, 0, 0): [(d, d), (-d, -d), (0, 0)], (-1, 0, 0): [(d, d), (-d, -d), (d, -d), (-d, d)], (0, 0, -1): [(d, d), (-d, -d)]}
    for n, spots_ in faces.items():
        n = v(*n)
        a = v(0, 0, 1) if abs(n[1]) > 0.5 else v(0, 1, 0)
        b = np.cross(n, a)
        for x, y in spots_:
            dots.append(c + m @ (n * 1.45 + a * x + b * y))
    p.paint = [spots("fffaf0", dots, [0.31] * len(dots))]
    return [p]


def spinning_top():
    p = Part("body", res=130, tris=8000)
    lean = (0, 0, 14)
    m = soft.rotation(*lean)
    at = lambda y: m @ v(0, y, 0) + v(0.12, 0, 0)
    p.cone(at(0.25), at(0.8), 0.12, 0.3, "ffc21e", 0.1)
    p.ball(at(1.55), (1.75, 0.95, 1.75), "e3241b", 0.05, lean)
    p.ball(at(2.25), (0.75, 0.4, 0.75), "ffc21e", 0.15, lean)
    p.cone(at(2.4), at(3.7), 0.15, 0.13, "ffc21e", 0.05).ball(at(3.85), 0.34, "2f7fe8", 0.05)
    c = at(1.55)

    def bands(q, n, cols):
        w = (q - c) @ m
        r = np.hypot(w[:, 0], w[:, 2])
        a = np.arctan2(w[:, 2], w[:, 0]) / (2 * np.pi)
        ring_ = (np.abs(w[:, 1]) < 0.95) & (r > 0.72)
        cols[ring_ & (w[:, 1] > 0.18)] = rgb("2f7fe8")
        cols[ring_ & (np.abs(w[:, 1]) <= 0.18)] = rgb("fff4d0")
        star = ring_ & (w[:, 1] > 0.2) & (np.abs(((a * 9) % 1) - 0.5) * 2.0 + np.abs(r - 1.22) * 1.6 < 0.42)
        cols[star] = rgb("ffd23c")
        dot = ring_ & (np.abs(w[:, 1]) <= 0.12) & (np.abs(((a * 22) % 1) - 0.5) < 0.22)
        cols[dot] = rgb("2fb84a")
        return cols
    p.paint = [bands]
    return [p]


def marble():
    """A big glass marble with a swirl, two small friends beside it."""
    p = Part("body", res=120, tris=9000)
    c = v(0, 1.4, 0)
    p.ball(c, 1.4, "bfe9ff", 0.02).ball((1.75, 0.6, 0.9), 0.6, "ffb21e", 0.01).ball((-1.55, 0.5, 1.15), 0.5, "3fc46a", 0.01)

    def swirl(q, n, cols):
        w = q - c
        big = np.linalg.norm(w, axis=1) < 1.45
        a = np.arctan2(w[:, 2], w[:, 0]) + w[:, 1] * 1.5
        s = np.sin(a * 3)
        cols[big & (s > 0.35)] = rgb("1f7fe0")
        cols[big & (s > 0.72)] = rgb("ffffff")
        cols[big & (s < -0.55)] = rgb("ff5fa8")
        cols[big & (s < -0.86)] = rgb("ffd23c")
        for o, r, col in ((v(1.75, 0.6, 0.9), 0.63, "e3241b"), (v(-1.55, 0.5, 1.15), 0.53, "ffffff")):
            d = q - o
            b = np.sin(np.arctan2(d[:, 2], d[:, 0]) * 2 + d[:, 1] * 4) > 0.5
            cols[(np.linalg.norm(d, axis=1) < r) & b] = rgb(col)
        return cols
    p.paint = [swirl]
    return [p]


def book():
    """A thick picture book standing half open, a star on the cover."""
    p = Part("body", res=130, tris=8000)
    lean = (-14, 0, 0)
    m = soft.rotation(*lean)
    c = v(0, 1.95, 0)
    block(p, c, (1.42, 1.72, 0.5), 0.14, "fff6dc", 0.02, lean)
    for s in (1, -1):
        block(p, c + m @ v(0.06, 0, s * 0.55), (1.6, 1.88, 0.12), 0.07, "2f7fe8", 0.02, lean)
    block(p, c + m @ v(-1.52, 0, 0), (0.14, 1.88, 0.66), 0.09, "2f7fe8", 0.04, lean)
    p.ball(c + m @ v(0.1, 0.28, 0.66), (0.95, 0.95, 0.06), "ffffff", 0.02, lean)
    star = []
    for k in range(10):
        a = np.pi / 2 + k * np.pi / 5
        r = 0.78 if k % 2 == 0 else 0.34
        star.append(c + m @ v(0.1 + np.cos(a) * r, 0.28 + np.sin(a) * r, 0.74))
    p.plate(star, 0.08, "ffc21e")
    for x in (-0.55, 0.0, 0.55):
        p.ball(c + m @ v(0.1 + x, -1.2, 0.68), (0.2, 0.12, 0.05), ("e3241b", "3fc46a", "ffc21e")[int(x * 2 + 1.1)], 0.01, lean)
    p.tube([c + m @ v(0.9, -1.7, 0.1), c + m @ v(0.95, -2.0, 0.5), (1.0, 0.05, 1.3)], [0.12, 0.12, 0.1], "e3241b", 0.02)
    return [p]


def crown():
    p = Part("body", res=150, tris=9000)
    G = "ffc21e"
    for a in ring(28):
        p.cone((np.cos(a) * 1.45, 0.35, np.sin(a) * 1.45), (np.cos(a) * 1.55, 1.15, np.sin(a) * 1.55), 0.24, 0.17, G, 0.16)
    for k, a in enumerate(ring(7, np.pi / 2)):
        base = v(np.cos(a) * 1.55, 1.1, np.sin(a) * 1.55)
        tip = v(np.cos(a) * 1.85, 2.55, np.sin(a) * 1.85)
        p.cone(base, tip, 0.42, 0.09, G, 0.2)
        p.ball(tip + v(0, 0.12, 0), 0.24, ("e3241b", "2f7fe8", "3fc46a", "ff5fa8")[k % 4], 0.03)
    for k, a in enumerate(ring(7, np.pi / 2)):
        p.extra.append(soft.sphere(v(np.cos(a) * 1.68, 0.72, np.sin(a) * 1.68), 0.25, rgb(("2f7fe8", "e3241b", "ff5fa8", "3fc46a")[k % 4])))
    for a in ring(28):
        p.ball((np.cos(a) * 1.5, 0.16, np.sin(a) * 1.5), 0.2, "fffaf0", 0.1)
    return [p]


def toothbrush():
    """Standing in its cup."""
    p = Part("body", res=120, tris=6000)
    can(p, (0, 0.95, 0), 1.0, 0.95, 0.12, "3fc4c8", 0.03)
    p.cut((0, 1.95, 0), (0.8, 0.9, 0.8), "bff0f0", 0.05)
    for a in ring(9):
        p.paint.append(spots("ffffff", [(np.cos(a) * 1.0, 0.95 + 0.3 * np.sin(a * 2), np.sin(a) * 1.0)], [0.17]))
    q = Part("brush", res=130, tris=5000)
    q.tube([(0.4, 1.0, 0), (0.0, 2.1, 0), (-0.45, 3.5, 0), (-0.75, 4.6, 0)], [0.24, 0.27, 0.2, 0.25], "ff5fa8", 0.03)
    for k in range(5):
        c = v(-0.5, 3.7, 0) + v(-0.05, 0.19, 0) * k
        q.cone(c, c + v(0.62, 0.16, 0), 0.17, 0.17, "ffffff" if k % 2 else "6fd0ff", 0.03)
    q.tube([(0.02, 4.72, 0.0), (0.12, 4.98, 0), (0.0, 5.15, 0)], [0.17, 0.13, 0.07], "ffffff", 0.05)
    return [p, q]


def torch():
    """A torch lying on the floor, its lamp a little up."""
    p = Part("body", res=130, tris=7000)
    a, b = v(0, 0.55, -1.7), v(0, 0.75, 0.9)
    p.cone(a, b, 0.5, 0.5, "e3241b", 0.02)
    p.cone(b, v(0, 0.95, 1.75), 0.55, 0.92, "2b2f3c", 0.05)
    p.cut((0, 1.03, 2.62), (0.8, 0.8, 0.55), "fff3a8", 0.03, (-8, 0, 0))
    p.ball((0, 1.0, 2.15), (0.34, 0.34, 0.3), "fffbe0", 0.02)
    for z in (-1.2, -0.75, -0.3):
        for q in ring(16):
            p.ball((np.cos(q) * 0.52, 0.55 + (z + 1.7) * 0.077 + np.sin(q) * 0.52, z), 0.09, "ffc21e", 0.05)
    p.ball((0, 1.24, 0.35), (0.2, 0.12, 0.34), "ffc21e", 0.02)
    return [p]


# --- Who lives here --------------------------------------------------------------------------

def monster():
    """The friendly monster under the bed: round, purple, horns, one tooth, waves with one arm."""
    p = Part("body", res=140, tris=9000)
    P = "8a5fe0"
    p.ball((0, 1.9, 0), (1.9, 1.85, 1.6), P, 0.3).ball((0, 3.0, 0.1), (1.45, 1.1, 1.3), P, 0.6)
    p.ball((0, 1.6, 1.0), (1.2, 1.15, 0.75), "c9b0ff", 0.2)
    for s in (1, -1):
        p.ball((s * 0.95, 0.35, 0.75), (0.75, 0.4, 0.95), "6f46c4", 0.2)
        p.eye((s * 0.55, 3.35, 1.05), 0.46, (-s * 0.05, 0.05, 1), "8a5fe0")
        p.spike((s * 0.85, 3.8, 0), (s * 1.35, 4.9, -0.1), 0.3, "ffe08a", bend=(s * 0.2, 0, 0))
        p.ball((s * 1.45, 3.1, 0), (0.42, 0.55, 0.22), "ff8ac4", 0.15)
    p.tube([(-1.6, 2.0, 0.2), (-2.3, 1.4, 0.6), (-2.1, 0.8, 1.0)], [0.4, 0.34, 0.36], P, 0.2)
    p.cut((0, 2.55, 1.6), (0.75, 0.32, 0.5), "7a1540", 0.08)
    p.ball((0, 2.4, 1.45), (0.35, 0.14, 0.2), "ff6f9c", 0.03)
    p.extra.append(soft.sphere(v(0.32, 2.74, 1.52), 0.16, rgb("ffffff")))
    p.paint = [spots("6f46c4", [(1.5, 1.4, 0.9), (1.75, 2.1, 0.2), (-1.6, 2.4, 0.6), (-1.2, 3.6, 0.6), (0.3, 4.05, 0.5), (0.9, 2.7, -1.0), (-0.7, 2.4, -1.4)],
                     [0.3, 0.36, 0.26, 0.22, 0.2, 0.4, 0.5])]
    arm = Part("arm", pivot=(1.55, 2.2, 0.2), res=60, tris=1500)
    arm.tube([(1.5, 2.2, 0.2), (2.4, 2.7, 0.5), (2.75, 3.6, 0.7)], [0.42, 0.34, 0.36], P, 0.1)
    for k in (-1, 0, 1):
        arm.ball((2.8 + k * 0.26, 4.0 - abs(k) * 0.08, 0.75), (0.15, 0.3, 0.15), "c9b0ff", 0.1)
    return [p, arm]


def dust_bunny():
    p = Part("body", res=110, tris=5000)
    rng = np.random.default_rng(4)
    p.ball((0, 0.62, 0), (0.66, 0.56, 0.66), "b8b2c4", 0.2)
    for k in range(26):
        a, h = rng.uniform(0, 6.28), rng.uniform(-0.4, 0.95)
        r = np.sqrt(1 - h * h)
        c = v(np.cos(a) * r * 0.62, 0.64 + h * 0.5, np.sin(a) * r * 0.62)
        p.ball(c, rng.uniform(0.14, 0.24), ("c9c4d4", "a9a3b8", "d8d4e0")[k % 3], 0.1)
    for s in (1, -1):
        p.eye((s * 0.26, 0.86, 0.66), 0.21, (s * 0.1, 0.1, 1), None)
        p.tube([(s * 0.25, 1.1, 0), (s * 0.36, 1.6, -0.08), (s * 0.42, 1.95, -0.22)], [0.13, 0.15, 0.08], "c9c4d4", 0.08)
    return [p]


def teddy():
    """Sits and reads: arms forward."""
    p = Part("body", res=150, tris=10000)
    F, L = "b9793f", "e8c08a"
    p.ball((0, 1.9, 0), (1.45, 1.7, 1.25), F, 0.3).ball((0, 1.75, 0.75), (1.0, 1.2, 0.65), L, 0.1)
    p.ball((0, 4.15, 0.15), (1.35, 1.2, 1.15), F, 0.25).ball((0, 3.8, 1.1), (0.68, 0.52, 0.5), L, 0.12)
    for s in (1, -1):
        p.ball((s * 1.05, 5.15, 0), (0.55, 0.55, 0.28), F, 0.12).ball((s * 1.05, 5.15, 0.24), (0.34, 0.34, 0.14), L, 0.05)
        p.tube([(s * 1.2, 2.9, 0.1), (s * 1.65, 2.2, 0.9), (s * 1.05, 1.95, 1.7)], [0.46, 0.42, 0.42], F, 0.15)
        p.tube([(s * 0.8, 0.65, 0.3), (s * 1.1, 0.6, 1.5), (s * 1.2, 0.75, 2.3)], [0.62, 0.55, 0.56], F, 0.15)
        p.ball((s * 1.22, 0.78, 2.78), (0.42, 0.45, 0.16), L, 0.05)
        p.eye((s * 0.48, 4.45, 1.12), 0.19, (s * 0.05, -0.25, 1), None)
    p.ball((0, 4.02, 1.6), (0.24, 0.17, 0.16), "4a2a1c", 0.03)
    smile(p, [(0, 3.7, 1.62), (0.2, 3.58, 1.56), (0.42, 3.62, 1.42)], 0.05, "4a2a1c")
    p.tube([(-1.0, 3.12, 0.6), (0, 2.98, 1.15), (1.0, 3.12, 0.6)], [0.2, 0.22, 0.2], "e3241b", 0.05)
    for s in (1, -1):
        p.ball((s * 0.5, 3.0, 1.25), (0.48, 0.32, 0.16), "e3241b", 0.05, (0, 0, s * 15))
    p.ball((0, 3.0, 1.34), 0.18, "ffc21e", 0.02)
    return [p]


def rocking_horse():
    p = Part("body", res=170, tris=12000)
    W, M = "fff3e0", "a0522d"
    p.ball((0, 4.4, 0), (1.15, 1.2, 2.1), W, 0.3)
    p.tube([(0, 4.9, 1.5), (0, 6.2, 2.2), (0, 7.2, 2.5)], [0.95, 0.72, 0.7], W, 0.3)
    p.tube([(0, 7.2, 2.4), (0, 6.75, 3.4), (0, 6.4, 3.9)], [0.72, 0.6, 0.5], W, 0.2).ball((0, 6.35, 4.05), (0.52, 0.45, 0.4), "ffc9a8", 0.15)
    for s in (1, -1):
        p.cone((s * 0.35, 7.7, 2.2), (s * 0.5, 8.35, 2.1), 0.24, 0.06, W, 0.1)
        p.eye((s * 0.6, 7.15, 3.0), 0.24, (s * 0.9, 0.1, 0.5), None)
        p.tube([(s * 0.75, 3.9, 1.3), (s * 0.95, 2.5, 1.9), (s * 1.0, 1.0, 2.3)], [0.55, 0.36, 0.34], W, 0.2)
        p.tube([(s * 0.75, 3.9, -1.3), (s * 0.95, 2.5, -1.9), (s * 1.0, 1.0, -2.3)], [0.6, 0.38, 0.34], W, 0.2)
        p.tube([(s * 1.05, 1.5, 4.6), (s * 1.05, 0.55, 2.6), (s * 1.05, 0.28, 0), (s * 1.05, 0.55, -2.6), (s * 1.05, 1.5, -4.6)], [0.26] * 5, "e3241b", 0.05)
    for z in (2.3, -2.3):
        p.cone((-1.05, 0.6, z), (1.05, 0.6, z), 0.18, 0.18, "ffc21e", 0.05)
    p.ball((0, 5.45, -0.1), (1.0, 0.28, 1.0), "2f7fe8", 0.08).ball((0, 5.7, -0.95), (0.75, 0.42, 0.24), "2f7fe8", 0.1)
    rng = np.random.default_rng(2)
    for k in range(13):
        u = k / 12
        c = v(0, 7.75 - 2.3 * u, 2.0 - 1.25 * u)
        p.ball(c + v(rng.uniform(-0.25, 0.25), 0, -0.1), (0.36, 0.42, 0.5), M, 0.12)
    p.tube([(0, 4.7, -1.95), (0, 4.4, -2.9), (0, 3.0, -3.3)], [0.36, 0.42, 0.12], M, 0.12)
    p.cone((-0.95, 7.0, 2.6), (0.95, 7.0, 2.6), 0.12, 0.12, "ffc21e", 0.03)
    p.paint = [spots("e3a26a", [(1.0, 4.9, -0.9), (1.1, 4.1, -0.4), (-1.05, 4.8, -0.8), (-1.1, 4.2, 0.5), (1.05, 4.6, 0.9)], [0.36, 0.26, 0.4, 0.3, 0.22])]
    return [p]


LOST = (slipper, dice, spinning_top, marble, book, crown, toothbrush, torch)
TOYS = (monster, dust_bunny, teddy, rocking_horse)

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    only = ap.parse_args().only
    os.makedirs(KIDS, exist_ok=True)
    for toys, folder in ((LOST, FINDS), (TOYS, KIDS)):
        for make in toys:
            if not only or make.__name__ in only.split(","):
                soft.write(make.__name__, make(), folder)
