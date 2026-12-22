"""Builds the houses of Spielzeugstadt from simple shapes (toy_kit.py).

    blender -b --python tools/blender/build_town_buildings.py -- [--only baeckerei]

Writes assets/models/town/<id>.glb. Metres; the front faces Blender -Y (Godot +Z), origin at the
bottom middle. tools/build_town.gd places them and gives them a simple box to bump into.

baeckerei  half-timbered bakery, 14 x 11 m: tiled roof with dormers, striped awning, bread and
           cakes in the window, a giant pretzel as the sign for someone who cannot read yet.
"""
import argparse
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from toy_kit import (R, T, ball, begin, box, cyl, export, finish, pop, prism, push, spline, tube)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
COL = {
    "cream": "ffe9b8", "orange": "ff9a26", "beam": "8a4a1f", "stone": "b9bfcd", "stone2": "9aa1b3",
    "tile1": "d92b20", "tile2": "ee3f2c", "tile3": "bf2119", "white": "fbfbf7", "red": "e3241b",
    "glass": "7cc8ff", "glass2": "b9e4ff", "green": "2fa544", "leaf": "46c04f", "wood": "b5703a",
    "crust": "d98324", "crust2": "f0a83c", "dark": "4a2a18", "pretzel": "b85a14", "salt": "fff8e6",
    "warm": "ffd977", "yellow": "ffc81e", "pink": "ff6fae", "blue": "2f7fe8", "black": "2a2b35",
    "brick": "c65a3a",
}
KIND = {"glass": "shiny", "glass2": "shiny", "warm": "glow"}
FRONT, BACK = Matrix.Identity(4), R(180, "Z")
LEFT, RIGHT = R(-90, "Z"), R(90, "Z")   # facing -x, +x


def pretzel(m, r=0.15, n=10, steps=7, salt=26):
    half = [(-.62, .17, -.62), (-.26, .16, -.32), (.09, .12, -.10), (.08, -.10, .10), (-.18, -.06, .38), (-.5, 0, .66), (-.86, 0, .55),
            (-1.0, 0, .12), (-.82, 0, -.4), (-.42, 0, -.74)]
    other = [(-x, -y if k in (2, 3) else y, z) for k, (x, y, z) in enumerate(half)]
    path = spline(half + [(0, 0, -.84)] + other[::-1], steps)
    rad = lambda t: r * (0.55 + 0.65 * math.sin(math.pi * t) ** 1.5) * (0.6 if t in (0.0, 1.0) else 1.0)
    # The front of the pretzel is -y: ends lie on top of the belly.
    path = [Vector((p.x, -p.y, p.z)) for p in path]
    tube(path, rad, "pretzel", n, m)
    if salt:
        for _ in range(salt):
            i = random.randrange(int(len(path) * .28), int(len(path) * .72))
            p, a = path[i], random.uniform(-.8, .8)
            rr = rad(i / (len(path) - 1))
            q = p + Vector((math.sin(a) * rr * .8, -math.cos(a) * rr * 1.0, math.sin(a) * rr * .5))
            push(m @ T(*q) @ R(random.uniform(0, 90), "Y"))
            box((0, 0, 0), (.055, .04, .055), "salt", 0)
            pop()


def on(face, dist):
    """Work on a wall: local x along it, -y out of it, z up."""
    push(face @ T(0, -dist, 0))


def off():
    pop()


def gable(half, z0, z1, top):
    return [(-half, z0), (half, z0), (half, z1), (0, top), (-half, z1)]


def beam(x0, z0, x1, z1, w=.36):
    v = Vector((x1 - x0, 0, z1 - z0))
    box(((x0 + x1) / 2, -.17, (z0 + z1) / 2), (v.length, .22, w), "beam", .05, R(-math.degrees(math.atan2(v.z, v.x)), "Y"))


def window(x, z, w, h, shutters="green", flowers=True, arch=False):
    """Frame, glass with a light corner, cross bars, sill, shutters, a flower box."""
    box((x, -.2, z), (w + .5, .34, h + .5), "white", .08)
    box((x, -.31, z), (w, .2, h), "glass", .03)
    push(T(x, -.415, z))
    prism([(-w * .42, h * .05), (-w * .1, h * .42), (w * .1, h * .42), (-w * .42, -h * .2)], .02, "glass2")
    pop()
    box((x, -.42, z), (.13, .12, h), "white", .03)
    box((x, -.42, z + h * .12), (w, .12, .13), "white", .03)
    box((x, -.38, z - h / 2 - .3), (w + .9, .62, .2), "white", .06)
    if shutters:
        for s in (-1, 1):
            sx = x + s * (w / 2 + .25 + .42)
            box((sx, -.24, z), (.78, .18, h + .35), shutters, .06)
            for j in range(5):
                box((sx, -.35, z - h * .38 + j * h * .19), (.54, .1, h * .11), "leaf", .03)
    if flowers:
        box((x, -.72, z - h / 2 - .08), (w + .5, .5, .42), "wood", .07)
        n = max(4, int(w / .36))
        for k in range(n):
            fx = x - w / 2 + (k + .5) * w / n
            ball((fx, -.76 + .1 * (k % 2), z - h / 2 + .2), (.24, .24, .2), "leaf", u=6, v=4)
            ball((fx, -.84 + .1 * (k % 2), z - h / 2 + .38 + .07 * (k % 2)), (.17, .17, .15), ("red", "yellow", "pink")[k % 3], u=6, v=4)


def loaf(x, y, z, l=.55, r=.3, colour="crust", yaw=0.0):
    push(T(x, y, z + r * .8) @ R(yaw, "Z"))
    ball((0, 0, 0), (l, r, r * .85), colour, u=14, v=8)
    for k in (-1, 0, 1):
        box((k * l * .42, -r * .28, r * .68), (.07, r * 1.05, .07), "salt", .02, R(24, "Z") @ R(18, "X"))
    pop()


def croissant(x, y, z, s=.42):
    path = [Vector((math.cos(a) * s, -math.sin(a) * s * .8, 0)) for a in (math.pi * k / 12 for k in range(13))]
    tube(path, lambda t: .05 + s * .42 * math.sin(math.pi * t) ** .8 * (1 + .12 * math.cos(t * 44)), "crust2", 8, T(x, y, z + s * .95) @ R(68, "X") @ T(0, s * .1, 0))


def cake(x, y, z, r=.48, colour="pink"):
    cyl((x, y, z + .06), r + .12, .08, "white", None, 18, .02)
    cyl((x, y, z + .32), r, .46, "cream", None, 18, .05)
    cyl((x, y, z + .58), r + .03, .16, colour, None, 18, .05)
    for k in range(7):
        a = math.tau * k / 7
        ball((x + math.cos(a) * r * .68, y + math.sin(a) * r * .68, z + .7), (.1, .1, .1), "red" if colour != "red" else "white", u=6, v=5)


def baeckerei():
    # --- The house ------------------------------------------------------------------------------
    W, D = 14.0, 11.0
    FLOOR = 4.6     # top of the shop floor
    EAVES = 8.0
    PITCH = 42.0
    RISE = W / 2 * math.tan(math.radians(PITCH))

    # Plinth of big stones, shop floor, upper floor with gables.
    box((0, 0, .35), (W + .5, D + .5, .7), "stone", .12)
    box((0, 0, FLOOR / 2 + .3), (W, D, FLOOR - .3), "orange", .16)
    prism(gable(W / 2 + .12, FLOOR, EAVES, EAVES + RISE - .1), D + .24, "cream", .1)
    box((0, 0, FLOOR), (W + .75, D + .75, .5), "beam", .1)
    for face, dist, half in ((FRONT, D / 2, W / 2), (BACK, D / 2, W / 2), (LEFT, W / 2, D / 2), (RIGHT, W / 2, D / 2)):
        on(face, dist)
        n = int(half * 2 / 1.55)
        for k in range(n):   # plinth stones, two greys
            x = -half + (k + .5) * half * 2 / n
            box((x, -.27, .36), (half * 2 / n - .14, .16, .52), "stone2" if k % 3 == 1 else "white" if k % 5 == 3 else "stone", .06)
        for x in (-half + .25, half - .25):   # corner stones on the shop floor
            for j in range(4):
                box((x, -.05, 1.1 + j * .9), (.95 if j % 2 else .62, .2, .74), "white", .08)
        off()

    # Half-timbering and windows on all four sides: no blank wall anywhere.
    for face in (FRONT, BACK):
        on(face, D / 2)
        h = W / 2
        for x in (-h + .1, -2.35, 2.35, h - .1):
            beam(x, FLOOR + .2, x, EAVES + (h - abs(x)) * .55)
        beam(-h, EAVES + .1, h, EAVES + .1)
        beam(-h + .3, FLOOR + .4, -h + 1.35, EAVES - .1, .3)
        beam(h - .3, FLOOR + .4, h - 1.35, EAVES - .1, .3)
        beam(-3.2, EAVES + 3.35, 3.2, EAVES + 3.35)
        for s in (-1, 1):
            window(s * 4.05, 6.55, 1.45, 1.75, None)
        window(0, 6.2, 2.7, 1.35, None)
        off()
    for face in (LEFT, RIGHT):
        on(face, W / 2)
        h = D / 2
        for x in (-h + .1, -1.75, 1.75, h - .1):
            beam(x, FLOOR + .2, x, EAVES)
        beam(-h, EAVES - .15, h, EAVES - .15)
        beam(-1.6, FLOOR + .4, 1.6, EAVES - .4, .3)
        beam(1.6, FLOOR + .4, -1.6, EAVES - .4, .3)
        for s in (-1, 1):
            window(s * 3.55, 6.45, 1.4, 1.65, None)
            window(s * 2.6, 2.75, 1.7, 1.9)
        off()

    # --- Roof: rows of round-ended tiles in three reds ---
    slope = (W / 2 + 1.0) / math.cos(math.radians(PITCH))
    for s in (-1, 1):
        # Local frame: x along the ridge, y down the slope, z out of the roof.
        m = T(0, 0, EAVES + RISE + .12) @ R(90 * s, "Z") @ R(PITCH, "X")
        push(m)
        box((0, -slope / 2, .12), (D + 1.7, slope, .34), "beam", .08)
        rows, cols = 9, 12
        cw, rh = (D + 1.9) / cols, slope / rows
        for r in range(rows):
            for c in range(cols + (r % 2)):
                x = -(D + 1.9) / 2 + (c + (0 if r % 2 else .5)) * cw
                w = cw - .06
                if r % 2 and c in (0, cols):
                    x += cw / 4 * (1 if c == 0 else -1)
                    w = cw / 2 - .06
                L = rh * 1.25
                pts = [(-w / 2, 0), (-w / 2, -L * .62)] + [(-math.cos(a) * w / 2, -L * .62 - math.sin(a) * L * .38) for a in
                       (math.pi * k / 6 for k in range(1, 6))] + [(w / 2, -L * .62), (w / 2, 0)]
                prism([(px, pz) for px, pz in pts], .17, random.choice(("tile1", "tile1", "tile2", "tile2", "tile3")), 0,
                      T(x, -r * rh, .33) @ R(-4.0, "X") @ Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1))), 1)
        pop()
    for k in range(11):   # ridge caps
        y = -(D + 1.9) / 2 + (k + .5) * (D + 1.9) / 11
        cyl((0, y, EAVES + RISE + .42), .46, 1.24, "tile3" if k % 2 else "tile1", .4, 12, .05, R(90, "X"))
    for face in (FRONT, BACK):   # white barge boards with a round end
        on(face, D / 2 + .85)
        for s in (-1, 1):
            a = Vector((0, 0, EAVES + RISE + .3))
            b = Vector((s * (W / 2 + 1.1), 0, EAVES - 1.1 * math.tan(math.radians(PITCH)) + .3))
            v = b - a
            mid = (a + b) / 2
            box((mid.x, -.05, mid.z), (v.length + .2, .26, .62), "white", .08, R(-math.degrees(math.atan2(v.z, v.x)), "Y"))
            cyl((b.x, -.05, b.z), .46, .32, "white", None, 16, .05, R(90, "X"))
        cyl((0, -.1, EAVES + RISE + .2), .62, .4, "yellow", None, 18, .06, R(90, "X"))
        off()

    # Dormers, one on each slope.
    for s in (-1, 1):
        push(R(90 * s, "Z") @ T(0, -4.6, 10.0))
        prism(gable(1.35, -1.6, .75, 1.75), 3.4, "cream", .06, T(0, 1.0, 0))
        push(T(0, -.7, 0))
        window(0, -.05, 1.25, 1.3, None, False)
        pop()
        for q in (-1, 1):
            box((q * .88, .85, 1.38), (2.45, 4.1, .24), "tile2", .07, R(q * 37, "Y"))
        cyl((0, .85, 2.12), .2, 4.2, "tile3", None, 10, .03, R(90, "X"))
        pop()

    # Chimney with brick bands, a cap and two pots.
    push(T(-3.4, 2.6, 0))
    box((0, 0, 13.2), (1.7, 1.7, 4.4), "brick", .1)
    for j in range(4):
        box((0, 0, 12.3 + j * .8), (1.8, 1.8, .16), "white", .04)
    box((0, 0, 15.45), (2.2, 2.2, .4), "stone", .1)
    for q in (-.42, .42):
        cyl((q, 0, 15.95), .3, .75, "brick", .25, 12, .04)
    pop()

    # --- Shop front ---
    on(FRONT, D / 2)
    # Bay window: a warm lit box with shelves, open to the front.
    bx, bw, bz0, bz1, bd = -2.0, 7.0, 1.15, 3.95, 1.15
    box((bx, -.12, (bz0 + bz1) / 2), (bw, .2, bz1 - bz0), "warm", .02)
    box((bx, -bd / 2, bz0 - .18), (bw + .5, bd + .3, .4), "wood", .1)
    box((bx, -bd / 2 - .02, .62), (bw + .1, bd - .05, .75), "red", .08)
    for k in range(5):
        box((bx - bw / 2 + .75 + k * (bw - 1.5) / 4, -bd - .06, .62), (1.05, .1, .46), "yellow", .05)
    box((bx, -bd / 2, bz1 + .12), (bw + .5, bd + .2, .34), "white", .1)
    for x in (bx - bw / 2 - .05, bx + bw / 2 + .05):
        box((x, -bd / 2 - .02, (bz0 + bz1) / 2), (.3, bd, bz1 - bz0), "white", .07)
    box((bx, -bd + .1, (bz0 + bz1) / 2), (.2, .2, bz1 - bz0), "white", .05)
    box((bx, -.5, 2.55), (bw, .75, .12), "wood", .03)

    zz, z2 = bz0 + .03, 2.6
    loaf(bx - 2.85, -.72, zz, .58, .34)
    loaf(bx - 1.55, -.72, zz, .58, .34, "crust2")
    cake(bx - .55, -.66, zz, .4)
    cake(bx + .75, -.66, zz, .46, "red")
    croissant(bx + 1.95, -.55, zz)
    croissant(bx + 2.95, -.55, zz)
    for k in range(4):
        croissant(bx - 3.0 + k * .8, -.42, z2, .3)
    for k in range(3):
        loaf(bx + .75 + k * .98, -.5, z2, .42, .25, ("crust", "crust2", "crust")[k])
    for k, x in enumerate((-2.6, -1.3, 1.3, 2.6)):   # small pretzels hanging from the top
        pretzel(T(bx + x, -.86, 3.42) @ Matrix.Scale(.36, 4), .2, 6, 4, 0)

    # Door with a round window, a frame, a step, a lamp.
    dx = 4.55
    box((dx, -.6, .2), (3.3, 1.5, .4), "stone2", .1)
    box((dx, -.35, .5), (2.8, .9, .35), "stone", .09)
    box((dx, -.1, 2.35), (2.55, .4, 3.7), "white", .1)
    box((dx, -.24, 2.25), (1.95, .3, 3.3), "green", .08)
    for z in (1.25, ):
        box((dx, -.42, z), (1.35, .1, .85), "leaf", .05)
    cyl((dx, -.42, 2.95), .66, .14, "white", None, 24, .04, R(90, "X"))
    cyl((dx, -.5, 2.95), .5, .1, "glass", None, 24, .02, R(90, "X"))
    box((dx, -.56, 2.95), (.09, .06, .98), "white", .02)
    box((dx, -.56, 2.95), (.98, .06, .09), "white", .02)
    ball((dx - .74, -.52, 2.0), (.13, .13, .13), "yellow")

    # Striped awning: curved strips with round flaps, over window and door.
    x0, x1, n = -5.95, 6.25, 13
    sw = (x1 - x0) / n
    prof = [(0, 0), (-.75, -.08), (-1.4, -.32), (-1.95, -.75), (-2.25, -1.25)]
    for k in range(n):
        x, colour = x0 + (k + .5) * sw, "white" if k % 2 else "red"
        push(T(x, -.1, FLOOR + .15) @ R(90, "Z"))   # outline runs out from the wall
        under = [(px + .1, pz - .15) for px, pz in prof]
        prism(prof + under[::-1], sw, colour, .02, None, 1)
        pop()
        prism([(-sw / 2, 0), (sw / 2, 0)] + [(math.cos(a) * sw / 2, -.28 - math.sin(a) * sw * .42) for a in (math.pi * j / 8 for j in range(9))],
              .12, colour, .025, T(x, -.1 - 2.28, FLOOR - 1.02), 1)
    off()

    # Giant pretzel on the gable: the shop sign for someone who cannot read yet.
    on(FRONT, D / 2)
    cyl((0, -.22, 9.95), 2.2, .3, "yellow", None, 40, .08, R(90, "X"))
    cyl((0, -.32, 9.95), 1.92, .24, "blue", None, 40, .05, R(90, "X"))
    pretzel(T(0, -.75, 10.0) @ Matrix.Scale(1.62, 4), .24, 12, 8, 34)
    off()

    # Back: delivery door, windows, flour sacks.
    on(BACK, D / 2)
    box((0, -.1, 2.2), (2.7, .4, 3.5), "white", .1)
    box((0, -.24, 2.1), (2.1, .3, 3.1), "wood", .06)
    for k in range(4):
        box((-.78 + k * .52, -.4, 2.1), (.44, .08, 2.9), "crust", .04)
    ball((.75, -.52, 2.0), (.13, .13, .13), "yellow")
    for s in (-1, 1):
        window(s * 4.3, 2.75, 1.7, 1.9)
    for x, y, s in ((2.35, -.8, 1.0), (3.15, -1.1, .85), (2.75, -.95, .8)):
        z = 0 if s != .8 else 1.05
        ball((x, y, z + .62 * s), (.55 * s, .45 * s, .66 * s), "cream")
        cyl((x, y, z + 1.28 * s), .13 * s, .28 * s, "cream", .26 * s, 10)
    off()

    # In front: two round bushes in pots, a stand with baguettes, lamps by the door.
    on(FRONT, D / 2)
    for x in (2.35, 6.65):
        cyl((x, -1.05, .5), .46, .95, "blue", .62, 16, .06)
        cyl((x, -1.05, 1.0), .7, .2, "blue", None, 16, .05)
        ball((x, -1.05, 1.72), (.78, .78, .78), "green", u=14, v=10)
        for k in range(16):
            a, b = k * 2.4, -.5 + k * .115
            ball((x + math.cos(a) * math.cos(b) * .74, -1.05 + math.sin(a) * math.cos(b) * .74, 1.72 + math.sin(b) * .74), (.15, .15, .15), ("red", "yellow", "white")[k % 3], u=6, v=4)
    off()


BUILDINGS = {"baeckerei": baeckerei}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    args = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    os.makedirs(os.path.join(ROOT, "assets/models/town"), exist_ok=True)
    for name, build in BUILDINGS.items():
        if args.only and name != args.only:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        random.seed(7)   # the same house every time
        begin(COL, KIND)
        build()
        export([finish(name)], os.path.join(ROOT, "assets/models/town", name + ".glb"))
