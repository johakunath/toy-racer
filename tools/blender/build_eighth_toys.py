"""Build what the Kiez-Einsatz evening "tow truck, fire pump and crane" needs: the tow truck a driver sits
in and its long arm, the ice cream van, its smiling wheels and the wrong ones (doughnut, pizza, biscuit,
melon), a scoop of ice cream, the wall of sandbags, the hand pump, a diving mask, the sleepy tree and an apple.

    blender -b --python tools/blender/build_eighth_toys.py -- --out assets/models/rescue [--only bigtree]

The tow truck goes to assets/models/karts, whatever --out says. Game coordinates as in build_open_karts.py,
whose helpers it uses: x to the side, y up, z to the front, metres.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_open_karts as k  # noqa: E402
from build_open_karts import (add, args, ball, box, cut, cyl, extrude, headlight, join, lathe, loft, seat, tube, turn)  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

k.COLOURS.update({
    "tow": ("8a4be8", 0.28, 0.0), "tow2": ("ffc21e", 0.3, 0.0), "steel": ("9aa3b2", 0.4, 0.3), "ink": ("23263a", 0.35, 0.0),
    "cheek": ("ff8f7a", 0.6, 0.0), "stripe": ("e5352b", 0.35, 0.0), "pinkvan": ("ff9ec4", 0.3, 0.0), "mint": ("8fe3cf", 0.35, 0.0),
    "vanilla": ("fff0c2", 0.55, 0.0), "straw": ("ff6f8f", 0.5, 0.0), "choc": ("6b3f2a", 0.45, 0.0), "waffle": ("e3a457", 0.7, 0.0),
    "waffle2": ("c4843a", 0.75, 0.0), "counter": ("d9ecf5", 0.3, 0.0), "inside": ("5b4a66", 0.8, 0.0), "scoop": ("ffffff", 0.6, 0.0),
    "dough": ("e0a45c", 0.7, 0.0), "icing": ("ff6fae", 0.25, 0.0), "cheese": ("ffd24a", 0.5, 0.0), "crust": ("d08a42", 0.8, 0.0),
    "salami": ("d9402f", 0.5, 0.0), "olive": ("3f5b2a", 0.4, 0.0), "biscuit": ("d99a52", 0.8, 0.0), "rind": ("2f9e4c", 0.4, 0.0),
    "rind2": ("e6f7d8", 0.6, 0.0), "melon": ("ff4f5e", 0.5, 0.0), "sack": ("dcc096", 0.95, 0.0), "sack2": ("cdae80", 0.95, 0.0),
    "string": ("8f6f45", 0.9, 0.0), "pump": ("e5352b", 0.3, 0.0), "brass": ("e8b23a", 0.25, 0.6), "wood": ("c98f52", 0.65, 0.0),
    "rubber": ("2ec4d6", 0.4, 0.0), "lens": ("bfefff", 0.08, 0.0), "bark": ("8a5f3f", 0.9, 0.0), "bark2": ("734c31", 0.9, 0.0),
    "leafa": ("4fa83a", 0.75, 0.0), "leafb": ("6cc24a", 0.75, 0.0), "leafc": ("3b8a30", 0.8, 0.0), "blos": ("ffb3d1", 0.7, 0.0),
    "blos2": ("ffd3e4", 0.7, 0.0), "blos3": ("ff8fbd", 0.75, 0.0), "tongue": ("ff6f7d", 0.5, 0.0), "soil": ("5e3c22", 0.95, 0.0),
    "apple": ("e8302a", 0.25, 0.0), "twig": ("6b4a30", 0.9, 0.0),
})
F = (0, 0, 1)
UP = (0, 1, 0)
R = (1, 0, 0)


TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def move(o, m):
    """Moves a part by a 4x4 matrix in game coordinates."""
    o.data.transform(TO_BLENDER @ m @ TO_BLENDER.inverted())
    return o


def taper(points, r0, r1, colour, n=10, per=4):
    """A tube that gets thinner from r0 to r1."""
    path = k.smooth_path(points, per, False)
    rings, u = [], None
    for q, p in enumerate(path):
        d = (path[min(q + 1, len(path) - 1)] - path[max(q - 1, 0)]).normalized()
        if u is None:
            u, v = k.frame(d)
        else:
            u = (u - d * u.dot(d)).normalized()
            v = d.cross(u).normalized()
        rings.append(k.ring(p, u, v, r0 + (r1 - r0) * q / (len(path) - 1), n))
    return k.loops(rings, colour, angle=60)


def face(at, s, out=F, up=UP, smile=0.15):
    """Eyes, cheeks and a smile on a front that looks to `out`."""
    o, u = Vector(out).normalized(), Vector(up).normalized()
    side = u.cross(o)
    c = Vector(at)

    def p(x, y, z):
        return c + side * x * s + u * y * s + o * z * s

    m = Matrix((side, u, o)).transposed().to_4x4()

    def blob(x, y, z, radii, colour, n):
        b = ball((0, 0, 0), tuple(r * s for r in radii), colour, n)
        move(b, Matrix.Translation(p(x, y, z)) @ m)
    for q in (-1, 1):
        blob(q * 0.15, 0, 0, (0.09, 0.115, 0.045), "white", 20)
        blob(q * 0.14, -0.005, 0.034, (0.05, 0.07, 0.03), "ink", 16)
        blob(q * 0.125, 0.03, 0.058, (0.018, 0.018, 0.014), "white", 10)
        blob(q * 0.29, -0.13, -0.004, (0.06, 0.04, 0.025), "cheek", 14)
    tube([p(math.sin(a) * smile, -0.10 - math.cos(a) * 0.09, 0.014) for a in (math.radians(-75 + 15 * q) for q in range(11))], 0.018 * s, "ink", 8, 2)


# --- The tow truck -----------------------------------------------------------------------------

def abschlepper():
    front = loft([(0.02, 0.37, 0.30, 0.17), (0.35, 0.38, 0.315, 0.2), (0.62, 0.38, 0.31, 0.2), (0.77, 0.36, 0.285, 0.165), (0.81, 0.35, 0.23, 0.12)], "tow", 6)
    cut(front, box((0, 0.65, 0.26), (0.48, 0.46, 0.42), "dark", 0.05))
    face((0, 0.42, 0.815), 0.62)
    box((0, 0.19, -0.02), (0.58, 0.08, 1.5), "dark", 0.02)
    box((0, 0.21, 0.835), (0.66, 0.085, 0.07), "chrome", 0.03)
    # The low bed with striped edges.
    loft([(-0.82, 0.265, 0.33, 0.05), (-0.76, 0.27, 0.34, 0.065), (-0.2, 0.27, 0.34, 0.065), (0.0, 0.27, 0.32, 0.06)], "tow", 6)
    box((0, 0.335, -0.42), (0.6, 0.015, 0.74), "steel", 0.004)
    for s in (-1, 1):
        headlight((s * 0.27, 0.30, 0.78), 0.042)
        box((s * 0.325, 0.36, 0.38), (0.012, 0.05, 0.46), "white", 0.004)
        for q in range(5):
            box((s * 0.352, 0.27, -0.10 - q * 0.15), (0.016, 0.07, 0.085), "ink" if q % 2 else "tow2", 0.004)
        box((s * 0.24, 0.27, -0.835), (0.09, 0.07, 0.03), "tail", 0.01)
        tube([(s * 0.2, 0.52, 0.12), (s * 0.17, 0.84, 0.12), (0, 0.9, 0.12)], 0.022, "chrome", 10)
    lathe((0, 0.92, 0.12), UP, [(0, 0.05), (0.012, 0.05), (0.014, 0.042), (0.055, 0.04), (0.078, 0.026), (0.085, 0.0)], "orange", 24, 60)
    # A spare wheel and two cones on the bed.
    lathe((0.16, 0.42, -0.18), UP, [(0, 0.10), (0.04, 0.12), (0.08, 0.10), (0.08, 0.05), (0.03, 0.045)], "black", 28)
    for q in (0, 1):
        lathe((-0.18, 0.34 + q * 0.035, -0.16), UP, [(0, 0.075), (0.012, 0.075), (0.014, 0.05), (0.13, 0.014), (0.135, 0.0)], "orange", 20)
    seat((0, 0.32, 0.17), 0.36, 0.3, "black")
    join("body")
    # The short arm over the bed (the job swaps it for the long one).
    lathe((0, 0.34, -0.42), UP, [(0, 0.17), (0.04, 0.17), (0.05, 0.13), (0.10, 0.12)], "steel", 32)
    extrude([(-0.34, 0.42), (-0.50, 0.42), (-0.96, 0.98), (-0.90, 1.05)], -0.055, 0.055, "tow2", 0.018)
    for q in range(3):
        y = 0.56 + q * 0.14
        box((0, y, -0.52 - q * 0.115), (0.122, 0.05, 0.13), "ink", 0.01, turn(rx=-51))
    cyl((-0.05, 1.0, -0.93), (0.05, 1.0, -0.93), 0.05, "steel")
    cyl((0, 0.98, -0.965), (0, 0.76, -0.965), 0.009, "ink", bevel=0.0)
    ball((0, 0.74, -0.965), (0.045, 0.045, 0.045), "stripe", 18)
    tube([(0, 0.71, -0.965), (0, 0.66, -0.965), (0.035, 0.63, -0.965), (0.05, 0.66, -0.965)], 0.013, "steel", 8)
    join("on-boom")
    w = dict(r=0.17, w=0.14, hub="white", rim=0.6, spokes=0, cap="yellow")
    k.wheels(dict(at=(0.31, 0.17, 0.50), **w), dict(at=(0.31, 0.17, -0.52), **w))


def towarm():
    """The tow truck's arm, one metre along +z from its hinge (the job stretches it), and what it turns on."""
    lathe((0, -0.42, 0), UP, [(0, 0.5), (0.12, 0.5), (0.16, 0.38), (0.42, 0.34)], "steel", 36)
    ball((0, 0, 0), (0.36, 0.36, 0.36), "steel", 28)
    join("foot")
    box((0, 0, 0.5), (0.34, 0.42, 1.0), "tow2", 0.05)
    for q in range(5):
        box((0, 0, 0.12 + q * 0.19), (0.36, 0.44, 0.07), "ink", 0.01)
    join("arm")
    cyl((-0.2, 0, 0), (0.2, 0, 0), 0.26, "steel", bevel=0.04)
    join("pulley")


# --- The ice cream van ---------------------------------------------------------------------------

AXLES = ((1.12, 0.62, 1.42), (1.12, 0.62, -1.42))     # x (both sides), y, z


def icevan():
    """5 m long, looking to +z; it serves on its +x side. The wheels are not on it: they are the mission."""
    loft([(-2.45, 1.72, 1.10, 1.12), (-2.36, 1.72, 1.18, 1.20), (0.9, 1.72, 1.18, 1.20), (1.35, 1.62, 1.17, 1.10), (1.9, 1.32, 1.14, 0.80), (2.42, 1.20, 1.10, 0.66), (2.55, 1.14, 1.02, 0.56)], "pinkvan", 7, 56)
    box((0, 0.70, 0.07), (2.42, 0.42, 5.16), "vanilla", 0.14)
    # Wheel arches, dark hollows.
    for x, y, z in AXLES:
        for s in (-1, 1):
            # A half circle, open below: no wheel in it.
            arch = [(z - 0.74, 0.485), (z + 0.74, 0.485)] + [(z + math.cos(a) * 0.74, y + math.sin(a) * 0.74) for a in (math.pi * q / 18 for q in range(1, 18))]
            k.extrude(arch, min(s * 0.9, s * 1.22), max(s * 0.9, s * 1.22), "inside", 0.005)
            cyl((s * 1.1, y, z), (s * 1.30, y, z), 0.10, "steel", bevel=0.02)
    # Windscreen with the eyes in it, a big smile below.
    box((0, 2.40, 1.62), (1.96, 0.86, 0.12), "white", 0.05, turn(rx=-43))
    box((0, 2.41, 1.63), (1.80, 0.70, 0.14), "glass", 0.05, turn(rx=-43))
    for s in (-1, 1):
        ball((s * 0.40, 2.50, 1.66), (0.32, 0.36, 0.22), "white", 28)
        ball((s * 0.36, 2.48, 1.83), (0.18, 0.21, 0.09), "ink", 22)
        ball((s * 0.36 + 0.06, 2.55, 1.90), (0.065, 0.065, 0.035), "white", 14)
        headlight((s * 0.76, 1.30, 2.50), 0.17, "white")
        ball((s * 0.52, 0.98, 2.585), (0.15, 0.10, 0.05), "cheek", 18)
        box((s * 0.85, 1.35, -2.45), (0.22, 0.4, 0.06), "tail", 0.03)
    tube([(math.sin(a) * 0.36, 1.22 - math.cos(a) * 0.24, 2.60 - abs(a) * 0.02) for a in (math.radians(-80 + 16 * q) for q in range(11))], 0.045, "ink", 10, 2)
    # Stripes round the belly.
    for s in (-1, 1):
        for q in range(7):
            box((s * 1.185, 1.06, -2.0 + q * 0.62), (0.03, 0.16, 0.3), "straw" if q % 2 else "mint", 0.02)
    # The hatch on the +x side: hollow, counter, ice cream tubs, awning.
    box((1.10, 1.98, -0.55), (0.24, 1.12, 2.3), "white", 0.06)
    box((1.16, 1.98, -0.55), (0.16, 0.96, 2.12), "inside", 0.02)
    box((1.42, 1.46, -0.55), (0.56, 0.09, 2.5), "counter", 0.03)
    for q, c in enumerate(("straw", "mint", "vanilla", "choc", "icing")):
        lathe((1.42, 1.505, -1.45 + q * 0.45), UP, [(0, 0.13), (0.10, 0.17), (0.11, 0.17), (0.11, 0.14)], "white", 24)
        ball((1.42, 1.63, -1.45 + q * 0.45), (0.15, 0.10, 0.15), c, 20)
    for q in range(8):
        z = -0.55 - 1.33 + 0.38 * q
        c = "straw" if q % 2 else "white"
        box((1.56, 2.62, z), (0.86, 0.05, 0.385), c, 0.01, turn(rz=-24))
        ball((1.945, 2.44, z), (0.05, 0.12, 0.19), c, 16)
    # A cone as tall as the van on the roof.
    base = Vector((0, 2.78, -0.7))
    lathe(base, UP, [(0, 0.36), (0.1, 0.42), (0.14, 0.36)], "white", 32)
    lathe(base + Vector((0, 0.05, 0)), UP, [(0, 0.10), (0.25, 0.20), (1.35, 0.62), (1.42, 0.68), (1.55, 0.68), (1.58, 0.55)], "waffle", 40)
    for q in range(10):
        a = 2 * math.pi * q / 10
        for w in (1, -1):
            tube([base + Vector((math.cos(a + w * t * 0.9) * (0.205 + 0.42 * t), 0.28 + 1.12 * t, math.sin(a + w * t * 0.9) * (0.205 + 0.42 * t))) for t in (0, 0.25, 0.5, 0.75, 1.0)], 0.018, "waffle2", 6, 2)
    top = base + Vector((0, 1.95, 0))
    for at, r, c in (((-0.30, 0, 0.16), 0.52, "straw"), ((0.32, 0.02, 0.1), 0.5, "mint"), ((0.0, 0.05, -0.32), 0.5, "vanilla"), ((0.0, 0.62, 0.0), 0.5, "choc")):
        ball(top + Vector(at), (r, r * 0.94, r), c, 30)
    ball(top + Vector((0.02, 1.16, 0.02)), (0.15, 0.15, 0.15), "stripe", 22)
    tube([top + Vector((0.02, 1.28, 0.02)), top + Vector((0.08, 1.45, 0.02)), top + Vector((0.2, 1.55, 0.02))], 0.022, "rind", 8, 3)
    cyl(top + Vector((0.32, 0.4, -0.2)), top + Vector((0.72, 1.25, -0.5)), 0.085, "waffle", bevel=0.01)
    join("body")


def wheel_base(r, w):
    lathe((-w / 2, 0, 0), R, [(0, r * 0.62), (0.02, r * 0.9), (w * 0.25, r), (w * 0.75, r), (w - 0.02, r * 0.9), (w, r * 0.62), (w, 0)], "ink", 44)


def icewheel():
    """A wheel of the van; +x is outside. It smiles."""
    wheel_base(0.62, 0.36)
    lathe((0.17, 0, 0), R, [(0, 0.42), (0.03, 0.42), (0.05, 0.37), (0.05, 0)], "white", 40)
    for q in range(8):
        a = 2 * math.pi * q / 8
        box((0.0, math.sin(a) * 0.605, math.cos(a) * 0.605), (0.34, 0.05, 0.12), "ink", 0.015, turn(rx=-math.degrees(a) + 90))
    face((0.225, 0.02, 0), 0.92, R)
    join("icewheel")


def donut():
    prof = [(math.cos(a), math.sin(a)) for a in (2 * math.pi * q / 20 for q in range(21))]
    lathe((0, 0, 0), R, [(c * 0.2, 0.40 + s * 0.24) for c, s in prof], "dough", 48, 60, False)
    lathe((0.035, 0, 0), R, [(max(-0.02, c * 0.2), 0.40 + s * 0.25) for c, s in prof], "icing", 48, 60, False)
    rng = random.Random(4)
    for q in range(34):
        a, d = q * 2.39996, rng.uniform(-0.15, 0.15)
        p = Vector((0.035 + 0.205 * math.sqrt(max(0, 1 - (d / 0.25) ** 2)), math.sin(a) * (0.40 + d), math.cos(a) * (0.40 + d)))
        t = Vector((0, math.sin(q * 1.7), math.cos(q * 1.7))) * 0.045
        cyl(p - t, p + t, 0.016, rng.choice(("vanilla", "mint", "blue", "yellow", "white")), n=8, bevel=0.0)
    join("donut")


def pizza():
    lathe((-0.07, 0, 0), R, [(0, 0.0), (0, 0.60), (0.03, 0.66), (0.11, 0.68), (0.17, 0.64), (0.17, 0.57), (0.12, 0.55)], "crust", 44)
    lathe((0.045, 0, 0), R, [(0, 0.57), (0.02, 0.55), (0.025, 0)], "cheese", 44)
    for q, (y, z, r) in enumerate(((0.28, 0.12, 0.13), (-0.1, 0.34, 0.12), (-0.33, -0.06, 0.13), (0.05, -0.32, 0.12), (0.36, -0.2, 0.09), (-0.05, 0.02, 0.12), (-0.3, 0.3, 0.07))):
        lathe((0.06, y, z), R, [(0, r), (0.018, r), (0.024, r * 0.85), (0.024, 0)], "salami", 24)
    for y, z in ((0.12, 0.3), (-0.22, 0.14), (-0.18, -0.28), (0.2, -0.1), (0.42, 0.1), (-0.42, 0.14)):
        lathe((0.072, y, z), R, [(0, 0.045), (0.02, 0.045), (0.02, 0.02), (0, 0.02)], "olive", 16, 40, False)
    join("pizza")


def cookie():
    lathe((-0.10, 0, 0), R, [(0, 0.0), (0, 0.56), (0.05, 0.62), (0.13, 0.61), (0.19, 0.5), (0.215, 0.2), (0.22, 0)], "biscuit", 40)
    rng = random.Random(9)
    for q in range(17):
        a, r = q * 2.39996, 0.13 * math.sqrt(q)
        ball((0.10 - max(0, r - 0.42) * 0.5, math.sin(a) * r, math.cos(a) * r), (0.05, rng.uniform(0.055, 0.085), rng.uniform(0.055, 0.085)), "choc", 12)
    join("cookie")


def melon():
    """Half a melon slice: of all wheels the worst."""
    def half(r, x0, x1, colour, bevel=0.02):
        pts = [(math.cos(math.pi * q / 24) * r, -math.sin(math.pi * q / 24) * r) for q in range(25)]
        extrude([(z, y + 0.12) for z, y in pts], x0, x1, colour, bevel)
    half(0.72, -0.14, 0.14, "rind")
    half(0.65, -0.155, 0.155, "rind2")
    half(0.59, -0.17, 0.17, "melon")
    for q in range(7):
        a = math.pi * (q + 0.8) / 7.6
        r = 0.42 if q % 2 else 0.27
        ball((0.17, 0.10 - math.sin(a) * r, math.cos(a) * r), (0.02, 0.05, 0.03), "ink", 10)
    join("melon")


def scoop():
    """A scoop of ice cream that has landed on something: a ball with drips, tinted by the job. Stands on y = 0."""
    ball((0, 0.40, 0), (0.62, 0.54, 0.62), "scoop", 36)
    rng = random.Random(2)
    for q in range(11):
        a = 2 * math.pi * q / 11
        r = 0.55 + rng.uniform(-0.02, 0.05)
        d = rng.uniform(0.02, 0.20)
        ball((math.cos(a) * r, 0.14, math.sin(a) * r), (0.17, 0.15, 0.17), "scoop", 16)
        ball((math.cos(a) * r * 1.05, 0.06 - d, math.sin(a) * r * 1.05), (0.09, 0.13 + d * 0.5, 0.09), "scoop", 14)
    join("scoop")
    ball((0, 1.0, 0), (0.12, 0.12, 0.12), "stripe", 20)
    tube([(0, 1.1, 0), (0.04, 1.24, 0), (0.13, 1.32, 0)], 0.018, "rind", 8, 3)
    join("cherry")


# --- The pump ------------------------------------------------------------------------------------

def sandwall():
    """A wall of sandbags, 13.4 m wide along x, 2.5 m high."""
    rng = random.Random(12)
    rows = 7
    for row in range(rows):
        n = 9 if row % 2 == 0 else 8
        for q in range(n):
            x = (q - (n - 1) / 2) * 1.47
            for deep in ((0.0, 0.62) if row < 4 else (0.0,)):
                y = 0.19 + row * 0.355
                z = deep + (0.0 if row < 4 else 0.25) + rng.uniform(-0.05, 0.05)
                b = ball((0, 0, 0), (0.80, 0.235, 0.42), rng.choice(("sack", "sack", "sack2")), 18)
                for v in b.data.vertices:    # a pillow, not an egg
                    v.co.x = math.copysign(abs(v.co.x / 0.8) ** 0.55 * 0.76, v.co.x)
                    v.co.y = math.copysign(abs(v.co.y / 0.42) ** 0.7 * 0.42, v.co.y)
                move(b, Matrix.Translation((x + rng.uniform(-0.03, 0.03), y, z)) @ Matrix.Rotation(math.radians(rng.uniform(-5, 5)), 4, "Y"))
                if rng.random() < 0.3 and deep > 0 or row >= 4 and rng.random() < 0.3:
                    tube([(x - 0.72, y + 0.05, z + 0.12), (x - 0.86, y + 0.10, z + 0.16), (x - 0.92, y + 0.02, z + 0.2)], 0.035, "string", 6, 2)
    join("sandwall")


def handpump():
    """The old hand pump: two on the rocker, up and down. The lever is its own object (it rocks about its origin)."""
    box((0, 0.42, 0), (2.5, 0.16, 1.2), "wood", 0.04)
    for s in (-1, 1):
        box((s * 1.0, 0.18, 0), (0.24, 0.36, 1.3), "pump", 0.05)
        lathe((s * 0.62, 0.5, 0), UP, [(0, 0.30), (0.08, 0.30), (0.1, 0.24), (0.9, 0.24), (0.92, 0.28), (1.0, 0.28), (1.02, 0.1)], "brass", 32)
        box((0, 1.35, s * 0.30), (0.28, 1.7, 0.10), "pump", 0.04)
    lathe((0, 0.5, 0), UP, [(0, 0.34), (0.1, 0.34), (0.14, 0.28), (0.75, 0.28), (1.0, 0.16), (1.1, 0.0)], "pump", 32)
    lathe((0, 0.86, 0.26), F, [(0, 0.17), (0.35, 0.17), (0.36, 0.21), (0.46, 0.21), (0.46, 0.12)], "brass", 28)
    lathe((0, 1.42, 0.34), F, [(0, 0.40), (0.05, 0.42), (0.10, 0.38), (0.12, 0)], "tow2", 36)
    face((0, 1.48, 0.45), 0.95)
    join("base")
    y = 2.1
    cyl((0, y, -0.42), (0, y, 0.42), 0.10, "brass")
    extrude([(-2.2, y - 0.06), (0, y - 0.14), (2.2, y - 0.06), (2.2, y + 0.06), (0, y + 0.14), (-2.2, y + 0.06)], -0.09, 0.09, "pump", 0.03)
    # extrude() draws along z: turn the bar so it lies along x.
    move(k.PARTS[-1], Matrix.Rotation(math.radians(90), 4, "Y"))
    for s in (-1, 1):
        cyl((s * 2.2, y, -0.55), (s * 2.2, y, 0.55), 0.09, "wood", bevel=0.03)
        lathe((s * 1.95, y + 0.06, 0), UP, [(0, 0.55), (0.07, 0.58), (0.12, 0.5), (0.12, 0)], "tow2", 32)
        cyl((s * 0.62, y - 0.05, 0), (s * 0.62, y - 0.65, 0), 0.06, "steel")
    join("lever", (0, y, 0))


def divemask():
    """Mask and snorkel for a face about 1 m wide, looking to +z; origin between the eyes, on the face."""
    for s in (-1, 1):
        lathe((s * 0.24, 0, 0.02), F, [(0, 0.27), (0.08, 0.27), (0.13, 0.23), (0.13, 0.19), (0.10, 0.19)], "rubber", 32, 40, False)
        lathe((s * 0.24, 0, 0.10), F, [(0, 0.2), (0.012, 0.2), (0.014, 0)], "lens", 28)
        ball((s * 0.20, 0.0, 0.10), (0.10, 0.13, 0.05), "white", 18)
        ball((s * 0.18, -0.01, 0.135), (0.05, 0.07, 0.03), "ink", 14)
        tube([(s * 0.48, 0.02, 0.05), (s * 0.62, 0.03, -0.2), (s * 0.6, 0.03, -0.5)], 0.045, "rubber", 8, 4)
    box((0, 0.02, 0.09), (0.12, 0.12, 0.1), "rubber", 0.03)
    tube([(0.18, -0.36, 0.14), (0.5, -0.38, 0.12), (0.64, -0.2, 0.0), (0.66, 0.4, -0.06), (0.66, 1.15, -0.06)], 0.065, "tow2", 12, 6)
    lathe((0.66, 1.1, -0.06), UP, [(0, 0.075), (0.02, 0.09), (0.22, 0.09), (0.24, 0.075), (0.24, 0.05)], "stripe", 20)
    join("divemask")


# --- The sleepy tree -------------------------------------------------------------------------------

CROWN = [((0, 6.9, 0), 2.35), ((-1.9, 6.3, 0.3), 1.75), ((1.9, 6.4, 0.2), 1.75), ((0.2, 6.3, 1.5), 1.7), ((-0.3, 6.4, -1.5), 1.75),
         ((-1.0, 8.2, 0.4), 1.6), ((1.1, 8.3, -0.2), 1.55), ((0.1, 9.1, 0.1), 1.35)]


def crown(colours, under, seed, dense, long, round_, name):
    rng = random.Random(seed)
    leaves = {c: ([], []) for c in colours}    # one mesh per colour: thousands of leaves one by one take minutes
    for at, r in CROWN:
        ball(at, r * 0.97, under, 22)
        n = int(dense * r * r)
        for q in range(n):
            z = 1 - 2 * (q + 0.5) / n
            a = q * 2.39996
            s = math.sqrt(1 - z * z)
            d = Vector((s * math.cos(a), z, s * math.sin(a)))
            p = Vector(at) + d * r * rng.uniform(0.95, 1.05)
            if any((p - Vector(c)).length < cr * 0.9 for c, cr in CROWN if c != at):
                continue
            leaf = rng.uniform(0.75, 1.15) * long
            side = d.cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized()
            up = side.cross(d).normalized()
            tip = (d * 0.6 + up).normalized()
            wide = side * leaf * round_
            m = p + tip * leaf * 0.8 + d * 0.05
            verts, faces = leaves[rng.choice(colours)]
            b = len(verts)
            verts += [p, m - wide, m + d * 0.05, m + wide, p + tip * leaf * 1.7 + d * 0.02]
            faces += [(b, b + 1, b + 2), (b, b + 2, b + 3), (b + 1, b + 4, b + 2), (b + 2, b + 4, b + 3)]
    for c, (verts, faces) in leaves.items():
        k.add(verts, faces, c, angle=30)
    join(name, (0, 5.0, 0))


def bigtree():
    """A tree with a face, 10.5 m tall; its roots reach 1.5 m under y = 0."""
    lathe((0, -0.35, 0), UP, [(0, 1.0), (0.35, 0.98), (0.8, 0.80), (1.6, 0.68), (3.2, 0.60), (4.6, 0.56), (5.8, 0.34)], "bark", 26, 40)
    rng = random.Random(3)
    for q in range(9):    # roots
        a = 2 * math.pi * q / 9 + 0.2
        out = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-out.z, 0, out.x))
        r = rng.uniform(1.5, 2.1)
        w = rng.uniform(-0.4, 0.4)
        taper([out * 0.6 + Vector((0, 0.35, 0)), out * 1.05 + Vector((0, -0.05, 0)), out * r * 0.85 + side * w * 0.5 + Vector((0, -0.55, 0)), out * r + side * w + Vector((0, -1.15, 0)), out * (r + 0.1) + side * w * 1.6 + Vector((0, -1.55, 0))],
              0.33, 0.05, "bark" if q % 2 else "bark2", 10, 4)
    ball((0, -0.45, 0), (0.95, 0.55, 0.95), "soil", 22)
    for a, y, long in ((0.3, 4.3, 2.2), (2.4, 4.0, 2.3), (4.2, 4.5, 2.1), (5.3, 4.2, 1.8)):    # limbs into the crown
        out = Vector((math.cos(a), 0, math.sin(a)))
        taper([Vector((0, y, 0)) + out * 0.35, Vector((0, y + 0.8, 0)) + out * long * 0.55, Vector((0, y + 1.8, 0)) + out * long * 0.8], 0.32, 0.10, "bark", 10, 4)
    for q in range(16):    # grooves in the bark
        a = q * 2.39996
        if math.sin(a) > 0.35:
            continue
        y = rng.uniform(0.7, 3.3)
        out = Vector((math.cos(a), 0, math.sin(a)))

        def girth(h):
            h += 0.35
            return 0.80 - (h - 0.8) * 0.15 if h < 1.6 else 0.68 - (h - 1.6) * 0.05
        tube([out * girth(y + h) + Vector((0, y + h, 0)) for h in (0, 0.45, 0.9)], 0.04, "bark2", 6, 2)
    # The face: nose (a stub of a branch), cheeks, a sleepy mouth.
    taper([(0, 2.25, 0.55), (0, 2.28, 0.85), (0.02, 2.26, 1.02)], 0.20, 0.15, "bark2", 14, 4)
    for s in (-1, 1):
        ball((s * 0.30, 2.72, 0.57), (0.225, 0.26, 0.12), "white", 24)
        ball((s * 0.42, 2.08, 0.535), (0.13, 0.08, 0.05), "cheek", 16)
        tube([(s * 0.12, 3.10, 0.60), (s * 0.30, 3.18, 0.58), (s * 0.48, 3.08, 0.48)], 0.05, "bark2", 8, 3)
    tube([(math.sin(a) * 0.24, 1.96 - math.cos(a) * 0.15, 0.66 - abs(a) * 0.03) for a in (math.radians(-80 + 16 * q) for q in range(11))], 0.04, "ink", 8, 2)
    join("trunk")
    for s in (-1, 1):
        ball((s * 0.285, 2.70, 0.675), (0.115, 0.15, 0.05), "ink", 18)
        ball((s * 0.255, 2.76, 0.72), (0.04, 0.04, 0.02), "white", 10)
    join("pupils", (0, 2.7, 0.6))
    for s in (-1, 1):
        ball((s * 0.30, 2.72, 0.585), (0.25, 0.285, 0.145), "bark", 24)
        tube([(s * 0.30 - 0.2, 2.62, 0.70), (s * 0.30, 2.52, 0.735), (s * 0.30 + 0.2, 2.62, 0.70)], 0.028, "ink", 6, 3)
    join("lids", (0, 2.98, 0.55))
    crown(("leafa", "leafb", "leafa"), "leafc", 5, 95, 0.36, 0.5, "leaves")
    crown(("blos", "blos2", "blos"), "blos3", 8, 105, 0.27, 0.8, "blossom")


def apple():
    lathe((0, 0, 0), UP, [(0.06, 0.0), (0.02, 0.10), (0.06, 0.24), (0.24, 0.36), (0.42, 0.37), (0.56, 0.28), (0.60, 0.14), (0.54, 0.04), (0.52, 0.0)], "apple", 28, 60)
    tube([(0, 0.52, 0), (0.02, 0.66, 0), (0.07, 0.76, 0)], 0.025, "twig", 8, 3)
    add([Vector((0.03, 0.66, 0)), Vector((0.16, 0.78, 0.09)), Vector((0.36, 0.80, 0)), Vector((0.18, 0.70, -0.09))], [(0, 1, 2, 3), (3, 2, 1, 0)], "leafb")
    join("apple")


TOYS = {"abschlepper": abschlepper, "towarm": towarm, "icevan": icevan, "icewheel": icewheel, "donut": donut, "pizza": pizza, "cookie": cookie,
        "melon": melon, "scoop": scoop, "sandwall": sandwall, "handpump": handpump, "divemask": divemask, "bigtree": bigtree, "apple": apple}
HOMES = {"abschlepper": "karts"}
models = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models")
for toy, maker in TOYS.items():
    if args.only in ("", toy):
        k.build_all({toy: maker}, "", os.path.join(models, HOMES[toy]) if toy in HOMES else args.out)
