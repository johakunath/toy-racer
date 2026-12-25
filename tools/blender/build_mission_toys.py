"""Build what the third evening of the helpers needs (Kiez-Einsatz): the launch pad with its tower,
the numbers of the countdown, the parachute, the magnifying glass and the hiding places of the
search for the lost teddy.

    blender -b --python tools/blender/build_mission_toys.py -- --out assets/models/rescue [--only pad]

Game coordinates as in build_open_karts.py, whose helpers it uses: x to the side, y up, z to the
front, metres.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_open_karts as k  # noqa: E402
from build_open_karts import (apply, args, ball, box, cut, cyl, join, lathe, loops, text, tube, turn)  # noqa: E402
from mathutils import Vector  # noqa: E402

k.COLOURS.update({
    "steel": ("aab4c4", 0.4, 0.2), "deck": ("8d97a8", 0.7, 0.0), "deck2": ("6d7788", 0.7, 0.0), "warn": ("ffc21e", 0.35, 0.0),
    "tower": ("e8412f", 0.35, 0.0), "wood": ("c98645", 0.65, 0.0), "wood2": ("a5652c", 0.7, 0.0), "bark": ("8a5a34", 0.9, 0.0),
    "ringwood": ("ecc48c", 0.75, 0.0), "leaf": ("4fae3c", 0.8, 0.0), "leaf2": ("6cc84a", 0.8, 0.0), "leaf3": ("3a9434", 0.85, 0.0),
    "berry": ("ff5a6e", 0.3, 0.0), "tin": ("4aa3ee", 0.25, 0.1), "tin2": ("f7fbff", 0.3, 0.0), "card": ("d9a765", 0.85, 0.0),
    "card2": ("c18f4e", 0.9, 0.0), "tape": ("f3e2b0", 0.5, 0.0), "brass": ("ffc93c", 0.25, 0.35), "handle": ("b5432f", 0.3, 0.0),
    "p1": ("ff5a4f", 0.7, 0.0), "p2": ("fff6e6", 0.7, 0.0), "p3": ("3f97f0", 0.7, 0.0), "p4": ("ffcb2e", 0.7, 0.0), "cord": ("f5efe0", 0.8, 0.0),
    "n0": ("ff4b3e", 0.25, 0.0), "n1": ("ff8a1f", 0.25, 0.0), "n2": ("ffc61a", 0.25, 0.0), "n3": ("35b84a", 0.25, 0.0), "n4": ("ff4fa3", 0.25, 0.0), "n5": ("9a62ee", 0.25, 0.0),
    "earth": ("9b6a3e", 0.95, 0.0), "earth2": ("7f5430", 0.95, 0.0),
    "gift": ("8b5cf0", 0.4, 0.0), "gift2": ("7a49e6", 0.4, 0.0), "dots": ("d9c8ff", 0.5, 0.0), "ribbon": ("ffcf33", 0.3, 0.0),
    "wicker": ("dcae6c", 0.8, 0.0), "wicker2": ("b98343", 0.85, 0.0), "sock": ("ff5a6e", 0.85, 0.0), "sock2": ("fff6e6", 0.85, 0.0),
})
UP = (0, 1, 0)


def pad():
    """A round launch pad, 9 m wide, 0.5 m high."""
    lathe((0, 0, 0), UP, [(0, 4.7), (0.3, 4.55), (0.5, 4.4), (0.5, 3.6), (0.44, 3.55), (0.44, 0.0)], "deck", 64, 40)
    lathe((0, 0.40, 0), UP, [(0, 3.0), (0.09, 3.0), (0.09, 2.6), (0, 2.6)], "warn", 64, 40, False)
    lathe((0, 0.40, 0), UP, [(0, 1.5), (0.07, 1.5), (0.07, 0)], "deck2", 48, 40)
    for q in range(16):
        a = 2 * math.pi * q / 16
        c, s = math.cos(a), math.sin(a)
        box((c * 4.0, 0.51, s * 4.0), (0.72, 0.08, 0.5), "warn" if q % 2 else "seat", 0.02, turn(ry=-math.degrees(a)))
        if q % 2 == 0:
            ball((c * 4.42, 0.56, s * 4.42), 0.13, "red" if q % 4 else "warn", 14)
    join("pad")


def tower():
    """The red tower beside the rocket with two arms (nodes) that swing away. The arms point to +x."""
    top = 10.6
    for x in (-0.75, 0.75):
        for z in (-0.75, 0.75):
            cyl((x, 0.0, z), (x, top, z), 0.14, "tower")
    levels = 5
    for q in range(levels + 1):
        y = 0.4 + (top - 0.6) * q / levels
        for a, b in (((-0.75, -0.75), (0.75, -0.75)), ((0.75, -0.75), (0.75, 0.75)), ((0.75, 0.75), (-0.75, 0.75)), ((-0.75, 0.75), (-0.75, -0.75))):
            cyl((a[0], y, a[1]), (b[0], y, b[1]), 0.09, "tower")
            if q < levels:
                y2 = y + (top - 0.6) / levels
                p, w = ((a, b) if q % 2 else (b, a))
                cyl((p[0], y, p[1]), (w[0], y2, w[1]), 0.065, "white")
    box((0, 0.2, 0), (2.4, 0.4, 2.4), "deck2", 0.08)
    box((0, top + 0.08, 0), (2.0, 0.22, 2.0), "warn", 0.06)
    cyl((0, top, 0), (0, top + 1.5, 0), 0.06, "steel")
    ball((0, top + 1.6, 0), 0.2, "red", 18)
    join("tower")
    for name, y in (("arm-low", 4.4), ("arm-high", 7.4)):
        box((1.7, y, 0), (2.1, 0.34, 0.6), "warn", 0.08)
        for s in (-1, 1):
            tube([(0.7, y + 0.18, s * 0.27), (0.9, y + 0.62, s * 0.27), (2.4, y + 0.62, s * 0.27), (2.7, y + 0.18, s * 0.27)], 0.045, "white", 10)
        box((2.8, y, 0), (0.26, 0.56, 0.9), "seat", 0.1)
        join(name, (0.7, y, 0))


def numbers():
    """The countdown: fat figures 0 to 10, 2 m tall, standing on y = 0, readable from +z."""
    for n in range(11):
        c = "n%d" % (n % 6)
        text(str(n), (0, 0.95, 0.2), (1, 0, 0), (0, 1, 0), 2.6, c, 0.24)
        k.OFFSET = 0.07    # a white rim behind, so it can be read before any sky
        text(str(n), (0, 0.95, 0.0), (1, 0, 0), (0, 1, 0), 2.6, "white", 0.2)
        k.OFFSET = 0.0
        join("n%d" % n, (0, 0, 0))


def parachute():
    """Open umbrella in four colours, 7 m wide; its cords meet at the origin."""
    n, gores = 48, 8
    top = 7.6
    prof = [(0.05, top), (1.1, top - 0.15), (2.2, top - 0.65), (3.0, top - 1.4), (3.5, top - 2.4), (3.55, top - 2.75)]
    for g in range(gores):
        rows = []
        for side in (0.0, -0.06):
            rr = prof if side == 0.0 else prof[::-1]
            for r, y in rr:
                row = []
                for j in range(7):
                    t = j / 6
                    a = 2 * math.pi * (g + t) / gores
                    puff = 1.0 + 0.055 * math.sin(math.pi * t) * min(1.0, r / 1.5)
                    low = 0.22 * math.sin(math.pi * t) if y < top - 2.6 else 0.0
                    row.append(Vector((math.cos(a) * (r * puff + side), y + low + side, math.sin(a) * (r * puff + side))))
                rows.append(row)
        verts = [p for row in rows for p in row]
        faces = []
        w = 7
        for i in range(len(rows) - 1):
            for j in range(w - 1):
                faces.append((i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j))
        k.add(verts, faces, ("p1", "p2", "p3", "p4")[g % 4], angle=60)
        a = 2 * math.pi * g / gores
        tube([(math.cos(a) * 3.5, top - 2.75, math.sin(a) * 3.5), (math.cos(a) * 1.7, 2.2, math.sin(a) * 1.7), (0, 0, 0)], 0.035, "cord", 6, 3)
    ball((0, top + 0.05, 0), 0.22, "p4", 18)
    join("parachute")


def magnifier():
    """Looks to +z; the middle of its glass is the origin, radius 1.5. The glass is made in the game."""
    lathe((0, 0, -0.16), (0, 0, 1), [(0, 1.5), (0, 1.72), (0.08, 1.82), (0.24, 1.82), (0.32, 1.72), (0.32, 1.5)], "brass", 64, 40, False)
    d = Vector((0.62, -0.78, 0)).normalized()
    cyl(d * 1.75, d * 2.35, 0.17, "brass", 0.2, 28, 0.03)
    cyl(d * 2.3, d * 4.3, 0.24, "handle", 0.32, 32, 0.1)
    for q in (2.45, 4.1):
        cyl(d * q, d * (q + 0.1), 0.34, "brass", 0.34, 32, 0.03)
    join("magnifier")


# The five hiding places, about 2.6 m wide: each has a part "lid" that lifts when it is looked at.

def hide_barrel():
    lathe((0, 0, 0), UP, [(0, 0.0), (0, 0.9), (0.6, 1.12), (1.2, 1.18), (1.8, 1.1), (2.3, 0.92), (2.3, 0.78), (0.4, 0.82), (0.4, 0)], "wood", 40, 40)
    for y, r in ((0.32, 1.06), (1.95, 1.09)):
        lathe((0, y - 0.1, 0), UP, [(0, r - 0.02), (0, r + 0.05), (0.2, r + 0.04), (0.2, r - 0.02)], "steel", 40, 40, False)
    for q in range(14):
        a = 2 * math.pi * q / 14
        tube([(math.cos(a) * r, y, math.sin(a) * r) for y, r in ((0.05, 0.92), (0.6, 1.125), (1.2, 1.185), (1.8, 1.105), (2.25, 0.93))], 0.018, "wood2", 6, 3)
    join("base")
    cyl((0, 2.3, 0), (0, 2.46, 0), 1.0, "wood2", None, 40, 0.04)
    ball((0, 2.58, 0), (0.2, 0.17, 0.2), "steel", 18)
    join("lid", (0, 2.3, -0.95))


def bush(seed, parts, name, origin):
    rng = random.Random(seed)
    for at, r in parts:
        o = ball(at, r, "leaf3", 20)
        n = int(300 * r * r)
        for q in range(n):
            z = 1 - 2 * (q + 0.5) / n
            a = q * 2.39996
            s = math.sqrt(1 - z * z)
            d = Vector((s * math.cos(a), z, s * math.sin(a)))
            p = Vector(at) + d * r * rng.uniform(0.94, 1.04)
            if p.y < 0.06:
                continue
            leaf = rng.uniform(0.15, 0.24)
            side = d.cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))).normalized()
            up = side.cross(d).normalized()
            tip = (d * 0.55 + up).normalized()
            wide = side * leaf * 0.52
            m = p + tip * leaf * 0.8 + d * 0.05
            k.add([p, m - wide, m + d * 0.03, m + wide, p + tip * leaf * 1.9 + d * 0.02], [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 4, 3)], rng.choice(("leaf", "leaf2", "leaf")), angle=30)
    join(name, origin)


def hide_bush():
    bush(3, [((-0.85, 0.6, -0.55), 0.85), ((0.9, 0.55, -0.5), 0.8), ((0, 0.7, -0.9), 0.95)], "base", (0, 0, 0))
    bush(7, [((-0.45, 0.85, 0.35), 1.05), ((0.6, 0.75, 0.4), 0.95), ((0.05, 1.45, 0.0), 0.8)], "lid", (0, 0.1, -0.9))


def hide_box():
    w, d, h = 2.3, 1.9, 1.7
    outer = [[Vector((x * w / 2, y, z * d / 2)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (0.0, h)]
    inner = [[Vector((x * (w / 2 - 0.06), y, z * (d / 2 - 0.06))) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (h, 0.08)]
    loops(outer + inner, "card", bevel=0.02)
    box((0, 0.85, d / 2 + 0.005), (0.34, h, 0.02), "tape", 0.0)
    for s in (-1, 1):
        tube([(s * w / 2 + s * 0.02, 1.1, -0.3), (s * w / 2 + s * 0.02, 1.1, 0.3)], 0.07, "card2", 8, 2)
    for s in (-1, 1):
        box((s * (w / 2 + 0.33), h - 0.2, 0), (0.72, 0.05, d - 0.05), "card2", 0.01, turn(rz=-s * 38))
    join("base")
    box((0, h + 0.05, 0.0), (w + 0.04, 0.06, d + 0.04), "card", 0.01)
    box((0, h + 0.09, 0.0), (0.34, 0.02, d + 0.06), "tape", 0.0)
    join("lid", (0, h, -d / 2))


def hide_log():
    lathe((0, 0, 0), UP, [(0, 0.0), (0, 1.45), (0.25, 1.22), (0.9, 1.08), (1.7, 1.1), (1.7, 0.86), (0.4, 0.84), (0.4, 0)], "bark", 26, 30)
    for q in range(5):
        a = 2 * math.pi * q / 5 + 0.4
        tube([(math.cos(a) * 0.95, 0.5, math.sin(a) * 0.95), (math.cos(a) * 1.45, 0.12, math.sin(a) * 1.45), (math.cos(a + 0.1) * 1.95, -0.28, math.sin(a + 0.1) * 1.95)], 0.2, "bark", 10, 4)
    lathe((0, 1.7, 0), UP, [(0, 1.1), (0.03, 1.08), (0.03, 0.88), (0, 0.86)], "ringwood", 40, 40, False)
    for q, (x, y, z) in enumerate(((1.1, 0.8, 0.5), (1.02, 1.15, 0.62), (-1.1, 0.7, 0.55))):
        lathe((x, y, z), UP, [(0, 0.05), (0.14, 0.05), (0.14, 0.26), (0.24, 0.2), (0.3, 0.0)], "berry" if q != 1 else "warn", 18, 60)
    join("base")
    cyl((0, 1.7, 0), (0, 1.95, 0), 1.16, "bark", 1.12, 30, 0.05)
    cyl((0, 1.94, 0), (0, 1.99, 0), 1.0, "ringwood", 1.0, 36, 0.01)
    for r in (0.25, 0.5, 0.75):
        lathe((0, 1.985, 0), UP, [(0, r), (0.012, r), (0.012, r - 0.04), (0, r - 0.04)], "bark", 36, 40, False)
    join("lid", (0, 1.7, -1.05))


def hide_bucket():
    """A bucket upside down: all of it is the lid."""
    lathe((0, 0, 0), UP, [(0.06, 1.0), (0.06, 1.2), (0.0, 1.24), (0.14, 1.26), (0.2, 1.16), (1.9, 0.92), (2.0, 0.84), (2.0, 0)], "tin", 44, 30, False)
    for y, r in ((0.72, 1.105), (1.3, 1.02)):
        lathe((0, y, 0), UP, [(0, r), (0.03, r + 0.025), (0.2, r), (0.24, r - 0.03)], "tin2", 44, 40, False)
    tube([(math.cos(a) * 1.3, 0.3 - math.sin(a) * 0.12, 0.2 + math.sin(a) * 1.35) for a in (math.radians(180 * q / 10) for q in range(11))], 0.05, "steel", 10, 3)
    join("lid", (0, 0, -1.0))
    lathe((0, 0, 0), UP, [(0, 1.5), (0.05, 1.3), (0.07, 0)], "earth", 36, 50)
    join("base")


def hide_gift():
    """A present: the lid with its bow comes off."""
    w, h = 2.3, 1.75
    outer = [[Vector((x * w / 2, y, z * w / 2 * 0.9)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (0.0, h)]
    inner = [[Vector((x * (w / 2 - 0.06), y, z * (w / 2 * 0.9 - 0.06))) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y in (h, 0.08)]
    loops(outer + inner, "gift", bevel=0.03)
    for q in range(5):
        for r in range(3):
            for s in (-1, 1):
                ball(((q - 2) * 0.46 + (0.12 if r % 2 else -0.1), 0.35 + r * 0.5, s * w / 2 * 0.9), (0.09, 0.09, 0.02), "dots", 12)
    box((0, h / 2, 0), (0.42, h + 0.01, w * 0.9 + 0.05), "ribbon", 0.01)
    box((0, h / 2, 0), (w + 0.05, h + 0.01, 0.42), "ribbon", 0.01)
    join("base")
    box((0, h + 0.14, 0), (w + 0.16, 0.34, w * 0.9 + 0.16), "gift2", 0.05)
    box((0, h + 0.15, 0), (0.42, 0.35, w * 0.9 + 0.2), "ribbon", 0.02)
    box((0, h + 0.15, 0), (w + 0.2, 0.35, 0.42), "ribbon", 0.02)
    for s in (-1, 1):
        pts = [(0, h + 0.34, 0), (s * 0.35, h + 0.72, 0.1), (s * 0.85, h + 0.86, 0.05), (s * 0.95, h + 0.55, 0), (s * 0.45, h + 0.38, -0.02), (0, h + 0.36, 0)]
        tube(pts, 0.13, "ribbon", 12, 6)
        tube([(0, h + 0.36, 0), (s * 0.4, h + 0.38, 0.45), (s * 0.7, h + 0.34, 0.95)], 0.09, "ribbon", 10, 5)
    ball((0, h + 0.45, 0), (0.2, 0.17, 0.2), "ribbon", 18)
    join("lid", (0, h, -w / 2 * 0.9))


def hide_basket():
    """A round wicker basket with a lid; a sock hangs over the rim."""
    lathe((0, 0, 0), UP, [(0, 0.0), (0, 0.98), (0.1, 1.04), (0.8, 1.16), (1.55, 1.22), (1.55, 1.1), (0.3, 0.92), (0.3, 0)], "wicker", 40, 40)
    for r in range(8):
        y = 0.14 + r * 0.185
        rad = 1.045 + (y - 0.1) * 0.125
        n = 30
        for q in range(n):
            if (q + r) % 2:
                continue
            a = 2 * math.pi * q / n
            b = 2 * math.pi * (q + 1) / n
            tube([(math.cos(a) * rad, y, math.sin(a) * rad), (math.cos((a + b) / 2) * (rad + 0.06), y, math.sin((a + b) / 2) * (rad + 0.06)), (math.cos(b) * rad, y, math.sin(b) * rad)], 0.075, "wicker2" if r % 2 else "wicker", 8, 3)
    tube([(math.cos(a) * 1.2, 1.56, math.sin(a) * 1.2) for a in (2 * math.pi * q / 36 for q in range(37))], 0.1, "wicker2", 10, 2)
    for s in (-1, 1):
        tube([(s * 1.16, 1.0, -0.4), (s * 1.42, 1.12, -0.2), (s * 1.42, 1.12, 0.2), (s * 1.16, 1.0, 0.4)], 0.08, "wicker2", 10, 5)
    tube([(0.75, 1.7, 0.86), (0.82, 1.66, 1.12), (0.86, 1.2, 1.24), (0.98, 0.92, 1.3)], 0.17, "sock", 14, 6)
    ball((1.0, 0.9, 1.3), (0.2, 0.17, 0.2), "sock2", 16)
    join("base")
    cyl((0, 1.6, 0), (0, 1.74, 0), 1.24, "wicker", 1.18, 40, 0.04)
    for r in (0.35, 0.68, 1.0):
        tube([(math.cos(a) * r, 1.76, math.sin(a) * r) for a in (2 * math.pi * q / 32 for q in range(33))], 0.06, "wicker2", 8, 2)
    ball((0, 1.92, 0), (0.24, 0.2, 0.24), "wood", 18)
    join("lid", (0, 1.6, -1.18))


TOYS = {"pad": pad, "tower": tower, "numbers": numbers, "parachute": parachute, "magnifier": magnifier, "hide_barrel": hide_barrel,
        "hide_bush": hide_bush, "hide_box": hide_box, "hide_log": hide_log, "hide_bucket": hide_bucket, "hide_gift": hide_gift, "hide_basket": hide_basket}
os.makedirs(os.path.abspath(args.out), exist_ok=True)
k.build_all(TOYS, args.only, args.out)
