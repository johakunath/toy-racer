"""The Christmas figures of the Weihnachtsrunde, built like the dinosaurs (soft shapes that melt together):
see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_xmas_toys.py [--only nutcracker,reindeer]

Writes assets/models/xmas/<name>.glb. Metres, on y = 0, looking along +Z. Nodes called "head" turn at
the neck: XmasLife lets them follow the karts.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, belly, rgb, smile, spots

OUT = os.path.join(soft.ROOT, "assets", "models", "xmas")
SKIN, BEARD, GOLD, RED, DARK = "f7bd98", "fbf7ee", "ffc62e", "e3202c", "22242e"


def on(cols, color, near=0.15):
    return np.abs(cols - rgb(color)).sum(1) < near


def nutcracker():
    """A wooden soldier, 7.4 m tall."""
    body = Part("body", res=130, tris=8000)
    for s in (1, -1):
        body.ball((s * 0.5, 0.25, 0.22), (0.42, 0.28, 0.62), DARK, 0.04)
        body.tube([(s * 0.5, 0.3, 0), (s * 0.5, 1.15, 0)], [0.38, 0.4], DARK, 0.04)
        body.tube([(s * 0.5, 1.25, 0), (s * 0.5, 2.2, 0)], [0.4, 0.46], "fbf7ee", 0.03)
        body.ball((s * 1.16, 4.12, 0), (0.46, 0.27, 0.46), GOLD, 0.04)
        for k in range(8):
            a = 2 * np.pi * k / 8
            body.ball((s * 1.2 + np.cos(a) * 0.38, 3.92, np.sin(a) * 0.38), (0.09, 0.18, 0.09), GOLD, 0.03)
        body.tube([(s * 1.18, 3.95, 0), (s * 1.3, 3.2, 0.05), (s * 1.26, 2.5, 0.18)], [0.3, 0.29, 0.27], RED, 0.06)
        body.ball((s * 1.26, 2.36, 0.2), (0.31, 0.12, 0.31), GOLD, 0.02).ball((s * 1.26, 2.12, 0.22), 0.25, SKIN, 0.03)
    body.cone((0, 2.15, 0), (0, 4.05, 0), 1.04, 0.98, RED, 0.08)
    body.ball((0, 4.05, 0), (0.98, 0.32, 0.86), RED, 0.12).ball((0, 2.12, 0), (1.08, 0.2, 1.0), RED, 0.1)
    body.ball((0, 4.35, 0), (0.5, 0.25, 0.5), GOLD, 0.04)

    def uniform(p, n, cols):
        coat = on(cols, RED) & (np.abs(p[:, 0]) < 1.02) & (p[:, 1] > 2.0) & (p[:, 1] < 4.3)
        front = coat & (p[:, 2] > 0.2)
        cols[front & (np.abs(p[:, 0]) < 0.36) & (p[:, 1] > 2.75)] = rgb("fbf7ee")
        for k in range(4):
            y = 3.02 + 0.32 * k
            cols[front & (np.abs(p[:, 0]) < 0.52) & (np.abs(p[:, 1] - y) < 0.035)] = rgb(GOLD)
            for e in (1, -1):
                cols[front & (np.hypot(p[:, 0] - e * 0.52, p[:, 1] - y) < 0.085)] = rgb(GOLD)
        cols[coat & (np.abs(p[:, 1] - 2.6) < 0.13)] = rgb(DARK)
        x, y = np.abs(p[:, 0]), np.abs(p[:, 1] - 2.6)
        cols[front & (np.maximum(x, y) < 0.22)] = rgb(GOLD)
        cols[front & (np.maximum(x, y) < 0.11)] = rgb(DARK)
        cols[on(cols, DARK) & (np.abs(p[:, 1] - 1.12) < 0.07)] = rgb(GOLD)
        return cols
    body.paint = [uniform]

    head = Part("head", (0, 4.4, 0), res=140, tris=8000)
    head.ball((0, 5.2, 0), (0.86, 0.86, 0.78), SKIN, 0.1).ball((0, 4.85, 0.12), (0.8, 0.5, 0.7), SKIN, 0.15)
    for s in (1, -1):
        head.eye((s * 0.32, 5.38, 0.64), 0.22, (s * 0.05, 0.0, 1))
        head.tube([(s * 0.12, 5.72, 0.72), (s * 0.34, 5.8, 0.66), (s * 0.56, 5.7, 0.52)], [0.07, 0.09, 0.05], DARK, 0.02)
        head.tube([(s * 0.04, 4.98, 0.86), (s * 0.34, 4.92, 0.84), (s * 0.62, 5.12, 0.66)], [0.13, 0.12, 0.05], BEARD, 0.05)
        for k in range(4):
            head.ball((s * (0.82 - 0.02 * k), 5.25 - 0.26 * k, -0.02), (0.18, 0.2, 0.34), BEARD, 0.08)
    head.ball((0, 5.16, 0.86), (0.15, 0.17, 0.17), "ef8f78", 0.05)
    head.ball((0, 4.68, 0.72), (0.4, 0.17, 0.12), "fffdf6", 0.02)                         # the teeth
    for k in range(-2, 3):
        head.tube([(k * 0.2, 4.48, 0.72 - 0.05 * abs(k)), (k * 0.17, 4.1, 0.86 - 0.05 * abs(k)), (k * 0.1, 3.8 + 0.08 * abs(k), 0.92)], [0.17, 0.15, 0.06], BEARD, 0.06)
    head.cone((0, 5.85, 0), (0, 7.05, 0), 0.86, 0.98, DARK, 0.05)
    head.ball((0, 5.84, 0.24), (0.9, 0.09, 0.86), GOLD, 0.03).ball((0, 7.08, 0), (0.99, 0.12, 0.99), GOLD, 0.03)
    head.ball((0, 6.45, 0.92), (0.24, 0.27, 0.1), GOLD, 0.02).tube([(0, 6.75, 0.95), (0, 7.3, 0.9), (0, 7.85, 0.75)], [0.16, 0.2, 0.08], RED, 0.03)

    def mouth(p, n, cols):
        t = on(cols, "fffdf6", 0.05) & (p[:, 2] > 0.6) & (np.abs(p[:, 1] - 4.68) < 0.19) & (np.abs(p[:, 0]) < 0.42)
        cols[t & ((np.abs((p[:, 0] / 0.155) % 1 - 0.5) < 0.1) | (np.abs(p[:, 1] - 4.68) < 0.018))] = rgb("4a3a34")
        return cols
    head.paint += [mouth, spots("ff8f86", [(0.6, 5.1, 0.55), (-0.6, 5.1, 0.55)], [0.16, 0.16])]
    return [body, head]


def reindeer():
    """In full gallop, 3 m long; the harness is painted on."""
    fur, light = "a8683a", "e8c49a"
    p = Part("body", res=140, tris=9000)
    p.ball((0, 1.7, 0), (0.44, 0.46, 0.95), fur, 0.2).ball((0, 1.78, 0.55), (0.42, 0.5, 0.45), fur, 0.2).ball((0, 1.72, -0.65), (0.42, 0.45, 0.45), fur, 0.2)
    p.tube([(0, 1.95, 0.75), (0, 2.45, 1.12), (0, 2.75, 1.25)], [0.36, 0.27, 0.27], fur, 0.18)
    p.ball((0, 2.82, 1.38), (0.31, 0.3, 0.36), fur, 0.12).ball((0, 2.68, 1.68), (0.21, 0.19, 0.26), light, 0.12)
    p.ball((0, 2.76, 1.94), 0.15, "ff2a2a", 0.02)
    p.ball((0, 1.95, -1.1), (0.14, 0.2, 0.22), light, 0.08)
    for s in (1, -1):
        p.eye((s * 0.2, 2.94, 1.56), 0.13, (s * 0.45, 0.05, 0.9))
        p.ball((s * 0.4, 2.93, 1.2), (0.24, 0.09, 0.13), fur, 0.05, (0, 0, s * 20))
        p.tube([(s * 0.13, 3.05, 1.28), (s * 0.35, 3.5, 1.12), (s * 0.72, 3.8, 1.12), (s * 0.82, 4.25, 1.3)], [0.075, 0.075, 0.07, 0.05], "f0dcb4", 0.03)
        p.tube([(s * 0.3, 3.4, 1.15), (s * 0.24, 3.75, 1.42)], [0.065, 0.045], "f0dcb4", 0.04)
        p.tube([(s * 0.66, 3.76, 1.12), (s * 0.5, 4.2, 1.05)], [0.065, 0.045], "f0dcb4", 0.04)
        p.tube([(s * 0.74, 3.85, 1.14), (s * 1.05, 4.05, 1.0)], [0.06, 0.045], "f0dcb4", 0.04)
        p.tube([(s * 0.26, 1.5, 0.7), (s * 0.28, 1.2, 1.2), (s * 0.27, 0.95 + 0.12 * s, 1.72)], [0.22, 0.14, 0.11], fur, 0.12)
        p.ball((s * 0.27, 0.9 + 0.12 * s, 1.84), (0.13, 0.13, 0.16), DARK, 0.03)
        p.tube([(s * 0.26, 1.5, -0.8), (s * 0.28, 1.1, -1.15), (s * 0.27, 0.92 - 0.1 * s, -1.7)], [0.26, 0.16, 0.11], fur, 0.12)
        p.ball((s * 0.27, 0.86 - 0.1 * s, -1.82), (0.13, 0.13, 0.16), DARK, 0.03)

    def tack(q, n, cols):
        coat = on(cols, fur, 0.3)
        cols[coat & (np.abs(q[:, 2] - 0.05) < 0.1) & (q[:, 1] > 1.1)] = rgb(RED)
        ring = coat & (np.abs(q[:, 1] - 2.12 + 0.55 * (q[:, 2] - 0.85)) < 0.1) & (q[:, 2] > 0.3)
        cols[ring] = rgb(RED)
        return cols
    p.paint = [belly(light, -0.35, 0.35, lambda q: ((q[:, 2] < 1.0) & (q[:, 1] < 1.7)).astype(float)), tack,
               spots(GOLD, [(0, 2.0, 1.12), (0.22, 2.02, 1.02), (-0.22, 2.02, 1.02)], [0.1, 0.09, 0.09])] + p.paint
    return [p]


def santa():
    """He sits and waves with his left hand; the sleigh has its seat at y = 0."""
    p = Part("body", res=150, tris=10000)
    p.ball((0, 0.95, 0), (0.98, 1.0, 0.9), RED, 0.2).ball((0, 1.6, 0), (0.74, 0.6, 0.66), RED, 0.3)
    for s in (1, -1):
        p.tube([(s * 0.45, 0.4, 0.3), (s * 0.5, 0.45, 1.05)], [0.4, 0.34], RED, 0.12)
        p.ball((s * 0.5, 0.42, 1.32), (0.36, 0.36, 0.17), "fbf7ee", 0.05).ball((s * 0.5, 0.5, 1.58), (0.33, 0.44, 0.33), DARK, 0.04)
    p.tube([(0.65, 1.8, 0), (1.2, 2.0, 0.15), (1.42, 2.65, 0.3)], [0.32, 0.3, 0.26], RED, 0.12)
    p.ball((1.44, 2.78, 0.31), (0.31, 0.14, 0.31), "fbf7ee", 0.05).ball((1.48, 3.08, 0.34), (0.27, 0.32, 0.2), DARK, 0.04)
    p.tube([(-0.65, 1.8, 0), (-1.0, 1.35, 0.45), (-0.62, 1.2, 0.98)], [0.32, 0.3, 0.26], RED, 0.12)
    p.ball((-0.56, 1.18, 1.04), (0.2, 0.3, 0.3), "fbf7ee", 0.05).ball((-0.4, 1.2, 1.22), 0.27, DARK, 0.04)
    p.ball((0, 2.65, 0.05), (0.76, 0.76, 0.7), SKIN, 0.08)
    for s in (1, -1):
        p.eye((s * 0.27, 2.8, 0.62), 0.17, (s * 0.05, 0, 1))
        p.tube([(s * 0.04, 2.5, 0.84), (s * 0.3, 2.42, 0.82), (s * 0.52, 2.55, 0.66)], [0.13, 0.12, 0.05], BEARD, 0.05)
    for k in range(-4, 5):
        a = k * 0.36
        d = np.array([np.sin(a), 0, np.cos(a)])
        drop = 1.0 - 0.055 * k * k
        p.tube([d * 0.62 + (0, 2.35, 0.08), d * 0.78 + (0, 2.35 - 0.5 * drop, 0.12), d * 0.6 * np.array([0.7, 0, 1]) + (0, 2.35 - 1.05 * drop, 0.3)], [0.24, 0.24, 0.08], BEARD, 0.09)
    p.ball((0, 2.62, 0.86), (0.16, 0.15, 0.15), "f08a74", 0.04)
    p.ball((0, 3.12, 0.0), (0.78, 0.2, 0.74), "fbf7ee", 0.05)
    p.tube([(0, 3.15, -0.02), (0.05, 3.7, -0.12), (-0.35, 4.05, -0.3), (-0.8, 3.75, -0.42)], [0.68, 0.46, 0.27, 0.12], RED, 0.08)
    p.ball((-0.92, 3.55, -0.45), 0.24, "fbf7ee", 0.03)

    def coat(q, n, cols):
        cloth = on(cols, RED)
        cols[cloth & (np.abs(q[:, 1] - 0.95) < 0.13) & (np.abs(q[:, 0]) < 1.0) & (q[:, 2] < 1.0)] = rgb(DARK)
        x, y = np.abs(q[:, 0]), np.abs(q[:, 1] - 0.95)
        cols[(q[:, 2] > 0.6) & (q[:, 2] < 1.0) & (np.maximum(x, y) < 0.2)] = rgb(GOLD)
        return cols
    p.paint = [coat, spots("ff8f86", [(0.52, 2.6, 0.52), (-0.52, 2.6, 0.52)], [0.16, 0.16])] + p.paint
    return [p]


def sleigh():
    """A red sleigh with golden runners, 5 m long; seats at (0, 1.35, -0.9) and (0, 1.35, 0.6)."""
    p = Part("body", res=140, tris=8000)
    p.ball((0, 1.35, -0.1), (1.25, 0.85, 2.1), RED, 0.2).ball((0, 2.0, -1.65), (1.2, 1.1, 0.45), RED, 0.3)
    p.tube([(0, 1.4, 1.7), (0, 2.0, 2.25), (0, 2.65, 2.2), (0, 2.75, 1.85)], [0.75, 0.5, 0.3, 0.16], RED, 0.3)
    p.cut((0, 2.2, -0.2), (0.95, 1.0, 1.55), "7a1a3a", 0.12)
    for s in (1, -1):
        p.tube([(s * 1.02, 0.2, -2.6), (s * 1.02, 0.16, 0), (s * 1.02, 0.2, 2.0), (s * 1.02, 0.65, 2.9), (s * 1.02, 1.35, 2.95), (s * 1.02, 1.5, 2.5)], [0.1, 0.12, 0.12, 0.12, 0.1, 0.12], GOLD, 0.02, 7)
        for z in (-1.4, 0, 1.2):
            p.tube([(s * 1.02, 0.2, z), (s * 0.95, 0.9, z)], [0.09, 0.1], GOLD, 0.05)
        p.tube([(s * 1.12, 1.95, 1.0), (s * 1.22, 1.85, 0), (s * 1.2, 2.2, -1.1), (s * 1.12, 3.0, -1.65)], [0.12] * 4, GOLD, 0.03)
    p.tube([(1.1, 3.0, -1.65), (0, 3.15, -1.72), (-1.1, 3.0, -1.65)], [0.13] * 3, GOLD, 0.03)

    def star(q, n, cols):
        for s in (1, -1):
            a, r = np.arctan2(q[:, 1] - 1.3, q[:, 2] + 0.1), np.hypot(q[:, 1] - 1.3, q[:, 2] + 0.1)
            tip = np.abs(((a - np.pi / 2) / (2 * np.pi) * 5) % 1 - 0.5) * 2      # 1 at the five points
            cols[on(cols, RED) & (q[:, 0] * s > 0.8) & (r < 0.2 + 0.26 * tip)] = rgb(GOLD)
        return cols
    p.paint = [star]
    return [p]


def gingerbread_man():
    """Flat and brown with icing, 5 m tall."""
    c, ice = "b8703a", "fffaf0"
    p = Part("body", res=130, tris=8000)
    p.ball((0, 3.85, 0), (1.08, 1.02, 0.42), c, 0.12).ball((0, 2.0, 0), (0.92, 1.1, 0.4), c, 0.25)
    for s in (1, -1):
        p.tube([(s * 0.55, 2.6, 0), (s * 1.25, 2.55 + 0.35 * s, 0), (s * 1.75, 2.6 + 0.75 * s, 0)], [0.42, 0.4, 0.42], c, 0.15)
        p.tube([(s * 0.42, 1.4, 0), (s * 0.68, 0.8, 0), (s * 0.8, 0.46, 0.04)], [0.48, 0.45, 0.46], c, 0.15)
        p.eye((s * 0.36, 4.0, 0.36), 0.19, (s * 0.05, 0, 1))
    smile(p, [(0.5, 3.62, 0.37), (0.28, 3.43, 0.42), (0, 3.36, 0.44)], 0.06, ice)
    for y, col in ((2.55, RED), (2.05, "2fae5a"), (1.55, "2a7de1")):
        p.ball((0, y, 0.4), (0.17, 0.17, 0.12), col, 0.02)
    p.tube([(-0.42, 3.02, 0.34), (0, 2.92, 0.42), (0.42, 3.02, 0.34)], [0.15, 0.1, 0.15], RED, 0.05)

    def icing(q, n, cols):
        """A white line along the edge of hands, feet and head."""
        dough = on(cols, c, 0.2) & (q[:, 2] > 0.02)
        for s in (1, -1):
            arm = (q[:, 0] * s > 1.3) & (np.abs((q[:, 0] - s * 1.52) * s * 0.75 + (q[:, 1] - (2.58 + 0.56 * s)) * 0.66 * s + 0.09 * np.sin(q[:, 1] * 14)) < 0.075)
            leg = (q[:, 1] < 1.1) & (np.abs(q[:, 1] - 0.8 + 0.09 * np.sin(q[:, 0] * 14)) < 0.075)
            cols[dough & (arm | leg)] = rgb(ice)
        hair = (q[:, 1] > 4.1) & (np.abs(np.hypot(q[:, 0], q[:, 1] - 3.85) - 0.78 + 0.07 * np.sin(np.arctan2(q[:, 0], q[:, 1] - 3.85) * 11)) < 0.065)
        cols[dough & hair] = rgb(ice)
        return cols
    p.paint = [icing, spots("ff8f86", [(0.68, 3.72, 0.34), (-0.68, 3.72, 0.34)], [0.17, 0.17])] + p.paint
    return [p]


def snowman(scarf="e3202c", hat="top"):
    snow = "f6fbff"
    body = Part("body", res=120, tris=7000)
    body.ball((0, 1.45, 0), (1.72, 1.55, 1.65), snow, 0.1).ball((0, 3.5, 0), (1.25, 1.15, 1.2), snow, 0.15)
    for y, z in ((3.95, 1.12), (3.45, 1.22), (2.95, 1.17)):
        body.ball((0, y, z), (0.15, 0.15, 0.1), DARK, 0.02)
    for s in (1, -1):
        body.tube([(s * 1.05, 3.65, 0), (s * 1.8, 3.8 + 0.3 * s, 0.1), (s * 2.35, 4.0 + 0.75 * s, 0.2)], [0.1, 0.09, 0.07], "6a4424", 0.04)
        body.ball((s * 2.42, 4.05 + 0.82 * s, 0.2), (0.27, 0.32, 0.18), scarf, 0.05).ball((s * 2.2, 4.1 + 0.8 * s, 0.24), 0.12, scarf, 0.06)
    head = Part("head", (0, 4.45, 0), res=130, tris=8000)
    head.ball((0, 5.25, 0), (0.98, 0.95, 0.95), snow, 0.08)
    for s in (1, -1):
        head.eye((s * 0.35, 5.45, 0.8), 0.2, (s * 0.05, 0, 1))
    head.spike((0, 5.2, 0.85), (0.05, 5.12, 1.85), 0.2, "ff7f1e")
    smile(head, [(0.45, 4.98, 0.8), (0.24, 4.8, 0.86), (0, 4.74, 0.88)], 0.05, DARK)
    n = 14
    for k in range(n):
        a = 2 * np.pi * k / n
        head.ball((np.cos(a) * 0.95, 4.5, np.sin(a) * 0.93), (0.24, 0.24, 0.24), scarf, 0.1)
    head.tube([(0.5, 4.45, 0.95), (0.62, 3.9, 1.22), (0.68, 3.35, 1.32)], [0.2, 0.22, 0.22], scarf, 0.06)
    if hat == "top":
        head.ball((0, 6.05, 0), (1.02, 0.1, 1.02), DARK, 0.03).cone((0, 6.05, 0), (0.05, 7.05, -0.03), 0.66, 0.74, DARK, 0.04)
        head.ball((0.01, 6.24, 0), (0.72, 0.13, 0.72), scarf, 0.02)
    else:                                            # a bobble hat
        head.ball((0, 5.95, 0), (0.92, 0.62, 0.9), scarf, 0.05).ball((0, 5.78, 0), (1.0, 0.2, 0.98), "fbf7ee", 0.05).ball((0, 6.72, 0), 0.32, "fbf7ee", 0.03)

    def knit(q, nn, cols):
        wool = on(cols, scarf) & ((q[:, 1] < 4.8) | (q[:, 1] > 5.8))
        w = np.where(q[:, 1] < 4.1, (q[:, 1] * 3.2) % 1, (np.arctan2(q[:, 2], q[:, 0]) / (2 * np.pi) * 9) % 1)
        cols[wool & (w < 0.3) & (hat != "top")] = rgb("fbf7ee")
        cols[wool & (w < 0.3) & (hat == "top") & (q[:, 1] < 4.8)] = rgb(GOLD)
        return cols
    head.paint += [knit, spots("ffa6a0", [(0.62, 5.12, 0.72), (-0.62, 5.12, 0.72)], [0.17, 0.17])]
    return [body, head]


def snowman_small():
    return snowman("2a7de1", "bobble")


ALL = {f.__name__: f for f in (nutcracker, reindeer, santa, sleigh, gingerbread_man, snowman, snowman_small)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            soft.write(name, make(), OUT)
