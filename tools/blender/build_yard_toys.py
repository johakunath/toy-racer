"""Build what the Kiez-Einsatz evening "Bauhof" needs: the digger and the bin lorry a driver sits in,
the digger's long arm, the tipper, rocks, the dinosaur egg and its nest, the open bus in the mud,
the hungry container and its rubbish.

    blender -b --python tools/blender/build_yard_toys.py -- --out assets/models/rescue [--only egg]

The two vehicles go to assets/models/karts whatever --out says. Game coordinates as in
build_open_karts.py, whose helpers it uses: x to the side, y up, z to the front, metres.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_open_karts as k  # noqa: E402
from build_open_karts import (add, apply, args, ball, box, cut, cyl, extrude, headlight, join, lathe, loft, loops, seat,  # noqa: E402
                              text, tube, turn, tyre)
from mathutils import Vector  # noqa: E402

k.COLOURS.update({
    "digger": ("ffb400", 0.3, 0.0), "steel": ("9aa3b2", 0.4, 0.3), "track": ("26282f", 0.8, 0.0), "bin": ("ff7a14", 0.3, 0.0),
    "hopper": ("f5f7fa", 0.35, 0.0), "ink": ("23263a", 0.35, 0.0), "cheek": ("ff8f7a", 0.6, 0.0), "rock": ("9a9484", 0.9, 0.0),
    "rock2": ("7f8794", 0.9, 0.0), "rock3": ("b09a78", 0.9, 0.0), "moss": ("6fae3f", 0.9, 0.0), "egg": ("fff3d6", 0.35, 0.0),
    "spot": ("4fbf6a", 0.4, 0.0), "straw": ("e9bf52", 0.85, 0.0), "straw2": ("cf9c35", 0.85, 0.0), "bus": ("e3241b", 0.22, 0.0),
    "trim": ("fff6e2", 0.4, 0.0), "wood": ("b9743a", 0.6, 0.0), "tray": ("2f7fe8", 0.3, 0.0), "can": ("3aa655", 0.35, 0.0),
    "can2": ("2c8443", 0.4, 0.0), "tongue": ("ff6f7d", 0.5, 0.0), "peel": ("ffd52e", 0.4, 0.0), "flesh": ("fff2c4", 0.6, 0.0),
    "apple": ("e5352b", 0.25, 0.0), "bone": ("fbf8ec", 0.5, 0.0), "milk": ("ffffff", 0.45, 0.0), "paper": ("f3f0e6", 0.9, 0.0),
    "inside": ("3a3f4d", 0.8, 0.0),
})
F = (0, 0, 1)
UP = (0, 1, 0)
R = (1, 0, 0)


def face(at, s, out=1.0, open_mouth=False):
    """Eyes, mouth and cheeks on a side wall that looks to +x (out=1) or -x (out=-1)."""
    x, y, z = at
    for side in (-1, 1):
        ball((x, y, z + side * 0.26 * s), (0.05 * s, 0.13 * s, 0.10 * s), "white", 18)
        ball((x + out * 0.035 * s, y - 0.01 * s, z + side * 0.25 * s), (0.035 * s, 0.075 * s, 0.055 * s), "ink", 16)
        ball((x + out * 0.06 * s, y + 0.03 * s, z + side * 0.25 * s + 0.02 * s), 0.018 * s, "white", 10)
        ball((x, y - 0.21 * s, z + side * 0.46 * s), (0.03 * s, 0.06 * s, 0.09 * s), "cheek", 14)
    if open_mouth:
        ball((x, y - 0.30 * s, z), (0.05 * s, 0.13 * s, 0.17 * s), "ink", 20)
        ball((x + out * 0.03 * s, y - 0.37 * s, z), (0.035 * s, 0.05 * s, 0.10 * s), "tongue", 16)
    else:
        tube([(x + out * 0.02 * s, y - 0.18 * s - math.cos(a) * 0.12 * s, z + math.sin(a) * 0.22 * s) for a in (math.radians(-75 + 15 * q) for q in range(11))], 0.024 * s, "ink", 8, 2)


# --- The two vehicles --------------------------------------------------------------------------

def bagger():
    outline = []
    for q in range(13):
        a = math.radians(-90 + 15 * q)
        outline.append((0.50 + math.cos(a) * 0.17, 0.17 + math.sin(a) * 0.17))
    for q in range(13):
        a = math.radians(90 + 15 * q)
        outline.append((-0.50 + math.cos(a) * 0.17, 0.17 + math.sin(a) * 0.17))
    for s in (-1, 1):
        extrude(outline, s * 0.325 - 0.085, s * 0.325 + 0.085, "track", 0.012)
        for q in range(9):    # cleats on the belt
            z = -0.48 + q * 0.12
            for y in (0.004, 0.336):
                box((s * 0.325, y, z), (0.176, 0.022, 0.045), "track", 0.006)
        box((s * 0.412, 0.17, 0), (0.012, 0.07, 0.62), "digger", 0.004)
        for z in (-0.18, 0.0, 0.18):
            cyl((s * 0.40, 0.115, z), (s * 0.42, 0.115, z), 0.045, "steel")
    box((0, 0.27, 0), (0.52, 0.14, 0.72), "dark", 0.03)
    lathe((0, 0.33, -0.04), UP, [(0, 0.25), (0.04, 0.25), (0.05, 0.22), (0.07, 0.22)], "steel", 40)
    # The house: floor, engine bonnet, open cab with a roll bar.
    box((0, 0.42, -0.06), (0.66, 0.07, 0.98), "dark", 0.025)
    loft([(-0.60, 0.61, 0.24, 0.13), (-0.54, 0.62, 0.32, 0.18), (-0.40, 0.625, 0.33, 0.19), (-0.24, 0.61, 0.32, 0.17)], "digger", 5)
    for q in range(5):
        for s in (-1, 1):
            box((s * 0.329, 0.55 + q * 0.035, -0.40), (0.014, 0.018, 0.2), "dark", 0.004)
    box((0, 0.51, -0.62), (0.54, 0.13, 0.09), "dark", 0.04)
    cyl((0.2, 0.78, -0.44), (0.2, 0.98, -0.44), 0.028, "chrome")
    cyl((0.2, 0.98, -0.44), (0.2, 1.0, -0.47), 0.034, "dark")
    for s in (-1, 1):
        box((s * 0.315, 0.54, 0.08), (0.04, 0.19, 0.56), "digger", 0.018)
        box((s * 0.338, 0.53, 0.10), (0.012, 0.05, 0.34), "dark", 0.004)
        tube([(s * 0.30, 0.62, -0.23), (s * 0.29, 0.98, -0.25), (s * 0.24, 1.05, -0.25), (0, 1.06, -0.25)], 0.024, "dark")
        headlight((s * 0.24, 0.56, 0.41), 0.05)
        box((s * 0.24, 0.51, -0.665), (0.08, 0.05, 0.02), "tail", 0.008)
        tube([(s * 0.17, 0.46, 0.24), (s * 0.17, 0.62, 0.27)], 0.012, "chrome", 8, smooth=False)
        ball((s * 0.17, 0.635, 0.272), 0.028, "red", 16)
    lathe((0, 1.08, -0.25), UP, [(0, 0.055), (0.012, 0.055), (0.014, 0.045), (0.06, 0.043), (0.085, 0.028), (0.092, 0.0)], "orange", 24, 60)
    box((0, 0.55, 0.35), (0.6, 0.16, 0.06), "digger", 0.025)
    seat((0, 0.47, -0.02), 0.34, 0.3, "black")
    join("body")
    # The arm, folded for the road; the job swaps it for the long one.
    box((0, 0.49, 0.45), (0.2, 0.2, 0.16), "dark", 0.03)
    extrude([(0.42, 0.44), (0.56, 0.46), (0.66, 0.84), (0.90, 0.98), (0.86, 1.08), (0.58, 0.94), (0.46, 0.62)], -0.055, 0.055, "digger", 0.018)
    cyl((-0.075, 0.99, 0.86), (0.075, 0.99, 0.86), 0.04, "steel")
    extrude([(0.83, 1.05), (0.95, 1.02), (0.93, 0.52), (0.86, 0.50), (0.81, 0.76)], -0.045, 0.045, "digger", 0.015)
    tube([(0, 0.72, 0.50), (0, 0.96, 0.70)], 0.024, "chrome", 12, smooth=False)
    bucket((0, 0.50, 0.89), 0.26, 0.2, 200)
    join("on-arm")
    for z, name in ((0.50, "mid"), (-0.50, "back")):
        for side, label in ((1, "left"), (-1, "right")):
            tyre((side * 0.325, 0.17, z), 0.125, 0.19, side, "track", "digger", 0.86, 0, 6, "steel")
            join("wheel-%s-%s" % (name, label), (side * 0.325, 0.17, z))


def bucket(hinge, w, size, tilt):
    """A digger's bucket, hanging from `hinge`; `tilt` 0 = its mouth looks along +z when it hangs down."""
    x, y, z = hinge
    a = math.radians(tilt)
    prof = [(0.0, 0.0), (-0.10, -0.35), (-0.05, -0.8), (0.25, -1.12), (0.75, -1.2), (1.05, -1.02)]
    inner = [(px * 0.88 + 0.06, py * 0.90 - 0.03) for px, py in prof]

    def at(p, sx):
        pz, py = p[0] * size, p[1] * size
        return Vector((x + sx, y + py * math.cos(a) - pz * math.sin(a) * -1 * 0 + pz * math.sin(a), z + pz * math.cos(a) - py * math.sin(a)))
    ring = prof + inner[::-1]
    n = len(ring)
    for sx in (-w / 2, w / 2 - 0.12 * size):    # side plates
        v = [at(p, sx) for p in prof] + [at(p, sx + 0.12 * size) for p in prof]
        m = len(prof)
        add(v, [tuple(range(m)), tuple(range(m, 2 * m))] + [(q, (q + 1) % m, m + (q + 1) % m, m + q) for q in range(m)], "steel", 0.02 * size)
    v = [at(p, -w / 2) for p in ring] + [at(p, w / 2) for p in ring]
    add(v, [(q, (q + 1) % n, n + (q + 1) % n, n + q) for q in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))], "steel", 0.0)
    for q in range(4):    # teeth
        sx = -w / 2 + w * (q + 0.5) / 4
        p0, p1 = at((1.02, -1.06), sx), at((1.38, -0.92), sx)
        cyl(p0, p1, 0.085 * size, "chrome", 0.03 * size, 10, 0.0)


def muellauto():
    # Low open cab in front, a round belly behind that is open on top.
    front = loft([(0.10, 0.36, 0.315, 0.2), (0.4, 0.36, 0.32, 0.2), (0.66, 0.35, 0.31, 0.185), (0.78, 0.32, 0.28, 0.14), (0.81, 0.31, 0.23, 0.1)], "bin", 6)
    cut(front, box((0, 0.62, 0.26), (0.48, 0.46, 0.44), "dark", 0.05))
    box((0, 0.19, -0.02), (0.58, 0.08, 1.46), "dark", 0.02)
    belly = loft([(-0.80, 0.56, 0.29, 0.29), (-0.74, 0.58, 0.345, 0.345), (-0.40, 0.60, 0.36, 0.37), (-0.06, 0.58, 0.345, 0.345), (0.0, 0.56, 0.30, 0.30)], "hopper", 5, 56, 6)
    apply(belly)
    cut(belly, loft([(-0.68, 0.98, 0.20, 0.42), (-0.60, 0.98, 0.27, 0.46), (-0.20, 0.98, 0.27, 0.46), (-0.12, 0.98, 0.20, 0.42)], "inside", 5))
    # A round lip about the mouth on top.
    lip = []
    for q in range(28):
        a = 2 * math.pi * q / 28
        c, s = math.cos(a), math.sin(a)
        lip.append((0.272 * math.copysign(abs(c) ** 0.5, c), 0.952 - 0.03 * abs(c), -0.40 + 0.285 * math.copysign(abs(s) ** 0.5, s)))
    tube(lip, 0.034, "bin", 14, 2, True)
    for z in (-0.77, -0.03):
        ring = []
        for q in range(32):
            a = 2 * math.pi * q / 32
            c, s = math.cos(a), math.sin(a)
            ring.append((0.335 * math.copysign(abs(c) ** 0.42, c), 0.575 + 0.335 * math.copysign(abs(s) ** 0.42, s), z))
        tube(ring, 0.026, "bin", 10, 1, True)
    for s in (-1, 1):
        face((s * 0.352, 0.68, -0.40), 0.46, s)
        headlight((s * 0.2, 0.37, 0.815), 0.06)
        box((s * 0.2, 0.265, 0.80), (0.1, 0.035, 0.03), "yellow", 0.01)
        box((s * 0.24, 0.31, -0.81), (0.08, 0.1, 0.03), "tail", 0.01)
        box((s * 0.33, 0.19, 0.24), (0.08, 0.03, 0.32), "chrome", 0.01)
        box((s * 0.322, 0.34, 0.40), (0.012, 0.06, 0.52), "white", 0.004)
        lathe((s * 0.24, 0.905, -0.03), UP, [(0, 0.05), (0.012, 0.05), (0.014, 0.042), (0.055, 0.04), (0.078, 0.026), (0.085, 0.0)], "yellow", 24, 60)
        # The lift at the back: two arms and a comb.
        tube([(s * 0.2, 0.70, -0.80), (s * 0.2, 0.62, -0.92), (s * 0.2, 0.36, -0.94)], 0.022, "steel", 10)
    box((0, 0.36, -0.945), (0.5, 0.07, 0.03), "steel", 0.01)
    for q in range(6):
        box((-0.2 + q * 0.08, 0.40, -0.965), (0.035, 0.05, 0.02), "steel", 0.006)
    for q in range(4):
        box((0, 0.31 + q * 0.035, 0.815), (0.2, 0.016, 0.03), "dark", 0.005)
    box((0, 0.21, 0.835), (0.64, 0.08, 0.07), "chrome", 0.03)
    tube([(-0.265, 0.52, 0.52), (-0.255, 0.74, 0.47), (-0.2, 0.79, 0.46), (0.2, 0.79, 0.46), (0.255, 0.74, 0.47), (0.265, 0.52, 0.52)], 0.02, "white")
    seat((0, 0.30, 0.16), 0.36, 0.3, "black")
    join("body")
    w = dict(r=0.17, w=0.14, hub="white", rim=0.6, spokes=0, cap="yellow")
    k.wheels(dict(at=(0.31, 0.17, 0.50), **w), dict(at=(0.31, 0.17, -0.48), **w))


# --- The digger's job --------------------------------------------------------------------------

BOOM = 3.9      # lengths between the hinges of the long arm (DigJob knows them)
STICK = 3.0


def digarm():
    """Three parts along +z from their hinge: arm-a (boom), arm-b (stick), arm-c (bucket, hangs down)."""
    lathe((0, -0.35, 0), UP, [(0, 0.55), (0.12, 0.55), (0.16, 0.45), (0.3, 0.42)], "steel", 40)
    for s in (-1, 1):
        extrude([(-0.4, -0.05), (0.4, -0.05), (0.22, 0.42), (-0.22, 0.42)], s * 0.32 - 0.06, s * 0.32 + 0.06, "dark", 0.03)
    join("foot")
    extrude([(-0.24, -0.16), (0.3, -0.22), (1.7, 0.34), (BOOM + 0.05, -0.17), (BOOM + 0.2, 0.0), (BOOM + 0.05, 0.17), (1.75, 0.92), (1.35, 0.92), (-0.1, 0.24), (-0.26, 0.1)], -0.19, 0.19, "digger", 0.05)
    cyl((-0.42, 0, 0), (0.42, 0, 0), 0.16, "steel", bevel=0.02)
    cyl((-0.27, 0, BOOM), (0.27, 0, BOOM), 0.15, "steel", bevel=0.02)
    tube([(0, -0.35, 0.35), (0, 0.15, 1.15)], 0.12, "dark", 16, smooth=False)
    tube([(0, 0.1, 1.05), (0, 0.42, 1.6)], 0.075, "chrome", 16, smooth=False)
    tube([(0, 0.98, 1.35), (0, 0.82, 2.4)], 0.11, "dark", 16, smooth=False)
    tube([(0, 0.84, 2.3), (0, 0.5, BOOM + 0.05)], 0.07, "chrome", 16, smooth=False)
    for s in (-1, 1):
        box((s * 0.196, 0.55, 1.55), (0.012, 0.3, 0.5), "dark", 0.004)
    join("arm-a")
    extrude([(-0.5, 0.3), (-0.4, 0.46), (0.25, 0.3), (STICK, 0.13), (STICK + 0.12, 0.0), (STICK, -0.13), (0.1, -0.24), (-0.18, -0.12)], -0.15, 0.15, "digger", 0.045)
    cyl((-0.21, 0, STICK), (0.21, 0, STICK), 0.12, "steel", bevel=0.02)
    tube([(0, 0.4, 0.3), (0, 0.42, 1.5)], 0.09, "dark", 16, smooth=False)
    tube([(0, 0.42, 1.4), (0, 0.26, STICK - 0.35)], 0.055, "chrome", 16, smooth=False)
    join("arm-b")
    bucket((0, 0, 0), 1.5, 1.05, 0)
    join("arm-c")


def rock(seed, size, colour):
    rng = random.Random(seed)
    o = ball((0, size * 0.42, 0), (size * 0.56, size * 0.46, size * 0.5), colour, 14)
    apply(o)
    dirs = [Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized() for _ in range(13)]
    c = k.G((0, size * 0.42, 0))
    for v in o.data.vertices:    # cut flat faces into the ball
        p = v.co - c
        for d in dirs:
            over = p.dot(d) - size * 0.40
            if over > 0:
                p -= d * over * 0.92
        v.co = c + p
    o.data.auto_smooth_angle = math.radians(24)
    join("rock")


def egg():
    n, tall, wide = 40, 1.0, 0.39

    def point(j, t, shrink):
        a = 2 * math.pi * j / n
        y = t * tall
        r = wide * math.sin(math.pi * min(1.0, t ** 0.88)) ** 0.62 if 0 < t < 1 else 0.0
        return Vector((math.cos(a) * r * shrink, 0.5 + (y - 0.5) * (1 - (1 - shrink) * 0.4), math.sin(a) * r * shrink))

    def edge(j):
        return 0.58 + (0.055 if j % 5 < 2.5 else -0.055) * (1 - abs((j % 5) - 2.5) / 2.5) * (1 if (j // 5) % 2 else -1)
    for name, lo in (("low", True), ("top", False)):
        rings = []
        for shrink, order in ((1.0, range(13)), (0.92, range(12, -1, -1))):
            for q in order:
                s = q / 12
                ring = []
                for j in range(n):
                    e = edge(j)
                    t = (0.002 + (e - 0.002) * s) if lo else (0.998 - (0.998 - e) * s)
                    ring.append(point(j, t, shrink))
                rings.append(ring)
        loops(rings, "egg", angle=70)
        rng = random.Random(4)
        for q in range(16):
            a, t = q * 2.4, rng.uniform(0.12, 0.92)
            if (t < 0.5) != lo or abs(t - 0.58) < 0.1:
                continue
            p, p2 = point(0, t, 1.0), point(0, t + 0.02, 1.0)
            r = p.x
            c = Vector((math.cos(a) * r, p.y, math.sin(a) * r))
            up = Vector((math.cos(a) * (p2.x - p.x), p2.y - p.y, math.sin(a) * (p2.x - p.x))).normalized()
            side = Vector((-math.sin(a), 0, math.cos(a)))
            out = up.cross(side).normalized()
            if out.dot(Vector((math.cos(a), 0, math.sin(a)))) < 0:
                out = -out
            s = rng.uniform(0.05, 0.085)
            dome = [[c + (side * math.cos(b) + up * math.sin(b)) * s * w + out * h for b in (2 * math.pi * i / 16 for i in range(16))] for w, h in ((1.0, -0.012), (0.9, 0.006), (0.5, 0.012), (0.05, 0.013))]
            loops(dome, "spot", angle=80)
        join("egg-" + name)


def nest():
    rng = random.Random(9)
    lathe((0, 0, 0), UP, [(0, 1.5), (0.35, 1.75), (0.6, 1.55), (0.55, 1.2), (0.18, 0.8), (0.14, 0.0)], "straw2", 40, 60)
    for q in range(170):
        a = rng.uniform(0, 6.283)
        r = rng.uniform(1.25, 1.75)
        y = rng.uniform(0.12, 0.66)
        lean = a + math.pi / 2 + rng.uniform(-0.5, 0.5)
        d = Vector((math.cos(lean), rng.uniform(-0.18, 0.22), math.sin(lean))) * rng.uniform(0.4, 0.75)
        c = Vector((math.cos(a) * r, y, math.sin(a) * r))
        tube([c - d, c + Vector((0, 0.05, 0)), c + d], 0.034, "straw" if q % 3 else "straw2", 6, 2)
    join("nest")


def tipper():
    """The lorry that takes the rocks, in the scene's metres: front to +z, its tray hinged at the back."""
    box((0, 0.95, 0), (2.0, 0.4, 7.0), "dark", 0.08)
    cab = loft([(1.7, 2.3, 1.35, 1.35), (2.0, 2.35, 1.42, 1.42), (3.2, 2.3, 1.42, 1.38), (3.7, 2.05, 1.35, 1.1), (3.85, 1.95, 1.2, 0.95)], "digger", 6)
    cut(cab, box((0, 2.95, 3.6), (2.2, 0.95, 0.7), "clear", 0.1))
    box((0, 2.95, 3.32), (2.18, 0.93, 0.06), "glass", 0.02)
    for s in (-1, 1):
        box((s * 1.41, 2.9, 2.6), (0.06, 0.85, 0.9), "glass", 0.05)
        ball((s * 0.62, 1.95, 3.86), (0.36, 0.4, 0.16), "white", 26)       # lamps like eyes
        ball((s * 0.56, 1.93, 3.98), (0.17, 0.21, 0.09), "ink", 20)
        ball((s * 0.50, 2.02, 4.06), 0.055, "white", 12)
        box((s * 1.0, 1.2, 3.95), (0.3, 0.12, 0.1), "orange", 0.03)
    tube([(math.sin(a) * 0.6, 1.62 - math.cos(a) * 0.28, 3.93) for a in (math.radians(-75 + 15 * q) for q in range(11))], 0.06, "ink", 10, 2)
    box((0, 1.0, 3.95), (2.8, 0.34, 0.3), "chrome", 0.12)
    lathe((0, 3.72, 2.6), UP, [(0, 0.24), (0.05, 0.24), (0.06, 0.2), (0.26, 0.19), (0.38, 0.12), (0.4, 0.0)], "orange", 28, 60)
    for s in (-1, 1):
        for z in (2.65, -1.2, -2.6):
            tyre((s * 1.22, 0.62, z), 0.62, 0.62, s, "track", "white", 0.56, 0, 0, "red")
    join("truck")
    hinge = (0, 1.25, -3.4)
    w, h, z0, z1 = 3.0, 1.35, -3.6, 1.5
    box((0, 1.35, (z0 + z1) / 2), (w, 0.2, z1 - z0), "tray", 0.04)
    for s in (-1, 1):
        box((s * (w / 2 - 0.08), 1.35 + h / 2, (z0 + z1) / 2), (0.18, h, z1 - z0), "tray", 0.05)
        for q in range(5):
            box((s * (w / 2 + 0.04), 1.4 + h / 2, z0 + 0.4 + q * 1.07), (0.12, h - 0.05, 0.16), "tray", 0.03)
        box((s * (w / 2 - 0.02), 1.4 + h, (z0 + z1) / 2), (0.26, 0.14, z1 - z0 + 0.06), "white", 0.04)
    box((0, 1.5 + h / 2, z1 - 0.06), (w, h + 0.4, 0.18), "tray", 0.05)
    box((0, 1.28 + h / 2, z0 + 0.06), (w - 0.1, h - 0.2, 0.14), "tray", 0.05)
    join("tray", hinge)


# --- The bus in the mud ------------------------------------------------------------------------

def bus():
    """An open bus with a face, front to +z; its seats are free for his toys (PullJob.SEATS)."""
    hull = loft([(-3.7, 1.95, 1.55, 1.05), (-3.5, 1.95, 1.72, 1.15), (0, 1.95, 1.75, 1.15), (3.3, 1.95, 1.72, 1.15), (3.75, 1.85, 1.6, 1.0), (3.9, 1.8, 1.35, 0.8)], "bus", 7, 56, 5)
    apply(hull)
    cut(hull, box((0, 2.9, -0.35), (3.0, 2.2, 6.0), "wood", 0.12))
    for s in (-1, 1):
        box((s * 1.76, 1.55, -0.1), (0.05, 0.28, 6.7), "trim", 0.02)
        box((s * 1.66, 3.1, -0.35), (0.24, 0.14, 6.3), "trim", 0.05)
        for q in range(4):
            lathe((s * 1.70, 2.35, -2.6 + q * 1.5), (s, 0, 0), [(0, 0.44), (0.09, 0.44), (0.10, 0.36), (0.05, 0.34)], "trim", 32)
            lathe((s * 1.72, 2.35, -2.6 + q * 1.5), (s, 0, 0), [(0, 0.36), (0.02, 0.35), (0.03, 0.0)], "glass", 32)
        ball((s * 0.78, 2.15, 3.85), (0.42, 0.48, 0.2), "white", 28)
        ball((s * 0.70, 2.10, 4.0), (0.2, 0.26, 0.1), "ink", 22)
        ball((s * 0.62, 2.22, 4.09), 0.07, "white", 12)
        ball((s * 1.25, 1.62, 3.72), (0.22, 0.15, 0.12), "cheek", 16)
        box((s * 1.2, 1.9, -3.72), (0.35, 0.3, 0.1), "tail", 0.04)
    tube([(math.sin(a) * 0.72, 1.72 - math.cos(a) * 0.34, 3.93 - 0.12 * abs(math.sin(a))) for a in (math.radians(-78 + 13 * q) for q in range(13))], 0.07, "ink", 10, 2)
    box((0, 0.98, 3.85), (3.1, 0.34, 0.34), "chrome", 0.14)
    lathe((0, 1.0, 4.0), F, [(0, 0.16), (0.12, 0.16), (0.13, 0.08), (0.2, 0.08)], "dark", 20)
    # The windscreen and benches.
    tube([(-1.5, 3.0, 2.75), (-1.45, 4.0, 2.6), (-1.2, 4.2, 2.57), (1.2, 4.2, 2.57), (1.45, 4.0, 2.6), (1.5, 3.0, 2.75)], 0.09, "trim", 14)
    for z in (1.5, -0.4, -2.3):
        box((0, 2.05, z), (2.9, 0.2, 0.95), "yellow", 0.08)
        box((0, 2.6, z - 0.5), (2.9, 1.1, 0.2), "yellow", 0.08, turn(rx=-8))
    join("body")
    for z, name in ((2.45, "front"), (-2.45, "back")):
        for side, label in ((1, "left"), (-1, "right")):
            tyre((side * 1.5, 0.82, z), 0.82, 0.62, side, "track", "white", 0.56, 0, 0, "yellow")
            join("wheel-%s-%s" % (name, label), (side * 1.5, 0.82, z))


# --- The hungry bin lorry's job ----------------------------------------------------------------

def container():
    """The full container with the hiccups: front to +z, two lids hinged at the back."""
    w, d, h = 5.6, 3.2, 3.3
    outer = [[Vector((sx * (w / 2 - 0.3 + 0.3 * t), 0.35 + (h - 0.35) * t, sz * (d / 2 - 0.25 + 0.25 * t))) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for t in (0, 1)]
    inner = [[Vector((sx * (w / 2 - 0.5 + 0.3 * t), 0.6 + (h - 0.6) * t, sz * (d / 2 - 0.45 + 0.25 * t))) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for t in (1, 0)]
    loops(outer + inner, "can", bevel=0.09)
    for s in (-1, 1):
        box((s * (w / 2 + 0.1), h - 0.45, 0), (0.24, 0.26, 1.3), "steel", 0.06)
        for z in (-1.0, 1.0):
            cyl((s * 1.9 - 0.16, 0.3, z), (s * 1.9 + 0.16, 0.3, z), 0.3, "track")
        for x in (0.9, 2.3):
            box((s * x, 0.95, d / 2 - 0.12), (0.14, 1.0, 0.16), "can2", 0.05, turn(rx=5))
        ball((s * 0.85, 2.3, d / 2 - 0.02), (0.44, 0.5, 0.16), "white", 28)
        ball((s * 0.76, 2.24, d / 2 + 0.12), (0.2, 0.26, 0.08), "ink", 22)
        ball((s * 0.68, 2.36, d / 2 + 0.19), 0.07, "white", 12)
        ball((s * 1.5, 1.72, d / 2 - 0.05), (0.3, 0.2, 0.1), "cheek", 18)
    ball((0, 1.42, d / 2 - 0.08), (0.42, 0.34, 0.12), "ink", 26)
    ball((0, 1.24, d / 2 + 0.0), (0.25, 0.14, 0.08), "tongue", 20)
    box((0, h - 0.06, d / 2 + 0.02), (w + 0.16, 0.22, 0.16), "can2", 0.05)
    box((0, h - 0.06, -d / 2 - 0.02), (w + 0.16, 0.22, 0.16), "can2", 0.05)
    join("bin")
    for s, name in ((-1, "lid-left"), (1, "lid-right")):
        rows = []
        for q in range(9):
            t = q / 8
            z = -d / 2 + d * 1.04 * t
            y = h + 0.06 + 0.34 * math.sin(math.pi * t)
            rows.append([Vector((s * 0.03, y, z)), Vector((s * (w / 2 + 0.08), y, z)), Vector((s * (w / 2 + 0.08), y + 0.13, z)), Vector((s * 0.03, y + 0.13, z))])
        loops(rows, "can2", bevel=0.03)
        tube([(s * 1.0, h + 0.2, d / 2 + 0.1), (s * 1.0, h + 0.3, d / 2 + 0.25), (s * 1.8, h + 0.3, d / 2 + 0.25), (s * 1.8, h + 0.2, d / 2 + 0.1)], 0.05, "dark", 10)
        join(name, (0, h + 0.06, -d / 2))


def banana():
    for q in range(4):
        a = math.pi / 2 * q + 0.4
        c, s = math.cos(a), math.sin(a)
        path = [(0.0, 0.62), (0.2, 0.66), (0.46, 0.44), (0.62, 0.12), (0.74, -0.06)]
        rings = []
        for i, (r, y) in enumerate(path):
            w = (0.07, 0.17, 0.2, 0.14, 0.03)[i]
            m = Vector((c * r, y, s * r))
            side = Vector((-s, 0, c))
            up = Vector((c * 0.4, 1, s * 0.4)).normalized()
            rings.append([m + side * w * math.cos(b) + up * 0.045 * math.sin(b) for b in (2 * math.pi * j / 12 for j in range(12))])
        loops(rings, "peel", angle=80)
        loops([[p - Vector((0, 0.035, 0)) for p in ring] for ring in rings], "flesh", angle=80)
    cyl((0, 0.55, 0), (0.04, 0.95, 0), 0.1, "peel", 0.05, 14)
    ball((0.045, 0.97, 0), 0.055, "wood", 12)
    join("banana")


def core():
    lathe((0, 0, 0), UP, [(0, 0.0), (0.02, 0.2), (0.12, 0.32), (0.26, 0.28)], "apple", 28, 60)
    lathe((0, 0.22, 0), UP, [(0, 0.27), (0.12, 0.17), (0.3, 0.14), (0.46, 0.18), (0.56, 0.28)], "flesh", 28, 60, False)
    lathe((0, 0.76, 0), UP, [(0, 0.29), (0.12, 0.34), (0.22, 0.24), (0.2, 0.05), (0.16, 0.0)], "apple", 28, 60)
    tube([(0, 0.9, 0), (0.04, 1.1, 0), (0.1, 1.2, 0)], 0.03, "wood", 8)
    for a in (0.3, 2.4, 4.5):
        ball((math.cos(a) * 0.15, 0.52, math.sin(a) * 0.15), (0.035, 0.07, 0.035), "seat", 10)
    join("core")


def fish():
    ball((0, 0.5, 0.52), (0.13, 0.26, 0.28), "bone", 24)
    for s in (-1, 1):
        ball((s * 0.115, 0.56, 0.56), (0.03, 0.07, 0.07), "ink", 14)
    tube([(0, 0.5, 0.3), (0, 0.5, -0.5)], 0.045, "bone", 10, smooth=False)
    for q in range(5):
        h = 0.28 - q * 0.035
        tube([(0, 0.5 + h, 0.12 - q * 0.13), (0, 0.5, 0.2 - q * 0.13), (0, 0.5 - h, 0.12 - q * 0.13)], 0.032, "bone", 8, 4)
    extrude([(-0.48, 0.5), (-0.8, 0.78), (-0.68, 0.5), (-0.8, 0.22)], -0.04, 0.04, "bone", 0.02)
    join("fish")


def carton():
    box((0, 0.42, 0), (0.56, 0.84, 0.56), "milk", 0.03)
    box((0, 0.36, 0), (0.575, 0.34, 0.575), "blue", 0.03)
    extrude([(-0.28, 0.82), (0.28, 0.82), (0.03, 1.08), (0.03, 1.2), (-0.03, 1.2), (-0.03, 1.08)], -0.275, 0.275, "milk", 0.015)
    lathe((0, 0.98, 0.13), (0, 0.72, 0.7), [(0, 0.1), (0.07, 0.1), (0.08, 0.08), (0.08, 0)], "red", 20)
    join("carton")


def paper():
    rng = random.Random(3)
    o = ball((0, 0.42, 0), 0.42, "paper", 16)
    apply(o)
    c = k.G((0, 0.42, 0))
    for v in o.data.vertices:
        v.co = c + (v.co - c) * rng.uniform(0.80, 1.06)
    o.data.auto_smooth_angle = math.radians(12)
    join("paper")


TOYS = {"digarm": digarm, "rock_a": lambda: rock(3, 2.0, "rock"), "rock_b": lambda: rock(8, 1.7, "rock2"), "rock_c": lambda: rock(15, 1.8, "rock3"),
        "egg": egg, "nest": nest, "tipper": tipper, "bus": bus, "container": container, "banana": banana, "core": core, "fish": fish, "carton": carton, "paper": paper}
os.makedirs(os.path.abspath(args.out), exist_ok=True)
k.build_all(TOYS, args.only, args.out)
k.build_all({"bagger": bagger, "muellauto": muellauto}, args.only, os.path.join(args.out, "..", "karts"))
