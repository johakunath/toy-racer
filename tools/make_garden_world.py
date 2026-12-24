"""The toys of "Garten entdecken", built like the dinosaurs (soft shapes that melt together): see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_garden_world.py [--only frog,kite]

Writes assets/models/garden/<name>.glb (vegetables, flowers, animals) and assets/models/finds/<name>.glb (the eight
lost things of the garden). Metres, on y = 0, looking along +Z. Moving parts are nodes of their own ("wing_l" ...).
Their pictures for the Fundkiste: tools/find_icons.gd.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, belly, rgb, smile, spots, v

GARDEN = os.path.join(soft.ROOT, "assets", "models", "garden")
FINDS = os.path.join(soft.ROOT, "assets", "models", "finds")
LEAF, LEAF_LIGHT, STEM = "3f9c35", "7cc64a", "4f9f3a"


def ring(n, start=0.0):
    return [start + 2 * np.pi * k / n for k in range(n)]


def leaf(p, a, b, width, color, thick=0.09, vein=None):
    """A leaf from a to b, bulging to `width`, its flat side up."""
    a, b = v(*a), v(*b)
    along = (b - a) / np.linalg.norm(b - a)
    side = np.cross(along, v(0, 1, 0))
    side = v(1, 0, 0) if np.linalg.norm(side) < 0.1 else side / np.linalg.norm(side)
    lift = np.cross(side, along) * np.linalg.norm(b - a) * 0.12
    line = [(0.0, 0.12), (0.18, 0.62), (0.4, 1.0), (0.65, 0.86), (0.86, 0.45), (1.0, 0.03)]
    out = [a + (b - a) * u + side * width * w + lift * 4 * u * (1 - u) for u, w in line]
    out += [a + (b - a) * u - side * width * w + lift * 4 * u * (1 - u) for u, w in reversed(line)]
    p.plate(out, thick, color, vein)


# --- Vegetables ------------------------------------------------------------------------------

def carrot_plant():
    p = Part("body", res=110, tris=6000)
    p.tube([(0, -0.6, 0), (0, 0.8, 0), (0, 2.1, 0), (0, 2.75, 0)], [1.05, 1.3, 1.42, 0.9], "ff8a1f", 0.3)

    def rings(q, n, cols):
        w = np.abs((q[:, 1] * 1.35 + 0.18 * np.sin(np.arctan2(q[:, 2], q[:, 0]) * 2 + np.floor(q[:, 1] * 1.35) * 2)) % 1 - 0.5) < 0.06
        side = np.sin(np.arctan2(q[:, 2], q[:, 0]) * 3 + np.floor(q[:, 1] * 1.35) * 1.9) > 0.1
        cols[w & side & (q[:, 1] < 2.6)] = rgb("d9640c")
        return cols
    p.paint = [rings]
    for k, a in enumerate(ring(7)):
        out = v(np.cos(a), 0, np.sin(a))
        reach = 1.7 + 0.5 * (k % 2)
        tip = v(0, 6.6 - 0.8 * (k % 3), 0) + out * reach
        way = [out * 0.25 + v(0, 2.8, 0), out * 0.55 + v(0, 4.4, 0), tip]
        p.tube(way, [0.13, 0.1, 0.05], STEM, 0.05)
        side = np.cross(out, v(0, 1, 0))
        for j in range(5):
            u = 0.35 + 0.15 * j
            c = way[1] * (1 - u) + tip * u
            s = 0.95 - 0.12 * j
            for e in (1, -1):
                leaf(p, c, c + side * e * s + out * 0.25 + v(0, 0.5, 0), 0.24, LEAF_LIGHT if j % 2 else LEAF, 0.06)
        leaf(p, tip - v(0, 0.2, 0), tip + out * 0.35 + v(0, 0.7, 0), 0.24, LEAF_LIGHT, 0.06)
    return [p]


def radish_plant():
    p = Part("body", res=100, tris=5000)
    p.ball((0, 1.0, 0), (1.55, 1.5, 1.55), "e3265c", 0.1).ball((0, 0.0, 0), (0.9, 0.9, 0.9), "ffffff", 0.6)
    for k, a in enumerate(ring(6, 0.3)):
        out = v(np.cos(a), 0, np.sin(a))
        p.tube([out * 0.2 + v(0, 2.3, 0), out * 0.6 + v(0, 3.3, 0)], [0.15, 0.1], "c8f08a", 0.05)
        leaf(p, out * 0.55 + v(0, 3.2, 0), out * 1.9 + v(0, 5.4 - 0.5 * (k % 2), 0), 0.72, LEAF if k % 2 else "58ae3e", 0.1, LEAF_LIGHT)
    return [p]


def cabbage():
    p = Part("body", res=130, tris=11000)
    p.ball((0, 1.75, 0), (1.55, 1.5, 1.55), "b8e07a", 0.05)
    for row, (n, r, y, tilt, size, color) in enumerate(((5, 0.75, 1.95, 62, 1.35, "a5d765"), (7, 1.35, 1.35, 40, 1.45, "7fc04a"), (8, 2.0, 0.75, 16, 1.5, "55a63c"))):
        for a in ring(n, row * 0.4):
            c = (np.sin(a) * r, y, np.cos(a) * r)
            p.ball(c, (size, 0.2, size), color, 0.03, (-tilt, np.degrees(a), 0))

    def veins(q, n, cols):
        a = np.arctan2(q[:, 0], q[:, 2])
        w = np.clip((0.035 - np.abs((a * 24 / (2 * np.pi)) % 1 - 0.5) * 0.35) / 0.03, 0, 1) * 0.45
        return cols * (1 - w[:, None]) + rgb("e6f7b8") * w[:, None]
    p.paint = [veins]
    return [p]


def pumpkin():
    p = Part("body", res=120, tris=7000)
    for a in ring(10):
        p.ball((np.cos(a) * 1.35, 1.65, np.sin(a) * 1.35), (1.12, 1.6, 1.12), "ff8c1a", 0.12)
    p.tube([(0, 2.9, 0), (0.05, 3.5, 0), (0.45, 4.05, 0.1)], [0.42, 0.28, 0.24], "6f8f35", 0.2)

    def grooves(q, n, cols):
        a = np.arctan2(q[:, 2], q[:, 0]) / (2 * np.pi) * 10
        w = np.clip((np.abs(a % 1 - 0.5) - 0.36) / 0.14, 0, 1)[:, None] * 0.6 * (q[:, 1] < 3.15)[:, None]
        return cols * (1 - w) + rgb("d85a08") * w
    p.paint = [grooves]
    p.tube([(0.3, 3.2, 0), (1.6, 3.5, 0.9), (2.7, 2.2, 1.4), (3.2, 0.35, 1.7)], [0.13, 0.12, 0.11, 0.1], STEM, 0.05)
    leaf(p, (1.5, 3.5, 0.8), (2.6, 4.1, 2.4), 1.0, LEAF, 0.1, LEAF_LIGHT)
    leaf(p, (3.0, 1.0, 1.6), (4.3, 1.5, 2.3), 0.8, "58ae3e", 0.1, LEAF_LIGHT)
    return [p]


def tomato_plant():
    p = Part("body", res=150, tris=11000)
    p.tube([(0, 0, 0), (0, 9.2, 0)], [0.17, 0.15], "c89a5e", 0.02)
    way = [(0.35, 0, 0), (0.3, 2.0, 0.25), (-0.3, 4.0, 0.2), (0.28, 6.0, 0.2), (0, 8.0, 0.2)]
    p.tube(way, [0.2, 0.18, 0.16, 0.13, 0.08], STEM, 0.05)
    rng = np.random.default_rng(3)
    for k in range(15):
        y = 1.6 + k * 0.47
        a = k * 2.4
        out = v(np.cos(a), 0, np.sin(a))
        s = 1.75 - 0.07 * k
        leaf(p, out * 0.2 + v(0, y, 0), out * s + v(0, y + 0.35 + 0.3 * rng.random(), 0), 0.55, LEAF if k % 2 else "58ae3e", 0.08, LEAF_LIGHT)
    for k in range(8):
        y = 1.7 + k * 0.78
        a = k * 2.1 + 1.0
        c = v(np.cos(a) * 0.95, y, np.sin(a) * 0.95)
        r = 0.72 - 0.04 * k
        p.ball(c, (r, r * 0.9, r), "e8281c" if k < 6 else "f79a1e", 0.02)
        for b in ring(5):
            leaf(p, c + v(0, r * 0.86, 0), c + v(np.cos(b) * r * 0.75, r * 0.72, np.sin(b) * r * 0.75), 0.13, LEAF, 0.05)
    return [p]


# --- Flowers ---------------------------------------------------------------------------------

def sunflower():
    p = Part("body", res=170, tris=9000)
    p.tube([(0, 0, 0), (0.15, 4, 0), (0, 8.4, 0), (0, 9.8, 0.35)], [0.32, 0.27, 0.23, 0.24], STEM, 0.05)
    for y, s in ((2.6, 1), (4.3, -1), (6.0, 1)):
        leaf(p, (0.1, y, 0), (s * 2.7, y + 0.8, 0.5), 0.85, LEAF, 0.11, LEAF_LIGHT)
    look = v(0, 0.28, 1) / np.linalg.norm(v(0, 0.28, 1))
    c = v(0, 10.0, 0.75)
    up = v(0, 1, 0) - look * look[1]
    up /= np.linalg.norm(up)
    side = np.cross(up, look)
    for back, n, r, color in ((0.18, 16, 2.75, "ffb300"), (0.0, 16, 2.45, "ffd21f")):
        for a in ring(n, back * 1.1):
            d = side * np.cos(a) + up * np.sin(a)
            q = np.cross(look, d)
            pts = [c - look * back + d * (0.9 + (r - 0.9) * u) + q * w * 0.36 for u, w in ((0, 0.6), (0.35, 1), (0.7, 0.85), (1, 0.05), (0.7, -0.85), (0.35, -1), (0, -0.6))]
            p.plate(pts, 0.07, color, "f59a00")
    p.ball(c, (1.25, 1.25, 0.42), "5a3014", 0.05, (-15.6, 0, 0))

    def seeds(q, n, cols):
        x, y = (q - c) @ side, (q - c) @ up
        r, a = np.hypot(x, y), np.arctan2(y, x)
        near = (r < 1.2) & ((q - c) @ look > 0.0)
        dots = (np.sin(a * 21 + r * 9) * np.sin(a * 13 - r * 14) > 0.25) & (r > 0.42)
        cols[near & dots] = rgb("8a5222")
        cols[near & (r > 1.02)] = rgb("a8671f")
        cols[near & (r < 0.38)] = rgb("7a8a2a")
        return cols
    p.paint = [seeds]
    return [p]


def tulip(color, edge):
    p = Part("body", res=120, tris=5000)
    p.tube([(0, 0, 0), (0.1, 2.6, 0), (0, 5.2, 0)], [0.2, 0.17, 0.19], STEM, 0.05)
    leaf(p, (0.1, 0.1, 0.1), (1.35, 4.0, 0.5), 0.5, LEAF, 0.1, LEAF_LIGHT)
    leaf(p, (-0.1, 0.1, -0.1), (-1.5, 3.2, -0.3), 0.5, "58ae3e", 0.1, LEAF_LIGHT)
    for k, a in enumerate(ring(6)):
        o = 0.52 if k % 2 else 0.62
        p.ball((np.cos(a) * o, 6.1, np.sin(a) * o), (0.62, 1.25, 0.32), color if k % 2 else edge, 0.06, (0, 90 - np.degrees(a), 0))
    p.ball((0, 5.5, 0), (0.85, 0.6, 0.85), color, 0.2)
    return [p]


def tulip_red():
    return tulip("e3241b", "ff4b32")


def tulip_yellow():
    return tulip("ffb91e", "ffd84a")


def tulip_pink():
    return tulip("ff5f9e", "ff8fbe")


def daisy():
    p = Part("body", res=130, tris=5000)
    p.tube([(0, 0, 0), (-0.15, 2.4, 0), (0, 4.7, 0.1)], [0.17, 0.14, 0.13], STEM, 0.05)
    leaf(p, (0, 0.5, 0), (1.4, 1.7, 0.4), 0.42, LEAF, 0.09, LEAF_LIGHT)
    leaf(p, (0, 0.3, 0), (-1.3, 1.2, 0.5), 0.42, "58ae3e", 0.09, LEAF_LIGHT)
    c = v(0, 4.9, 0.25)
    look = v(0, 0.75, 0.66)
    look /= np.linalg.norm(look)
    side = v(1, 0, 0)
    up = np.cross(look, side)
    for layer in (0, 1):
        for a in ring(12, layer * 0.26):
            d = side * np.cos(a) + up * np.sin(a)
            q = np.cross(look, d)
            pts = [c - look * 0.09 * layer + d * (0.45 + 1.15 * u) + q * w * 0.24 for u, w in ((0, 0.6), (0.5, 1), (0.85, 0.75), (1, 0.05), (0.85, -0.75), (0.5, -1), (0, -0.6))]
            p.plate(pts, 0.06, "ffffff", "ffe3ef")
    p.ball(c + look * 0.05, 0.56, "ffc21e", 0.05)
    return [p]


def toadstool():
    stem = Part("stem", res=70, tris=1500)
    stem.tube([(0, 0, 0), (0.05, 1.3, 0), (0, 3.4, 0)], [0.95, 0.68, 0.6], "fff4dc", 0.1).ball((0, 2.25, 0), (0.95, 0.16, 0.95), "fff9ea", 0.1)
    p = Part("body", res=110, tris=5000)
    p.ball((0, 3.25, 0), (2.1, 1.35, 2.1), "e3241b", 0.05).cut((0, 2.0, 0), (2.5, 0.95, 2.5), "fbe7c3", 0.12)
    dots = [(0, 4.6, 0)] + [(np.cos(a) * r, 3.25 + 1.35 * np.sqrt(max(0, 1 - (r / 2.1) ** 2)), np.sin(a) * r) for n, r in ((5, 1.05), (9, 1.75)) for a in ring(n, r)]
    p.paint = [spots("fffdf6", dots, [0.36] + [0.31] * 5 + [0.24] * 9)]
    return [p, stem]


# --- Animals ---------------------------------------------------------------------------------

def frog():
    p = Part("body", res=140, tris=9000)
    G, D = "58b833", "3f9a2a"
    p.ball((0, 0.85, -0.1), (0.95, 0.75, 1.05), G, 0.2).ball((0, 1.35, 0.55), (0.85, 0.6, 0.72), G, 0.35)
    for s in (1, -1):
        p.ball((s * 0.95, 0.6, -0.45), (0.42, 0.5, 0.75), G, 0.2)
        p.tube([(s * 1.05, 0.25, -0.7), (s * 1.3, 0.12, 0.2)], [0.22, 0.14], D, 0.1)
        p.tube([(s * 0.6, 0.8, 0.6), (s * 0.78, 0.4, 0.8), (s * 0.72, 0.12, 0.95)], [0.24, 0.17, 0.15], G, 0.12)
        for k in (-1, 0, 1):
            p.ball((s * 0.74 + k * 0.16, 0.1, 1.16 - abs(k) * 0.05), 0.11, "ffb03a", 0.03)
            p.ball((s * 1.36 + k * 0.17, 0.1, 0.42 - abs(k) * 0.05), 0.12, "ffb03a", 0.03)
        p.ball((s * 0.48, 1.88, 0.62), 0.36, G, 0.12)
        p.eye((s * 0.5, 1.96, 0.78), 0.28, (s * 0.15, 0.05, 1), None)
    smile(p, [(0.0, 1.13, 1.27), (0.34, 1.17, 1.2), (0.62, 1.32, 1.0)], 0.035, "234d18")
    p.paint = [belly("f0f7b0", 0.0, 0.5), spots(D, [(0.4, 1.55, -0.5), (-0.35, 1.5, -0.7), (0.05, 1.6, -0.2), (0.75, 1.1, -0.8), (-0.8, 1.05, -0.5)], [0.22, 0.26, 0.16, 0.17, 0.2]),
               spots("ff9a7a", [(0.72, 1.2, 0.98), (-0.72, 1.2, 0.98)], [0.13, 0.13])]
    return [p]


def hedgehog():
    p = Part("body", res=130, tris=8000)
    F = "f3cf9e"
    p.ball((0, 1.1, -0.2), (1.12, 1.05, 1.35), "7a4a28", 0.2).ball((0, 0.8, 0.95), (0.72, 0.62, 0.72), F, 0.25)
    p.cone((0, 0.72, 1.3), (0, 0.72, 1.98), 0.42, 0.16, F, 0.25).ball((0, 0.78, 2.12), 0.17, "2a1a14", 0.02)
    for s in (1, -1):
        p.ball((s * 0.55, 0.18, 0.75), (0.24, 0.18, 0.32), "d9a873", 0.08).ball((s * 0.6, 0.18, -0.75), (0.26, 0.18, 0.34), "d9a873", 0.08)
        p.ball((s * 0.55, 1.35, 0.98), (0.2, 0.22, 0.12), F, 0.05)
        p.eye((s * 0.33, 1.02, 1.42), 0.17, (s * 0.35, 0.05, 1), None)
    smile(p, [(0.0, 0.52, 1.72), (0.2, 0.54, 1.62), (0.34, 0.64, 1.45)], 0.028, "4a2a1a")
    p.paint = [spots("ff9a86", [(0.5, 0.72, 1.4), (-0.5, 0.72, 1.4)], [0.13, 0.13])]
    n = 210
    for k in range(n):
        y = 1 - 1.75 * (k + 0.5) / n
        a = k * 2.39996
        r = np.sqrt(max(0, 1 - y * y))
        d = v(np.cos(a) * r, y, np.sin(a) * r)
        if d[2] > 0.62 or (d[2] > 0.3 and d[1] < 0.2) or d[1] < -0.45:
            continue
        base = v(0, 1.1, -0.2) + d * v(1.08, 1.0, 1.3)
        out = d + v(0, 0.12, -0.35)
        out /= np.linalg.norm(out)
        p.spike(base, base + out * 0.5, 0.13, "5a3418" if k % 3 else "c89a62", 5)
    return [p]


def ladybird():
    p = Part("body", res=100, tris=4000)
    p.ball((0, 0.62, -0.1), (0.95, 0.72, 1.1), "e3241b", 0.03).ball((0, 0.55, 0.95), (0.55, 0.45, 0.4), "20212a", 0.05)
    for s in (1, -1):
        p.eye((s * 0.27, 0.72, 1.2), 0.17, (s * 0.2, 0.1, 1), None)
        p.tube([(s * 0.2, 0.95, 1.1), (s * 0.32, 1.35, 1.3)], [0.04, 0.04], "20212a", 0.02).ball((s * 0.33, 1.4, 1.32), 0.09, "20212a", 0.02)
        for z in (0.45, -0.1, -0.65):
            p.tube([(s * 0.7, 0.35, z), (s * 1.1, 0.12, z)], [0.09, 0.08], "20212a", 0.02)
    dots = [(s * x, 1.05 + h, z) for s in (1, -1) for x, h, z in ((0.45, 0.1, 0.35), (0.6, -0.1, -0.3), (0.32, 0.08, -0.75))]

    def middle(q, n, cols):
        cols[(np.abs(q[:, 0]) < 0.045) & (q[:, 1] > 0.6) & (q[:, 2] < 0.75)] = rgb("20212a")
        cols[(q[:, 1] < 0.32) & (q[:, 2] < 0.8)] = rgb("20212a")
        return cols
    p.paint = [spots("20212a", dots, [0.24] * 6), middle]
    return [p]


def bee():
    p = Part("body", res=100, tris=4000)
    p.ball((0, 0, 0), (0.55, 0.55, 0.8), "ffc21e", 0.05).ball((0, 0.12, 0.82), (0.42, 0.42, 0.38), "ffd65a", 0.08)

    def stripes(q, n, cols):
        cols[(np.abs(q[:, 2] + 0.35) < 0.13) | (np.abs(q[:, 2] - 0.15) < 0.13) | (q[:, 2] < -0.68)] = rgb("2a1f18")
        return cols
    p.paint = [stripes]
    for s in (1, -1):
        p.eye((s * 0.19, 0.24, 1.08), 0.14, (s * 0.2, 0.05, 1), None)
        p.tube([(s * 0.12, 0.46, 0.95), (s * 0.24, 0.78, 1.1)], [0.03, 0.03], "2a1f18", 0.02).ball((s * 0.25, 0.82, 1.12), 0.07, "2a1f18", 0.02)
    smile(p, [(0.0, -0.02, 1.2), (0.12, 0.02, 1.16), (0.2, 0.1, 1.1)], 0.02, "5a2a1a")
    wings = []
    for s, name in ((1, "wing_l"), (-1, "wing_r")):
        w = Part(name, (s * 0.15, 0.5, 0.1), res=50, tris=700)
        w.ball((s * 0.6, 0.62, 0.0), (0.52, 0.05, 0.36), "e8f6ff", 0.05, (0, s * 20, s * 12)).ball((s * 0.18, 0.51, 0.1), (0.1, 0.05, 0.08), "e8f6ff", 0.1)
        wings.append(w)
    return [p] + wings


# --- The lost things ---------------------------------------------------------------------------

def kite():
    """A paper kite leaning back, with a face and a tail of bows."""
    p = Part("body", res=60, tris=1500)
    top, bottom, wide = v(0, 5.0, -0.5), v(0, 0.75, 0.55), 1.55
    mid = top + (bottom - top) * 0.36
    corners = [top, mid + v(wide, 0, 0), bottom, mid - v(wide, 0, 0)]
    for k, color in enumerate(("e3241b", "ffc81e", "2f7fe8", "3fb44a")):
        a, b = corners[k], corners[(k + 1) % 4]
        # A thick triangle with the middle bulging forward a little.
        n = v(0, 0.24, 1.0)
        m = mid + n * 0.16
        verts = np.array([a, b, m, a - n * 0.12, b - n * 0.12, m - n * 0.18])
        faces = np.array([(0, 1, 2), (3, 5, 4), (0, 3, 4), (0, 4, 1), (1, 4, 5), (1, 5, 2), (2, 5, 3), (2, 3, 0)])
        flat = verts[faces].reshape(-1, 3)
        idx = np.arange(len(flat)).reshape(-1, 3)
        ns = np.cross(flat[idx[:, 1]] - flat[idx[:, 0]], flat[idx[:, 2]] - flat[idx[:, 0]])
        ns /= np.maximum(np.linalg.norm(ns, axis=1, keepdims=True), 1e-9)
        if ns[0] @ n < 0:
            idx, ns = idx[:, ::-1], -ns
        p.extra.append((flat, idx, np.repeat(ns, 3, 0), np.tile(rgb(color), (len(flat), 1))))
    for a, b in ((top, bottom), (mid + v(wide, 0, 0), mid - v(wide, 0, 0))):
        p.cone(a + v(0, 0, 0.12), b + v(0, 0, 0.12), 0.07, 0.07, "fff6e0", 0.02)
    p.tube([bottom, v(0.5, 0.45, 1.0), v(-0.35, 0.3, 1.7), v(0.55, 0.25, 2.4)], [0.06] * 4, "fff6e0", 0.02)
    for k, (at, c) in enumerate(((v(0.5, 0.45, 1.0), "ff7a12"), (v(-0.35, 0.32, 1.7), "b04de0"), (v(0.55, 0.3, 2.4), "ff5f9e"))):
        for s in (1, -1):
            p.ball(at + v(s * 0.26, 0.06, 0), (0.27, 0.2, 0.12), c, 0.05, (0, 0, s * 20))
    for s in (1, -1):
        p.eye(mid + v(s * 0.42, 0.32, 0.22), 0.27, (0, 0.2, 1), None)
    smile(p, [mid + v(0, -0.62, 0.42), mid + v(0.32, -0.52, 0.36), mid + v(0.52, -0.3, 0.26)], 0.06, "1c1d24")
    return [p]


def boot():
    p = Part("body", res=130, tris=6000)
    Y = "ffc21e"
    p.tube([(0, 0.75, -0.65), (0, 2.0, -0.7), (0, 3.4, -0.75)], [0.88, 0.85, 1.0], Y, 0.2)
    p.ball((0, 0.8, 0.45), (0.85, 0.72, 1.15), Y, 0.4).ball((0, 0.75, -0.6), (0.85, 0.75, 0.85), Y, 0.3)
    p.cut((0, 4.35, -0.75), (0.84, 1.8, 0.84), "f7e3a8", 0.05).cut((0, -0.9, 0), (3, 1.0, 3), "2f7fe8", 0.02)
    p.ball((0, 0.2, 0.35), (0.98, 0.2, 1.35), "2f7fe8", 0.04).ball((0, 0.2, -0.65), (0.92, 0.2, 0.95), "2f7fe8", 0.04)
    for a in ring(16):
        p.ball((np.cos(a) * 0.92, 4.02, -0.75 + np.sin(a) * 0.92), 0.17, "2f7fe8", 0.2)
    for s in (1, -1):
        for c, r in (((s * 0.84, 2.5, -0.55), 0.24), ((s * 0.82, 1.55, -0.9), 0.17)):
            p.paint.append(spots("ffffff", [c], [r]))
    p.eye((0.34, 1.32, 1.12), 0.2, (0.15, 0.4, 1), None).eye((-0.34, 1.32, 1.12), 0.2, (-0.15, 0.4, 1), None)
    smile(p, [(0, 0.78, 1.6), (0.24, 0.82, 1.55), (0.42, 0.95, 1.42)], 0.045, "7a4a10")
    return [p]


def shovel():
    """A sand shovel stuck in the ground."""
    p = Part("body", res=130, tris=4000)
    p.ball((0, 0.95, 0), (0.95, 1.25, 0.2), "e3241b", 0.08).ball((0, 0.95, 0.42), (0.72, 0.98, 0.36), "e3241b", 0.02)
    p.cut((0, 1.0, 0.72), (0.72, 1.0, 0.5), "ff5a45", 0.1)
    p.tube([(0, 1.9, 0), (0, 4.0, 0)], [0.24, 0.2], "ffc21e", 0.1)
    p.tube([(0, 3.9, 0), (0.62, 4.35, 0), (0.55, 4.95, 0), (-0.55, 4.95, 0), (-0.62, 4.35, 0), (0, 3.9, 0)], [0.19] * 6, "2f7fe8", 0.05)
    p.ball((0, 0.1, 0), (1.4, 0.35, 1.1), "e8cf90", 0.1).ball((0.7, 0.12, 0.6), (0.6, 0.3, 0.5), "e8cf90", 0.2)
    return [p]


def ball():
    """A beach ball with coloured segments."""
    p = Part("body", res=90, tris=5000)
    c = v(0, 1.7, 0)
    p.ball(c, 1.7, "ffffff", 0.02)
    axis = v(0.35, 0.85, 0.4)
    axis /= np.linalg.norm(axis)
    e = np.cross(axis, v(0, 0, 1))
    e /= np.linalg.norm(e)
    f = np.cross(axis, e)

    def parts(q, n, cols):
        a = np.arctan2((q - c) @ f, (q - c) @ e) / (2 * np.pi) * 6
        for k, col in enumerate(("e3241b", "ffffff", "2f7fe8", "ffffff", "ffc21e", "ffffff")):
            cols[np.floor(a).astype(int) % 6 == k] = rgb(col)
        pole = np.abs((q - c) @ axis) > 1.63
        cols[pole] = rgb("ff7a12")
        return cols
    p.paint = [parts]
    return [p]


def duck():
    p = Part("body", res=120, tris=7000)
    Y = "ffd21e"
    p.ball((0, 1.05, -0.1), (1.35, 1.0, 1.65), Y, 0.1).tube([(0, 1.3, -1.3), (0, 1.75, -1.75), (0, 2.15, -1.95)], [0.6, 0.36, 0.14], Y, 0.3)
    p.ball((0, 2.65, 0.75), (0.98, 0.95, 0.95), Y, 0.25)
    for s in (1, -1):
        p.ball((s * 1.22, 1.35, -0.15), (0.3, 0.55, 0.92), "ffbe0a", 0.05, (-14, 0, 0))
        p.eye((s * 0.42, 2.95, 1.45), 0.24, (s * 0.2, 0.05, 1), None)
    p.ball((0, 2.5, 1.75), (0.5, 0.15, 0.48), "ff7a00", 0.05).ball((0, 2.32, 1.66), (0.42, 0.12, 0.36), "e86400", 0.03)
    p.ball((0, 0.12, 0), (1.05, 0.18, 1.2), Y, 0.3)
    p.tube([(0, 3.5, 0.65), (0.05, 3.85, 0.5), (0.3, 3.95, 0.35)], [0.16, 0.11, 0.05], Y, 0.1)
    p.paint = [spots("ff9a5a", [(0.8, 2.55, 1.2), (-0.8, 2.55, 1.2)], [0.18, 0.18])]
    return [p]


def can():
    p = Part("body", res=140, tris=6000)
    B = "2f8fe8"
    p.tube([(0, 0.35, 0), (0, 2.2, 0)], [1.1, 1.0], B, 0.02)
    p.cut((0, 3.75, 0), (0.86, 0.95, 0.86), "bfe3ff", 0.05).cut((0, -0.9, 0), (3, 1.0, 3), B, 0.02)
    for y in (0.45, 1.95):
        for a in ring(24):
            p.ball((np.cos(a) * 1.08, y, np.sin(a) * 1.08), 0.14, "ffc21e", 0.12)
    p.tube([(0, 0.9, 1.0), (0, 1.7, 1.75), (0, 2.75, 2.35)], [0.34, 0.24, 0.2], B, 0.1)
    p.cone((0, 2.75, 2.35), (0, 3.05, 2.6), 0.22, 0.52, "ffc21e", 0.05)
    grip = Part("grip", res=90, tris=1500)
    grip.tube([(0, 2.4, 0.95), (0, 3.7, 0.6), (0, 3.7, -0.6), (0, 2.4, -0.95)], [0.15] * 4, "ffc21e", 0.05)
    grip.tube([(0, 2.3, -0.9), (0, 2.2, -1.85), (0, 0.9, -1.75), (0, 0.7, -0.95)], [0.15] * 4, "ffc21e", 0.05)
    flower = []
    for s in (1, -1):
        for a in ring(5):
            flower.append((s * 1.06, 1.2 + 0.3 * np.sin(a), 0.3 * np.cos(a)))
    p.paint = [spots("ffffff", flower, [0.2] * 10), spots("ffc21e", [(1.06, 1.2, 0), (-1.06, 1.2, 0)], [0.17, 0.17])]
    return [p, grip]


def carrot():
    p = Part("body", res=130, tris=6000)
    way = [(0, 0.9, 1.5), (0, 0.85, 0.2), (0, 0.55, -1.4), (0, 0.4, -2.3)]
    p.tube(way, [0.88, 0.78, 0.42, 0.1], "ff8a1f", 0.2)

    def rings(q, n, cols):
        w = np.abs((q[:, 2] * 1.6) % 1 - 0.5) < 0.07
        side = np.sin(np.arctan2(q[:, 1] - 0.8, q[:, 0]) * 2 + np.floor(q[:, 2] * 1.6) * 2.2) > 0.0
        cols[w & side & (q[:, 2] < 2.0)] = rgb("d9640c")
        return cols
    p.paint = [rings]
    for k, a in enumerate(ring(6)):
        d = v(np.cos(a) * 0.75, np.sin(a) * 0.6 + 0.55, 0)
        root, tip = v(0, 1.0, 2.2), v(0, 1.0, 2.2) + d + v(0, 0.1, 1.6)
        p.tube([root, tip], [0.11, 0.07], STEM, 0.03)
        leaf(p, root + (tip - root) * 0.45, tip + d * 0.5 + v(0, 0, 0.5), 0.36, LEAF if k % 2 else LEAF_LIGHT, 0.09)
    return [p]


def strawberry():
    p = Part("body", res=120, tris=6000)
    p.tube([(0, 0.55, 0), (0, 1.5, 0), (0, 2.35, 0)], [0.5, 1.15, 1.25], "e8202c", 0.35)

    def seeds(q, n, cols):
        row = np.floor(q[:, 1] / 0.42)
        many = 11
        a = np.arctan2(q[:, 2], q[:, 0]) / (2 * np.pi) * many + 0.5 * (row % 2)
        around = (a % 1 - 0.5) * 2 * np.pi / many * np.hypot(q[:, 0], q[:, 2])
        up = (q[:, 1] / 0.42 % 1 - 0.5) * 0.42
        cols[(np.hypot(around / 0.065, up / 0.1) < 1) & (q[:, 1] > 0.4) & (q[:, 1] < 3.0)] = rgb("ffe07a")
        return cols
    p.paint = [seeds]
    for a in ring(8):
        leaf(p, (0, 3.5, 0), (np.cos(a) * 1.35, 3.05, np.sin(a) * 1.35), 0.32, LEAF if int(a * 10) % 2 else "58ae3e", 0.1, LEAF_LIGHT)
    p.tube([(0, 3.45, 0), (0.05, 3.95, 0), (0.35, 4.4, 0)], [0.16, 0.13, 0.12], STEM, 0.05)
    p.eye((0.4, 1.95, 1.2), 0.22, (0.15, 0.05, 1), None).eye((-0.4, 1.95, 1.2), 0.22, (-0.15, 0.05, 1), None)
    smile(p, [(0, 1.34, 1.17), (0.26, 1.4, 1.15), (0.44, 1.56, 1.12)], 0.05, "7a0f16")
    return [p]


GARDEN_TOYS = (carrot_plant, radish_plant, cabbage, pumpkin, tomato_plant, sunflower, tulip_red, tulip_yellow, tulip_pink, daisy, toadstool,
               frog, hedgehog, ladybird, bee)
LOST = (kite, boot, shovel, ball, duck, can, carrot, strawberry)

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    only = ap.parse_args().only
    for toys, folder in ((GARDEN_TOYS, GARDEN), (LOST, FINDS)):
        for make in toys:
            if not only or make.__name__ in only.split(","):
                soft.write(make.__name__, make(), folder)
