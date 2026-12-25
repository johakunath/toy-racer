"""The animals of the zoo in Spielzeugstadt: elephant, giraffe, zebra, penguin, monkey, crocodile and
flamingo. Built like the dinosaurs (soft shapes that melt together): see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_zoo_toys.py [--only elephant]

Writes assets/models/zoo/<name>.glb. Metres, feet at y = 0, looking along +Z. "head" is a node of
its own; TownQuartersLife turns it after the karts. The elephant's "trunk", the penguin's and the
monkey's "arms" and the crocodile's "jaw" are nodes too.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, back_spots, belly, rgb, smile, spots, v
from make_farm_toys import legs
from make_forest_toys import facing, tip

OUT = os.path.join(soft.ROOT, "assets", "models", "zoo")


def stripes(color, period, width, phase=0.0, lean=0.0, low=0.0):
    """Zebra stripes across the body, fading out toward the belly."""
    c = rgb(color)

    def f(p, n, cols):
        u = p[:, 2] + lean * p[:, 1] + 0.12 * np.sin(p[:, 1] * 3.1 + phase)
        d = np.abs(((u + phase) / period) % 1.0 - 0.5) * 2.0
        w = np.clip((width - d) / 0.12 + 0.5, 0, 1) * np.clip((p[:, 1] - low) / 0.25, 0, 1)
        return cols * (1 - w[:, None]) + c * w[:, None]
    return f


def rings(color, period, width, low, high):
    """Rings round a leg or a tail."""
    c = rgb(color)

    def f(p, n, cols):
        d = np.abs((p[:, 1] / period) % 1.0 - 0.5) * 2.0
        w = np.clip((width - d) / 0.15 + 0.5, 0, 1) * ((p[:, 1] > low) & (p[:, 1] < high))
        return cols * (1 - w[:, None]) + c * w[:, None]
    return f


def elephant():
    """4 m tall, blue-grey, big pink ears."""
    A, P, W = "8fa6c4", "f3a7b8", "fffaf0"
    body = Part("body", res=125, tris=5400)
    body.ball((0, 2.0, -0.5), (1.3, 1.22, 1.6), A, 0.5).ball((0, 2.1, 0.5), (1.1, 1.05, 1.0), A, 0.5)
    legs(body, [(0.72, 0.75), (-0.72, 0.75), (0.75, -1.35), (-0.75, -1.35)], 1.3, 0.44, A, A, 0.3)
    for x, z in ((0.72, 0.75), (-0.72, 0.75), (0.75, -1.35), (-0.75, -1.35)):
        for q in (-0.2, 0.0, 0.2):
            body.ball((x + q, 0.12, z + 0.42), (0.1, 0.1, 0.07), W, 0.02)
    body.tube([(0, 2.4, -2.0), (0, 1.9, -2.3), (0, 1.4, -2.25)], [0.1, 0.07, 0.06], A, 0.1).ball((0, 1.3, -2.25), (0.12, 0.2, 0.12), "4c5a78", 0.05)
    body.paint = [belly("b9c8dc", -0.3, 0.5)]
    head = Part("head", (0, 2.6, 1.0), res=130, tris=6000)
    head.ball((0, 2.95, 1.5), (0.88, 0.9, 0.85), A, 0.35).ball((0, 3.4, 1.4), (0.6, 0.45, 0.55), A, 0.3)
    for s in (1, -1):
        head.ball((s * 1.25, 2.9, 1.15), (0.78, 0.98, 0.14), A, 0.12, (0, s * 28, s * -8))
        head.ball((s * 1.28, 2.87, 1.26), (0.55, 0.74, 0.1), P, 0.04, (0, s * 28, s * -8))
        head.eye((s * 0.4, 3.12, 2.18), 0.2, (s * 0.3, 0.08, 0.95), None)
        head.tube([(s * 0.42, 2.5, 2.05), (s * 0.5, 2.25, 2.5), (s * 0.48, 2.35, 2.8)], [0.13, 0.11, 0.05], W, 0.03)
    head.paint = [spots("ff9f8a", [(0.62, 2.72, 2.1), (-0.62, 2.72, 2.1)], [0.2, 0.2])]
    trunk = Part("trunk", (0, 2.75, 2.2), res=110, tris=2600, parent="head")
    trunk.tube([(0, 2.85, 2.1), (0, 2.35, 2.65), (0, 1.7, 2.8), (0, 1.25, 2.95), (0, 1.2, 3.35)], [0.42, 0.33, 0.27, 0.22, 0.2], A, 0.12)
    trunk.ball((0, 1.2, 3.5), (0.13, 0.13, 0.06), P, 0.03)
    return [body, head, trunk]


def giraffe():
    """7 m tall."""
    A, B, D = "f6c445", "b5651d", "6b3a16"
    body = Part("body", res=140, tris=7000)
    body.ball((0, 2.9, -0.4), (0.8, 0.82, 1.3), A, 0.4).ball((0, 3.05, 0.5), (0.72, 0.8, 0.7), A, 0.4)
    legs(body, [(0.42, 0.65), (-0.42, 0.65), (0.42, -1.15), (-0.42, -1.15)], 2.4, 0.17, A, D, 0.25)
    body.tube([(0, 3.2, 0.7), (0, 4.4, 1.25), (0, 5.75, 1.6)], [0.52, 0.36, 0.29], A, 0.4)
    body.tube([(0, 3.7, 0.35), (0, 4.6, 0.95), (0, 5.8, 1.3)], [0.09, 0.1, 0.08], D, 0.05)
    body.tube([(0, 3.2, -1.6), (0, 2.6, -1.9), (0, 2.0, -1.85)], [0.09, 0.06, 0.05], A, 0.1).ball((0, 1.85, -1.85), (0.12, 0.24, 0.12), D, 0.05)
    body.paint = [back_spots(B, 9, 46, ((-0.9, 2.2, -1.7), (0.9, 3.8, 1.1)), (0.2, 0.3), -0.4),
                  spots(B, [(s * 0.32, y, 0.9 + (y - 3.4) * 0.33 + 0.1) for s in (1, -1) for y in (3.8, 4.35, 4.9, 5.4)], [0.2, 0.19, 0.17, 0.15] * 2),
                  spots(B, [(0, y, 1.05 + (y - 3.4) * 0.33 + 0.28) for y in (4.05, 4.6, 5.15)], [0.17, 0.16, 0.14])]
    head = Part("head", (0, 5.8, 1.55), res=130, tris=5200)
    head.ball((0, 6.1, 1.75), (0.42, 0.42, 0.46), A, 0.2).ball((0, 5.92, 2.3), (0.3, 0.26, 0.42), "f9dc9a", 0.25)
    for s in (1, -1):
        head.tube([(s * 0.16, 6.42, 1.65), (s * 0.2, 6.82, 1.6)], [0.06, 0.06], A, 0.04).ball((s * 0.2, 6.92, 1.6), 0.12, D, 0.04)
        head.tube([(s * 0.35, 6.25, 1.6), (s * 0.8, 6.35, 1.5)], [0.13, 0.06], A, 0.08)
        head.eye((s * 0.27, 6.24, 2.08), 0.16, (s * 0.45, 0.08, 0.9), None)
        head.ball((s * 0.11, 5.99, 2.7), (0.045, 0.05, 0.03), D, 0.01)
    head.paint = [spots("ff9f8a", [(0.3, 5.98, 2.12), (-0.3, 5.98, 2.12)], [0.1, 0.1])]
    smile(head, [(0.19, 5.84, 2.6), (0.1, 5.78, 2.69), (0.0, 5.77, 2.72)], 0.025, "7a3a18")
    return [body, head]


def zebra():
    """2.9 m tall."""
    W, K = "fffdf6", "26262e"
    body = Part("body", res=140, tris=6200)
    body.ball((0, 1.55, -0.3), (0.66, 0.66, 1.1), W, 0.35).ball((0, 1.62, 0.45), (0.6, 0.62, 0.6), W, 0.35)
    legs(body, [(0.36, 0.55), (-0.36, 0.55), (0.36, -0.95), (-0.36, -0.95)], 1.2, 0.16, W, K, 0.2)
    body.tube([(0, 1.75, 0.6), (0, 2.25, 0.95)], [0.42, 0.33], W, 0.3)
    body.tube([(0, 1.9, -1.35), (0, 1.5, -1.6), (0, 1.0, -1.6)], [0.08, 0.07, 0.12], K, 0.06)
    body.tube([(0, 2.05, 0.32), (0, 2.45, 0.62), (0, 2.75, 0.75)], [0.1, 0.12, 0.1], K, 0.03)
    body.paint = [stripes(K, 0.42, 0.42, 0.1, 0.25, 0.85), rings(K, 0.26, 0.42, 0.3, 1.05)]
    head = Part("head", (0, 2.25, 0.9), res=125, tris=5000)
    head.ball((0, 2.48, 1.1), (0.4, 0.4, 0.42), W, 0.22).ball((0, 2.3, 1.55), (0.27, 0.25, 0.32), K, 0.14)
    head.tube([(0, 2.75, 0.72), (0, 2.96, 0.95), (0, 2.9, 1.2)], [0.1, 0.12, 0.07], K, 0.03)
    for s in (1, -1):
        head.ball((s * 0.28, 2.92, 0.95), (0.1, 0.2, 0.07), W, 0.05)
        head.eye((s * 0.25, 2.58, 1.42), 0.15, (s * 0.42, 0.08, 0.9), None)
    head.paint = [stripes(K, 0.3, 0.3, 0.05, 0.6, 2.2)]
    return [body, head]


def penguin():
    """1.5 m tall, with a scarf."""
    K, W, O = "2b3350", "fffdf6", "ff9d1e"
    body = Part("body", res=115, tris=4200)
    body.ball((0, 0.62, 0), (0.46, 0.6, 0.42), K, 0.15)
    for s in (1, -1):
        body.ball((s * 0.2, 0.06, 0.2), (0.17, 0.07, 0.27), O, 0.04)
    body.tube([(0, 0.25, -0.35), (0, 0.16, -0.58)], [0.14, 0.05], K, 0.06)
    body.tube([(0.3, 1.02, 0.0), (0, 1.0, 0.31), (-0.3, 1.02, 0.0), (0, 1.06, -0.3), (0.3, 1.02, 0.0)], [0.085] * 5, "e3241b", 0.03)
    body.tube([(0.16, 0.98, 0.3), (0.2, 0.7, 0.42)], [0.08, 0.1], "e3241b", 0.03)
    body.paint = [facing(W, (0, 0.55, 0.35), (0, 0, 1), 0.08, 0.3)]
    head = Part("head", (0, 1.05, 0), res=115, tris=3800)
    head.ball((0, 1.3, 0.02), (0.37, 0.34, 0.35), K, 0.1)
    head.spike((0, 1.26, 0.3), (0, 1.23, 0.56), 0.11, O, 14)
    for s in (1, -1):
        head.eye((s * 0.15, 1.37, 0.3), 0.1, (s * 0.25, 0.06, 0.95), None)
    head.paint = [spots(W, [(0.15, 1.33, 0.32), (-0.15, 1.33, 0.32), (0, 1.2, 0.34)], [0.17, 0.17, 0.17]),
                  spots("ff9f8a", [(0.25, 1.2, 0.26), (-0.25, 1.2, 0.26)], [0.06, 0.06])]
    out = [body, head]
    for s, name in ((1, "arm_l"), (-1, "arm_r")):
        arm = Part(name, (s * 0.4, 0.92, 0), res=80, tris=900)
        arm.tube([(s * 0.4, 0.92, 0), (s * 0.56, 0.66, 0.02), (s * 0.62, 0.42, 0.05)], [0.09, 0.12, 0.05], K, 0.05)
        out.append(arm)
    return out


def monkey():
    """1.7 m, hangs from a rope by both hands (they are at y = 2.5) and swings its legs."""
    A, B = "8a5230", "f0c493"
    body = Part("body", res=120, tris=5000)
    body.ball((0, 0.95, 0), (0.36, 0.42, 0.32), A, 0.15)
    for s in (1, -1):
        body.tube([(s * 0.25, 1.2, 0), (s * 0.5, 1.75, 0), (s * 0.34, 2.42, 0)], [0.11, 0.1, 0.09], A, 0.08).ball((s * 0.34, 2.5, 0), 0.14, B, 0.05)
        body.tube([(s * 0.18, 0.68, 0.05), (s * 0.28, 0.4, 0.28), (s * 0.22, 0.1, 0.18)], [0.13, 0.11, 0.09], A, 0.08).ball((s * 0.22, 0.05, 0.26), (0.11, 0.08, 0.18), B, 0.05)
    body.tube([(0, 0.75, -0.28), (0.1, 0.45, -0.6), (0.35, 0.6, -0.85), (0.35, 0.95, -0.8), (0.12, 0.98, -0.75)], [0.07, 0.065, 0.06, 0.055, 0.045], A, 0.05)
    body.paint = [facing(B, (0, 0.92, 0.25), (0, 0, 1), 0.08, 0.2)]
    head = Part("head", (0, 1.35, 0.02), res=125, tris=4800)
    head.ball((0, 1.62, 0.05), (0.38, 0.36, 0.35), A, 0.12).ball((0, 1.5, 0.3), (0.26, 0.19, 0.16), B, 0.1)
    head.ball((0, 1.58, 0.46), (0.05, 0.035, 0.03), "4a2418", 0.01)
    for s in (1, -1):
        head.ball((s * 0.43, 1.64, 0.02), (0.15, 0.17, 0.07), A, 0.05).ball((s * 0.44, 1.64, 0.07), (0.09, 0.11, 0.04), B, 0.02)
        head.eye((s * 0.14, 1.72, 0.32), 0.1, (s * 0.2, 0.06, 0.95), None)
    head.paint = [spots(B, [(0.14, 1.72, 0.34), (-0.14, 1.72, 0.34)], [0.15, 0.15])]
    smile(head, [(0.15, 1.47, 0.42), (0.08, 1.4, 0.46), (0.0, 1.385, 0.47)], 0.02, "7a2a18")
    return [body, head]


def crocodile():
    """4.4 m long, lies in the water with the jaw open."""
    A, B, W = "4aa33c", "cfe88a", "fffdf6"
    body = Part("body", res=140, tris=6400)
    body.ball((0, 0.5, 0), (0.62, 0.42, 1.0), A, 0.3)
    body.tube([(0, 0.5, -0.7), (0.05, 0.42, -1.6), (0.35, 0.34, -2.4), (0.85, 0.3, -2.9)], [0.46, 0.33, 0.2, 0.07], A, 0.25)
    for s in (1, -1):
        for z in (0.5, -0.6):
            body.tube([(s * 0.5, 0.42, z), (s * 0.82, 0.2, z + 0.1), (s * 0.9, 0.08, z + 0.32)], [0.19, 0.15, 0.13], A, 0.1)
    for k in range(9):
        z = 0.7 - k * 0.34
        body.spike((0.02 * k, 0.84 - 0.045 * k if z > -1 else 0.72 - 0.05 * (k - 2), z), (0.02 * k, 1.12 - 0.06 * k, z - 0.12), 0.13, "2f7d2a", 8)
    body.paint = [belly(B, -0.2, 0.4)]
    head = Part("head", (0, 0.55, 0.85), res=130, tris=5200)
    head.ball((0, 0.72, 1.2), (0.5, 0.32, 0.5), A, 0.2).tube([(0, 0.76, 1.4), (0, 0.82, 2.3)], [0.36, 0.27], A, 0.2)
    for s in (1, -1):
        head.ball((s * 0.27, 1.02, 1.2), 0.2, A, 0.1)
        head.eye((s * 0.28, 1.08, 1.33), 0.16, (s * 0.2, 0.25, 0.95), None)
        head.ball((s * 0.12, 1.06, 2.42), (0.07, 0.06, 0.07), A, 0.04)
        for k in range(5):
            head.spike((s * (0.3 - 0.018 * k), 0.62, 1.6 + 0.2 * k), (s * (0.3 - 0.018 * k), 0.42, 1.6 + 0.2 * k), 0.065, W, 8)
    jaw = Part("jaw", (0, 0.5, 1.15), res=110, tris=2600, parent="head")
    jaw.tube([(0, 0.42, 1.1), (0, 0.36, 2.25)], [0.32, 0.24], A, 0.15)
    jaw.ball((0, 0.56, 1.7), (0.2, 0.07, 0.5), "ff7f8f", 0.05)
    for s in (1, -1):
        for k in range(4):
            jaw.spike((s * 0.24, 0.52, 1.7 + 0.2 * k), (s * 0.25, 0.7, 1.7 + 0.2 * k), 0.055, W, 8)
    jaw.paint = [belly(B, 0.0, 0.4)]
    return [body, head, jaw]


def flamingo():
    """2.6 m tall, on one leg."""
    A, D = "ff7fa6", "e2447c"
    body = Part("body", res=125, tris=4400)
    body.ball((0, 1.45, -0.05), (0.36, 0.36, 0.55), A, 0.15).spike((0, 1.5, -0.45), (0, 1.62, -0.95), 0.22, D, 12)
    body.tube([(0.02, 1.15, 0), (0.02, 0.62, 0.03), (0.02, 0.06, 0)], [0.05, 0.055, 0.045], D, 0.04).ball((0.02, 0.05, 0.1), (0.14, 0.04, 0.18), D, 0.03)
    body.tube([(-0.1, 1.15, 0), (-0.14, 0.78, 0.2), (-0.05, 0.72, -0.2)], [0.05, 0.05, 0.04], D, 0.04)
    for s in (1, -1):
        body.ball((s * 0.32, 1.5, -0.12), (0.1, 0.25, 0.45), D, 0.05, (-10, 0, 0))
    body.tube([(0, 1.55, 0.35), (0, 1.75, 0.68), (0, 2.1, 0.5), (0, 2.35, 0.45)], [0.17, 0.12, 0.1, 0.1], A, 0.12)
    head = Part("head", (0, 2.3, 0.45), res=110, tris=2800)
    head.ball((0, 2.5, 0.5), (0.2, 0.2, 0.23), A, 0.08).tube([(0, 2.48, 0.66), (0, 2.44, 0.86), (0, 2.28, 0.96)], [0.1, 0.09, 0.05], "fff1dc", 0.05)
    head.ball((0, 2.27, 0.96), (0.055, 0.07, 0.055), "26262e", 0.03)
    for s in (1, -1):
        head.eye((s * 0.13, 2.56, 0.62), 0.07, (s * 0.6, 0.06, 0.8), None)
    return [body, head]


ALL = {f.__name__: f for f in (elephant, giraffe, zebra, penguin, monkey, crocodile, flamingo)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            soft.write(name, make(), OUT)
