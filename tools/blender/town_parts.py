"""Colours and building parts for the town houses (build_town_buildings.py): roofs, windows,
doors, awnings, signs, small cars. Walls are worked on in the frame of `on(face, distance)`:
x along the wall, -y out of it, z up.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from toy_kit import (R, T, add, ball, begin, box, cyl, export, finish, lathe, pop, prism, push, spline, tube)

COL = {
    "cream": "ffe9b8", "orange": "ff9a26", "beam": "8a4a1f", "stone": "b9bfcd", "stone2": "9aa1b3",
    "tile1": "d92b20", "tile2": "ee3f2c", "tile3": "bf2119", "white": "fbfbf7", "red": "e3241b",
    "glass": "7cc8ff", "glass2": "b9e4ff", "green": "2fa544", "leaf": "46c04f", "wood": "b5703a",
    "crust": "d98324", "crust2": "f0a83c", "dark": "4a2a18", "pretzel": "b85a14", "salt": "fff8e6",
    "warm": "ffd977", "yellow": "ffc81e", "pink": "ff6fae", "blue": "2f7fe8", "black": "2a2b35",
    "brick": "c65a3a", "navy": "1f3f8a", "sky": "4aa8ff", "purple": "8e44d8", "lilac": "b04de0", "gold": "ffb400", "hot": "ff5f86",
    "mint": "2fd6a8", "choc": "7a4326", "concrete": "c3c8d4", "concrete2": "a4aab9", "asphalt": "5a5d6b", "hole": "20222c",
    "roof_y": "ffc21a", "roof_y2": "ffb200", "roof_y3": "ffd040", "roof_b": "2a6fd6", "roof_b2": "3a83ea", "roof_b3": "2360c0",
    "roof_g": "2fa544", "roof_g2": "3dbb52", "roof_g3": "27913a", "terra": "d9572b", "terra2": "e86a3a", "terra3": "c24a22",
    "hay": "f2c84b", "barn": "c8261c", "barn2": "b01f17", "teal": "18b5b0", "rubber": "2a2b33", "lamp": "fff2b0", "siren": "2f8cff",
    "orange2": "ff7a12", "cheese": "ffcf3f", "pane": "bfe8ff", "silver": "dfe4ee", "skin": "ffc9a0",
}
REDS, YELLOWS, BLUES = ("tile1", "tile2", "tile3"), ("roof_y", "roof_y2", "roof_y3"), ("roof_b", "roof_b2", "roof_b3")
GREENS, TERRAS = ("roof_g", "roof_g2", "roof_g3"), ("terra", "terra2", "terra3")
BRICKS = ("red", "blue", "yellow", "green", "orange2", "lilac")
KIND = {"glass": "shiny", "glass2": "shiny", "warm": "glow", "lamp": "light", "siren": "shiny", "pane": "clear", "silver": "gloss"}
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


def window(x, z, w, h, shutters="green", flowers=True):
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
                box((sx, -.35, z - h * .38 + j * h * .19), (.54, .1, h * .11), "leaf" if shutters == "green" else "white", .03)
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

OUT = R(90, "X")   # turns a part's z axis out of the wall (cylinders, signs)


def shell(w, d, h, colour, corner="white", low="stone"):
    """Walls with a plinth of stones and corner stones: no side of a house stays blank."""
    box((0, 0, h / 2), (w, d, h), colour, .16)
    box((0, 0, .32), (w + .4, d + .4, .64), low, .10)
    for face, dist, half in ((FRONT, d / 2, w / 2), (BACK, d / 2, w / 2), (LEFT, w / 2, d / 2), (RIGHT, w / 2, d / 2)):
        on(face, dist)
        if corner:
            for x in (-half + .25, half - .25):
                for j in range(int((h - .9) / .9)):
                    box((x, -.04, 1.1 + j * .9), (.95 if j % 2 else .62, .2, .72), corner, .07)
        off()


def band(w, d, z, h, colour, out=.22):
    box((0, 0, z), (w + out * 2, d + out * 2, h), colour, min(.1, h * .3))


def tiles_on(length, slope, rows, cols, tiles, round_end=True):
    """Rows of tiles on a roof side: x along the ridge, -y down the slope, z out of the roof."""
    box((0, -slope / 2, .10), (length - .2, slope, .30), "beam", .08)
    cw, rh = length / cols, slope / rows
    for r in range(rows):
        for c in range(cols + r % 2):
            x, tw = -length / 2 + (c + (0 if r % 2 else .5)) * cw, cw - .07
            if r % 2 and c in (0, cols):
                x += cw / 4 * (1 if c == 0 else -1)
                tw = cw / 2 - .07
            l = rh * 1.22
            pts = [(-tw / 2, 0), (-tw / 2, -l * .62)] + [(-math.cos(a) * tw / 2, -l * .62 - math.sin(a) * l * .38) for a in (math.pi * k / 5 for k in range(1, 5))]
            pts += [(tw / 2, -l * .62), (tw / 2, 0)]
            if not round_end:
                pts = [(-tw / 2, 0), (-tw / 2, -l), (tw / 2, -l), (tw / 2, 0)]
            prism(pts, .18, random.choice(tiles), 0, T(x, -r * rh, .30) @ R(-4, "X") @ FLAT)


def gable_roof(w, d, eaves, pitch, tiles, over=1.0, front=.85, rows=7, cols=9, barge="white", knob="yellow"):
    """Tiled roof, ridge along y (the gables look forward and back). Returns the ridge height."""
    tan = math.tan(math.radians(pitch))
    top = eaves + w / 2 * tan
    slope = (w / 2 + over) / math.cos(math.radians(pitch))
    length = d + 2 * front
    for s in (-1, 1):
        push(T(0, 0, top + .12) @ R(90 * s, "Z") @ R(pitch, "X"))   # x along the ridge, -y down the slope
        tiles_on(length, slope, rows, cols, tiles)
        pop()
    n = max(5, int(length / 1.3))
    for k in range(n):
        cyl((0, -length / 2 + (k + .5) * length / n, top + .40), .42, length / n + .1, tiles[k % 2], .37, 10, .04, R(90, "X"), 1)
    if barge:
        for face in (FRONT, BACK):
            on(face, d / 2 + front - .1)
            for s in (-1, 1):
                a, b = Vector((0, 0, top + .28)), Vector((s * (w / 2 + over + .1), 0, eaves - (over + .1) * tan + .28))
                v, m = b - a, (a + b) / 2
                box((m.x, -.05, m.z), (v.length + .2, .24, .55), barge, .07, R(-math.degrees(math.atan2(v.z, v.x)), "Y"))
                cyl((b.x, -.05, b.z), .40, .30, barge, None, 14, .05, OUT, 1)
            cyl((0, -.1, top + .18), .55, .38, knob, None, 16, .06, OUT, 1)
            off()
    return top


FLAT = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))   # an outline (x, z) laid flat


def gable_wall(w, d, z0, eaves, pitch, colour):
    """The walls of a storey with its two gables."""
    prism(gable(w / 2, z0, eaves, eaves + w / 2 * math.tan(math.radians(pitch)) - .1), d, colour, .1)


def flat_roof(w, d, z, wall, cap="white", floor="concrete2", h=.9):
    box((0, 0, z), (w - .2, d - .2, .2), floor, 0)
    for s in (-1, 1):
        box((0, s * (d / 2 - .1), z + h / 2 - .1), (w + .3, .5, h), wall, .06)
        box((s * (w / 2 - .1), 0, z + h / 2 - .1), (.5, d + .3, h), wall, .06)
        box((0, s * (d / 2 - .1), z + h - .06), (w + .55, .75, .24), cap, .07)
        box((s * (w / 2 - .1), 0, z + h - .06), (.75, d + .55, .24), cap, .07)


def door(x, w, h, colour, z0=.35, light="leaf", frame="white", round_window=True):
    box((x, -.28, .18), (w + .9, .62, .36), "stone2", .08)
    box((x, -.10, z0 + h / 2 + .1), (w + .55, .36, h + .3), frame, .09)
    box((x, -.22, z0 + h / 2), (w, .28, h), colour, .06)
    box((x, -.38, z0 + h * .24), (w * .68, .08, h * .26), light, .04)
    if round_window:
        cyl((x, -.38, z0 + h * .70), w * .32, .12, frame, None, 20, .03, OUT, 1)
        cyl((x, -.45, z0 + h * .70), w * .24, .08, "glass", None, 20, 0, OUT)
    ball((x - w * .36, -.44, z0 + h * .46), (.12, .12, .12), "yellow", u=8, v=6)


def round_window(x, z, r, frame="white", glass="glass"):
    cyl((x, -.10, z), r + .24, .36, frame, None, 24, .07, OUT, 1)
    cyl((x, -.24, z), r, .16, glass, None, 24, 0, OUT)
    box((x, -.34, z), (.12, .08, r * 2), frame, 0)
    box((x, -.34, z), (r * 2, .08, .12), frame, 0)


def arch(w, h, n=10):
    """Outline of an arched opening: bottom middle at the origin."""
    r = w / 2
    return [(-r, 0), (r, 0)] + [(math.cos(a) * r, h - r + math.sin(a) * r) for a in (math.pi * k / n for k in range(n + 1))]


def arch_window(x, z0, w, h, frame="white", glass="glass", bars=True):
    push(T(x, 0, z0))
    prism([(px * (1 + .5 / w), pz * (1 + .3 / h) - .18) for px, pz in arch(w, h)], .5, frame, .06, None, 1)
    prism(arch(w, h), .62, glass, 0)
    if bars:
        box((0, -.33, h / 2), (.12, .10, h * .98), frame, 0)
        box((0, -.33, h - w / 2), (w * .98, .10, .12), frame, 0)
    box((0, -.28, -.14), (w + .8, .56, .2), frame, .05)
    pop()


def shop_window(x, w, z0, z1, frame="white", back="warm"):
    """A lit window that stays close to the wall (karts drive past). Goods go at y -.25."""
    m = (z0 + z1) / 2
    box((x, -.06, m), (w, .16, z1 - z0), back, 0)
    box((x, -.26, z0 - .12), (w + .5, .56, .26), frame, .06)
    box((x, -.26, z1 + .12), (w + .5, .56, .26), frame, .06)
    for s in (-1, 1):
        box((x + s * (w / 2 + .12), -.26, m), (.26, .52, z1 - z0), frame, .05)


def awning(x0, x1, z, colours, n, reach=1.6, drop=.95):
    """Curved cloth strips with round flaps; the wall's top edge at z."""
    sw = (x1 - x0) / n
    prof = [(0, 0), (-.33, -.07), (-.62, -.28), (-.86, -.62), (-1, -1)]
    prof = [(px * reach, pz * drop) for px, pz in prof]
    for k in range(n):
        x, colour = x0 + (k + .5) * sw, colours[k % len(colours)]
        push(T(x, -.1, z) @ R(90, "Z"))
        prism(prof + [(px + .09, pz - .14) for px, pz in prof][::-1], sw, colour)
        pop()
        prism([(-sw / 2, 0), (sw / 2, 0)] + [(math.cos(a) * sw / 2, -.2 - math.sin(a) * sw * .42) for a in (math.pi * j / 6 for j in range(7))],
              .11, colour, 0, T(x, -.1 - reach, z - drop + .02))


def lettering(text, size, colour, x, z, out=.2, depth=.22, back=None):
    """Raised letters on a wall, middle at (x, z); `back`: a rounded board behind them."""
    cu = bpy.data.curves.new("text", "FONT")
    cu.body, cu.size, cu.extrude, cu.resolution_u = text, size, depth / 2, 2
    cu.align_x, cu.align_y = "CENTER", "CENTER"
    cu.font = bpy.data.fonts.load("C:/Windows/Fonts/seguibl.ttf", check_existing=True)
    o = bpy.data.objects.new("text", cu)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = bmesh.new()
    bm.from_mesh(me)
    for layer in list(bm.loops.layers.uv):   # finish() lays its own
        bm.loops.layers.uv.remove(layer)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005)
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(-(max(xs) + min(xs)) / 2, -(max(ys) + min(ys)) / 2, 0))
    bpy.data.objects.remove(o)
    if back:
        box((x, -out + .06, z), (w + size * .8, .24, h + size * .55), back, .09)
    add(bm, colour, T(x, -out - depth / 2 - .04, z) @ OUT)
    return w


def heart(r, depth, colour, m, bevel=.08):
    pts = [(.92 * math.sin(a) ** 3, (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 16) for a in (math.tau * k / 28 for k in range(28))]
    prism([(x * r, z * r) for x, z in pts], depth, colour, bevel, m, 2)


def star(r, depth, colour, m, points=5, inner=.5, bevel=.05):
    prism([((r if k % 2 == 0 else r * inner) * math.sin(math.pi * k / points), (r if k % 2 == 0 else r * inner) * math.cos(math.pi * k / points))
           for k in range(points * 2)], depth, colour, bevel, m, 1)


def disc(x, z, r, colour, out=.2, depth=.3, rim=None):
    if rim:
        cyl((x, -out, z), r * 1.14, depth, rim, None, 36, .07, OUT, 1)
    cyl((x, -out - .1, z), r, depth, colour, None, 36, .05, OUT, 1)


def clock(x, z, r, out=.2):
    disc(x, z, r, "white", out, .3, "gold")
    push(T(x, -out - .28, z))
    for k in range(12):
        push(R(30 * k, "Y"))
        box((0, 0, r * .80), (r * (.10 if k % 3 else .16), .06, r * .20), "navy", 0)
        pop()
    for ang, l, w in ((-55, .50, .13), (60, .70, .09)):
        push(R(ang, "Y"))
        box((0, -.04, r * l / 2), (r * w, .06, r * l), "red", 0)
        pop()
    cyl((0, -.06, 0), r * .11, .12, "gold", None, 12, 0, OUT)
    pop()


def drips(w, d, z, colours, every=.9, thick=.18, seed=3):
    """Icing or paint running down from the roof edge, all the way round."""
    rnd = random.Random(seed)
    for face, dist, half in ((FRONT, d / 2, w / 2), (BACK, d / 2, w / 2), (LEFT, w / 2, d / 2), (RIGHT, w / 2, d / 2)):
        on(face, dist)
        n = max(2, round(half * 2 / every))
        for k in range(n):
            x, r = -half + (k + .5) * half * 2 / n, half / n * 1.02
            l = rnd.choice((.35, .6, .95, 1.4))
            c = colours[k % len(colours)] if len(colours) > 1 else colours[0]
            prism([(-r, .25), (r, .25)] + [(math.cos(a) * r, -l - math.sin(a) * r) for a in (math.pi * j / 6 for j in range(7))], thick * 2, c, .05, T(x, 0, z), 1)
        off()


def bushes(xs, y=-.55, r=.5, pot="blue"):
    for x in xs:
        cyl((x, y, .42), r * .62, .8, pot, r * .82, 14, .05, None, 1)
        ball((x, y, .82 + r * .8), (r, r, r), "green", u=12, v=8)
        for k in range(9):
            a, b = k * 2.4, -.3 + k * .15
            ball((x + math.cos(a) * math.cos(b) * r * .95, y + math.sin(a) * math.cos(b) * r * .95, .82 + r * .8 + math.sin(b) * r * .95), (.1, .1, .1), ("red", "yellow", "white")[k % 3], u=6, v=4)


def studs(x0, x1, y0, y1, z, step, r, h, colour):
    nx, ny = max(1, round((x1 - x0) / step)), max(1, round((y1 - y0) / step))
    for i in range(nx):
        for j in range(ny):
            cyl((x0 + (i + .5) * (x1 - x0) / nx, y0 + (j + .5) * (y1 - y0) / ny, z + h / 2), r, h, colour, None, 12, .03, None, 1)


def duplo(c, s, colour, step=1.0, stud=.27):
    """A big toy brick: s = (length, depth, height), c = its middle at the bottom."""
    box((c[0], c[1], c[2] + s[2] / 2), (s[0] - .05, s[1] - .05, s[2] - .04), colour, .07)
    studs(c[0] - s[0] / 2, c[0] + s[0] / 2, c[1] - s[1] / 2, c[1] + s[1] / 2, c[2] + s[2] - .03, step, stud, .22, colour)


def wheel(x, y, z, r, w, hub="white"):
    cyl((x, y, z), r, w, "rubber", None, 18, r * .16, R(90, "Y"), 2)
    cyl((x, y, z), r * .55, w + .05, hub, None, 14, .02, R(90, "Y"), 1)


def toy_car(m, colour, stripe=None):
    """A little round car, 2.6 x 4.4 x 2.3 m, nose to -y."""
    push(m)
    box((0, 0, .95), (2.5, 4.3, 1.05), colour, .34, None, 3)
    box((0, .25, 1.75), (2.0, 2.3, 1.0), "glass", .30, None, 2)
    box((0, .28, 2.20), (1.85, 1.9, .22), colour, .10)
    box((0, 0, .55), (2.4, 4.4, .25), "white", .08)
    if stripe:
        box((0, -1.55, 1.44), (.6, 1.1, .08), stripe, .02)
    for s in (-1, 1):
        for y in (-1.35, 1.35):
            wheel(s * 1.12, y, .52, .52, .42)
        cyl((s * .8, -2.12, 1.05), .24, .16, "lamp", None, 14, .03, OUT, 1)
        cyl((s * .8, 2.12, 1.05), .18, .14, "red", None, 12, .03, OUT, 1)
    pop()


def hall(w, d, h, wall, roof, frame, closed=False, inside=None, t=.8, pillars="white"):
    """A hall to drive through along y, open at the front (and back). Its walls stand exactly where
    build_town.gd's _hall() puts the solid ones: w x d inside, t thick."""
    for s in (-1, 1):
        box((s * (w / 2 + t / 2), 0, h / 2), (t, d, h), wall, .06)
        if inside:
            box((s * (w / 2 - .02), 0, h * .5), (.08, d - .02, h), inside, 0)
        n = int(d / 4)
        for k in range(n + 1):   # pillars outside
            box((s * (w / 2 + t + .05), -d / 2 + .3 + k * (d - .6) / n, h / 2), (.22, .6, h), pillars, .05)
        box((s * (w / 2 + t + .06), 0, .35), (.24, d, .7), "stone", .06)
    if closed:
        box((0, d / 2 + t / 2, h / 2), (w + 2 * t, t, h), wall, .06)
        if inside:
            box((0, d / 2 - .02, h / 2), (w - .1, .08, h), inside, 0)
    box((0, 0, h + .4), (w + 2.6, d + 1.6, .8), roof, .18)
    box((0, 0, h + .02), (w + 2.2, d + 1.2, .3), "white", .06)
    for face in ((FRONT,) if closed else (FRONT, BACK)):
        on(face, d / 2 + .1)
        box((0, -.05, h - .5), (w + 2 * t + .1, .5, 1.0), frame, .08)
        for s in (-1, 1):
            box((s * (w / 2 + t / 2), -.05, h / 2), (t + .3, .5, h), frame, .08)
        off()


def teddy(m, bandage=True):
    push(m)
    ball((0, 0, .55), (.42, .36, .48), "crust", u=14, v=10)
    ball((0, -.10, .52), (.28, .30, .34), "cream", u=12, v=8)
    ball((0, -.04, 1.25), (.40, .36, .36), "crust", u=14, v=10)
    ball((0, -.34, 1.15), (.18, .14, .14), "cream", u=10, v=6)
    ball((0, -.47, 1.20), (.07, .05, .05), "dark", u=8, v=5)
    for s in (-1, 1):
        ball((s * .30, 0, 1.56), (.15, .10, .15), "crust", u=10, v=6)
        ball((s * .15, -.35, 1.34), (.05, .04, .06), "dark", u=6, v=5)
        ball((s * .44, -.14, .68), (.14, .15, .28), "crust", R(s * -30, "Y"), 10, 6)
        ball((s * .26, -.38, .20), (.17, .26, .17), "crust", None, 10, 6)
        ball((s * .26, -.62, .22), (.11, .04, .11), "cream", None, 8, 5)
    if bandage:
        cyl((0, -.03, 1.44), .385, .16, "white", .33, 16, .02, R(14, "Y"))
    pop()
