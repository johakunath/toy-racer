"""Build what the Kiez-Einsatz evening "Große Baustelle" needs: the concrete mixer and the crane a
driver sits in, the mixer's chute, the crane's long boom and hook, the house in parts (each hangs from
the middle of its top), the site's fence, sign and cabin, and the mole who is the foreman.

    blender -b --python tools/blender/build_site_toys.py -- --out assets/models/rescue [--only house]

The vehicles go to assets/models/karts, the mole to assets/models/garden, whatever --out says. Game
coordinates as in build_open_karts.py, whose helpers it uses: x to the side, y up, z to the front, metres.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_open_karts as k  # noqa: E402
from build_open_karts import (add, apply, args, ball, box, cut, cyl, extrude, headlight, join, lathe, loft, loops, seat,  # noqa: E402
                              text, tube, turn)
from mathutils import Vector  # noqa: E402

k.COLOURS.update({
    "mixer": ("14a9bd", 0.28, 0.0), "drum": ("fdf6e6", 0.35, 0.0), "swirl": ("ff7a14", 0.3, 0.0), "crane": ("6cc227", 0.28, 0.0),
    "boom": ("ffc21e", 0.3, 0.0), "steel": ("9aa3b2", 0.4, 0.3), "ink": ("23263a", 0.35, 0.0), "cheek": ("ff8f7a", 0.6, 0.0),
    "stripe": ("e5352b", 0.35, 0.0), "wall": ("ffd35c", 0.7, 0.0), "wallin": ("fff1c9", 0.8, 0.0), "base": ("c98a5a", 0.8, 0.0),
    "tile": ("e2452f", 0.45, 0.0), "tile2": ("c93a29", 0.45, 0.0), "trim": ("fffaf0", 0.45, 0.0), "door": ("2f7fe8", 0.35, 0.0),
    "lid": ("37b26c", 0.4, 0.0), "brick": ("d8694a", 0.75, 0.0), "loo": ("2f8fe6", 0.35, 0.0), "looroof": ("f4f8fc", 0.35, 0.0),
    "fur": ("6a4a3c", 0.95, 0.0), "furlight": ("b08a6c", 0.95, 0.0), "pink": ("ff9d9a", 0.6, 0.0), "helmet": ("ffc21e", 0.25, 0.0),
    "helmet2": ("ffe07a", 0.3, 0.0), "vest": ("ff7a14", 0.7, 0.0), "wood": ("c98f52", 0.65, 0.0), "tongue": ("ff6f7d", 0.5, 0.0),
    "leaf": ("4fae3c", 0.7, 0.0), "petal": ("ff5f8f", 0.6, 0.0),
})
F = (0, 0, 1)
UP = (0, 1, 0)
R = (1, 0, 0)


def front_face(z, y, s, x=0.0):
    """Eyes, smile and cheeks on a front that looks to +z."""
    for side in (-1, 1):
        ball((x + side * 0.15 * s, y, z), (0.09 * s, 0.115 * s, 0.04 * s), "white", 20)
        ball((x + side * 0.14 * s, y - 0.005 * s, z + 0.03 * s), (0.05 * s, 0.07 * s, 0.03 * s), "ink", 16)
        ball((x + side * 0.125 * s, y + 0.03 * s, z + 0.052 * s), 0.018 * s, "white", 10)
        ball((x + side * 0.29 * s, y - 0.13 * s, z - 0.005 * s), (0.06 * s, 0.04 * s, 0.025 * s), "cheek", 14)
    tube([(x + math.sin(a) * 0.15 * s, y - 0.10 * s - math.cos(a) * 0.09 * s, z + 0.012 * s) for a in (math.radians(-75 + 15 * q) for q in range(11))], 0.018 * s, "ink", 8, 2)


# --- The two vehicles --------------------------------------------------------------------------

def betonmischer():
    front = loft([(0.12, 0.38, 0.30, 0.2), (0.4, 0.38, 0.315, 0.21), (0.66, 0.37, 0.31, 0.2), (0.79, 0.35, 0.285, 0.165), (0.83, 0.34, 0.23, 0.12)], "mixer", 6)
    cut(front, box((0, 0.66, 0.29), (0.48, 0.46, 0.42), "dark", 0.05))
    front_face(0.835, 0.42, 0.62)
    box((0, 0.19, -0.02), (0.58, 0.08, 1.5), "dark", 0.02)
    box((0, 0.21, 0.855), (0.66, 0.085, 0.07), "chrome", 0.03)
    for s in (-1, 1):
        headlight((s * 0.265, 0.30, 0.80), 0.042)
        box((s * 0.33, 0.19, 0.24), (0.08, 0.03, 0.32), "chrome", 0.01)
        box((s * 0.318, 0.36, 0.40), (0.012, 0.05, 0.50), "white", 0.004)
        # The cradle that carries the drum.
        extrude([(-0.62, 0.22), (-0.44, 0.22), (-0.50, 0.66), (-0.58, 0.66)], s * 0.27 - 0.025, s * 0.27 + 0.025, "mixer", 0.012)
        cyl((s * 0.10, 0.52, -0.60), (s * 0.27, 0.56, -0.54), 0.05, "steel")
        box((s * 0.24, 0.30, -0.80), (0.08, 0.09, 0.03), "tail", 0.01)
        tube([(s * 0.24, 0.24, -0.70), (s * 0.24, 0.78, -0.80), (s * 0.12, 0.88, -0.82)], 0.02, "steel", 10)
    box((0, 0.36, 0.10), (0.34, 0.26, 0.10), "mixer", 0.03)
    lathe((0, 0.86, 0.13), UP, [(0, 0.05), (0.012, 0.05), (0.014, 0.042), (0.055, 0.04), (0.078, 0.026), (0.085, 0.0)], "orange", 24, 60)
    tube([(-0.2, 0.52, 0.11), (-0.17, 0.80, 0.12), (0, 0.85, 0.13), (0.17, 0.80, 0.12), (0.2, 0.52, 0.11)], 0.022, "chrome", 10)
    # Filler funnel and the little chute at the back.
    lathe((0, 0.90, -0.82), UP, [(0, 0.05), (0.13, 0.15), (0.14, 0.14), (0.03, 0.04)], "steel", 28, 40, False)
    box((0, 0.60, -0.88), (0.18, 0.03, 0.22), "swirl", 0.012, turn(rx=-35))
    for s in (-1, 1):
        box((s * 0.09, 0.63, -0.88), (0.02, 0.07, 0.22), "swirl", 0.008, turn(rx=-35))
    seat((0, 0.32, 0.20), 0.36, 0.3, "black")
    join("body")
    a, b = Vector((0, 0.50, 0.06)), Vector((0, 0.80, -0.82))
    axis = (b - a).normalized()
    long = (b - a).length
    prof = [(0.0, 0.0), (0.005, 0.15), (0.05, 0.215), (0.22, 0.30), (0.42, 0.315), (0.62, 0.25), (0.84, 0.145), (long, 0.135), (long, 0.10), (long - 0.08, 0.09)]
    lathe(a, axis, prof, "drum", 48)
    side = Vector((1, 0, 0))
    over = axis.cross(side).normalized()

    def radius(t):
        for q in range(1, len(prof) - 2):
            if t <= prof[q][0]:
                f = (t - prof[q - 1][0]) / max(1e-6, prof[q][0] - prof[q - 1][0])
                return prof[q - 1][1] + (prof[q][1] - prof[q - 1][1]) * f
        return 0.135
    for start in (0.0, math.pi):
        pts = []
        for q in range(46):
            t = 0.06 + 0.76 * q / 45
            w = start + 2.6 * math.pi * q / 45
            pts.append(a + axis * t + (side * math.cos(w) + over * math.sin(w)) * (radius(t) + 0.004))
        tube(pts, 0.026, "swirl", 10, 1, smooth=False)
    lathe(a + axis * (long - 0.02), axis, [(0, 0.15), (0.03, 0.155), (0.05, 0.14)], "swirl", 40, 40, False)
    join("drum", tuple(a))
    w = dict(r=0.17, w=0.14, hub="white", rim=0.6, spokes=0, cap="orange")
    k.wheels(dict(at=(0.31, 0.17, 0.52), **w), dict(at=(0.31, 0.17, -0.46), **w))


def kran():
    front = loft([(0.02, 0.36, 0.30, 0.17), (0.35, 0.37, 0.315, 0.2), (0.62, 0.37, 0.31, 0.2), (0.77, 0.35, 0.285, 0.165), (0.81, 0.34, 0.23, 0.12)], "crane", 6)
    cut(front, box((0, 0.65, 0.26), (0.48, 0.46, 0.42), "dark", 0.05))
    front_face(0.815, 0.42, 0.62)
    box((0, 0.19, -0.02), (0.58, 0.08, 1.5), "dark", 0.02)
    box((0, 0.21, 0.835), (0.66, 0.085, 0.07), "boom", 0.03)
    loft([(-0.80, 0.33, 0.28, 0.09), (-0.74, 0.34, 0.315, 0.12), (-0.30, 0.34, 0.315, 0.12), (-0.02, 0.34, 0.30, 0.11)], "crane", 6)
    for s in (-1, 1):
        headlight((s * 0.265, 0.30, 0.78), 0.042)
        box((s * 0.318, 0.36, 0.38), (0.012, 0.05, 0.46), "white", 0.004)
        box((s * 0.24, 0.32, -0.81), (0.08, 0.09, 0.03), "tail", 0.01)
        for z in (0.02, -0.76):    # feet, folded in
            box((s * 0.325, 0.27, z), (0.05, 0.08, 0.10), "boom", 0.012)
            cyl((s * 0.335, 0.12, z), (s * 0.335, 0.27, z), 0.02, "chrome")
            lathe((s * 0.335, 0.10, z), UP, [(0, 0.045), (0.02, 0.045), (0.03, 0.02)], "dark", 20)
        for q in range(4):
            box((s * 0.318, 0.36, -0.14 - q * 0.17), (0.012, 0.07, 0.09), "ink" if q % 2 else "boom", 0.004)
    seat((0, 0.32, 0.17), 0.36, 0.3, "black")
    join("body")
    # The turret with its counterweight, and the boom folded over the back (the job swaps it for the long one).
    lathe((0, 0.45, -0.36), UP, [(0, 0.21), (0.05, 0.21), (0.06, 0.18), (0.08, 0.18)], "steel", 36)
    box((0, 0.62, -0.50), (0.42, 0.20, 0.30), "crane", 0.05)
    box((0, 0.62, -0.69), (0.44, 0.22, 0.12), "ink", 0.03)
    extrude([(-0.52, 0.62), (-0.30, 0.62), (0.10, 0.96), (0.80, 1.16), (0.78, 1.25), (0.02, 1.07), (-0.50, 0.80)], -0.06, 0.06, "boom", 0.018)
    for q in range(3):
        z = 0.22 + q * 0.2
        box((0, 1.035 + q * 0.058, z), (0.128, 0.105, 0.07), "ink", 0.01, turn(rx=-16))
    cyl((-0.05, 1.19, 0.80), (0.05, 1.19, 0.80), 0.05, "steel")
    cyl((0, 1.16, 0.84), (0, 0.98, 0.84), 0.008, "ink", bevel=0.0)
    ball((0, 0.96, 0.84), (0.045, 0.045, 0.045), "stripe", 18)
    tube([(0, 0.93, 0.84), (0, 0.88, 0.84), (0.035, 0.85, 0.84), (0.05, 0.88, 0.84)], 0.013, "steel", 8)
    lathe((0, 0.72, -0.50), UP, [(0, 0.05), (0.012, 0.05), (0.014, 0.042), (0.055, 0.04), (0.078, 0.026), (0.085, 0.0)], "orange", 24, 60)
    join("on-boom")
    w = dict(r=0.17, w=0.14, hub="white", rim=0.6, spokes=0, cap="yellow")
    k.wheels(dict(at=(0.31, 0.17, 0.50), **w), dict(at=(0.31, 0.17, -0.48), **w))


# --- The jobs' long tools, in the scene's metres ------------------------------------------------

def chute():
    """The mixer's trough, one metre along +z from its hinge (the job stretches it)."""
    n = 14
    rings = []
    for z in (0.0, 1.0):
        ring = []
        for q in range(n + 1):
            a = math.radians(-100 + 200 * q / n)
            ring.append(Vector((math.sin(a) * 0.62, -math.cos(a) * 0.5 + 0.34, z)))
        for q in range(n + 1):
            a = math.radians(100 - 200 * q / n)
            ring.append(Vector((math.sin(a) * 0.54, -math.cos(a) * 0.42 + 0.34, z)))
        rings.append(ring)
    loops(rings, "swirl", bevel=0.01)
    join("trough")
    n = 24
    lathe((0, -0.5, 0), UP, [(0, 0.34), (0.4, 0.34), (0.42, 0.28), (0.6, 0.26)], "steel", 32)
    join("hinge")


def boom():
    """Turret and three sections that slide out along +z from the hinge: boom-a 6 m, b and c 5.5 m."""
    lathe((0, -1.15, 0), UP, [(0, 1.0), (0.28, 1.0), (0.34, 0.85), (0.5, 0.82)], "steel", 48)
    box((0, 0.0, -0.75), (1.7, 1.25, 1.7), "crane", 0.2)
    box((0, 0.0, -1.85), (1.8, 1.35, 0.7), "ink", 0.12)
    for s in (-1, 1):
        extrude([(-0.6, -0.6), (0.55, -0.6), (0.3, 0.35), (-0.3, 0.35)], s * 0.62 - 0.1, s * 0.62 + 0.1, "crane", 0.05)
        cyl((s * 0.55, 0, 0), (s * 0.76, 0, 0), 0.26, "steel", bevel=0.03)
    join("turret")
    for name, w, long, colour in (("boom-a", 0.42, 6.0, "boom"), ("boom-b", 0.33, 5.5, "boom"), ("boom-c", 0.25, 5.5, "boom")):
        box((0, 0, long / 2 - (0.3 if name == "boom-a" else 0)), (w * 2, w * 2.3, long + (0.6 if name == "boom-a" else 0)), colour, 0.07)
        for q in range(int(long)):
            if q % 2:
                box((0, 0, q + 0.5), (w * 2 + 0.03, w * 2.3 + 0.03, 0.42), "ink", 0.03)
        box((0, 0, long), (w * 2 + 0.12, w * 2.3 + 0.12, 0.22), "steel", 0.05)
        if name == "boom-c":
            for s in (-1, 1):
                extrude([(5.3, -0.3), (6.0, -0.75), (6.25, -0.55), (5.9, 0.25), (5.3, 0.3)], s * 0.2 - 0.05, s * 0.2 + 0.05, "steel", 0.02)
            lathe((-0.13, -0.45, 6.0), R, [(0, 0.3), (0.04, 0.33), (0.13, 0.24), (0.22, 0.33), (0.26, 0.3)], "stripe", 32)
        join(name)


def hook():
    """The pulley block and the hook, hanging down from the end of the cable."""
    lathe((-0.2, -0.25, 0), R, [(0, 0.34), (0.05, 0.42), (0.35, 0.42), (0.4, 0.34)], "stripe", 36)
    lathe((-0.23, -0.25, 0), R, [(0, 0.12), (0.46, 0.12)], "steel", 20)
    box((0, -0.25, 0), (0.42, 0.16, 0.86), "trim", 0.03)
    cyl((0, -0.6, 0), (0, -0.85, 0), 0.09, "steel")
    tube([(0, -0.8, 0), (0, -1.0, 0.02), (0, -1.18, 0.16), (0, -1.42, 0.12), (0, -1.5, -0.1), (0, -1.36, -0.28), (0, -1.2, -0.26)], 0.085, "steel", 14)
    join("hook")


# --- The house ---------------------------------------------------------------------------------

W, D, H, TOP = 3.5, 2.5, 3.4, 6.1      # half width, half depth, wall height, ridge height


def wall_gable(z, front):
    """Front or back wall with its triangle; the front has eyes and a mouth."""
    out = 1 if front else -1
    pts = [(-W, 0), (W, 0), (W, H), (0, TOP - 0.12), (-W, H)]
    v = [Vector((x, y, z - 0.17)) for x, y in pts] + [Vector((x, y, z + 0.17)) for x, y in pts]
    n = len(pts)
    o = add(v, [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(q, (q + 1) % n, n + (q + 1) % n, n + q) for q in range(n)], "wall", 0.05)
    box((0, 0.24, z + out * 0.03), (2 * W + 0.06, 0.48, 0.4), "base", 0.05)
    if front:
        apply(o)
        cut(o, box((0, 1.0, z), (1.7, 2.3, 1.0), "wallin", 0.02))
        cut(o, cyl((0, 2.15, z - 0.6), (0, 2.15, z + 0.6), 0.85, "wallin", n=40, bevel=0))
        # The door frame: a round arch.
        tube([(-0.92, 0.1, z + 0.17), (-0.92, 1.2, z + 0.17)] + [(-0.92 * math.cos(a), 2.15 + 0.92 * math.sin(a), z + 0.17) for a in (math.pi * q / 10 for q in range(11))] + [(0.92, 1.2, z + 0.17), (0.92, 0.1, z + 0.17)],
             0.11, "trim", 14, 3)
        for s in (-1, 1):    # the eyes: round windows
            lathe((s * 2.05, 2.35, z + 0.1), F, [(0, 0.86), (0.16, 0.86), (0.2, 0.78), (0.2, 0.7), (0.12, 0.68)], "trim", 48)
            lathe((s * 2.05, 2.35, z + 0.12), F, [(0, 0.7), (0.06, 0.7), (0.1, 0.5), (0.115, 0.0)], "white", 48)
            box((s * 2.05, 1.36, z + 0.34), (1.6, 0.26, 0.42), "wood", 0.05)
            for q in range(5):
                x = s * 2.05 - 0.6 + q * 0.3
                ball((x, 1.56, z + 0.36), (0.17, 0.14, 0.17), "leaf", 12)
                ball((x, 1.72, z + 0.4), (0.11, 0.1, 0.11), ("petal", "yellow", "white")[q % 3], 14)
        lathe((0, 4.45, z + 0.12), F, [(0, 0.5), (0.12, 0.5), (0.15, 0.43), (0.08, 0.4), (0.08, 0)], "trim", 36)
        heart = k.heart((0, 4.45, z + 0.24), F, UP, 0.28, "stripe")
    else:
        for s in (-1, 1):
            box((s * 1.7, 2.0, z - 0.17), (1.2, 1.3, 0.12), "trim", 0.04)
            box((s * 1.7, 2.0, z - 0.21), (1.0, 1.1, 0.10), "glass", 0.02)


def house():
    wall_gable(-D, False)
    join("part-back", (0, TOP - 0.1, -D))
    for s, name in ((-1, "part-left"), (1, "part-right")):
        box((s * (W - 0.17), H / 2, 0), (0.34, H, 2 * D - 0.36), "wall", 0.05)
        box((s * (W - 0.14), 0.24, 0), (0.4, 0.48, 2 * D - 0.3), "base", 0.05)
        box((s * W, 2.0, 0), (0.12, 1.35, 1.5), "trim", 0.04)
        box((s * (W + 0.03), 2.0, 0), (0.1, 1.1, 1.25), "glass", 0.02)
        box((s * (W + 0.06), 2.0, 0), (0.08, 1.1, 0.09), "trim", 0.01)
        join(name, (s * (W - 0.17), H, 0))
    wall_gable(D, True)
    join("part-front", (0, TOP - 0.1, D))
    # The roof: two halves with rows of round tiles.
    slope = math.atan2(TOP - H, W)
    long = (W + 0.55) / math.cos(slope)
    for s, name in ((-1, "part-roofl"), (1, "part-roofr")):
        down = Vector((s * math.cos(slope), -math.sin(slope), 0))
        up = Vector((s * math.sin(slope), math.cos(slope), 0))
        ridge = Vector((0, TOP + 0.02, 0))
        mid = ridge + down * (long / 2)
        box(tuple(mid + up * 0.06), (long, 0.16, 2 * D + 1.1), "tile2", 0.03, turn(rz=-s * math.degrees(slope)))
        rows = 7
        for q in range(rows):
            for c in range(9):
                z = -D - 0.35 + (2 * D + 0.7) * (c + (0.5 if q % 2 else 0.0)) / 8.5
                if z > D + 0.45:
                    continue
                p = ridge + down * (0.42 + (long - 0.5) * q / (rows - 1)) + up * (0.17 - 0.0 * q)
                ball((p.x, p.y, z), (0.38, 0.13, 0.33), "tile" if (q + c) % 3 else "tile2", 12)
        box(tuple(ridge + down * long + up * 0.02), (0.2, 0.26, 2 * D + 1.2), "trim", 0.05, turn(rz=-s * math.degrees(slope)))
        for z in (-D - 0.55, D + 0.55):
            box(tuple(mid + up * 0.05 + Vector((0, 0, z))), (long, 0.3, 0.14), "trim", 0.04, turn(rz=-s * math.degrees(slope)))
        if s > 0:
            cyl((0, TOP + 0.2, -D - 0.62), (0, TOP + 0.2, D + 0.62), 0.2, "tile2", bevel=0.05)
        top = ridge + down * (long / 2) + up * 0.3
        join(name, tuple(top))
    x = 1.75
    box((x, 5.35, -0.9), (0.95, 2.2, 0.95), "brick", 0.05)
    for q in range(4):
        box((x, 4.9 + q * 0.42, -0.9), (0.98, 0.05, 0.98), "trim", 0.01)
    box((x, 6.5, -0.9), (1.2, 0.26, 1.2), "trim", 0.06)
    lathe((x, 6.6, -0.9), UP, [(0, 0.34), (0.35, 0.3), (0.36, 0.22), (0.1, 0.22)], "tile2", 28)
    join("part-chimney", (x, 6.96, -0.9))
    # The door, hinged on its left; and what wakes up at the end.
    v = [(-0.82, 0.12), (0.82, 0.12), (0.82, 2.15)] + [(0.82 * math.cos(a), 2.15 + 0.82 * math.sin(a)) for a in (math.pi * q / 12 for q in range(1, 12))] + [(-0.82, 2.15)]
    n = len(v)
    add([Vector((x, y, D - 0.08)) for x, y in v] + [Vector((x, y, D + 0.08)) for x, y in v], [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(q, (q + 1) % n, n + (q + 1) % n, n + q) for q in range(n)], "door", 0.03)
    for q in (-0.4, 0, 0.4):
        box((q, 1.35, D + 0.09), (0.04, 2.3, 0.03), "ink", 0.008)
    ball((0.58, 1.3, D + 0.16), 0.1, "gold", 18)
    join("part-door", (-0.82, 2.9, D))
    for s in (-1, 1):
        ball((s * 2.05 - s * 0.12, 2.33, D + 0.25), (0.34, 0.4, 0.1), "ink", 26)
        ball((s * 2.05 - s * 0.12 + 0.12, 2.5, D + 0.33), (0.1, 0.12, 0.05), "white", 14)
    join("pupils", (0, 2.35, D))
    for s in (-1, 1):
        v = [(math.cos(a) * 0.72, math.sin(a) * 0.72) for a in (2 * math.pi * q / 40 for q in range(40))]
        add([Vector((s * 2.05 + x, 2.35 + y, D + 0.26)) for x, y in v] + [Vector((s * 2.05 + x * 0.94, 2.35 + y * 0.94, D + 0.36)) for x, y in v],
            [tuple(range(39, -1, -1)), tuple(range(40, 80))] + [(q, (q + 1) % 40, 40 + (q + 1) % 40, 40 + q) for q in range(40)], "lid", 0.01)
        for q in range(4):
            box((s * 2.05, 1.95 + q * 0.27, D + 0.37), (1.0 if q in (1, 2) else 0.8, 0.06, 0.03), "trim", 0.012)
    join("lids", (0, 3.07, D + 0.3))


# --- The site ----------------------------------------------------------------------------------

def fence():
    for s in (-1, 1):
        box((s * 1.0, 0.07, 0), (0.24, 0.14, 0.8), "ink", 0.04)
        box((s * 1.0, 0.65, 0), (0.1, 1.15, 0.1), "steel", 0.02)
        lathe((s * 1.0, 1.24, 0), UP, [(0, 0.12), (0.03, 0.12), (0.04, 0.1), (0.15, 0.09), (0.2, 0.0)], "orange", 24, 60)
    for y in (1.0, 0.55):
        for q in range(8):
            box((-1.05 + q * 0.3, y, 0.07), (0.3, 0.28, 0.07), "stripe" if q % 2 else "trim", 0.0)
    join("fence")


def sign():
    """The mole digs: a round-cornered triangle on two legs."""
    for s in (-1, 1):
        cyl((s * 0.7, 0, -0.05), (s * 0.7, 1.5, -0.05), 0.08, "steel")
    r = [(-1.35, 1.1), (1.35, 1.1), (0, 3.3)]
    for grow, colour, z in ((1.0, "stripe", 0.0), (0.72, "boom", 0.06)):
        c = (0, 1.83)
        p = [Vector((c[0] + (x - c[0]) * grow, c[1] + (y - c[1]) * grow, z)) for x, y in r]
        q = [v + Vector((0, 0, 0.08)) for v in p]
        add(p + q, [(2, 1, 0), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], colour, 0.03)
    ball((0.12, 1.62, 0.16), (0.33, 0.27, 0.04), "ink", 20)
    ball((-0.22, 1.86, 0.16), (0.19, 0.17, 0.04), "ink", 18)
    ball((-0.22, 2.0, 0.17), (0.2, 0.12, 0.05), "stripe", 18)
    cyl((-0.62, 1.32, 0.17), (0.2, 1.95, 0.17), 0.035, "ink")
    ball((0.62, 1.42, 0.16), (0.24, 0.13, 0.04), "ink", 16)
    join("sign")


def loo():
    """The blue cabin every building site has, with a heart in its door; the door is hinged on its left."""
    box((0, 0.1, 0), (1.9, 0.2, 1.9), "ink", 0.04)
    box((0, 1.6, -0.88), (1.8, 2.9, 0.1), "loo", 0.02)
    for s in (-1, 1):
        box((s * 0.88, 1.6, 0), (0.1, 2.9, 1.8), "loo", 0.02)
        box((s * 0.80, 1.6, 0.88), (0.2, 2.9, 0.1), "loo", 0.02)
    for q in range(4):
        for s in (-1, 1):
            box((s * 0.94, 1.6, -0.6 + q * 0.4), (0.05, 2.4, 0.12), "looroof", 0.02)
    box((0, 0.9, -0.3), (1.5, 0.12, 1.0), "looroof", 0.03)
    loft([(-1.0, 3.12, 0.95, 0.12), (-0.9, 3.16, 1.02, 0.18), (0.9, 3.16, 1.02, 0.18), (1.0, 3.12, 0.95, 0.12)], "looroof", 5)
    cyl((0.6, 3.1, -0.6), (0.6, 3.7, -0.6), 0.1, "looroof")
    join("cabin")
    box((0, 1.62, 0.9), (1.36, 2.75, 0.1), "loo", 0.03)
    box((0, 1.62, 0.94), (1.12, 2.5, 0.06), "looroof", 0.03)
    k.heart((0, 2.35, 0.99), F, UP, 0.26, "stripe")
    ball((0.46, 1.4, 1.0), 0.08, "ink", 14)
    join("loodoor", (-0.68, 0.2, 0.9))


def bags():
    rng = random.Random(4)
    box((0, 0.08, 0), (2.0, 0.16, 1.4), "wood", 0.02)
    for q, (x, y, z) in enumerate(((-0.5, 0.36, -0.3), (0.5, 0.36, -0.3), (-0.5, 0.36, 0.35), (0.5, 0.36, 0.35), (0, 0.74, 0), (0.1, 0.74, 0.5))):
        loft([(z - 0.32, y, 0.36, 0.1), (z - 0.2, y, 0.47, 0.2), (z + 0.2, y, 0.47, 0.2), (z + 0.32, y, 0.36, 0.1)], "trim" if q % 2 else "looroof", 4, 28, 4)
        box((x * 0, y + 0.19, z), (0.4, 0.03, 0.3), "mixer", 0.01)
    join("bags")


def helmet():
    """One metre wide: for anybody's head, its rim at y = 0."""
    lathe((0, 0, 0), UP, [(-0.02, 0.5), (0.03, 0.5), (0.05, 0.42), (0.18, 0.4), (0.3, 0.3), (0.38, 0.14), (0.4, 0.0)], "helmet", 40, 50)
    ball((0, 0.02, 0.36), (0.3, 0.04, 0.26), "helmet", 24)
    box((0, 0.30, -0.01), (0.12, 0.2, 0.7), "helmet2", 0.05)
    join("helmet")


def mole():
    ball((0, 0.80, 0), (0.78, 0.86, 0.68), "fur", 40)
    ball((0, 1.42, 0.08), (0.62, 0.56, 0.56), "fur", 36)
    ball((0, 0.72, 0.26), (0.56, 0.66, 0.5), "furlight", 32)
    ball((0, 1.30, 0.52), (0.33, 0.25, 0.33), "furlight", 28)
    ball((0, 1.37, 0.85), (0.14, 0.12, 0.12), "pink", 22)
    tube([(-0.16, 1.20, 0.80), (0, 1.13, 0.84), (0.16, 1.20, 0.80)], 0.022, "ink", 8)
    box((0, 1.09, 0.80), (0.16, 0.13, 0.05), "white", 0.015)
    for s in (-1, 1):
        ball((s * 0.22, 1.56, 0.55), (0.12, 0.15, 0.08), "white", 20)
        ball((s * 0.21, 1.55, 0.61), (0.07, 0.09, 0.05), "ink", 16)
        ball((s * 0.19, 1.59, 0.655), 0.022, "white", 10)
        ball((s * 0.36, 1.32, 0.50), (0.09, 0.06, 0.04), "cheek", 14)
        ball((s * 0.46, 1.72, -0.02), (0.14, 0.15, 0.07), "pink", 18)
        # Broad digging hands, wide open.
        tube([(s * 0.62, 1.02, 0.16), (s * 0.86, 0.92, 0.32), (s * 0.94, 1.08, 0.46)], 0.16, "fur", 18)
        ball((s * 0.95, 1.16, 0.50), (0.22, 0.22, 0.10), "pink", 22)
        for q in (-1, 0, 1):
            ball((s * 0.95 + q * 0.13, 1.39 - abs(q) * 0.04, 0.52), (0.055, 0.13, 0.05), "white", 14)
        ball((s * 0.34, 0.08, 0.30), (0.24, 0.12, 0.34), "pink", 20)
        # An orange vest over the shoulders.
        tube([(s * 0.30, 1.14, 0.60), (s * 0.40, 0.80, 0.73), (s * 0.42, 0.45, 0.62)], 0.075, "vest", 10)
    join("mole")
    lathe((0, 1.78, 0.04), (0, 1, -0.08), [(-0.02, 0.64), (0.04, 0.64), (0.06, 0.54), (0.22, 0.51), (0.38, 0.38), (0.48, 0.18), (0.5, 0.0)], "helmet", 44, 50)
    ball((0, 1.80, 0.50), (0.38, 0.05, 0.3), "helmet", 24)
    box((0, 2.16, 0.0), (0.15, 0.25, 0.86), "helmet2", 0.06)
    join("helmet", (0, 1.78, 0.04))


TOYS = {"chute": chute, "boom": boom, "hook": hook, "house": house, "fence": fence, "sitesign": sign, "loo": loo, "bags": bags, "helmet": helmet}
os.makedirs(os.path.abspath(args.out), exist_ok=True)
k.build_all(TOYS, args.only, args.out)
k.build_all({"betonmischer": betonmischer, "kran": kran}, args.only, os.path.join(args.out, "..", "karts"))
k.build_all({"mole": mole}, args.only, os.path.join(args.out, "..", "garden"))
