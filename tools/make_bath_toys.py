"""The bath toys of the track Piratenbad: rubber duck, shark, octopus, whale, parrot. Built like the
dinosaurs (soft shapes that melt together): see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_bath_toys.py [--only duck]

Writes assets/models/bath/<name>.glb. Metres, looking along +Z. Swimmers have their water line at y = 0.
BathLife moves the parts.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, back_spots, belly, rgb, smile, spots, v

OUT = os.path.join(soft.ROOT, "assets", "models", "bath")


def duck():
    """The classic, 3.4 m long, with a turned-up tail."""
    A, B = "ffcf1a", "ff7a1a"
    body = Part("body", res=120, tris=9000)
    body.ball((0, 0.55, 0), (1.35, 1.05, 1.75), A, 0.4).ball((0, 0.75, 0.55), (1.12, 0.95, 1.05), A, 0.6)
    body.tube([(0, 0.8, -1.2), (0, 1.25, -1.75), (0, 1.75, -2.05)], [0.72, 0.42, 0.12], A, 0.5)
    body.ball((0, 2.25, 0.85), (0.98, 0.95, 0.98), A, 0.5)
    for s in (1, -1):
        body.ball((s * 1.22, 0.95, -0.25), (0.3, 0.55, 1.05), "f7b90c", 0.1, (-14, s * -8, s * -8))
        body.eye((s * 0.42, 2.5, 1.62), 0.235, (s * 0.32, 0.12, 0.92))
    body.ball((0, 2.12, 1.82), (0.52, 0.2, 0.55), B, 0.08).ball((0, 1.96, 1.72), (0.4, 0.13, 0.42), "e8590c", 0.05)
    body.spike((0, 3.1, 0.75), (0, 3.55, 0.45), 0.14, A, bend=(0, 0, -0.1))
    body.paint = [spots("ff9d6a", [(0.72, 2.1, 1.52), (-0.72, 2.1, 1.52)], [0.2, 0.2])]
    return [body]


def shark():
    """A cheerful shark, 8 m long; the tail swings."""
    A, B = "3f8fc4", "eef7fb"
    body = Part("body", res=140, tris=12000)
    body.tube([(0, 0.1, 3.3), (0, 0.15, 2.0), (0, 0.15, 0.2), (0, 0.15, -1.6)], [1.0, 1.55, 1.6, 1.05], A, 0.6)
    body.ball((0, 0.35, 3.7), (0.95, 0.72, 1.15), A, 0.6)
    body.tube([(0, 1.3, 0.5), (0, 2.4, -0.3), (0, 3.1, -0.95)], [0.62, 0.36, 0.14], A, 0.4)
    for s in (1, -1):
        body.tube([(s * 1.2, -0.1, 0.9), (s * 2.3, -0.35, 0.1), (s * 3.0, -0.5, -0.7)], [0.55, 0.34, 0.14], A, 0.35)
        body.eye((s * 0.92, 0.95, 3.35), 0.36, (s * 0.8, 0.2, 0.6), A)
        for k in range(3):
            body.extra.append(soft.Part("g", res=24, tris=160).tube([(s * 1.52, 0.75, 1.3 - k * 0.38), (s * 1.66, 0.25, 1.2 - k * 0.38), (s * 1.6, -0.2, 1.3 - k * 0.38)], [0.05, 0.06, 0.05], "1f5f8c", 0.05).mesh()[0][:3] + (lambda p, n: np.tile(rgb("1f5f8c"), (len(p), 1)),))
    body.cut((0, -0.28, 4.2), (0.78, 0.26, 0.85), "b8424c", 0.08)
    for k in range(-3, 4):
        x = k * 0.2
        z = 4.72 - 0.35 * abs(x) ** 1.6 * 2.0
        body.spike((x, 0.02, z), (x, -0.2, z), 0.1, "ffffff", 8)
    body.paint = [belly(B, 0.0, 0.35, lambda p: (p[:, 1] < 0.7).astype(float)), spots("ff9fa8", [(1.12, 0.3, 3.75), (-1.12, 0.3, 3.75)], [0.27, 0.27])]
    tail = Part("tail", (0, 0.15, -1.6), res=80, tris=2500)
    tail.tube([(0, 0.15, -1.4), (0, 0.2, -2.7), (0, 0.3, -3.6)], [1.06, 0.62, 0.34], A, 0.5)
    tail.tube([(0, 0.3, -3.5), (0, 1.3, -4.3), (0, 2.1, -4.7)], [0.36, 0.28, 0.1], A, 0.3)
    tail.tube([(0, 0.3, -3.5), (0, -0.5, -4.1), (0, -1.0, -4.3)], [0.36, 0.25, 0.1], A, 0.3)
    tail.paint = [belly(B, -0.1, 0.35, lambda p: ((p[:, 1] < 0.4) & (p[:, 2] > -2.9)).astype(float))]
    return [body, tail]


def octopus():
    """A pink octopus, 4 m of head over the water; every arm is a part of its own."""
    A, B, S = "ff5f8f", "ffc4d4", "e03a70"
    body = Part("body", res=120, tris=9000)
    body.ball((0, 2.6, 0), (2.05, 2.2, 1.95), A, 0.6).ball((0, 0.7, 0.15), (1.7, 1.1, 1.6), A, 0.9)
    for s in (1, -1):
        body.eye((s * 0.68, 2.35, 1.72), 0.46, (s * 0.2, 0.08, 1))
        body.ball((s * 0.68, 2.98, 1.55), (0.46, 0.15, 0.3), S, 0.1, (0, 0, s * -10))
    body.paint = [back_spots(S, 4, 12, ((-2, 2.6, -2), (2, 5, 1.0)), (0.22, 0.46), -0.2), spots("ff9f9f", [(1.18, 1.72, 1.55), (-1.18, 1.72, 1.55)], [0.32, 0.32])]
    smile(body, [(0.62, 1.62, 1.72), (0.4, 1.42, 1.79), (0.0, 1.34, 1.83)], 0.06, "7a1f42")
    parts = [body]
    for k in range(6):
        a = np.radians([58, 108, 156, -156, -108, -58][k])
        d = v(np.sin(a), 0, np.cos(a))
        side = v(d[2], 0, -d[0]) * (1 if k < 3 else -1)
        at = lambda out, y, turn: tuple(d * out + side * turn + v(0, y, 0))
        arm = Part("arm%d" % k, at(1.2, 0.2, 0), res=80, tris=2000)
        arm.tube([at(1.0, 0.4, 0), at(2.3, -0.1, 0.1), at(3.2, 0.9, 0.3), at(3.5, 2.2, 0.2), at(3.0, 2.95, -0.3), at(2.6, 2.6, -0.5)], [0.72, 0.56, 0.45, 0.33, 0.24, 0.16], A, 0.25)
        inner = [at(2.75, 0.95, 0.3), at(3.02, 1.5, 0.28), at(3.1, 2.05, 0.2), at(2.95, 2.5, 0.0)]
        arm.paint = [spots(B, inner, [0.26, 0.23, 0.2, 0.16])]
        parts.append(arm)
    return parts


def whale():
    """A round blue whale, 7 m long; its spout is made in the game."""
    A, B = "3a6fd8", "e9f3ff"
    body = Part("body", res=130, tris=10000)
    body.ball((0, 0.7, 0.6), (2.6, 2.05, 3.1), A, 0.8).ball((0, 0.6, -1.8), (1.6, 1.3, 1.9), A, 1.0)
    body.ball((0, 2.7, 0.3), (0.42, 0.22, 0.42), "2a55ac", 0.2)
    for s in (1, -1):
        body.tube([(s * 2.2, 0.0, 0.8), (s * 3.2, -0.2, 0.2), (s * 3.9, 0.1, -0.5)], [0.6, 0.5, 0.2], A, 0.35)
        body.eye((s * 1.72, 1.35, 2.55), 0.36, (s * 0.65, 0.12, 0.75), A)
    body.paint = [belly(B, 0.05, 0.12), spots("ff9fb0", [(2.05, 0.75, 2.35), (-2.05, 0.75, 2.35)], [0.34, 0.34])]
    smile(body, [(1.75, 0.95, 2.75), (1.1, 0.62, 3.4), (0.0, 0.52, 3.72)], 0.07, "1a3a80")
    tail = Part("tail", (0, 0.7, -2.8), res=80, tris=2500)
    tail.tube([(0, 0.65, -2.6), (0, 1.1, -4.0), (0, 2.0, -4.8)], [1.05, 0.55, 0.32], A, 0.5)
    for s in (1, -1):
        tail.tube([(0, 2.0, -4.8), (s * 0.9, 2.5, -5.1), (s * 1.6, 2.5, -5.0)], [0.34, 0.42, 0.14], A, 0.3)
    return [body, tail]


def parrot():
    """The captain's parrot, 2.6 m from beak to tail."""
    A, B, G, Y = "e8302a", "2f7be8", "22b356", "ffc81e"
    body = Part("body", res=110, tris=7000)
    body.ball((0, 0, 0), (0.62, 0.72, 0.85), A, 0.4).ball((0, 0.62, 0.62), (0.52, 0.52, 0.52), A, 0.4)
    body.tube([(0, -0.1, -0.7), (0, -0.25, -1.4), (0, -0.35, -2.1)], [0.4, 0.28, 0.1], B, 0.25)
    body.tube([(0, 0.62, 1.05), (0, 0.6, 1.38), (0, 0.32, 1.48)], [0.24, 0.2, 0.05], Y, 0.08)
    for s in (1, -1):
        body.ball((s * 0.3, 0.7, 0.9), (0.22, 0.26, 0.2), "fff6e8", 0.05)
        body.eye((s * 0.36, 0.74, 1.0), 0.13, (s * 0.7, 0.1, 0.7))
    body.paint = [belly(Y, -0.35, 0.3)]
    parts = [body]
    for s, name in ((1, "wing_l"), (-1, "wing_r")):
        w = Part(name, (s * 0.5, 0.2, 0.1), res=70, tris=1600)
        w.ball((s * 0.85, 0.2, 0.05), (0.6, 0.12, 0.55), A, 0.1).ball((s * 1.4, 0.2, -0.1), (0.6, 0.1, 0.5), Y, 0.1).ball((s * 1.95, 0.2, -0.3), (0.6, 0.08, 0.42), B, 0.1).ball((s * 1.2, 0.18, -0.45), (0.8, 0.07, 0.35), G, 0.1)
        parts.append(w)
    return parts


ALL = {f.__name__: f for f in (duck, shark, octopus, whale, parrot)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            soft.write(name, make(), OUT)
