"""Builds the houses of Spielzeugstadt from simple shapes (toy_kit.py, town_parts.py).

    blender -b --python tools/blender/build_town_buildings.py -- [--only baeckerei,polizei] [--out <folder>]

Writes assets/models/town/<id>.glb. Metres; the front faces Blender -Y (Godot +Z), origin at the
bottom middle. tools/build_town.gd places them and gives them a simple box to bump into: up to
1.9 m may stand in front of a house (HOUSE_FRONT there), nothing on its other sides.
Each one says what it is without a word, for someone who cannot read yet:

baeckerei 14 x 11    half-timbered, bread in the window, a giant pretzel
polizei 13 x 12      star badge, two police cars in their garages, a helicopter on the roof
bahnhof 26 x 10      clock, steam engine over the door, suitcases
eisdiele 11 x 11     pink icing runs down from the roof, a giant ice cream cone on top
blumenladen 12 x 10  greenhouse, flower stand, a giant flower on the roof
arzt 10 x 12         a big heart with a plaster, a teddy bear with a bandage in the window
pizzeria 10 x 10     a giant pizza, a stone oven, a table with a chequered cloth
bauernhof 12 x 10    red barn with hay, a silo, a cow
kindergarten 12 x 12 giant crayons at the corners, a smiling sun, A B C bricks
The buildings karts drive into (fire station, toy shop, car wash, paint shop) and the car park
are in town_halls.py.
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
from town_parts import *  # noqa: F403 (colours and building parts)
import town_halls

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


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
    for x, y, s in ((2.35, -.30, 1.0), (3.15, -.25, .85), (2.75, -.28, .8)):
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


def polizei():
    W, D, H = 13.0, 12.0, 8.4
    shell(W, D, H, "blue", "white", "navy")
    band(W, D, 4.45, .55, "white", .16)
    flat_roof(W, D, H, "blue", "white")
    for face, dist, xs in ((BACK, D / 2, (-4.2, -1.4, 1.4, 4.2)), (LEFT, W / 2, (-3.6, 0, 3.6)), (RIGHT, W / 2, (-3.6, 0, 3.6))):
        on(face, dist)
        for x in xs:
            window(x, 6.4, 1.6, 1.7, None, False)
            window(x, 2.5, 1.6, 1.7, None, False)
        off()
    on(FRONT, D / 2)
    # Two garages: the police cars look out, ready to go.
    for x, light in ((-4.35, "blue"), (-.55, "blue")):
        for s in (-1, 1):
            box((x + s * 1.70, -.12, 1.95), (.30, .42, 3.9), "white", .08)
        box((x, -.12, 3.70), (3.7, .42, .40), "white", .08)
        box((x, 0, 1.75), (3.1, .06, 3.5), "hole", 0)
        for k in range(3):   # the door, rolled up
            box((x, -.18, 3.42 - k * .26), (3.1, .12, .22), "silver", .04)
        push(T(x, .32, 0))
        toy_car(T(0, 0, 0), "white", light)
        for s in (-1, 1):
            box((s * 1.27, 0, .98), (.06, 3.6, .34), light, 0)
        box((0, -.62, 2.38), (1.5, .4, .14), "navy", .04)
        for s in (-1, 1):
            box((s * .45, -.62, 2.54), (.55, .36, .26), "siren", .09)
        pop()
    # The door: steps, a blue lamp on each side.
    door(4.3, 1.9, 3.0, "navy", .35, "sky")
    for s in (-1, 1):
        box((4.3 + s * 1.65, -.22, 2.7), (.2, .4, .2), "navy", .04)
        ball((4.3 + s * 1.65, -.5, 2.95), (.28, .28, .34), "siren")
    for x in (-4.6, 4.6):
        window(x, 6.35, 1.6, 1.7, None, False)
    # The badge: a golden star on a shield.
    prism([(-1.75, 1.6), (0, 1.95), (1.75, 1.6), (1.75, -.2), (1.15, -1.35), (0, -2.0), (-1.15, -1.35), (-1.75, -.2)], .4, "white", .12, T(0, -.25, 6.75))
    prism([(-1.45, 1.35), (0, 1.65), (1.45, 1.35), (1.45, -.15), (.95, -1.12), (0, -1.68), (-.95, -1.12), (-1.45, -.15)], .3, "navy", .08, T(0, -.40, 6.75))
    star(1.12, .34, "gold", T(0, -.60, 6.72), 5, .48, .08)
    ball((0, -.78, 6.70), (.30, .16, .30), "white")
    lettering("POLIZEI", .72, "white", 0, H + .42, .30, .2)
    off()
    # Roof: landing pad with the helicopter, a mast, a big blue light.
    cyl((-1.6, .6, H + .14), 3.9, .12, "asphalt", None, 40)
    cyl((-1.6, .6, H + .17), 3.6, .10, "yellow", None, 40)
    cyl((-1.6, .6, H + .20), 3.3, .08, "asphalt", None, 40)
    helicopter(T(-1.6, .6, H + .24) @ R(28, "Z"))
    for k, z in enumerate((0, .55, 1.1)):
        cyl((4.6, -3.4, H + .35 + z), (.95, .72, .72)[k], .55, ("white", "siren", "siren")[k], (.95, .72, .55)[k], 20, .10)
    cyl((4.9, 3.8, H + 2.0), .10, 4.0, "white", .06, 8)
    for z, l in ((2.6, 1.6), (3.2, 1.1), (3.7, .6)):
        box((4.9, 3.8, H + z), (l, .09, .09), "white", 0)
    ball((4.9, 3.8, H + 4.1), (.2, .2, .2), "red")


def helicopter(m):
    push(m)
    for s in (-1, 1):
        tube([(s * 1.05, -1.9, .42), (s * 1.05, -1.5, .12), (s * 1.05, 1.5, .12), (s * 1.05, 1.8, .22)], .10, "navy", 8, None, (1, 0, 0))
        for y in (-.8, .8):
            tube([(s * 1.05, y, .15), (s * .7, y, .95)], .08, "navy", 8)
    ball((0, .1, 1.75), (1.28, 1.95, 1.12), "white", u=22, v=14)
    ball((0, -.62, 1.92), (1.13, 1.45, .95), "glass", u=20, v=12)
    box((0, .1, 1.42), (2.62, 1.7, .34), "blue", .12)
    tube([(0, 1.3, 2.0), (0, 2.8, 2.2), (0, 4.3, 2.5)], lambda t: .52 - .34 * t, "blue", 14, None, (1, 0, 0))
    prism([(-.55, -.3), (.35, -.3), (.75, 1.1), (.15, 1.1)], .16, "yellow", .04, T(0, 4.25, 2.6) @ R(90, "Z"))
    for k in range(2):
        box((.24, 4.3, 2.55), (.06, .16, 1.5), "navy", .02, R(35 + 90 * k, "X"))
    cyl((0, .1, 2.95), .48, .4, "blue", .34, 16, .06)
    cyl((0, .1, 3.35), .10, .5, "navy", None, 8)
    for k in range(4):
        push(T(0, .1, 3.58) @ R(20 + 90 * k, "Z"))
        box((1.6, 0, 0), (3.1, .32, .07), "navy", .02)
        box((2.95, 0, 0), (.45, .33, .08), "yellow", .02)
        pop()
    ball((0, .1, 3.62), (.24, .24, .14), "red")
    pop()


def loco(m):
    """A little steam engine, seen from its side: 4 m long, chimney to the right."""
    push(m)
    box((0, 0, .75), (4.0, 1.0, .28), "navy", .06)
    cyl((.55, 0, 1.45), .62, 2.3, "red", None, 24, .05, R(90, "Y"))
    for x in (-.35, .45, 1.2):
        cyl((x, 0, 1.45), .65, .13, "gold", None, 24, 0, R(90, "Y"))
    cyl((1.75, 0, 1.45), .52, .16, "navy", None, 24, .05, R(90, "Y"))
    box((-1.25, 0, 1.75), (1.35, 1.25, 1.75), "blue", .10)
    box((-1.25, -.60, 2.0), (.80, .12, .72), "glass", .06)
    box((-1.25, 0, 2.72), (1.75, 1.55, .22), "yellow", .09)
    cyl((1.35, 0, 2.35), .20, .75, "navy", .26, 16)
    cyl((1.35, 0, 2.78), .42, .22, "gold", .34, 16, .05)
    ball((.55, 0, 2.12), (.30, .30, .30), "gold")
    for k, (dx, dz, r) in enumerate(((-.05, .32, .30), (-.60, .55, .40), (-1.35, .72, .50))):
        ball((1.35 + dx, 0, 2.95 + dz), (r, r * .8, r), "white")
    for x, r in ((-1.25, .62), (.05, .46), (1.1, .46)):
        cyl((x, -.52, r), r, .20, "red", None, 22, .04, OUT, 1)
        cyl((x, -.60, r), r * .70, .12, "white", None, 22, 0, OUT)
        cyl((x, -.66, r), r * .25, .12, "gold", None, 12, 0, OUT)
    box((-.1, -.72, .52), (2.6, .08, .14), "silver", .03)
    prism([(0, 0), (.55, 0), (0, .5)], 1.0, "gold", .04, T(2.0, 0, .12))
    pop()


def bahnhof():
    W, D, E = 26.0, 10.0, 5.8
    PURPLES = ("purple", "purple", "lilac")
    shell(W, D, E, "yellow", "white", "stone")
    band(W, D, .95, .25, "white", .14)
    push(R(90, "Z"))
    gable_wall(D, W, E - .3, E, 34, "yellow")
    gable_roof(D, W, E, 34, PURPLES, 1.0, .7, 6, 17)
    pop()
    # The hall in the middle, a little forward and higher, its gables to the front and the back.
    CW, CE = 8.4, 7.4
    gable_wall(CW, D + 1.2, 0, CE, 45, "yellow")
    gable_roof(CW, D + 1.2, CE, 45, PURPLES, .8, .6, 6, 8, "white", "gold")
    for face in (FRONT, BACK):
        on(face, D / 2 + .6)
        for s in (-1, 1):
            box((s * (CW / 2 - .25), -.06, CE / 2), (.8, .3, CE), "white", .08)
        box((0, -.06, 4.95), (CW + .3, .34, .4), "white", .08)
        clock(0, 9.45 if face is FRONT else 8.9, 1.12 if face is FRONT else 1.4, .22)
        off()
        on(face, D / 2)
        for s in (-1, 1):
            for x in (5.7, 8.35, 11.0):
                arch_window(s * x, 1.5, 1.65, 3.2)
        off()
    on(FRONT, D / 2 + .6)
    # The way in: a tall arch with two doors, the steam engine on the ledge above it.
    prism(arch(4.4, 4.7), .5, "white", .08, T(0, -.02, 0), 1)
    prism(arch(3.7, 4.3), .62, "warm", 0)
    for s in (-1, 1):
        box((s * .92, -.36, 1.45), (1.72, .16, 2.9), "purple", .06)
        box((s * .92, -.46, 1.9), (1.15, .08, 1.5), "glass", .05)
        ball((s * .25, -.50, 1.25), (.10, .10, .16), "gold")
    box((0, -.36, 2.98), (3.6, .2, .16), "white", .03)
    box((0, -.42, .15), (5.0, .8, .3), "stone2", .08)
    box((0, -.65, 5.0), (5.6, 1.3, .34), "white", .10)
    for s in (-1, 1):
        prism([(0, 0), (.95, 0), (0, -.95)], .28, "purple", .05, T(s * 2.5, -.12, 4.85) @ R(-90, "Z"))
    lettering("BAHNHOF", .52, "white", 0, 5.0, 1.32, .12, "purple")
    loco(T(.1, -.72, 5.16) @ Matrix.Scale(.86, 4))
    off()
    on(FRONT, D / 2)
    for s in (-1, 1):   # benches, lamps, suitcases
        x = s * 9.7
        for z, y in ((.62, -1.0), (1.15, -.62)):
            box((x, y, z), (2.6, .55 if z < 1 else .14, .12 if z < 1 else .5), "red", .05)
        for q in (-1, 1):
            box((x + q * 1.0, -.95, .3), (.14, .5, .6), "navy", .03)
        cyl((s * 5.2, -1.1, 1.7), .10, 3.4, "navy", .07, 10)
        cyl((s * 5.2, -1.1, .18), .26, .36, "navy", .16, 12, .03)
        ball((s * 5.2, -1.1, 3.6), (.34, .34, .34), "lamp")
    for x, y, z, sx, sz, c in ((-7.0, -.9, .02, 1.25, .85, "blue"), (-6.95, -.9, .92, .95, .6, "orange2"), (6.9, -.95, .02, .85, 1.15, "green"), (7.7, -.8, .02, .7, .8, "red")):
        box((x, y, z + sz / 2 + .06), (sx, .48, sz), c, .10)
        for q in (-1, 1):
            box((x + q * sx * .28, y, z + sz / 2 + .06), (.10, .52, sz + .03), "cream", .02)
        tube([(x - .16, y, z + sz + .05), (x - .13, y, z + sz + .2), (x + .13, y, z + sz + .2), (x + .16, y, z + sz + .05)], .04, "dark", 6)
    off()
    on(BACK, D / 2 + .6)   # toward the rails: a big arch and a sign
    arch_window(0, .9, 3.6, 3.6)
    lettering("BAHNHOF", .8, "white", 0, 6.1, .12, .2, "purple")
    off()
    for face in (LEFT, RIGHT):
        on(face, W / 2)
        for x in (-2.4, 2.4):
            arch_window(x, 1.5, 1.65, 3.2)
        round_window(0, 6.7, .75)
        off()
    # A bell tower where the roofs cross.
    z = 11.0
    box((0, 0, z + .4), (2.5, 2.5, 1.6), "yellow", .08)
    box((0, 0, z + 1.25), (2.9, 2.9, .24), "white", .06)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((sx * 1.0, sy * 1.0, z + 2.1), (.3, .3, 1.6), "white", .05)
    cyl((0, 0, z + 2.0), .62, .9, "gold", .30, 18, .06)
    ball((0, 0, z + 1.5), (.16, .16, .16), "navy")
    cyl((0, 0, z + 3.75), 2.15, 1.9, "purple", .06, 4, .05, R(45, "Z"))
    box((0, 0, z + 2.88), (3.0, 3.0, .2), "white", .05)
    ball((0, 0, z + 4.8), (.26, .26, .26), "gold")


SCOOPS = ("hot", "mint", "choc", "cream", "red", "lilac")


def cone(m, scoops, cherry=True):
    """An ice cream cone, tip at the origin, 1 m wide at the top of the waffle."""
    push(m)
    cyl((0, 0, .72), .07, 1.44, "crust2", .5, 24, 0)
    for k in range(9):   # the waffle's pattern
        for turn in (-1, 1):
            pts = [(math.cos(a) * r, math.sin(a) * r, z) for a, r, z in ((math.tau * k / 9 + turn * t * 1.5, .075 + .43 * t, 1.44 * t) for t in (j / 7 for j in range(8)))]
            tube(pts, .022, "crust", 4, None, (.3, .2, 1) if k % 2 else (.2, .3, 1))
    cyl((0, 0, 1.47), .54, .12, "crust2", None, 24, .04)
    z = 1.75
    for j, c in enumerate(scoops):
        r = .56 - j * .05
        ball((0, 0, z), (r, r, r), c, u=22, v=14)
        for k in range(9):   # the soft edge
            a = math.tau * k / 9 + j
            ball((math.cos(a) * r * .86, math.sin(a) * r * .86, z - r * .42), (.17, .17, .15), c, u=8, v=6)
        z += r * 1.18
    if cherry:
        ball((0, 0, z - .02), (.17, .17, .17), "red", u=12, v=8)
        tube([(0, 0, z + .12), (.03, 0, z + .28), (.12, 0, z + .4)], .022, "green", 6)
    pop()


def eisdiele():
    W, D, H = 11.0, 11.0, 7.0
    shell(W, D, H, "mint", "white", "hot")
    band(W, D, 4.55, .3, "white", .12)
    # The roof is a thick layer of pink icing that runs down, with sprinkles.
    box((0, 0, H + .55), (W + 1.3, D + 1.3, 1.2), "hot", .5, None, 4)
    box((0, 0, H + 1.05), (W - 1.0, D - 1.0, 1.0), "hot", .45, None, 3)
    drips(W + .9, D + .9, H + .2, ("hot",), .95, .22)
    rnd = random.Random(5)
    for k in range(110):
        side = k % 5
        u, v = rnd.uniform(-5.3, 5.3), rnd.uniform(-5.3, 5.3)
        push(T(u, v, H + (1.62 if max(abs(u), abs(v)) < 4.6 else 1.17)) @ R(rnd.uniform(0, 180), "Z") if side == 0 else (FRONT, BACK, LEFT, RIGHT)[side - 1] @ T(u, -W / 2 - .68, H + rnd.uniform(.25, .85)) @ R(rnd.uniform(0, 180), "Y"))
        box((0, 0, 0), (.42, .13, .13), ("yellow", "white", "blue", "leaf")[k % 4], .04)
        pop()
    cone(T(0, 0, H + 1.0) @ Matrix.Scale(3.5, 4), ("hot", "cream", "mint"))
    for s in (-1, 1):   # wafers and little scoops beside it
        push(T(s * 3.6, 1.0, H + 1.4))
        ball((0, 0, .5), (1.25, 1.25, 1.1), "cream" if s < 0 else "choc", u=20, v=12)
        for k in range(10):
            a = math.tau * k / 10
            ball((math.cos(a) * 1.08, math.sin(a) * 1.08, .12), (.34, .34, .28), "cream" if s < 0 else "choc", u=8, v=6)
        box((s * .3, .3, 1.7), (.75, .14, 2.0), "crust2", .04, R(s * 16, "Y"))
        pop()
    for face, dist in ((BACK, D / 2), (LEFT, W / 2), (RIGHT, W / 2)):
        on(face, dist)
        for x in (-3.0, 0, 3.0):
            window(x, 2.6, 1.5, 1.7, None, False)
            round_window(x, 5.55, .55, "white")
        off()
    on(FRONT, D / 2)
    # The counter: a wide window with tubs of ice cream, cones hang above them.
    shop_window(-1.5, 6.4, 1.55, 3.7)
    box((-1.5, -.65, 1.25), (7.0, 1.1, .3), "white", .10)
    box((-1.5, -.6, .65), (6.7, .9, 1.0), "hot", .08)
    for k in range(6):
        x = -4.15 + k * 1.06
        box((x, -.7, 1.5), (.92, .72, .34), "silver", .06)
        ball((x, -.7, 1.68), (.42, .33, .26), SCOOPS[k], u=14, v=8)
        cone(T(x, -.45, 2.45) @ Matrix.Scale(.62, 4), (SCOOPS[(k + 2) % 6],), False)
        heart(.26, .1, "yellow", T(x, -1.08, .68), .03)
    door(3.95, 1.8, 3.0, "hot", .35, "white")
    awning(-5.2, 5.3, 4.55, ("hot", "white"), 11)
    for x in (-3.4, 0, 3.4):
        window(x, 5.75, 1.7, 1.1, None, False)
    off()


def flower(m, r, petal, centre="gold", n=9, depth=.2):
    """A daisy that looks to -y."""
    push(m)
    for k in range(n):
        push(R(360 * k / n, "Y"))
        ball((0, 0, r * .64), (r * .27, depth, r * .42), petal, u=12, v=8)
        pop()
    ball((0, -depth * .5, 0), (r * .33, depth * 1.4, r * .33), centre, u=16, v=10)
    pop()


def potted(x, y, z, colour, pot="terra", s=1.0):
    cyl((x, y, z + .18 * s), .17 * s, .36 * s, pot, .24 * s, 12, .02, None, 1)
    ball((x, y, z + .48 * s), (.26 * s, .26 * s, .20 * s), "leaf", u=8, v=5)
    for k in range(5):
        a = k * 1.257
        ball((x + math.cos(a) * .19 * s, y + math.sin(a) * .19 * s, z + (.62 + .08 * (k % 2)) * s), (.13 * s, .13 * s, .12 * s), colour, u=8, v=5)


def blumenladen():
    W, D, E = 12.0, 10.0, 5.0
    HX, HW = -2.0, 8.0   # the house; the greenhouse is the rest, on the right
    push(T(HX, 0, 0))
    shell(HW, D, E, "leaf", "white", "stone")
    push(R(90, "Z"))
    gable_wall(D, HW, E - .3, E, 40, "leaf")
    gable_roof(D, HW, E, 40, REDS, .9, .7, 7, 7)
    pop()
    pop()
    on(LEFT, W / 2)
    for x in (-2.9, 2.9):
        window(x, 2.7, 1.6, 1.8, "red")
    window(0, 6.2, 1.8, 1.7, "red")
    off()
    on(BACK, D / 2)
    for x in (-.3, 3.0):   # seen from behind, the house is on the right
        window(x + .7, 2.7, 1.6, 1.8, "red")
    off()
    # The greenhouse: white frame, clear panes, green inside.
    gx, gw, gd, ge, gt = 4.05, 3.9, D - .6, 3.4, 5.0
    box((gx, 0, .4), (gw, gd, .8), "brick", .08)
    box((gx, 0, .84), (gw + .1, gd + .1, .16), "white", .04)
    for k in range(5):   # beds with plants
        y = -gd / 2 + 1.0 + k * (gd - 2) / 4
        ball((gx, y, 1.35), (1.25, .85, .65), "green", u=12, v=8)
        for j in range(4):
            c = ("red", "yellow", "hot", "white", "lilac")[(k + j) % 5]
            cyl((gx - 1.2 + j * .8, y - .2, 1.9), .05, 1.1, "green", None, 6)
            ball((gx - 1.2 + j * .8, y - .2, 2.5 + .25 * (j % 2)), (.34, .34, .28), c, u=10, v=6)
    for y in (-gd / 2, gd / 2):
        prism([(gx - gw / 2, .9), (gx + gw / 2, .9), (gx + gw / 2, ge), (gx - gw / 2, gt)], .06, "pane", 0, T(0, y, 0))
        for q in range(4):
            x = gx - gw / 2 + .08 + q * (gw - .16) / 3
            top = gt + (ge - gt) * (x - gx + gw / 2) / gw
            box((x, y, (top + .9) / 2), (.16, .2, top - .9), "white", .03)
        box((gx, y, 2.2), (gw, .16, .12), "white", .02)
    box((gx + gw / 2, 0, (.9 + ge) / 2), (.06, gd, ge - .9), "pane", 0)
    tilt = math.degrees(math.atan2(gt - ge, gw))
    slope = math.hypot(gt - ge, gw)
    box((gx, 0, (gt + ge) / 2), (slope, gd, .06), "pane", 0, R(tilt, "Y"))
    for q in range(6):
        y = -gd / 2 + q * gd / 5
        box((gx + gw / 2, y, (.9 + ge) / 2), (.2, .16, ge - .9), "white", .03)
        box((gx, y, (gt + ge) / 2 + .02), (slope + .2, .16, .18), "white", .03, R(tilt, "Y"))
    box((gx + gw / 2, 0, ge), (.26, gd + .2, .24), "white", .05)
    box((gx + gw / 2, 0, 2.2), (.18, gd, .12), "white", .02)
    # Shop front: a window full of bouquets, door, awning, a stand with three steps of pots.
    on(FRONT, D / 2)
    shop_window(-3.6, 3.9, 1.1, 3.4)
    for k in range(4):
        potted(-5.0 + k * .95, -.3, 1.15, ("red", "yellow", "hot", "white")[k], "blue", 1.5)
    door(.45, 1.75, 2.9, "red", .3, "white")
    awning(-5.8, 1.8, 4.3, ("green", "white"), 8)
    for step in range(3):
        box((-3.6, -1.45 + step * .42, .2 + step * .3), (3.9, .44, .4 + step * .6), "wood", .04)
        for k in range(5):
            potted(-5.15 + k * .78, -1.45 + step * .42, .4 + step * .6, ("red", "yellow", "white", "hot", "orange2", "lilac")[(k + step * 2) % 6], ("terra", "blue", "yellow")[(k + step) % 3], .95)
    # Watering can beside the greenhouse.
    cyl((3.2, -.75, .5), .48, .95, "blue", .40, 18, .05)
    tube([(3.62, -.75, .35), (4.05, -.75, .75), (4.3, -.75, 1.15)], .09, "blue", 8)
    cyl((4.36, -.75, 1.24), .10, .16, "yellow", .24, 12, 0, R(35, "Y"))
    tube([(2.8, -.75, .3), (2.35, -.75, .65), (2.5, -.75, 1.1), (2.95, -.75, 1.05)], .06, "yellow", 8)
    potted(5.2, -.75, 0, "red", "yellow", 1.9)
    off()
    # The giant flower, growing out of the roof toward the street, with two leaves.
    tube([(HX, -3.0, 6.2), (HX - .15, -3.7, 7.6), (HX, -3.9, 9.3)], .26, "green", 12, None, (1, 0, 0))
    for s in (-1, 1):
        push(T(HX + s * .85, -3.65, 7.35) @ R(s * -38, "Y"))
        ball((0, 0, 0), (1.0, .16, .38), "leaf", u=14, v=8)
        pop()
    flower(T(HX, -4.05, 9.7) @ R(-8, "X"), 2.35, "hot", "gold", 10, .30)
    for x, z in ((-.22, .18), (.22, .18)):   # it smiles
        ball((HX + x * 1.3, -4.62, 9.75 + z), (.09, .06, .13), "dark", u=8, v=6)
    tube([(HX + math.sin(a) * .36, -4.62, 9.72 - math.cos(a) * .34) for a in (math.radians(d) for d in range(-60, 61, 20))], .05, "dark", 6)


def arzt():
    W, D, E = 10.0, 12.0, 5.6
    shell(W, D, E, "white", "sky", "blue")
    gable_wall(W, D, E - .3, E, 40, "white")
    gable_roof(W, D, E, 40, BLUES, .9, .8, 6, 10, "white", "red")
    band(W, D, 4.35, .28, "sky", .12)
    for face in (LEFT, RIGHT):
        on(face, W / 2)
        for x in (-3.9, 0, 3.9):
            window(x, 2.6, 1.7, 1.8, "blue")
        off()
    on(BACK, D / 2)
    for x in (-2.7, 2.7):
        window(x, 2.6, 1.7, 1.8, "blue")
    window(0, 6.4, 1.8, 1.7, "blue")
    off()
    on(FRONT, D / 2)
    # The sign: a big red heart with a plaster on it.
    disc(0, 6.6, 1.95, "sky", .16, .3, "white")
    heart(1.62, .55, "red", T(0, -.55, 6.62), .18)
    for ang in (38, -52):
        push(T(0, -.93 - (.05 if ang < 0 else 0), 6.62) @ R(ang, "Y"))
        box((0, 0, 0), (1.75, .10, .52), "skin", .045)
        for q in (-1, 1):
            for w in (-.12, .12):
                for e in (.55, .72):
                    box((q * e, -.06, w), (.05, .03, .05), "crust", 0)
        pop()
    box((0, -1.05, 6.62), (.46, .06, .46), "cream", .02)
    # Glass door under a blue porch, a teddy with a bandage in the window.
    box((1.9, -.55, .16), (3.6, 1.3, .32), "stone2", .08)
    box((1.9, -.12, 1.9), (3.1, .42, 3.4), "blue", .08)
    for s in (-1, 1):
        box((1.9 + s * .66, -.30, 1.75), (1.22, .16, 2.9), "glass", .05)
        box((1.9 + s * .16, -.42, 1.7), (.09, .1, .9), "white", .03)
    box((1.9, -.85, 3.85), (3.9, 1.7, .3), "red", .10)
    for s in (-1, 1):
        cyl((1.9 + s * 1.7, -1.45, 1.95), .11, 3.6, "white", None, 12)
    shop_window(-2.45, 3.4, 1.25, 3.5, "sky")
    teddy(T(-3.2, -.50, 1.28) @ Matrix.Scale(1.15, 4))
    # A bottle of medicine and a jar beside the teddy.
    cyl((-1.9, -.42, 1.72), .32, .85, "orange2", None, 16, .04)
    cyl((-1.9, -.42, 2.26), .22, .26, "white", None, 14, .03)
    heart(.17, .08, "white", T(-1.9, -.76, 1.72), .02)
    cyl((-1.15, -.40, 1.6), .30, .62, "pane", None, 16)
    for k in range(7):
        ball((-1.15 + .13 * math.cos(k * 2.4), -.40 + .13 * math.sin(k * 2.4), 1.42 + k * .06), (.10, .10, .10), ("red", "yellow", "leaf")[k % 3], u=6, v=5)
    # A bench to wait on, bushes.
    box((-2.5, -1.15, .58), (2.6, .55, .13), "red", .05)
    for q in (-1, 1):
        box((-2.5 + q * 1.0, -1.15, .28), (.14, .46, .56), "white", .03)
    bushes((-4.4, 4.35), -.75, .5, "sky")
    off()
    # Sock pattern of a real clinic: a small round window in each gable's top, a weather vane heart.
    cyl((0, -D / 2 - .4, 11.35), .06, 1.2, "white", None, 8)
    heart(.42, .14, "red", T(0, -D / 2 - .4, 12.1), .04)


def pizza(m, r, missing=0):
    """A pizza that looks to -y; `missing`: a slice this wide (radians) is pulled out to the right."""
    push(m)
    n = 40
    def wedge(a0, a1, dx, dz):
        push(T(dx, 0, dz))
        k = max(4, int(n * (a1 - a0) / math.tau))
        arc = [a0 + (a1 - a0) * j / k for j in range(k + 1)]
        full = a1 - a0 > math.tau - .01
        prism(([] if full else [(0, 0)]) + [(math.cos(a) * r, math.sin(a) * r) for a in arc[:-1 if full else None]], .30, "crust2", .05, None, 1)
        prism(([] if full else [(0, 0)]) + [(math.cos(a) * r * .90, math.sin(a) * r * .90) for a in arc[:-1 if full else None]], .16, "red", 0, T(0, -.14, 0))
        prism(([] if full else [(0, 0)]) + [(math.cos(a) * r * (.84 + .035 * math.sin(a * 9)), math.sin(a) * r * (.84 + .035 * math.sin(a * 9))) for a in arc[:-1 if full else None]], .16, "cheese", 0, T(0, -.18, 0))
        tube([(math.cos(a) * r * .95, -.06, math.sin(a) * r * .95) for a in arc], r * .085, "crust", 8, None, (0, 1, 0), False)
        pop()
    a0, a1 = missing / 2, math.tau - missing / 2
    wedge(a0, a1, 0, 0)
    spots = [(.55, .9), (.6, 1.9), (.5, 2.9), (.62, 3.7), (.48, 4.6), (.62, 5.4), (.16, 3.3)]
    if missing:
        wedge(-missing / 2 + .02, missing / 2 - .02, r * .22, 0)
        spots.append((.80, 0))
    for d, a in spots:   # salami, olives, basil
        cyl((math.cos(a) * r * d, -.27, math.sin(a) * r * d), r * .135, .10, "tile1", None, 18, .02, OUT, 1)
    for k in range(9):
        a, d = k * 2.4 + .4, .30 + .07 * (k % 6)
        if missing and abs((a + math.pi) % math.tau - math.pi) < missing / 2 + .1:
            continue
        if k % 2:
            cyl((math.cos(a) * r * d, -.30, math.sin(a) * r * d), r * .055, .10, "dark", None, 10, 0, OUT)
        else:
            ball((math.cos(a) * r * d, -.29, math.sin(a) * r * d), (r * .11, .05, r * .055), "green", R(math.degrees(a) * 1.7, "Y"), 8, 5)
    pop()


def pizzeria():
    W, D, E = 10.0, 10.0, 5.2
    shell(W, D, E, "orange", "white", "brick")
    gable_wall(W, D, E - .3, E, 38, "orange")
    gable_roof(W, D, E, 38, TERRAS, 1.0, .9, 6, 9, "white", "green")
    rnd = random.Random(4)
    for face, dist in ((FRONT, 5.0), (BACK, 5.0), (LEFT, 5.0), (RIGHT, 5.0)):   # patches of bricks in the plaster
        on(face, dist)
        for cx, cz in ((-3.9, 4.35), (3.7, 1.25), (.2, 4.5)):
            for k in range(6):
                x, z = cx + (k % 3 - 1) * .62 + (.3 if k > 2 else 0), cz + (0 if k < 3 else .3)
                if rnd.random() < .85:
                    box((x, -.02, z), (.56, .12, .24), "brick", .03)
        off()
    for face in (LEFT, RIGHT, BACK):
        on(face, 5.0)
        for x in (-2.7, 2.7):
            window(x, 2.6, 1.5, 1.8, "green")
        off()
    on(BACK, 5.0)
    window(0, 6.0, 1.6, 1.6, "green")
    off()
    on(FRONT, D / 2)
    pizza(T(0, -.55, 6.5) @ R(20, "Y"), 2.1, .8)
    # Window with the stone oven: fire inside, a pizza on the peel.
    shop_window(-2.0, 4.6, 1.2, 3.5)
    prism(arch(2.5, 1.9), .3, "brick", .05, T(-3.0, -.24, 1.25), 1)
    prism(arch(1.8, 1.45), .4, "hole", 0, T(-3.0, -.24, 1.25))
    for k, (x, h, c) in enumerate(((-3.5, .7, "orange2"), (-3.05, 1.05, "red"), (-2.6, .75, "orange2"), (-3.1, .6, "yellow"))):
        prism([(-.24, 0), (.24, 0), (.27, h * .35), (0, h), (-.27, h * .35)], .10, c, 0, T(x, -.46 - .03 * k, 1.28))
    pizza(T(-.85, -.42, 2.25) @ R(-10, "X"), .72)
    door(2.55, 1.8, 3.0, "green", .35, "white")
    awning(-4.7, 4.8, 4.75, ("green", "white", "red", "white"), 12, 1.5, .85)
    # A table with a chequered cloth, two stools.
    push(T(-2.6, -1.15, 0))
    cyl((0, 0, .5), .12, 1.0, "white", None, 10)
    cyl((0, 0, .04), .45, .08, "white", None, 16)
    for i in range(6):
        for j in range(4):
            box((-.75 + i * .3, -.45 + j * .3, 1.02), (.3, .3, .06), "red" if (i + j) % 2 else "white", 0)
    for i in range(6):
        box((-.75 + i * .3, -.62, .90), (.3, .04, .28), "white" if i % 2 else "red", 0)
    cyl((0, 0, 1.12), .36, .05, "white", None, 18)
    pizza(T(0, 0, 1.17) @ R(-90, "X") @ T(0, .2, 0) @ Matrix.Scale(.9, 4), .34)
    pop()
    for x in (-4.1, -1.1):
        cyl((x, -1.15, .56), .34, .14, "red", None, 16, .04)
        cyl((x, -1.15, .27), .07, .54, "white", None, 8)
    bushes((1.05, 4.2), -.75, .5, "terra")
    off()
    # The oven's chimney.
    push(T(-2.9, 1.8, 0))
    box((0, 0, 9.0), (1.5, 1.5, 3.8), "brick", .08)
    for k in range(3):
        box((0, 0, 8.6 + k * .75), (1.58, 1.58, .13), "white", .03)
    box((0, 0, 10.95), (1.9, 1.9, .3), "stone", .08)
    prism(arch(.9, .7), 1.6, "hole", 0, T(0, 0, 11.05))
    box((0, 0, 11.85), (1.9, 1.9, .22), "terra", .06)
    for s in (-1, 1):
        box((s * .7, 0, 11.45), (.25, 1.4, .75), "brick", .04)
    pop()


def cow(m):
    """2.6 m long, looks to +x with its head turned to -y."""
    push(m)
    box((0, 0, 1.12), (1.9, .92, .95), "white", .30, None, 4)
    for x, y, z, s in ((-.5, -.44, 1.25, (.36, .06, .28)), (.35, -.44, 1.02, (.30, .06, .22)), (-.1, 0, 1.58, (.42, .34, .06)), (.5, .44, 1.2, (.34, .06, .28)), (-.92, .1, 1.2, (.06, .28, .26))):
        ball((x, y, z), s, "black", u=12, v=8)
    for x in (-.66, .66):
        for y in (-.27, .27):
            cyl((x, y, .38), .15, .76, "white", .17, 12, .03)
            cyl((x, y, .09), .18, .18, "dark", .16, 12, .03)
    ball((-.42, 0, .68), (.26, .24, .18), "pink", u=12, v=8)
    push(T(1.1, -.18, 1.55) @ R(-52, "Z"))   # the head
    box((.18, 0, .08), (.72, .56, .62), "white", .20, None, 3)
    ball((.50, 0, -.10), (.30, .34, .24), "pink", u=14, v=8)
    for s in (-1, 1):
        ball((.76, s * .13, -.06), (.03, .05, .06), "dark", u=6, v=5)
        ball((.44, s * .21, .22), (.07, .07, .10), "black", u=8, v=6)
        ball((-.02, s * .42, .20), (.08, .24, .13), "black" if s < 0 else "white", u=10, v=6)
        cyl((.05, s * .20, .52), .07, .30, "cream", .03, 8, 0, R(s * -20, "X"))
    pop()
    cyl((.95, -.16, 1.02), .13, .22, "gold", .08, 12, .02)
    tube([(-.95, 0, 1.4), (-1.18, 0, 1.1), (-1.15, 0, .65)], .045, "white", 6)
    ball((-1.15, 0, .55), (.10, .10, .16), "black", u=8, v=6)
    pop()


def bauernhof():
    W, D, E = 12.0, 10.0, 4.6
    BX, BW = -1.75, 8.5   # the barn; the silo stands beside it
    h, k1, z1, z2 = BW / 2, BW * .30, E + 2.9, E + 4.5   # the roof bends at (k1, z1), its top is z2
    push(T(BX, 0, 0))
    prism([(-h, 0), (h, 0), (h, E), (k1, z1), (0, z2), (-k1, z1), (-h, E)], D, "barn", .08)
    box((0, 0, .32), (BW + .4, D + .4, .64), "stone", .10)
    for face, dist, half in ((FRONT, D / 2, h), (BACK, D / 2, h), (LEFT, h, D / 2), (RIGHT, h, D / 2)):
        on(face, dist)
        n = int(half * 2 / .62)
        for k in range(n):   # boards
            x = -half + (k + .5) * half * 2 / n
            top = E if face in (LEFT, RIGHT) else (E + (h - abs(x)) * (z1 - E) / (h - k1) if abs(x) > k1 else z1 + (k1 - abs(x)) * (z2 - z1) / k1) - .35
            box((x, -.05, (top + .6) / 2), (half * 2 / n - .07, .16, top - .6), "barn" if k % 2 else "barn2", .03)
        for x in (-half + .16, half - .16):
            box((x, -.10, E / 2 + .1), (.42, .28, E - .2), "white", .05)
        off()
    for s in (-1, 1):   # four roof sides
        for (xa, za), (xb, zb), rows in (((0, z2), (k1, z1), 3), ((k1, z1), (h + .55, E - .45), 4)):
            pitch = math.degrees(math.atan2(za - zb, xb - xa))
            push(T(s * xa, 0, za + .04) @ R(90 * s, "Z") @ R(pitch, "X"))
            tiles_on(D + 1.5, math.hypot(xb - xa, za - zb) + .15, rows, 11, ("silver", "stone", "silver"), False)
            pop()
    for k in range(8):
        cyl((0, -(D + 1.5) / 2 + (k + .5) * (D + 1.5) / 8, z2 + .32), .34, (D + 1.5) / 8 + .06, "stone2", .30, 10, .03, R(90, "X"), 1)
    for face in (FRONT, BACK):
        on(face, D / 2 + .72)
        pts = [(-h - .6, E - .4), (-k1, z1 + .22), (0, z2 + .30), (k1, z1 + .22), (h + .6, E - .4)]
        for (xa, za), (xb, zb) in zip(pts, pts[1:]):
            box(((xa + xb) / 2, -.05, (za + zb) / 2), (math.hypot(xb - xa, zb - za) + .25, .22, .46), "white", .06, R(-math.degrees(math.atan2(zb - za, xb - xa)), "Y"))
        off()
    on(FRONT, D / 2)
    # The big door, half open: hay inside.
    box((0, -.12, 1.95), (4.5, .3, 3.9), "white", .07)
    box((0, -.18, 1.8), (3.9, .3, 3.6), "hole", 0)
    for s in (-1, 1):
        push(T(s * 1.95, -.36, 0) @ R(s * 0, "Z"))
        x = s * .55
        box((x, -.02, 1.85), (1.75, .14, 3.4), "barn", .04)
        for z in (.35, 3.35):
            box((x, -.12, z), (1.75, .12, .3), "white", .04)
        for q in (-1, 1):
            box((x + q * .73, -.12, 1.85), (.28, .12, 3.3), "white", .04)
            box((x, -.11, 1.85), (3.1, .09, .24), "white", .03, R(q * 64, "Y"))
        pop()
    for x, z, a in ((-.32, .45, 0), (.4, .45, 90), (.05, 1.25, 0)):   # bales in the gap
        cyl((x, -.35, z), .43, .4, "hay", None, 16, .05, OUT, 1)
        cyl((x, -.57, z), .22, .04, "crust2", None, 12, 0, OUT)
    # The hay loft: hay spills out, a pulley above.
    prism(arch(2.3, 2.3), .3, "white", .05, T(0, -.10, 5.0), 1)
    prism(arch(1.8, 1.95), .36, "hole", 0, T(0, -.12, 5.12))
    rnd = random.Random(2)
    ball((0, -.35, 5.42), (.92, .5, .48), "hay", u=14, v=8)
    for k in range(26):
        push(T(rnd.uniform(-.9, .9), -.55 - rnd.uniform(0, .3), 5.32 + rnd.uniform(-.35, .4)) @ R(rnd.uniform(-60, 60), "Y") @ R(rnd.uniform(-40, 40), "Z"))
        box((0, 0, 0), (.6, .05, .05), "crust2" if k % 3 else "cheese", 0)
        pop()
    box((0, -.75, 7.85), (.24, 1.5, .24), "beam", .04)
    cyl((0, -1.3, 7.55), .24, .14, "stone", None, 14, .02, R(90, "Y"))
    cyl((0, -1.3, 6.95), .03, 1.1, "crust", None, 6)
    off()
    on(BACK, D / 2)
    for x in (-2.4, 2.4):
        window(x, 2.5, 1.5, 1.6, "green")
    round_window(0, 6.0, .8)
    off()
    for face in (LEFT, RIGHT):
        on(face, h)
        for x in (-2.8, 0, 2.8):
            if face is LEFT or x > 1:
                window(x, 2.5, 1.4, 1.5, "green")
        off()
    # The rooster on the roof shows the wind.
    push(T(0, -D / 2 + .2, z2 + .4))
    cyl((0, 0, .6), .06, 1.3, "navy", None, 8)
    for a in (0, 90):
        box((0, 0, .75), (1.3, .06, .06), "navy", 0, R(a, "Z"))
    ball((0, 0, 1.6), (.48, .18, .36), "white", u=14, v=8)
    ball((.42, 0, 2.02), (.22, .16, .24), "white", u=12, v=8)
    prism([(0, 0), (.26, .06), (0, .14)], .1, "yellow", 0, T(.60, 0, 1.95))
    for k in range(3):
        ball((.32 + k * .10, 0, 2.28 - .02 * k), (.07, .05, .12), "red", u=8, v=5)
    ball((.60, 0, 1.84), (.06, .05, .10), "red", u=8, v=5)
    for k, c in enumerate(("red", "gold", "green")):
        tube([(-.38, 0, 1.7), (-.72 - k * .06, 0, 2.1 - k * .16), (-.95, 0, 1.95 - k * .26)], .09, c, 8)
    pop()
    pop()
    # The silo.
    push(T(4.35, 1.2, 0))
    cyl((0, 0, .35), 1.72, .7, "stone", None, 28, .08)
    cyl((0, 0, 4.4), 1.52, 7.6, "silver", None, 28)
    for k in range(6):
        cyl((0, 0, 1.4 + k * 1.3), 1.58, .18, "stone2", None, 28, 0)
    ball((0, 0, 8.2), (1.56, 1.56, 1.25), "red", u=28, v=12)
    cyl((0, 0, 9.5), .22, .3, "white", None, 12, .04)
    for s in (-1, 1):
        box((s * .28, -1.62, 4.4), (.08, .08, 7.4), "navy", 0)
    for k in range(18):
        box((0, -1.62, .9 + k * .41), (.56, .07, .07), "navy", 0)
    pop()
    on(FRONT, D / 2)
    cow(T(4.4, .3, 0) @ R(180, "Z") @ Matrix.Diagonal((1.05, -1.05, 1.05, 1)))
    for k in range(5):   # a piece of fence, milk churns
        box((3.2 + k * .7, -1.55, .55), (.16, .12, 1.1), "white", .03)
    for z in (.42, .82):
        box((4.6, -1.62, z), (3.1, .08, .14), "white", .03)
    for x in (-5.4, -4.7):
        cyl((x, -.75, .48), .28, .85, "silver", None, 16, .05)
        cyl((x, -.75, .98), .17, .22, "silver", None, 14)
        cyl((x, -.75, 1.12), .24, .10, "stone2", None, 14, .03)
    off()


def crayon(m, colour, l, r=.52):
    """A wax crayon standing up, l metres to its tip."""
    push(m)
    body = l - 1.6
    cyl((0, 0, body / 2), r, body, colour, None, 20, .05)
    for z in (.55, body - .45):
        cyl((0, 0, z), r + .02, .22, "black", None, 20)
    cyl((0, 0, body / 2), r + .015, body * .30, "white", None, 20)
    cyl((0, 0, body + .16), r * .82, .34, colour, r * .78, 20, .04)
    cyl((0, 0, body + .85), r * .72, 1.1, colour, r * .22, 20, .05)
    pop()


def kindergarten():
    W, D, E = 11.4, 11.4, 5.4
    shell(W, D, E, "leaf", None, "blue")
    gable_wall(W, D, E - .3, E, 40, "leaf")
    gable_roof(W, D, E, 40, YELLOWS, .75, .7, 7, 10, "white", "red")
    for k, (sx, sy) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):   # crayons at the corners
        crayon(T(sx * 5.6, sy * 5.6, 0), ("red", "blue", "orange2", "lilac")[k], 5.4 + .5 * (k % 2), .56)
    for face, dist in ((BACK, D / 2), (LEFT, W / 2), (RIGHT, W / 2)):
        on(face, dist)
        for k, x in enumerate((-3.0, 0, 3.0)):
            c = ("red", "blue", "yellow")[k]
            if k == 1:
                round_window(x, 2.7, .95, c)
            else:
                window(x, 2.7, 1.6, 1.7, c, False)
        for k in range(9):   # painted hands and dots under the eaves
            a = -4.0 + k
            cyl((a, -.02, 4.55), .24, .12, ("red", "yellow", "blue", "white", "hot")[k % 5], None, 14, 0, OUT)
        off()
    on(BACK, D / 2)
    round_window(0, 6.6, .95, "red")
    off()
    on(FRONT, D / 2)
    # A smiling sun in the gable.
    for k in range(12):
        push(T(0, -.25, 6.9) @ R(30 * k, "Y"))
        prism([(-.26, 1.35), (.26, 1.35), (0, 2.15 if k % 2 else 1.9)], .22, "orange2" if k % 2 else "red", .04)
        pop()
    cyl((0, -.28, 6.9), 1.32, .4, "yellow", None, 32, .12, OUT)
    for s in (-1, 1):
        ball((s * .42, -.50, 7.15), (.13, .08, .20), "dark", u=10, v=6)
        ball((s * .78, -.48, 6.72), (.22, .06, .16), "orange", u=10, v=6)
    tube([(math.sin(a) * .62, -.50, 6.98 - math.cos(a) * .60) for a in (math.radians(d) for d in range(-62, 63, 15))], .07, "red", 8)
    # The door in a rainbow, A B C bricks on both sides.
    for k, c in enumerate(("red", "orange2", "yellow", "green", "blue")):
        r = 2.35 - k * .22
        tube([(math.cos(a) * r, -.18, 1.75 + math.sin(a) * r) for a in (math.pi * j / 18 for j in range(19))], .13, c, 8, None, (0, 1, 0))
        for s in (-1, 1):
            cyl((s * r, -.18, .9), .13, 1.75, c, None, 8)
    prism(arch(2.45, 3.05), .5, "white", .05, T(0, -.02, 0), 1)
    for s in (-1, 1):
        box((s * .56, -.30, 1.25), (1.04, .14, 2.3), "red", .05)
        cyl((s * .56, -.39, 1.75), .32, .10, "glass", None, 18, 0, OUT)
    prism([(math.cos(a) * 1.05, math.sin(a) * .55) for a in (math.pi * j / 10 for j in range(11))], .2, "glass", 0, T(0, -.26, 2.44))
    box((0, -.55, .12), (2.9, 1.2, .24), "stone2", .06)
    for x, z, ch, c, q in ((-4.0, 0, "A", "red", -8), (-3.05, 0, "B", "blue", 6), (-3.5, .95, "C", "yellow", 14)):
        push(T(x, -.95, z) @ R(q, "Z"))
        box((0, 0, .46), (.92, .92, .92), c, .09)
        box((0, -.44, .46), (.70, .08, .70), "white", .04)
        lettering(ch, .62, c, 0, .46, .46, .06)
        pop()
    window(-3.65, 2.95, 1.3, 1.2, None, False)
    window(3.6, 2.7, 1.6, 1.7, "red", False)
    # A ball and a sand bucket with a spade.
    ball((4.55, -.95, .5), (.5, .5, .5), "white", u=20, v=12)
    for k in range(3):
        tube([(4.55 + math.cos(a) * .47 * math.cos(k * 1.047), -.95 + math.cos(a) * .47 * math.sin(k * 1.047), .5 + math.sin(a) * .47) for a in (math.tau * j / 24 for j in range(25))],
             .07, ("red", "blue", "green")[k], 6, None, (math.sin(k * 1.047), -math.cos(k * 1.047), 0))
    cyl((3.35, -.95, .32), .26, .62, "yellow", .36, 16, .03)
    ball((3.35, -.95, .62), (.32, .32, .16), "crust2", u=12, v=6)
    tube([(3.35 + math.cos(a) * .36, -.95, .6 + math.sin(a) * .38) for a in (math.pi * j / 8 for j in range(9))], .035, "red", 6)
    off()


BUILDINGS = {f.__name__: f for f in (baeckerei, polizei, bahnhof, eisdiele, blumenladen, arzt, pizzeria, bauernhof, kindergarten,
                                     *town_halls.HALLS)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--out", default=os.path.join(ROOT, "assets/models/town"))
    args = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    os.makedirs(args.out, exist_ok=True)
    for name, build in BUILDINGS.items():
        if args.only and name not in args.only.split(","):
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        random.seed(7)   # the same house every time
        begin(COL, KIND)
        build()
        export([finish(name)], os.path.join(args.out, name + ".glb"))
