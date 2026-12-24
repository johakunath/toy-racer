"""Build what the dinosaurs' Einsatz evening needs: the climbing tower with its broken ladder and the
paddling pool (the brachiosaurus as a slide), three kinds of flowers (the triceratops on the rails),
the cushion for the egg on the ambulance's roof and the speed bumps.

    blender -b --python tools/blender/build_dino_toys.py -- --out assets/models/rescue [--only pool]

Game coordinates as in build_open_karts.py, whose helpers it uses: x to the side, y up, z to the
front, metres.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_open_karts as k  # noqa: E402
from build_open_karts import (args, ball, box, cyl, join, lathe, loops, tube, turn)  # noqa: E402
from mathutils import Vector  # noqa: E402

k.COLOURS.update({
    "beam": ("c98a4b", 0.7, 0.0), "beam2": ("a86c36", 0.7, 0.0), "plank": ("e0b071", 0.7, 0.0), "plank2": ("d19d5c", 0.7, 0.0),
    "rope": ("f0dfb4", 0.9, 0.0), "roof": ("35a0e8", 0.5, 0.0), "roof2": ("fbfbf4", 0.5, 0.0), "bolt": ("8f99a8", 0.35, 0.3),
    "ring1": ("ff4f5e", 0.18, 0.0), "ring2": ("ffd02e", 0.18, 0.0), "ring3": ("2f8fe8", 0.18, 0.0), "floor": ("7fd4f5", 0.3, 0.0),
    "stem": ("3f9a34", 0.7, 0.0), "leaf": ("57b63d", 0.65, 0.0), "poppy": ("f1261d", 0.45, 0.0), "poppy2": ("c4140f", 0.5, 0.0),
    "sunny": ("ffc40a", 0.5, 0.0), "sunny2": ("ff9a05", 0.5, 0.0), "seeds": ("5b3216", 0.9, 0.0), "azure": ("2f6df2", 0.45, 0.0),
    "azure2": ("77b0ff", 0.45, 0.0), "eye": ("fff3a8", 0.6, 0.0), "ink": ("23263a", 0.35, 0.0), "cheek": ("ff9b8a", 0.6, 0.0),
    "velvet": ("c71f3d", 0.85, 0.0), "gold": ("ffc83a", 0.3, 0.2), "straw": ("eac561", 0.9, 0.0), "straw2": ("d3a540", 0.9, 0.0),
    "bumpy": ("ffc414", 0.45, 0.0), "bumpk": ("2b2f3c", 0.5, 0.0), "flag1": ("ff4f5e", 0.7, 0.0), "flag2": ("ffd02e", 0.7, 0.0), "flag3": ("49b84a", 0.7, 0.0),
})
UP = (0, 1, 0)
F = (0, 0, 1)
R = (1, 0, 0)
TOP = 8.2          # of the tower's deck: NeckJob.DECK


def tower():
    """A long climbing tower: a deck 11.6 m wide where everybody waits, a striped awning behind them, and
    a ladder that broke in two."""
    w, d = 5.8, 1.7
    for x in (-5.4, -1.8, 1.8, 5.4):
        for z in (-1.4, 1.4):
            cyl((x, -0.3, z), (x, TOP - 0.1, z), 0.24, "beam", bevel=0.03)
            lathe((x, 0, z), UP, [(0, 0.42), (0.18, 0.42), (0.3, 0.26)], "bolt", 24)
    for q, x in enumerate((-5.4, -1.8, 1.8)):    # crossed braces
        for z in (-1.4, 1.4):
            a, b = (1.0, TOP - 1.2) if q % 2 else (TOP - 1.2, 1.0)
            cyl((x, a, z), (x + 3.6, b, z), 0.12, "beam2", bevel=0.01)
    for z in (-1.4, 1.4):
        box((0, TOP - 0.28, z), (2 * w + 0.4, 0.34, 0.34), "beam", 0.06)
    n = 24
    for q in range(n):
        x = -w + (q + 0.5) * 2 * w / n
        box((x, TOP - 0.06, 0), (2 * w / n - 0.05, 0.14, 2 * d + 0.3), "plank" if q % 2 else "plank2", 0.03)
    # The rail behind, with a rope, and at both ends.
    posts = [(-w + 0.1 + q * (2 * w - 0.2) / 6, -d) for q in range(7)] + [(-w + 0.1, 0.0), (w - 0.1, 0.0), (-w + 0.1, d), (w - 0.1, d)]
    for x, z in posts:
        cyl((x, TOP, z), (x, TOP + 1.35, z), 0.10, "beam", bevel=0.02)
        ball((x, TOP + 1.42, z), 0.16, "ring1", 18)
    for y in (0.6, 1.2):
        for a, b in zip(posts[:6], posts[1:7]):
            m = ((a[0] + b[0]) / 2, TOP + y - 0.13, -d)
            tube([(a[0], TOP + y, -d), m, (b[0], TOP + y, -d)], 0.045, "rope", 8, 6)
        for s in (-1, 1):
            x = s * (w - 0.1)
            tube([(x, TOP + y, -d), (x, TOP + y - 0.1, -d / 2), (x, TOP + y, 0), (x, TOP + y - 0.1, d / 2), (x, TOP + y, d)], 0.045, "rope", 8, 5)
    # The awning on four tall poles, striped, with a scalloped edge.
    for x in (-5.5, 5.5):
        cyl((x, TOP, -1.62), (x, TOP + 4.5, -1.62), 0.10, "beam", bevel=0.02)
        cyl((x, TOP, 0.9), (x, TOP + 3.9, 0.9), 0.10, "beam", bevel=0.02)
    m = 12
    for q in range(m):
        x = -5.9 + (q + 0.5) * 11.8 / m
        c = "roof" if q % 2 else "roof2"
        box((x, TOP + 4.22, -0.35), (11.8 / m, 0.09, 3.0), c, 0.02, turn(rx=13))
        lathe((x, TOP + 3.84, 1.10), F, [(0, 0.49), (0.05, 0.49)], c, 28)
    # Bunting under the deck.
    for q in range(13):
        x = -5.4 + q * 0.9
        y = TOP - 0.62 - 0.10 * math.sin(math.pi * (q % 4) / 4)
        loops([[Vector((x - 0.3, y, 1.66)), Vector((x + 0.3, y, 1.66)), Vector((x, y - 0.62, 1.66))],
               [Vector((x - 0.3, y, 1.60)), Vector((x + 0.3, y, 1.60)), Vector((x, y - 0.62, 1.60))]], ("flag1", "flag2", "flag3")[q % 3])
    tube([(-5.8, TOP - 0.5, 1.63), (-3.6, TOP - 0.62, 1.63), (-1.8, TOP - 0.55, 1.63), (0, TOP - 0.62, 1.63), (1.8, TOP - 0.55, 1.63), (3.6, TOP - 0.62, 1.63), (5.8, TOP - 0.5, 1.63)], 0.04, "rope", 8, 8)
    # The ladder: a stump up there, the rest leans below with broken ends.
    for s in (-1, 1):
        cyl((5.4 + 0.5 + s * 0.0, TOP - 0.05, s * 0.42), (6.25, TOP - 1.7 - 0.2 * s, s * 0.42), 0.09, "ring2", bevel=0.0)
        cyl((8.6, 0.05, s * 0.42 + 0.2), (7.15 + 0.1 * s, 2.9 + 0.35 * s, s * 0.42 + 0.2), 0.09, "ring2", bevel=0.0)
    for q in range(2):
        cyl((6.02 + q * 0.11, TOP - 0.5 - q * 0.55, -0.42), (6.02 + q * 0.11, TOP - 0.5 - q * 0.55, 0.42), 0.06, "ring2", bevel=0.0)
    for q in range(5):
        t = 0.12 + q * 0.17
        a = Vector((8.6, 0.05, 0.2)).lerp(Vector((7.15, 2.9, 0.2)), t)
        if q == 3:   # one rung hangs down
            cyl((a.x, a.y, a.z - 0.42), (a.x + 0.05, a.y - 0.5, a.z - 0.1), 0.06, "ring2", bevel=0.0)
        else:
            cyl((a.x, a.y, a.z - 0.42), (a.x, a.y, a.z + 0.42), 0.06, "ring2", bevel=0.0)
    join("climbtower")


def ring(y, r, thick, colour):
    pts = [(math.cos(2 * math.pi * q / 40) * r, y, math.sin(2 * math.pi * q / 40) * r) for q in range(40)]
    tube(pts, thick, colour, 20, 2, True)


def pool():
    """An inflatable paddling pool, 4 m from the middle to its edge."""
    ring(0.42, 3.6, 0.44, "ring3")
    ring(1.10, 3.55, 0.42, "ring2")
    ring(1.74, 3.5, 0.40, "ring1")
    lathe((0, 0.02, 0), UP, [(0, 3.5), (0.05, 3.5)], "floor", 48)
    for q in range(12):      # white stars on the middle ring
        a = 2 * math.pi * (q + 0.5) / 12
        out = Vector((math.cos(a), 0, math.sin(a)))
        ball(tuple(out * 3.93 + Vector((0, 1.10, 0))), (0.17, 0.17, 0.17), "roof2", 14)
    cyl((3.75, 1.95, 0.3), (3.95, 2.18, 0.32), 0.07, "roof2")
    join("pool")


def face(y, z, s):
    for side in (-1, 1):
        ball((side * 0.13 * s, y, z), (0.05 * s, 0.075 * s, 0.03 * s), "ink", 14)
        ball((side * 0.115 * s, y + 0.025 * s, z + 0.025 * s), 0.018 * s, "roof2", 8)
        ball((side * 0.23 * s, y - 0.10 * s, z - 0.01 * s), (0.05 * s, 0.035 * s, 0.02 * s), "cheek", 10)
    tube([(-0.09 * s, y - 0.09 * s, z + 0.005), (0, y - 0.14 * s, z + 0.012), (0.09 * s, y - 0.09 * s, z + 0.005)], 0.013 * s, "ink", 8, 4)


def leaf(at, way, long, wide, colour="leaf"):
    """A leaf from `at` along `way`, bent a little."""
    at, way = Vector(at), Vector(way).normalized()
    side = way.cross(Vector(UP)).normalized()
    up = side.cross(way).normalized()
    rows = []
    for q in range(7):
        t = q / 6
        w = wide * math.sin(math.pi * min(0.98, 0.06 + 0.92 * t)) ** 0.8
        c = at + way * (long * t) + up * (math.sin(math.pi * t) * long * 0.16 - 0.02)
        rows.append([c - side * w, c - side * w * 0.5 - up * 0.02, c - up * 0.035, c + side * w * 0.5 - up * 0.02, c + side * w,
                     c + side * w * 0.5 + up * 0.012, c, c - side * w * 0.5 + up * 0.012])
    loops(rows, colour, True, False, 0.0, 60)


def petal(at, out, up, long, wide, lift, colour, thick=0.035, curl=0.0):
    """A petal from `at` outwards, `lift` = how far its tip stands up."""
    at, out, up = Vector(at), Vector(out).normalized(), Vector(up).normalized()
    side = out.cross(up).normalized()
    rows = []
    for q in range(7):
        t = q / 6
        w = wide * (0.35 + 0.65 * math.sin(math.pi * (0.12 + 0.74 * t))) * (1.0 if q < 6 else 0.6)
        c = at + out * (long * t) + up * (lift * t * t - curl * t * t * t)
        rows.append([c - side * w, c - side * w * 0.5 - up * thick, c - up * thick, c + side * w * 0.5 - up * thick, c + side * w,
                     c + side * w * 0.5 + up * thick * 0.6, c + up * thick * 0.4, c - side * w * 0.5 + up * thick * 0.6])
    loops(rows, colour, True, False, 0.0, 60)


def plant(tall):
    tube([(0, 0, 0), (0.05, tall * 0.5, 0.03), (0, tall, 0)], 0.055, "stem", 10, 6)
    leaf((0.02, 0.18, 0), (0.9, 0.5, 0.25), 0.62, 0.15)
    leaf((-0.01, 0.30, 0), (-0.9, 0.55, 0.15), 0.56, 0.14)
    join("stem")


def head(tall, makers):
    """The blossom looks to +z and up a little; its origin is the end of the stem."""
    makers()
    join("head", (0, tall, 0))


def bloom_red():
    t = 1.15
    plant(t)

    def blossom():
        n = Vector((0, 0.30, 0.95)).normalized()
        c = Vector((0, t + 0.05, 0.05))
        side = Vector(R)
        over = n.cross(side).normalized()
        for ringi, (count, long, wide, lift, colour) in enumerate(((5, 0.56, 0.36, 0.16, "poppy"), (5, 0.44, 0.30, 0.24, "poppy2"))):
            for q in range(count):
                a = 2 * math.pi * (q + 0.5 * ringi) / count
                petal(c + n * 0.03 * ringi, side * math.cos(a) + over * math.sin(a), n, long, wide, lift, colour)
        lathe(c + n * 0.03, n, [(0, 0.2), (0.10, 0.22), (0.17, 0.17), (0.20, 0.0)], "eye", 24, 60)
        face(c.y + 0.07, c.z + 0.235, 0.85)
    head(t, blossom)


def bloom_yellow():
    t = 1.45
    plant(t)

    def blossom():
        n = Vector((0, 0.22, 0.97)).normalized()
        c = Vector((0, t + 0.05, 0.05))
        side = Vector(R)
        over = n.cross(side).normalized()
        for ringi, (count, long, wide, lift, colour) in enumerate(((13, 0.62, 0.115, 0.02, "sunny2"), (13, 0.56, 0.115, 0.08, "sunny"))):
            for q in range(count):
                a = 2 * math.pi * (q + 0.5 * ringi) / count
                petal(c + n * 0.03 * ringi, side * math.cos(a) + over * math.sin(a), n, long, wide, lift, colour, 0.025)
        lathe(c + n * 0.03, n, [(0, 0.27), (0.08, 0.28), (0.14, 0.22), (0.17, 0.0)], "seeds", 28, 60)
        for side_ in (-1, 1):
            ball((side_ * 0.105, c.y + 0.085, c.z + 0.185), (0.055, 0.075, 0.03), "roof2", 14)
            ball((side_ * 0.10, c.y + 0.08, c.z + 0.212), (0.032, 0.048, 0.02), "ink", 12)
        tube([(-0.09, c.y - 0.05, c.z + 0.205), (0, c.y - 0.10, c.z + 0.205), (0.09, c.y - 0.05, c.z + 0.205)], 0.014, "roof2", 8, 4)
    head(t, blossom)


def bloom_blue():
    t = 1.0
    plant(t)

    def blossom():
        n = Vector((0, 0.30, 0.95)).normalized()
        c = Vector((0, t + 0.05, 0.05))
        side = Vector(R)
        over = n.cross(side).normalized()
        for q in range(5):       # five round petals: a forget-me-not
            a = 2 * math.pi * (q + 0.25) / 5
            d = side * math.cos(a) + over * math.sin(a)
            ball(tuple(c + d * 0.34 + n * 0.02), (0.27, 0.27, 0.11), "azure", 22)
            ball(tuple(c + d * 0.24 + n * 0.09), (0.12, 0.12, 0.06), "azure2", 16)
        lathe(c + n * 0.08, n, [(0, 0.17), (0.08, 0.17), (0.13, 0.12), (0.15, 0.0)], "eye", 24, 60)
        face(c.y + 0.075, c.z + 0.235, 0.72)
    head(t, blossom)


def cushion():
    """The egg's place on the ambulance: a red velvet cushion with straw in it, 1.6 m across."""
    pts = [(math.cos(2 * math.pi * q / 28) * 0.62, 0.22, math.sin(2 * math.pi * q / 28) * 0.62) for q in range(28)]
    tube(pts, 0.22, "velvet", 16, 2, True)
    lathe((0, 0.02, 0), UP, [(0, 0.66), (0.12, 0.66), (0.14, 0.4)], "velvet", 36)
    tube([(math.cos(2 * math.pi * q / 40) * 0.835, 0.22 + 0.02 * math.sin(q * math.pi), math.sin(2 * math.pi * q / 40) * 0.835) for q in range(40)], 0.032, "gold", 10, 2, True)
    rng = random.Random(4)
    for q in range(54):
        a = rng.random() * 2 * math.pi
        r = rng.uniform(0.25, 0.72)
        h = rng.uniform(0.20, 0.42)
        d = a + rng.uniform(1.0, 2.1)
        p = Vector((math.cos(a) * r, h, math.sin(a) * r))
        q2 = p + Vector((math.cos(d) * 0.42, rng.uniform(-0.05, 0.12), math.sin(d) * 0.42))
        cyl(tuple(p), tuple(q2), 0.022, "straw" if q % 3 else "straw2", n=6, bevel=0.0)
    for q in range(4):
        a = math.pi * (0.25 + 0.5 * q)
        ball((math.cos(a) * 0.92, 0.10, math.sin(a) * 0.92), (0.085, 0.13, 0.085), "gold", 14)
    join("cushion")


def bump():
    """A speed bump, 6.2 m across the street."""
    n = 10
    for q in range(n):
        x0 = -3.1 + q * 0.62
        rings = []
        for x in (x0, x0 + 0.62):
            rows = [Vector((x, 0.42 * math.sin(math.pi * j / 14), 0.95 * math.cos(math.pi * j / 14))) for j in range(15)]
            rings.append(rows)
        loops(rings, "bumpy" if q % 2 else "bumpk", True, False, 0.0, 40)
    for s in (-1, 1):
        ball((s * 3.1, 0.0, 0), (0.16, 0.42, 0.95), "bumpk" if s < 0 else "bumpy", 24)
    join("bump")


MAKERS = {"climbtower": tower, "pool": pool, "bloom_red": bloom_red, "bloom_yellow": bloom_yellow, "bloom_blue": bloom_blue, "cushion": cushion, "bump": bump}

os.makedirs(os.path.abspath(args.out), exist_ok=True)
k.build_all(MAKERS, args.only, args.out)
