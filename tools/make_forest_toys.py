"""The animals of the Waldkurs forest: deer, fox, squirrel, badger, beaver, woodpecker and the big
sleeping bear. Built like the dinosaurs (soft shapes that melt together): see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_forest_toys.py [--only fox]

Writes assets/models/forest/<name>.glb. Metres, feet at y = 0, looking along +Z. "head" is a node of
its own; ForestLife turns it after the karts. The bear has "eyes" (open) and "lids" (asleep).
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, back_spots, belly, rgb, smile, spots, v
from make_farm_toys import legs

OUT = os.path.join(soft.ROOT, "assets", "models", "forest")
CREAM = "fff1d8"


def facing(color, middle, along, soft_edge=0.25, reach=0.35):
    """Paints the side of a body that looks along `along` (a chest, a face)."""
    c, m, d = rgb(color), v(*middle), v(*along) / np.linalg.norm(v(*along))

    def f(p, n, cols):
        q = p - m
        away = np.linalg.norm(q - np.outer(q @ d, d), axis=1)
        w = np.clip((reach - away) / soft_edge + 0.5, 0, 1) * np.clip((n @ d) / 0.3 + 0.4, 0, 1)
        return cols * (1 - w[:, None]) + c * w[:, None]
    return f


def tip(color, at, radius, soft_edge=0.12):
    c, a = rgb(color), v(*at)

    def f(p, n, cols):
        w = np.clip((radius - np.linalg.norm(p - a, axis=1)) / soft_edge + 0.5, 0, 1)[:, None]
        return cols * (1 - w) + c * w
    return f


def deer():
    """3.9 m to the tips of the antlers: caramel with white spots."""
    A, D = "c9793a", "5a3520"
    body = Part("body", res=125, tris=5000)
    body.ball((0, 1.95, -0.25), (0.68, 0.7, 1.2), A, 0.4).ball((0, 2.05, 0.55), (0.6, 0.68, 0.62), A, 0.4)
    legs(body, [(0.36, 0.62), (-0.36, 0.62), (0.36, -0.95), (-0.36, -0.95)], 1.5, 0.13, A, D, 0.2)
    body.tube([(0, 2.3, -1.3), (0, 2.6, -1.62)], [0.2, 0.13], A, 0.12)
    body.tube([(0, 2.2, 0.75), (0, 2.8, 1.05)], [0.44, 0.33], A, 0.35)
    body.paint = [back_spots("fff4e2", 5, 30, ((-0.85, 1.9, -1.5), (0.85, 2.9, 0.6)), (0.1, 0.16), -0.1), belly(CREAM, -0.25, 0.5),
                  facing(CREAM, (0, 2.1, 1.0), (0, 0.1, 1), 0.2, 0.3), tip("fffaf0", (0, 2.52, -1.66), 0.2)]
    head = Part("head", (0, 2.75, 1.0), res=125, tris=5200)
    head.ball((0, 3.12, 1.25), (0.42, 0.42, 0.46), A, 0.25).ball((0, 2.98, 1.7), (0.25, 0.21, 0.32), A, 0.25)
    head.tube([(0, 2.72, 0.98), (0, 3.0, 1.18)], [0.33, 0.33], A, 0.25)
    head.ball((0, 3.05, 1.98), (0.12, 0.09, 0.08), "2b1c18", 0.03)
    for s in (1, -1):
        head.tube([(s * 0.3, 3.35, 1.08), (s * 0.62, 3.5, 1.05), (s * 0.88, 3.48, 1.08)], [0.12, 0.17, 0.05], A, 0.08)
        horn = "e6cfa2"
        head.tube([(s * 0.16, 3.45, 1.12), (s * 0.3, 3.8, 0.98), (s * 0.52, 4.05, 0.95), (s * 0.6, 4.35, 1.05)], [0.075, 0.07, 0.06, 0.035], horn, 0.04)
        head.tube([(s * 0.28, 3.76, 1.0), (s * 0.2, 4.05, 1.12)], [0.06, 0.035], horn, 0.05, 3)
        head.tube([(s * 0.5, 4.02, 0.95), (s * 0.8, 4.18, 0.9)], [0.055, 0.035], horn, 0.05, 3)
        head.eye((s * 0.28, 3.2, 1.55), 0.17, (s * 0.42, 0.08, 0.9), None)
    head.paint = [spots(CREAM, [(0, 2.86, 1.75)], [0.24]), spots("ff9f8a", [(0.34, 2.98, 1.62), (-0.34, 2.98, 1.62)], [0.1, 0.1]),
                  spots("ffd9b8", [(0.64, 3.5, 1.2), (-0.64, 3.5, 1.2)], [0.13, 0.13])]
    smile(head, [(0.15, 2.88, 1.88), (0.08, 2.84, 1.95), (0.0, 2.835, 1.97)], 0.02, "5a2c18")
    return [body, head]


def fox():
    """2.5 m tall, sitting, with a tail nearly as big as itself."""
    A, W, D = "f0701c", "fff6e8", "3a2420"
    body = Part("body", res=125, tris=5200)
    body.ball((0, 0.62, -0.25), (0.66, 0.6, 0.72), A, 0.3).tube([(0, 0.7, -0.1), (0, 1.25, 0.12), (0, 1.62, 0.2)], [0.56, 0.44, 0.34], A, 0.3)
    for s in (1, -1):
        body.ball((s * 0.5, 0.42, 0.0), (0.26, 0.4, 0.46), A, 0.15).ball((s * 0.5, 0.12, 0.42), (0.17, 0.12, 0.26), D, 0.08)
        body.tube([(s * 0.2, 1.15, 0.38), (s * 0.2, 0.6, 0.52), (s * 0.19, 0.14, 0.58)], [0.18, 0.15, 0.14], A, 0.12)
        body.ball((s * 0.19, 0.11, 0.66), (0.16, 0.11, 0.2), D, 0.06)
    body.paint = [facing(W, (0, 1.2, 0.5), (0, 0.15, 1), 0.14, 0.27)]
    tail = Part("tail", (0, 0.35, -0.75), res=115, tris=2600)
    tail.tube([(0, 0.35, -0.7), (0.35, 0.4, -1.25), (0.95, 0.75, -1.35), (1.15, 1.45, -1.2), (0.95, 1.95, -1.1)], [0.16, 0.3, 0.4, 0.34, 0.08], A, 0.12)
    tail.paint = [tip(W, (1.0, 1.9, -1.12), 0.5, 0.16)]
    head = Part("head", (0, 1.65, 0.2), res=130, tris=5400)
    head.ball((0, 1.98, 0.32), (0.5, 0.42, 0.44), A, 0.2).tube([(0, 1.86, 0.6), (0, 1.8, 1.05)], [0.26, 0.11], A, 0.16)
    head.ball((0, 1.85, 1.14), (0.09, 0.075, 0.07), "20161a", 0.02)
    for s in (1, -1):
        head.ball((s * 0.38, 1.84, 0.42), (0.22, 0.2, 0.22), A, 0.12)
        head.spike((s * 0.3, 2.25, 0.25), (s * 0.44, 2.72, 0.22), 0.2, A, 12)
        head.spike((s * 0.31, 2.28, 0.33), (s * 0.43, 2.58, 0.31), 0.12, D, 10)
        head.eye((s * 0.22, 2.06, 0.66), 0.14, (s * 0.3, 0.08, 0.93), None)
    head.paint = [spots(W, [(0.42, 1.76, 0.52), (-0.42, 1.76, 0.52), (0, 1.68, 0.8), (0, 1.7, 0.6)], [0.23, 0.23, 0.19, 0.22])]
    smile(head, [(0.17, 1.74, 0.92), (0.09, 1.7, 1.0), (0.0, 1.695, 1.05)], 0.018, "4a2018")
    return [body, tail, head]


def squirrel():
    """1.6 m tall, red-brown, a curled tail, holding an acorn."""
    A, W = "b8501e", "fff1d8"
    body = Part("body", res=120, tris=4600)
    body.ball((0, 0.5, 0), (0.38, 0.46, 0.38), A, 0.2).ball((0, 0.82, 0.05), (0.27, 0.32, 0.26), A, 0.2)
    for s in (1, -1):
        body.ball((s * 0.27, 0.26, 0.08), (0.19, 0.24, 0.28), A, 0.1).ball((s * 0.24, 0.07, 0.32), (0.12, 0.07, 0.22), A, 0.06)
        body.tube([(s * 0.25, 0.92, 0.12), (s * 0.26, 0.76, 0.32), (s * 0.12, 0.74, 0.42)], [0.09, 0.08, 0.07], A, 0.06)
    body.paint = [facing(W, (0, 0.6, 0.3), (0, 0, 1), 0.1, 0.2)]
    body.ball((0, 0.72, 0.5), (0.13, 0.16, 0.13), "d99a3a", 0.02).ball((0, 0.84, 0.5), (0.16, 0.08, 0.16), "7a4a22", 0.02).ball((0, 0.94, 0.5), (0.03, 0.05, 0.03), "7a4a22", 0.02)
    tail = Part("tail", (0, 0.2, -0.3), res=110, tris=2400)
    tail.tube([(0, 0.2, -0.28), (0, 0.35, -0.7), (0, 0.95, -0.78), (0, 1.45, -0.62), (0, 1.55, -0.95), (0, 1.3, -1.05)], [0.13, 0.24, 0.29, 0.28, 0.2, 0.1], A, 0.1)
    tail.paint = [facing("e08a48", (0, 1.0, -1.0), (0, 0, -1), 0.12, 0.16)]
    head = Part("head", (0, 1.05, 0.05), res=120, tris=4600)
    head.ball((0, 1.25, 0.12), (0.33, 0.31, 0.32), A, 0.12).ball((0, 1.16, 0.38), (0.18, 0.14, 0.14), W, 0.1)
    head.ball((0, 1.22, 0.52), (0.05, 0.04, 0.035), "2b1c18", 0.01)
    for s in (1, -1):
        head.spike((s * 0.18, 1.46, 0.06), (s * 0.25, 1.78, 0.02), 0.11, A, 10)
        head.eye((s * 0.16, 1.3, 0.36), 0.11, (s * 0.35, 0.06, 0.93), None)
        head.ball((s * 0.24, 1.14, 0.28), (0.13, 0.12, 0.13), A, 0.06)
    head.paint = [spots("ff9f8a", [(0.27, 1.16, 0.38), (-0.27, 1.16, 0.38)], [0.07, 0.07])]
    head.ball((0, 1.05, 0.49), (0.05, 0.055, 0.02), "fffdf6", 0.01)
    return [body, tail, head]


def badger():
    """1.7 m tall, standing, grey with a striped face and a red scarf."""
    A, W, D = "6e7078", "fffaf0", "26262e"
    body = Part("body", res=120, tris=4600)
    body.ball((0, 0.66, 0), (0.5, 0.58, 0.46), A, 0.25)
    for s in (1, -1):
        body.ball((s * 0.24, 0.12, 0.16), (0.19, 0.13, 0.28), D, 0.08)
        body.tube([(s * 0.4, 0.98, 0.08), (s * 0.56, 0.72, 0.2), (s * 0.5, 0.52, 0.34)], [0.15, 0.13, 0.12], D, 0.08)
    body.tube([(0, 0.35, -0.38), (0, 0.4, -0.62)], [0.14, 0.09], W, 0.08)
    body.tube([(0.34, 1.1, 0.02), (0, 1.07, 0.36), (-0.34, 1.1, 0.02), (0, 1.14, -0.32), (0.34, 1.1, 0.02)], [0.1] * 5, "e3241b", 0.04)
    body.tube([(0.16, 1.05, 0.36), (0.2, 0.72, 0.5)], [0.09, 0.12], "e3241b", 0.04)
    body.paint = [facing(W, (0, 0.6, 0.4), (0, 0, 1), 0.12, 0.26)]
    head = Part("head", (0, 1.1, 0.05), res=130, tris=5200)
    head.ball((0, 1.4, 0.12), (0.42, 0.36, 0.38), W, 0.2).tube([(0, 1.34, 0.36), (0, 1.28, 0.66)], [0.23, 0.13], W, 0.14)
    head.ball((0, 1.34, 0.77), (0.09, 0.07, 0.06), "17181f", 0.02)

    def stripes(p, n, cols):
        off = np.abs(np.abs(p[:, 0]) - 0.17 - 0.05 * np.clip(0.4 - p[:, 2], 0, 1))
        w = np.clip((0.075 - off) / 0.02 + 0.5, 0, 1) * np.clip((p[:, 1] - 1.2) / 0.05, 0, 1)
        return cols * (1 - w[:, None]) + rgb(D) * w[:, None]
    head.paint = [stripes]
    for s in (1, -1):
        head.ball((s * 0.32, 1.7, 0.02), (0.11, 0.12, 0.08), D, 0.04)
        head.eye((s * 0.19, 1.46, 0.45), 0.105, (s * 0.32, 0.06, 0.93), None)
    smile(head, [(0.16, 1.2, 0.56), (0.08, 1.16, 0.66), (0.0, 1.155, 0.69)], 0.016, "4a2c2a")
    return [body, head]


def beaver():
    """1.8 m tall, standing, big teeth and a paddle for a tail."""
    A, B, D = "8a5530", "c08a55", "4a2f22"
    body = Part("body", res=120, tris=4600)
    body.ball((0, 0.7, 0), (0.58, 0.64, 0.52), A, 0.25)
    for s in (1, -1):
        body.ball((s * 0.28, 0.1, 0.25), (0.2, 0.11, 0.32), D, 0.08)
        body.tube([(s * 0.46, 1.05, 0.1), (s * 0.6, 0.85, 0.35), (s * 0.42, 0.8, 0.52)], [0.16, 0.14, 0.12], A, 0.08)
    body.paint = [facing(B, (0, 0.65, 0.45), (0, 0, 1), 0.12, 0.32)]
    tail = Part("tail", (0, 0.2, -0.4), res=90, tris=1400)
    tail.ball((0, 0.16, -0.95), (0.36, 0.09, 0.62), D, 0.05, (-8, 0, 0))
    tail.tube([(0, 0.25, -0.35), (0, 0.18, -0.6)], [0.17, 0.13], A, 0.08)
    head = Part("head", (0, 1.25, 0.05), res=125, tris=4800)
    head.ball((0, 1.55, 0.12), (0.46, 0.4, 0.42), A, 0.2)
    head.ball((0, 1.64, 0.6), (0.13, 0.09, 0.08), "20161a", 0.02)
    for s in (1, -1):
        head.ball((s * 0.13, 1.43, 0.46), (0.19, 0.16, 0.16), B, 0.08)
        head.ball((s * 0.36, 1.88, 0.0), (0.12, 0.12, 0.07), A, 0.05)
        head.eye((s * 0.2, 1.74, 0.45), 0.13, (s * 0.25, 0.08, 0.95), None)
        head.ball((s * 0.065, 1.24, 0.53), (0.062, 0.11, 0.035), "fffdf6", 0.008)
    return [body, tail, head]


def woodpecker():
    """1.1 m tall, black and white with a red cap; ForestLife hangs it on a trunk."""
    K, W, R = "22222c", "fffaf0", "e3241b"
    body = Part("body", res=110, tris=3000)
    body.ball((0, 0.5, 0), (0.25, 0.36, 0.25), W, 0.12).ball((0, 0.55, -0.1), (0.25, 0.38, 0.2), K, 0.08)
    body.tube([(0, 0.22, -0.14), (0, -0.12, -0.02)], [0.12, 0.05], K, 0.06).ball((0, 0.24, 0.08), (0.15, 0.13, 0.15), R, 0.08)
    for s in (1, -1):
        body.ball((s * 0.23, 0.5, -0.05), (0.07, 0.3, 0.17), K, 0.04)
        body.tube([(s * 0.1, 0.35, 0.18), (s * 0.12, 0.33, 0.36)], [0.03, 0.03], "8a8a94", 0.02)
    body.paint = [spots(W, [(s * 0.3, y, z) for s in (1, -1) for y in (0.4, 0.52, 0.64) for z in (-0.12, 0.02)], [0.05] * 12)]
    head = Part("head", (0, 0.82, 0), res=110, tris=3200)
    head.ball((0, 0.98, 0.03), (0.22, 0.21, 0.23), W, 0.08).ball((0, 1.08, -0.04), (0.2, 0.15, 0.21), R, 0.05)
    head.spike((0, 0.96, 0.22), (0, 0.95, 0.62), 0.075, "5a5a66", 12)
    for s in (1, -1):
        head.eye((s * 0.13, 1.03, 0.17), 0.07, (s * 0.55, 0.05, 0.8), None)
    return [body, head]


def bear():
    """Fast asleep on his tummy, 6 m long and 3 m high, chin on his paws."""
    A, B, D = "7a4a28", "d9a468", "2a1a16"
    body = Part("body", res=130, tris=6000)
    body.ball((0, 1.35, -1.4), (1.55, 1.42, 1.85), A, 0.6).ball((0, 1.25, 0.2), (1.35, 1.15, 1.2), A, 0.6)
    for s in (1, -1):
        body.ball((s * 1.35, 0.55, -2.2), (0.62, 0.56, 1.0), A, 0.3).ball((s * 1.55, 0.4, -3.0), (0.42, 0.42, 0.34), B, 0.12)
        body.tube([(s * 1.15, 0.9, 0.5), (s * 1.35, 0.45, 1.3), (s * 0.72, 0.36, 2.15)], [0.52, 0.42, 0.38], A, 0.3)
        for q in (-0.2, 0.0, 0.2):
            body.ball((s * 0.62 + q, 0.3, 2.5), (0.13, 0.13, 0.14), B, 0.06)
    body.ball((0, 1.7, -3.2), 0.32, A, 0.15)
    head = Part("head", (0, 1.2, 1.0), res=130, tris=5600)
    head.ball((0, 1.42, 1.75), (0.98, 0.86, 0.9), A, 0.35).ball((0, 1.12, 2.48), (0.52, 0.42, 0.46), B, 0.25)
    head.ball((0, 1.38, 2.92), (0.22, 0.16, 0.12), D, 0.04)
    for s in (1, -1):
        head.ball((s * 0.76, 2.16, 1.55), (0.32, 0.34, 0.18), A, 0.1).ball((s * 0.76, 2.15, 1.7), (0.19, 0.21, 0.09), B, 0.04)
    head.paint = [spots("ff9f8a", [(0.72, 1.18, 2.3), (-0.72, 1.18, 2.3)], [0.2, 0.2])]
    smile(head, [(0.34, 0.98, 2.78), (0.18, 0.88, 2.88), (0.0, 0.87, 2.9)], 0.035, "4a2018")
    lids = Part("lids", (0, 1.6, 2.4), res=80, tris=900, parent="head")
    eyes = Part("eyes", (0, 1.6, 2.4), res=40, tris=300, parent="head")
    for s in (1, -1):
        lids.tube([(s * 0.22, 1.7, 2.62), (s * 0.4, 1.58, 2.62), (s * 0.6, 1.68, 2.47)], [0.06] * 3, D, 0.02)
        eyes.ball((s * 0.38, 1.72, 2.3), 0.12, A, 0.02)
        eyes.eye((s * 0.38, 1.74, 2.47), 0.22, (s * 0.25, 0.05, 0.95), A)
    return [body, head, lids, eyes]


ALL = {f.__name__: f for f in (deer, fox, squirrel, badger, beaver, woodpecker, bear)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            soft.write(name, make(), OUT)
