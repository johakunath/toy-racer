"""The buildings of Spielzeugstadt that karts drive into, and the car park (build_town_buildings.py).

Only the look: tools/build_town.gd keeps the walls, shelves, pots and the roof to drive on solid,
at the same places (FIRE_STATION, SHOP, CAR_WASH, PAINT_SHOP, CAR_PARK there). Inside a hall nothing
new may stand where a kart can go.

feuerwehr 16 x 20       fire engine with a ladder, coats and helmets on hooks, a bell tower
spielzeugladen 20 x 18  a roof like a building plate, shelves full of toys, a counter
waschanlage 12 x 16     a giant rubber duck on the roof, foam and bubbles
lackiererei 12 x 16     paint runs down from the roof, a rainbow, paint pots, a giant brush
parkhaus 22 x 22        open floors full of little cars
"""
import math
import random

from toy_kit import (R, T, ball, box, cyl, pop, prism, push, tube)
from town_parts import *  # noqa: F403 (colours and building parts)

RAINBOW = ("red", "orange2", "yellow", "green", "blue", "lilac")


def fire_engine(m):
    """9 m long, 3.6 m wide, looks to -y: fills the solid box of build_town.gd's _fire_station()."""
    push(m)
    box((0, .1, .95), (3.1, 8.7, .5), "navy", .08)
    # Cab: rounded, a big windscreen, lamps, a white bumper.
    box((0, -3.0, 2.0), (3.3, 2.7, 2.1), "red", .28, None, 3)
    box((0, -4.30, 2.42), (2.8, .16, 1.0), "glass", .07)
    box((0, -4.38, 2.42), (.10, .06, 1.0), "red", 0)
    for s in (-1, 1):
        for y, l in ((-3.55, 1.0), (-2.4, .95)):
            box((s * 1.64, y, 2.45), (.10, l, .85), "glass", .04)
            box((s * 1.66, y + .3, 1.75), (.10, .3, .08), "silver", .02)
        cyl((s * 1.15, -4.38, 1.45), .30, .18, "silver", None, 20, .04, OUT, 1)
        cyl((s * 1.15, -4.46, 1.45), .23, .12, "lamp", None, 20, .02, OUT, 1)
        box((s * 1.86, -4.0, 2.55), (.14, .12, .55), "navy", .03)
        # Blue lights on the roof.
        cyl((s * .95, -3.2, 3.15), .36, .16, "silver", None, 18, .03)
        cyl((s * .95, -3.2, 3.38), .29, .36, "siren", .24, 18, .08)
    box((0, -4.42, 1.72), (1.5, .10, .5), "silver", .04)
    for k in range(4):
        box((0, -4.48, 1.55 + k * .11), (1.3, .06, .05), "navy", 0)
    box((0, -4.38, .85), (3.35, .30, .42), "white", .10)
    # Body: rolled shutters, a yellow and white stripe, hose reels, a pump panel at the back.
    box((0, 1.45, 2.05), (3.3, 5.9, 2.0), "red", .12)
    for s in (-1, 1):
        box((s * 1.66, .1, 1.32), (.08, 8.2, .16), "yellow", .02)
        box((s * 1.66, .1, 1.14), (.08, 8.2, .12), "white", .02)
        for y in (-.55, 1.25, 3.05):
            box((s * 1.66, y, 2.15), (.10, 1.55, 1.3), "white", .04)
            for k in range(6):
                box((s * 1.71, y, 1.63 + k * .2), (.07, 1.4, .16), "silver", .02)
        for y in (-2.9, 2.6):
            wheel(s * 1.55, y, .82, .82, .5, "white")
            cyl((s * 1.83, y, .82), .20, .08, "red", None, 12, 0, R(90, "Y"))
            box((s * 1.6, y, 1.72), (.22, 1.95, .16), "white", .06)
    push(T(0, 4.42, 0) @ R(180, "Z"))
    box((0, -.02, 2.0), (2.4, .12, 1.4), "silver", .04)
    for x, c in ((-.75, "red"), (0, "yellow"), (.75, "blue")):
        cyl((x, -.12, 2.35), .22, .14, c, None, 16, .02, OUT, 1)
        cyl((x, -.12, 1.75), .16, .20, "navy", None, 14, .02, OUT, 1)
    for s in (-1, 1):
        box((s * 1.4, -.04, 1.2), (.3, .12, .3), "tile2", .04)
    pop()
    # The ladder: a turntable, two rails with rungs, a second part pushed out, a basket.
    cyl((0, 3.2, 3.2), 1.0, .4, "silver", .85, 24, .06)
    box((0, 3.2, 3.6), (1.3, 1.2, .6), "red", .10)
    push(T(0, 3.4, 3.72) @ R(7, "X"))
    for part, (w, y0, y1, dz) in enumerate(((1.15, .3, -5.6, 0), (.80, -2.0, -7.6, .22))):
        for s in (-1, 1):
            for z in (0, .34):
                box((s * w / 2, (y0 + y1) / 2, dz + z), (.10, y0 - y1, .10), "silver", .02)
            for k in range(9):
                y = y0 + (y1 - y0) * (k + .5) / 9
                box((s * w / 2, y, dz + .17), (.05, .44, .06), "silver", 0, R(38 if k % 2 else -38, "X"))
        for k in range(int((y0 - y1) / .48)):
            box((0, y0 - .24 - k * .48, dz), (w, .08, .08), "white" if part else "silver", 0)
    box((0, -8.0, .25), (1.2, .8, .10), "navy", .03)
    for dx, dy, l, w in ((0, -.38, 1.2, .07), (0, .38, 1.2, .07), (-.58, 0, .07, .8), (.58, 0, .07, .8)):
        for z in (.55, .85):
            box((dx, -8.0 + dy, z), (l, w, .07), "yellow", .02)
    pop()
    pop()


def helmet(x, z, colour="red"):
    ball((x, -.30, z), (.26, .26, .24), colour, u=12, v=8)
    cyl((x, -.32, z - .06), .34, .06, colour, None, 14, .02)
    prism([(-.10, 0), (.10, 0), (.12, .2), (0, .3), (-.12, .2)], .06, "gold", 0, T(x, -.57, z - .05))


def feuerwehr():
    W, D, H = 16.0, 20.0, 9.0
    hall(W, D, H, "red", "white", "yellow", inside="cream")
    fire_engine(T(-5.2, 0, 0))
    for face in (FRONT, BACK):
        on(face, D / 2 + .1)
        lettering("112", 1.9, "white", 0, H + 1.55, .1, .3, "red")
        for s in (-1, 1):   # siren lights and a rolled-up door
            cyl((s * 6.8, -.05, H + 1.0), .62, .3, "white", None, 20, .05)
            cyl((s * 6.8, -.05, H + 1.45), .50, .7, "siren", .40, 20, .12)
        for k in range(3):
            box((0, .25, H - 1.15 - k * .28), (W, .12, .24), "silver", .04)
        for k in range(18):   # red and white edge under the door frame
            box((-W / 2 + (k + .5) * W / 18, -.32, H - .95), (W / 18, .06, .26), "red" if k % 2 else "white", 0)
        off()
    for face, dist in ((LEFT, W / 2 + .8), (RIGHT, W / 2 + .8)):   # outside: high windows, a white band
        on(face, dist)
        box((0, -.03, 5.3), (D - .3, .16, .3), "white", .03)
        for k in range(5):
            x = -7.6 + k * 3.8
            box((x, -.08, 6.9), (2.6, .24, 1.9), "white", .06)
            box((x, -.17, 6.9), (2.2, .16, 1.5), "glass", .02)
            box((x, -.26, 6.9), (.12, .06, 1.5), "white", 0)
            box((x, -.26, 6.9), (2.2, .06, .12), "white", 0)
        for k in range(4):
            star(.62, .16, "yellow", T(-5.7 + k * 3.8, -.10, 3.2))
        off()
    # Inside, along the right wall: coats, helmets and boots on hooks, a coiled hose.
    push(T(W / 2 - .06, 0, 0) @ R(-90, "Z"))
    box((0, -.05, 3.15), (9.6, .12, .28), "wood", .04)
    for k in range(8):
        x = -4.2 + k * 1.2
        helmet(x, 3.62, "red" if k % 3 else "yellow")
        prism([(-.34, 0), (.34, 0), (.27, 1.1), (.12, 1.25), (-.12, 1.25), (-.27, 1.1)], .22, "navy", .06, T(x, -.16, 1.75))
        for z in (1.95, 2.35):
            box((x, -.28, z), (.62, .03, .10), "yellow", 0)
        for s in (-1, 1):
            box((x + s * .16, -.18, .22), (.22, .30, .44), "black", .05)
    for x in (-7.6, 7.6):
        for r in (.75, .55, .35):
            tube([(x + math.cos(a) * r, -.12, 2.6 + math.sin(a) * r) for a in (math.tau * j / 20 for j in range(21))], .09, "red" if r != .55 else "white", 6)
        cyl((x, -.14, 2.6), .2, .24, "gold", None, 14, .03, OUT, 1)
    pop()
    # On the roof: the hose tower with a bell.
    push(T(-4.6, 5.0, H + .8))
    box((0, 0, 2.4), (3.8, 3.8, 4.8), "red", .10)
    box((0, 0, .25), (4.3, 4.3, .5), "white", .08)
    box((0, 0, 4.9), (4.4, 4.4, .35), "white", .08)
    for face in (FRONT, BACK, LEFT, RIGHT):
        on(face, 1.9)
        prism(arch(1.9, 2.6), .24, "white", .04, T(0, 0, 1.35), 1)
        prism(arch(1.45, 2.25), .32, "hole", 0, T(0, 0, 1.45))
        off()
    cyl((0, -1.75, 2.75), .55, .9, "gold", .25, 18, .05)
    ball((0, -1.75, 2.25), (.14, .14, .14), "navy")
    cyl((0, 0, 6.2), 3.25, 2.4, "tile2", .10, 4, .06, R(45, "Z"))
    cyl((0, 0, 8.2), .07, 1.8, "white", None, 8)
    prism([(0, 0), (1.5, .35), (0, .75)], .08, "yellow", 0, T(.05, 0, 8.3))
    ball((0, 0, 9.15), (.18, .18, .18), "gold")
    pop()


def spielzeugladen():
    W, D, H = 20.0, 18.0, 9.0
    hall(W, D, H, "yellow", "red", "blue", closed=True, inside="cream", pillars="orange2")
    # The roof is a building plate; a pile of giant bricks stands on it.
    z = H + .78
    studs(-W / 2 - 1.0, W / 2 + 1.0, -D / 2 - .5, D / 2 + .5, z, 2.2, .68, .36, "red")
    for c, s, colour in (((-5.5, 3.3, z), (6.6, 4.4, 2.0), "blue"), ((-4.4, 3.3, z + 2.0), (4.4, 4.4, 2.0), "yellow"), ((-5.5, 3.3, z + 4.0), (4.4, 2.2, 2.0), "green"),
                         ((6.6, 4.4, z), (4.4, 4.4, 2.0), "green"), ((6.6, 4.4, z + 2.0), (2.2, 4.4, 2.0), "orange2")):
        duplo(c, s, colour, 2.2, .66)
    on(FRONT, D / 2 + .1)
    # The sign: letters on a row of bricks.
    word = "SPIELZEUG"
    for k, ch in enumerate(word):
        x = (k - (len(word) - 1) / 2) * 2.15
        zz = H + .8 + .12 * (k % 2)
        duplo((x, .1, zz), (2.0, 1.5, 1.9), BRICKS[k % 6], 1.0, .30)
        box((x, -.66, zz + .95), (1.55, .12, 1.45), "white", .05)
        lettering(ch, 1.25, BRICKS[k % 6] if BRICKS[k % 6] != "yellow" else "red", x, zz + .95, .70, .12)
    for s in (-1, 1):   # door posts of stacked bricks
        for j in range(5):
            duplo((s * (W / 2 + .4), -.38, j * 1.55), (1.2, .70, 1.55), BRICKS[(j + (0 if s < 0 else 3)) % 6], .75, .22)
    for k in range(3):
        box((0, .25, H - 1.15 - k * .28), (W, .12, .24), "silver", .04)
    off()
    for face, dist, xs in ((LEFT, W / 2 + .8, (-6, -2, 2, 6)), (RIGHT, W / 2 + .8, (-6, -2, 2, 6)), (BACK, D / 2 + .8, (-7.5, -2.5, 2.5, 7.5))):
        on(face, dist)
        for k, x in enumerate(xs):   # big brick pictures and windows
            box((x, -.08, 6.4), (2.7, .24, 2.2), "white", .06)
            box((x, -.17, 6.4), (2.3, .16, 1.8), "glass", .02)
            box((x, -.26, 6.4), (.13, .06, 1.8), "white", 0)
            c = BRICKS[k % 6] if BRICKS[k % 6] != "yellow" else "lilac"
            box((x, -.10, 2.5), (2.5, .34, 1.3), c, .08)
            for q in (-1, 1):
                box((x + q * .6, -.10, 3.27), (.62, .30, .26), c, .05)
        off()
    # Shelves along the back wall: three boards, everything a child could want.
    push(T(0, 7.6, 0))
    box((0, .70, 2.0), (W - .1, .18, 4.0), "cream", 0)
    for zz in (.12, 1.45, 2.75, 3.93):
        box((0, 0, zz), (W - .06, 1.6, .16), "wood", .04)
    for k in range(9):
        box((-W / 2 + .12 + k * (W - .24) / 8, 0, 2.0), (.18, 1.6, 4.0), "wood", .04)
    rnd = random.Random(8)
    for bay in range(8):
        x = -W / 2 + .12 + (bay + .5) * (W - .24) / 8
        for shelf, z0 in enumerate((.20, 1.53, 2.83)):
            kind = (bay + shelf * 3) % 5
            c, c2 = BRICKS[(bay + shelf) % 6], BRICKS[(bay + shelf + 2) % 6]
            if kind == 0:
                teddy(T(x - .45, -.1, z0) @ Matrix.Scale(.62, 4), False)
                teddy(T(x + .45, -.1, z0) @ Matrix.Scale(.62, 4), False)
            elif kind == 1:
                duplo((x - .1, -.1, z0), (1.5, .75, .48), c, .375, .12)
                duplo((x + .1, -.1, z0 + .48), (.75, .75, .42), c2, .375, .12)
            elif kind == 2:
                push(T(x, -.05, z0) @ R(90, "Z") @ Matrix.Scale(.40, 4))
                toy_car(T(0, 0, 0), c, "white")
                pop()
            elif kind == 3:
                for q, (r, cc) in enumerate(((.42, c), (.32, c2), (.38, "white"))):
                    ball((x - .7 + q * .7, -.1, z0 + r), (r, r, r), cc, u=14, v=8)
            else:
                for q in range(3):
                    h = rnd.uniform(.6, 1.0)
                    box((x - .7 + q * .7, -.1, z0 + h / 2), (.58, .7, h), (c, c2, "white")[q], .04)
                    star(.18, .06, "gold", T(x - .7 + q * .7, -.47, z0 + h * .6), 5, .5, 0)
    # On top: giant bricks.
    for k in range(9):
        duplo((-8.4 + k * 2.1, 0, 4.0), (1.8, 1.2, .95), BRICKS[k % 6], .6, .2)
    duplo((-4.2, 0, 4.95), (1.8, 1.2, .95), "yellow", .6, .2)
    duplo((4.2, 0, 4.95), (1.8, 1.2, .95), "red", .6, .2)
    pop()
    # The counter with a till and a lollipop glass.
    push(T(8.8, -2.0, 0))
    box((0, 0, 1.2), (2.3, 5.9, 2.4), "green", .10)
    box((0, 0, 2.5), (2.4, 6.0, .2), "white", .06)
    for k in range(5):
        cyl((-1.16, -2.3 + k * 1.15, 1.3), .36, .12, BRICKS[k], None, 18, .03, R(90, "Y"), 1)
    box((0, .9, 2.85), (.9, 1.0, .5), "red", .08)
    box((.15, .9, 3.3), (.14, .85, .55), "glass", .04, R(18, "Y"))
    cyl((0, -1.6, 2.95), .34, .7, "pane", .40, 16)
    for k in range(6):
        a = k * 1.05
        cyl((math.cos(a) * .18, -1.6 + math.sin(a) * .18, 3.25), .03, .9, "white", None, 5, 0, R(math.sin(a) * 14, "X"))
        ball((math.cos(a) * .24, -1.6 + math.sin(a) * .28, 3.75), (.17, .17, .17), BRICKS[k], u=8, v=6)
    pop()


def waschanlage():
    W, D, H = 12.0, 16.0, 7.0
    hall(W, D, H, "blue", "white", "yellow", inside="sky")
    rnd = random.Random(11)
    z = H + .8
    # Foam along the edges of the roof.
    for face, dist, half in ((FRONT, D / 2 + .7, W / 2 + 1.1), (BACK, D / 2 + .7, W / 2 + 1.1), (LEFT, W / 2 + 1.2, D / 2 + .6), (RIGHT, W / 2 + 1.2, D / 2 + .6)):
        on(face, dist)
        n = int(half * 2 / .95)
        for k in range(n + 1):
            r = rnd.uniform(.50, .85)
            ball((-half + k * half * 2 / n, rnd.uniform(-.1, .35), z - .28 + rnd.uniform(-.2, .15)), (r, r * .9, r * .85), "white" if k % 4 else "glass2", u=12, v=8)
        off()
    # The duck.
    push(T(0, -1.2, z - .1) @ Matrix.Scale(1.28, 4))
    ball((0, .3, 1.35), (1.75, 2.25, 1.40), "yellow", u=28, v=16)
    tube([(0, 1.9, 1.7), (0, 2.5, 2.2), (0, 2.75, 2.75)], lambda t: .75 - .6 * t, "yellow", 14, None, (1, 0, 0))
    ball((0, -1.05, 3.35), (1.18, 1.18, 1.12), "yellow", u=26, v=16)
    ball((0, -2.20, 3.18), (.58, .52, .17), "orange2", u=18, v=8)
    ball((0, -2.10, 3.00), (.44, .42, .13), "orange2", u=18, v=8)
    for s in (-1, 1):
        ball((s * .45, -2.02, 3.66), (.20, .14, .26), "white", u=12, v=8)
        ball((s * .43, -2.13, 3.66), (.11, .08, .16), "dark", u=10, v=8)
        push(T(s * 1.60, .55, 1.65) @ R(s * 12, "Y"))
        ball((0, 0, 0), (.32, 1.15, .72), "yellow", u=16, v=10)
        ball((0, .8, .35), (.22, .65, .40), "yellow", u=14, v=8)
        pop()
    for k in range(3):
        ball(((k - 1) * .28, -.95, 4.42 + .12 * (k == 1)), (.13, .30, .28), "yellow", None, 10, 6)
    pop()
    for k in range(18):   # soap bubbles round it
        a = k * 2.4
        d = 2.9 + (k % 4) * .55
        r = rnd.uniform(.28, .75)
        ball((math.cos(a) * min(d, 5.6), -1.0 + math.sin(a) * d * 1.45, z + r * .8 + (k % 5) * .55), (r, r, r), ("glass2", "white", "glass")[k % 3], u=14, v=10)
    for face in (FRONT, BACK):
        on(face, D / 2 + .1)
        # Strips of cloth hang in the door, well above the karts.
        for k in range(16):
            x = -W / 2 + (k + .5) * W / 16
            box((x, .1, H - 1.7), (W / 16 - .06, .12, 1.5 + .25 * (k % 3)), ("red", "white", "blue", "yellow")[k % 4], .03)
        for k in range(7):   # drops on the frame
            x = -5.4 + k * 1.8
            ball((x, -.34, H - .55), (.22, .10, .22), "sky", u=10, v=6)
            cyl((x, -.34, H - .28), .19, .34, "sky", .01, 10, 0, Matrix.Diagonal((1, .5, 1, 1)))
        for s in (-1, 1):   # a big sponge brush on each post
            x = s * (W / 2 + .4)
            cyl((x, -.32, 3.4), .14, 5.6, "white", None, 10)
            for j in range(9):
                cyl((x, -.32, 1.2 + j * .55), .44, .44, ("red", "yellow", "sky")[j % 3], None, 14, .12)
        off()
    for face, dist in ((LEFT, W / 2 + .8), (RIGHT, W / 2 + .8)):   # bubbles rise along the outside
        on(face, dist)
        for k in range(26):
            x, zz, r = rnd.uniform(-7.2, 7.2), rnd.uniform(1.0, 6.3), rnd.uniform(.22, .62)
            ball((x, -.06, zz), (r, .26, r), ("white", "glass2", "sky")[k % 3], u=14, v=8)
        tube([(-7.8 + j * .4, -.10, .95 + .22 * math.sin(j * 1.0)) for j in range(40)], .20, "white", 6, None, (0, 1, 0))
        off()


def lackiererei():
    W, D, H = 12.0, 16.0, 8.0
    hall(W, D, H, "hot", "white", "purple", inside="white")
    z = H + .8
    drips(W + 2.5, D + 1.5, H + .55, RAINBOW, 1.05, .26, 9)
    for k, c in enumerate(RAINBOW):   # wet paint on top: six wide stripes
        y = -D / 2 - .7 + (k + .5) * (D + 1.4) / 6
        box((0, y, z), (W + 2.5, (D + 1.4) / 6 + .02, .16), c, .03)
    # The rainbow over the roof, a cloud at each end.
    for k, c in enumerate(RAINBOW):
        r = 6.6 - k * .52
        tube([(math.cos(a) * r, 0, z + math.sin(a) * r * .78) for a in (math.pi * j / 28 for j in range(29))], .28, c, 10)
    for s in (-1, 1):
        for x, y, zz, r in ((5.3, 0, .55, 1.15), (4.2, -.4, .45, .9), (6.4, -.3, .4, .85), (5.0, -.9, .35, .8), (5.4, .9, .4, .9)):
            ball((s * x, y, z + zz), (r, r * .9, r * .78), "white", u=16, v=10)
    # In front a tipped paint pot pours out of the roof's edge; a giant brush lies at the back.
    push(T(-2.6, -5.6, z + 1.15) @ R(62, "X"))
    cyl((0, 0, 0), 1.05, 2.0, "silver", None, 26, .06)
    for zz in (-.95, .95):
        cyl((0, 0, zz), 1.12, .16, "stone2", None, 26, .04)
    cyl((0, 0, 0), 1.07, 1.1, "sky", None, 26)
    cyl((0, 0, 1.02), .95, .10, "blue", None, 26)
    pop()
    tube([(-2.6, -6.5, z + 1.0), (-2.6, -7.5, z + .85), (-2.6, -8.75, z + .45), (-2.6, -9.05, z - .5), (-2.6, -9.05, z - 1.5)], lambda t: .62 - .22 * t, "blue", 12, None, (1, 0, 0))
    ball((-2.6, -9.05, z - 1.65), (.46, .40, .55), "blue", u=14, v=10)
    push(T(1.6, 5.6, z + .55) @ R(18, "Z"))
    tube([(-3.4, 0, 0), (-1.2, 0, .1), (.6, 0, .1)], lambda t: .30 + .10 * math.sin(t * 3), "wood", 12)
    box((1.1, 0, .1), (1.2, 1.5, .55), "silver", .08)
    box((2.4, 0, .08), (1.6, 1.45, .5), "crust", .10)
    box((3.35, 0, .05), (.9, 1.5, .52), "red", .16)
    pop()
    for face, dist in ((LEFT, W / 2 + .8), (RIGHT, W / 2 + .8)):   # splashes of colour on the outside walls
        on(face, dist)
        rnd = random.Random(21)
        for k in range(7):
            x, zz, c, r = -6.6 + k * 2.2, rnd.uniform(2.4, 5.2), RAINBOW[k % 6] if k % 6 else "yellow", rnd.uniform(.55, .85)
            ball((x, -.02, zz), (r, .16, r), c, u=16, v=8)
            for j in range(7):
                a = j * .9 + k
                ball((x + math.cos(a) * r * 1.25, -.02, zz + math.sin(a) * r * 1.25), (r * .26, .14, r * .26), c, u=8, v=6)
            box((x, -.04, zz - r * 1.1), (r * .34, .18, r * 1.5), c, .05)
        off()
    # Spray nozzles on both walls inside (TownLife splashes the colour), a tank behind each.
    for k, y in enumerate((-4.0, 0.0, 4.0)):
        for s in (-1, 1):
            c = RAINBOW[(k * 2 + (s > 0)) % 6]
            cyl((s * 5.72, y, 3.0), .42, 1.5, c, None, 16, .10)
            tube([(s * 5.72, y, 3.7), (s * 5.72, y, 4.45), (s * 5.45, y, 4.65)], .10, "navy", 8, None, (0, 1, 0))
            cyl((s * 5.25, y, 4.55), .16, .7, "silver", .30, 14, .02, R(s * -112, "Y"))
    # Paint pots outside the doors (solid): silver, a coloured band, paint running over the rim.
    for k in range(4):
        s = -1 if k < 2 else 1
        c = RAINBOW[(k * 2 + 1) % 6]
        push(T(s * 9.0, 6.0 - (k % 2) * 12.0, 0))
        cyl((0, 0, 1.15), 1.12, 2.3, "silver", None, 28, .06)
        cyl((0, 0, 1.15), 1.15, 1.2, c, None, 28)
        for zz in (.12, 2.28):
            cyl((0, 0, zz), 1.19, .16, "stone2", None, 28, .04)
        cyl((0, 0, 2.33), 1.05, .14, c, None, 28, .04)
        for j in range(5):
            a = j * 1.3
            tube([(math.cos(a) * 1.0, math.sin(a) * 1.0, 2.38), (math.cos(a) * 1.2, math.sin(a) * 1.2, 2.34), (math.cos(a) * 1.22, math.sin(a) * 1.22, 1.9 - .25 * (j % 3))], .13, c, 8, None, (-math.sin(a), math.cos(a), 0))
        pop()


def parkhaus():
    S, H = 22.0, 10.0
    e = S / 2
    # Core, three slabs, round columns: open floors with little cars in the bays.
    box((0, 0, H / 2), (S - 9.4, S - 9.4, H - .2), "concrete2", 0)
    for z0, z1 in ((0, .22), (4.75, 5.15), (9.45, 9.98)):
        box((0, 0, (z0 + z1) / 2), (S, S, z1 - z0), "concrete", .06)
    colours = ("red", "yellow", "blue", "green", "white", "orange2", "lilac")
    n = 0
    for f, face in enumerate((FRONT, BACK, LEFT, RIGHT)):
        on(face, e)
        for lvl, z in enumerate((.22, 5.15)):
            c = ("blue", "yellow")[lvl]
            box((0, .12, z + .48), (S, .30, .95), c, .06)
            box((0, .12, z + 1.02), (S + .1, .42, .16), "white", .04)
            for x in (-10.7, -5.4, 0, 5.4, 10.7):
                box((x, .35, z + 2.2), (.62, .62, 4.45), "white", .08)
            for k, x in enumerate((-8.05, -2.7, 2.7, 8.05)):
                # The corner bays belong to the front and the back: one car each.
                if (k + f + lvl * 2) % 4 != 3 if f < 2 else k in (1, 2):
                    push(T(x + .6 * (-1) ** k, 3.0, z) @ R(180 if n % 3 == 1 else 0, "Z"))
                    toy_car(T(0, 0, 0) @ Matrix.Scale(.95, 4), colours[n % 7], "white" if colours[n % 7] != "white" else "red")
                    pop()
                    n += 1
                cyl((x, 1.2, z + 4.05), .22, .14, "lamp", None, 12, .03)
        off()
    # A big P on every side; the way in is at the back and the left.
    for face, x in ((BACK, 5.5), (FRONT, 5.5), (RIGHT, 0)):
        on(face, e)
        box((x, -.15, 5.2), (4.7, .34, 4.7), "white", .12)
        box((x, -.28, 5.2), (4.3, .28, 4.3), "blue", .10)
        push(T(x - .15, -.50, 5.2))
        box((-.85, 0, 0), (.72, .24, 3.2), "white", .06)
        tube([(-.7, 0, 1.27), (.2, 0, 1.27)] + [(.2 + math.sin(a) * .82, 0, .45 + math.cos(a) * .82) for a in (math.pi * j / 10 for j in range(1, 10))] + [(.2, 0, -.37), (-.7, 0, -.37)], .33, "white", 8)
        pop()
        off()
    # Two cars on the roof (solid in build_town.gd), lamps at the corners.
    for k in range(2):
        toy_car(T(1.0 + k * 5.0, -6.5, H), ("blue", "yellow")[k], "white")
    for sx, sy in ((1, 1), (1, -1), (-1, -1)):
        cyl((sx * 10.6, sy * 10.6, H + 2.4), .12, 4.8, "navy", .08, 10)
        ball((sx * 10.6, sy * 10.6, H + 4.9), (.42, .42, .42), "lamp", u=12, v=8)


HALLS = (feuerwehr, spielzeugladen, waschanlage, lackiererei, parkhaus)
