"""Builds the Kart (assets/models/karts/kart.glb) from simple shapes (toy_kit.py).

    blender -b --python tools/blender/build_kart.py -- [--out <glb>]

A round toy racer with a friendly face: a deep open cockpit made to measure for our toys (their
paws reach a real steering wheel), chunky tyres, big exhausts for the view from behind.

Everything here is in the game's axes: x to the kart's left, y up, z forward, metres, the road at
y = 0. Nodes (KartVisual looks for these names): "body", "wheel-front-left" ... with the origin in
the wheel's middle, "steering" (child of the body; local y is its axis, so the game can turn it)
"sticker-*" markers for the family's stickers (local z points out of the kart, their scale is the
sticker's width) and "exhaust-*" markers for the boost flames.
The colours "paint" and "paint2" are the ones KartPaint turns into the player's colour: nothing
else on the kart may have their hue (violet).
"""
import argparse
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from toy_kit import (R, T, add, ball, begin, box, colour_index, cyl, export, finish, lathe, pop, prism, push, spline, tube)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GAME = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))   # game axes -> Blender axes
COL = {
    "paint": "4431c9", "paint2": "3426a0", "white": "fbfbf7", "yellow": "ffc21a", "dark": "2b2d3a", "inside": "3a3d4e",
    "rubber": "26272f", "tread": "33353f", "chrome": "dfe5f0", "steel": "8790a6", "seat": "f7efe0", "seat2": "e6d9c2",
    "lens": "ffe27a", "red": "ff2a2a", "glass": "a9dcff", "hole": "14151b",
}
KIND = {"rubber": "rubber", "tread": "rubber", "chrome": "metal", "steel": "metal", "lens": "light", "red": "gloss", "glass": "screen",
        "seat": "matte", "seat2": "matte", "inside": "matte", "dark": "matte", "hole": "matte"}

# Wheels: middle (x, y, z), radius, width
REAR = (.405, .245, -.43, .245, .23)
FRONT = (.405, .205, .455, .205, .18)

# --- The hull: rounded cross-sections along z -----------------------------------------------
#        z    half width  bottom  top  squareness
HULL = [(-.64, .270, .175, .440, 3.4), (-.45, .275, .130, .500, 3.4), (-.22, .290, .105, .485, 3.4), (.02, .315, .100, .470, 3.4),
        (.20, .305, .100, .490, 3.2), (.34, .270, .105, .505, 3.0), (.50, .245, .115, .470, 2.7), (.68, .235, .130, .405, 2.5), (.86, .215, .150, .340, 2.4)]
TAIL, NOSE = -.64, .86


def curve(z, k):
    """Column k of HULL at z, smooth."""
    z = max(HULL[0][0], min(HULL[-1][0], z))
    i = max(j for j in range(len(HULL) - 1) if HULL[j][0] <= z)
    p = [HULL[max(0, min(len(HULL) - 1, i + j))] for j in (-1, 0, 1, 2)]
    h = p[2][0] - p[1][0]
    t = (z - p[1][0]) / h
    m0 = (p[2][k] - p[0][k]) / max(p[2][0] - p[0][0], 1e-6) * h
    m1 = (p[3][k] - p[1][k]) / max(p[3][0] - p[1][0], 1e-6) * h
    return (2 * t ** 3 - 3 * t * t + 1) * p[1][k] + (t ** 3 - 2 * t * t + t) * m0 + (3 * t * t - 2 * t ** 3) * p[2][k] + (t ** 3 - t * t) * m1


def section(z):
    """Half width, middle height, half height, squareness; both ends are rounded off."""
    w, lo, hi, n = (curve(z, k) for k in (1, 2, 3, 4))
    e = 1.0
    for end, length, p in ((NOSE, .30, 2.3), (TAIL, .10, 2.6)):
        t = 1 - abs(end - z) / length
        if t > 0:
            e = min(e, max(0.0, 1 - min(t, 1) ** p) ** (1 / p))
    return w * (.35 + .65 * e) if e < 1 else w, (lo + hi) / 2, (hi - lo) / 2 * e, n


def top(x, z):
    """Height of the hull's upper skin."""
    w, mid, h, n = section(z)
    return mid + h * max(0.0, 1 - min(1, abs(x) / w) ** n) ** (1 / n)


def nose_z(x, y):
    """How far forward the hull reaches at (x, y)."""
    lo, hi = .3, NOSE
    for _ in range(30):
        z = (lo + hi) / 2
        w, mid, h, n = section(z)
        inside = h > 0 and abs(x) < w and (abs(x) / w) ** n + (abs(y - mid) / h) ** n < 1
        lo, hi = (z, hi) if inside else (lo, z)
    return lo


def frame(p, normal, up=(0, 1, 0)):
    """A frame at p with local z along `normal` and local y as near `up` as possible."""
    z = Vector(normal).normalized()
    x = Vector(up).cross(z).normalized()
    y = z.cross(x)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = Vector(p)
    return m


def on_nose(x, y, out=0.0):
    e = .004
    p = Vector((x, y, nose_z(x, y)))
    a = Vector((2 * e, 0, nose_z(x + e, y) - nose_z(x - e, y)))
    b = Vector((0, 2 * e, nose_z(x, y + e) - nose_z(x, y - e)))
    n = a.cross(b).normalized()
    return frame(p + n * out, n)


def on_top(x, z, out=0.0):
    e = .004
    n = Vector((-(top(x + e, z) - top(x - e, z)) / (2 * e), 1, -(top(x, z + e) - top(x, z - e)) / (2 * e))).normalized()
    return frame(Vector((x, top(x, z), z)) + n * out, n, (0, 0, 1))


# The cockpit's opening, seen from above: a rounded rectangle.
PIT_Z, PIT_A, PIT_B, PIT_N, PIT_FLOOR = -.065, .245, .345, 3.2, .20


def pit(a, grow=0.0):
    c, s = math.cos(a), math.sin(a)
    return (math.copysign(abs(c) ** (2 / PIT_N), c) * (PIT_A + grow), PIT_Z + math.copysign(abs(s) ** (2 / PIT_N), s) * (PIT_B + grow))


def hull():
    n = 48
    zs = [TAIL + (1 - math.cos(math.pi / 2 * k / 6)) * .10 for k in range(6)]
    zs += [TAIL + .10 + (NOSE - .30 - TAIL - .10) * k / 26 for k in range(26)]
    zs += [NOSE - .30 + math.sin(math.pi / 2 * k / 14) * .30 for k in range(15)]
    bm = bmesh.new()
    rings = []
    for z in zs:
        w, mid, h, e = section(z)
        h = max(h, .002)
        ring = []
        for k in range(n):
            a = math.tau * (k + .5) / n
            c, s = math.cos(a), math.sin(a)
            ring.append(bm.verts.new((math.copysign(abs(c) ** (2 / e), c) * w, mid + math.copysign(abs(s) ** (2 / e), s) * h, z)))
        rings.append(ring)
    for i, (r0, r1) in enumerate(zip(rings, rings[1:])):
        z = (zs[i] + zs[i + 1]) / 2
        for k in range(n):
            f = bm.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]))
            mid = (k + 1) % n / n          # 0 left, .25 top, .5 right, .75 bottom
            colour = "paint"
            if .56 < mid < .94:
                colour = "dark"            # the undertray
            elif abs(mid - .25) < .058 and z > .26:
                colour = "white"           # racing stripe down the bonnet
            f.material_index = colour_index(colour)
    for ring in (rings[0], rings[-1]):
        bm.faces.new(ring).material_index = colour_index("paint")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Cut the cockpit.
    cut = bmesh.new()
    ring = [cut.verts.new((x, PIT_FLOOR, z)) for x, z in (pit(math.tau * k / 48) for k in range(48))]
    r = bmesh.ops.extrude_face_region(cut, geom=[cut.faces.new(ring)])
    bmesh.ops.translate(cut, verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)], vec=(0, 1, 0))
    bmesh.ops.recalc_face_normals(cut, faces=cut.faces)
    for f in cut.faces:
        f.material_index = colour_index("inside")
    objs = []
    for part, b in (("hull", bm), ("cut", cut)):
        me = bpy.data.meshes.new(part)
        for name in COL:
            me.materials.append(bpy.data.materials.get("slot_" + name) or bpy.data.materials.new("slot_" + name))
        b.to_mesh(me)
        b.free()
        o = bpy.data.objects.new(part, me)
        bpy.context.scene.collection.objects.link(o)
        objs.append(o)
    mod = objs[0].modifiers.new("cut", "BOOLEAN")
    mod.object, mod.operation, mod.solver = objs[1], "DIFFERENCE", "EXACT"
    out = bmesh.new()
    out.from_object(objs[0], bpy.context.evaluated_depsgraph_get())
    for o in objs:
        bpy.data.objects.remove(o)
    add(out)


def pod(side):
    """A rounded box between the wheels, with a white band and air slots."""
    bm = bmesh.new()
    n, rows = 24, 14
    rings = []
    for i in range(rows + 1):
        t = -math.cos(math.pi * i / rows)
        e = max(0.0, 1 - abs(t) ** 3.2) ** (1 / 3.2)
        rings.append([bm.verts.new((side * (.345 + math.copysign(abs(math.cos(a)) ** (2 / 3), math.cos(a)) * .115 * (.55 + .45 * e) * (1 if 0 < i < rows else .8)),
                                    .235 + math.copysign(abs(math.sin(a)) ** (2 / 3), math.sin(a)) * .105 * max(e, .3), .035 + t * .195))
                      for a in (math.tau * (k + .5) / n for k in range(n))])
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(n):
            bm.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k])).material_index = colour_index("paint" if 1 <= k <= 11 or k in (0, 22, 12) else "dark")
    for ring in (rings[0], rings[-1]):
        bm.faces.new(ring).material_index = colour_index("paint")
    add(bm)
    box((side * .462, .235, .035), (.016, .085, .25), "white", .012, None, 2)


def wheel(name, spec, side):
    x, y, z, r, w = spec
    push(GAME)
    h = w / 2
    # Tyre: a fat round profile (distance from the axle, along the axle); then the rim.
    tyre = [(r * .60, -h * .80), (r * .74, -h * .98), (r * .88, -h * .96), (r * .955, -h * .78), (r * .975, -h * .45), (r * .975, h * .45),
            (r * .955, h * .78), (r * .88, h * .96), (r * .74, h * .98), (r * .60, h * .80)]
    lathe(tyre, lambda k: "rubber", 32)
    lathe([(r * .66, -h * .90), (r * .70, -h * 1.0), (r * .74, -h * .99), (r * .70, -h * .90)], lambda k: "white", 32)
    lathe([(r * .66, h * .90), (r * .70, h * .90), (r * .74, h * .99), (r * .70, h * 1.0)], lambda k: "white", 32)
    lugs = 18
    for k in range(lugs):   # tread blocks in two rows, half a step apart
        for row in (-1, 1):
            a = 360 * (k + (.5 if row > 0 else 0)) / lugs
            push(R(a, "X") @ T(row * h * .40, r * .972, 0))
            box((0, 0, 0), (h * .74, r * .075, r * .20), "tread", .008, R(row * 14, "Y"))
            pop()
    # Rim: a yellow bowl with five fat spokes and a chrome cap, the same on both faces.
    lathe([(r * .56, -h * .84), (r * .63, -h * .92), (r * .655, -h * .80), (r * .655, h * .80), (r * .63, h * .92), (r * .56, h * .84),
           (r * .50, h * .5), (r * .50, -h * .5)], lambda k: "yellow", 32)
    cyl((0, 0, 0), r * .52, h * .9, "dark", None, 28, 0, R(90, "Y"))
    for face in (-1, 1):
        for k in range(5):
            push(R(72 * k, "X") @ T(face * h * .60, r * .31, 0))
            box((0, 0, 0), (h * .34, r * .46, r * .21), "yellow", .012)
            pop()
        cyl((face * h * .66, 0, 0), r * .20, h * .5, "chrome", r * .16, 20, .010, R(90 * face, "Y"))
    pop()
    return place(finish(name, 40), (x * side, y, z))


def place(obj, at):
    obj.location = GAME @ Vector(at)
    return obj


def fender(side):
    """A mudguard over the front wheel; high enough that the wheel can steer under it."""
    x, y, z, r, w = FRONT
    bm = bmesh.new()
    rings, steps = [], 14
    for i in range(steps + 1):
        a = math.radians(28 + 124 * i / steps)
        t = abs(i / steps * 2 - 1)
        half = (w / 2 + .018) * (1 - .30 * t ** 4)
        ro, ri = r + .068 - .012 * t ** 4, r + .034
        pts = [(-half * .97, ri), (-half * 1.03, ri + .012)] + [(-math.cos(q) * half, ri + .014 + math.sin(q) ** .8 * (ro - ri - .004)) for q in (math.pi * j / 8 for j in range(1, 8))] + [(half * 1.03, ri + .012), (half * .97, ri)]
        rings.append([bm.verts.new((side * x + px, y + math.sin(a) * pr, z + math.cos(a) * pr)) for px, pr in pts])
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(len(r0)):
            j = (k + 1) % len(r0)
            bm.faces.new((r0[k], r0[j], r1[j], r1[k]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    add(bm, "paint")
    tube([(side * .20, .36, z - .02), (side * .28, .44, z - .02), (side * .36, y + r + .045, z - .02)], .018, "steel", 8)


def star(r, depth, colour, m):
    pts = [((r if k % 2 == 0 else r * .5) * math.sin(math.tau * k / 10), (r if k % 2 == 0 else r * .5) * math.cos(math.tau * k / 10)) for k in range(10)]
    prism(pts, depth, colour, depth * .3, m @ R(90, "X") @ R(180, "Z"), 1)


def body():
    push(GAME)
    hull()
    # Padded edge round the cockpit.
    rim = [(x, top(x, z) + .006, z) for x, z in (pit(math.tau * k / 56, .006) for k in range(56))]
    tube(rim, .027, "dark", 10, None, (0, 1, 0), True)
    # Seat: cushion, a tufted back, a painted shell behind it.
    box((0, .235, -.10), (.44, .09, .54), "seat2", .035, None, 2)
    push(T(0, .47, -.405) @ R(-11, "X"))
    for k in (-1, 0, 1):
        box((k * .130, -.012 - .012 * abs(k), .012), (.136, .37 - .03 * abs(k), .085), "seat", .040, None, 3)
    prism([(-.21, -.2), (.21, -.2)] + [(math.copysign(abs(math.cos(a)) ** .62, math.cos(a)) * .226, .05 + math.sin(a) ** .62 * .175) for a in (math.pi * k / 16 for k in range(17))], .060, "paint", .022,
          T(0, 0, -.052) @ R(-90, "X") @ R(180, "Z") @ R(180, "X") @ R(90, "X") @ R(-90, "X"))
    pop()
    # Dashboard dials and the low windscreen in front of the wheel.
    for x in (-.075, .075):
        push(T(x, .505, .262) @ R(-52, "X"))
        cyl((0, 0, 0), .040, .03, "chrome", None, 20, .006)
        cyl((0, 0, .013), .031, .012, "white", None, 20)
        box((0, .009, .021), (.007, .026, .004), "red", 0, R(35 if x < 0 else -30, "Z"))
        pop()
    glass = bmesh.new()
    lo = [glass.verts.new((x, top(x, z) - .01, z)) for x, z in ((.205 * math.sin(a), .245 + .115 * math.cos(a)) for a in (math.radians(-80 + 160 * k / 14) for k in range(15)))]
    hi = [glass.verts.new((v.co.x * .90, v.co.y + .105 * (.45 + .55 * math.cos(math.radians(-80 + 160 * k / 14))), v.co.z - .045)) for k, v in enumerate(lo)]
    for k in range(14):
        glass.faces.new((lo[k], lo[k + 1], hi[k + 1], hi[k]))
    edge = [tuple(v.co) for v in hi]
    foot = [tuple(v.co) for v in lo]
    add(glass, "glass")
    tube(edge, .008, "chrome", 6)
    tube(foot, .011, "chrome", 6)
    # Star badge on the bonnet.
    m = on_top(0, .575, .004)
    push(m)
    cyl((0, 0, 0), .092, .022, "yellow", None, 32, .007)
    star(.066, .02, "white", T(0, 0, .013))
    pop()
    # Face: two round eyes, a smile.
    for s in (-1, 1):
        push(on_nose(s * .118, .328, -.014))
        cyl((0, 0, .014), .078, .064, "chrome", .071, 32, .012)
        cyl((0, 0, .043), .060, .012, "steel", .056, 28, .003)
        ball((0, 0, .044), (.052, .052, .026), "lens", None, 20, 10)
        pop()
    smile = [on_nose(x, .212 + .040 * (x / .11) ** 2, 0).translation for x in (-.11 + .22 * k / 16 for k in range(17))]
    fat = lambda t: math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2))
    tube(smile, lambda t: .012 + .020 * fat(t), "chrome", 12)
    tube([p + Vector((0, 0, .008)) for p in smile], lambda t: .004 + .021 * fat(t), "hole", 12)
    # Front bumper: a fat white bar round the nose with two yellow rubbers.
    bar = spline([(-.265, .150, .655), (-.225, .150, .775), (-.125, .150, .880), (0, .150, .915), (.125, .150, .880), (.225, .150, .775), (.265, .150, .655)], 5)
    tube(bar, .034, "white", 12, None, (0, 1, 0))
    for p in (bar[0], bar[-1]):
        ball(p, (.034, .034, .034), "white", None, 12, 8)
    for s in (-1, 1):
        push(frame((s * .135, .150, .872), (s * .42, 0, 1)))
        box((0, 0, .002), (.052, .105, .088), "yellow", .020, None, 2)
        pop()
    # Floor pan, axles and springs.
    box((0, .125, .01), (.60, .05, .62), "dark", .02)
    for spec in (FRONT, REAR):
        cyl((0, spec[1], spec[2]), .026, spec[0] * 2 - .05, "steel", None, 12, 0, R(90, "Y"))
    for s in (-1, 1):
        pod(s)
        fender(s)
        # Mudguard shoulders over the rear wheels.
        tube([(s * .23, .40, REAR[2] + .03), (s * .29, .43, REAR[2] + .02), (s * .315, .36, REAR[2])], .03, "steel", 8)
    # Engine behind the seat: block with fins, a yellow air filter.
    box((0, .505, -.525), (.25, .12, .15), "steel", .02, None, 2)
    for k in range(4):
        box((0, .480 + k * .030, -.525), (.285, .012, .175), "chrome", .004)
    cyl((0, .600, -.525), .060, .055, "yellow", None, 24, .012, R(90, "X"))
    cyl((0, .632, -.525), .034, .02, "chrome", None, 20, .005, R(90, "X"))
    # Two fat exhausts, up and out: seen all race long from behind.
    for s in (-1, 1):
        path = spline([(s * .11, .47, -.50), (s * .185, .465, -.555), (s * .235, .495, -.635), (s * .262, .565, -.715), (s * .275, .640, -.775)], 6)
        tube(path, lambda t: .040 + .018 * t, "chrome", 16, None, (1, 0, 0))
        d = (path[-1] - path[-2]).normalized()
        push(frame(path[-1], d))
        cyl((0, 0, .010), .064, .055, "yellow", .078, 24, .010)
        cyl((0, 0, .036), .058, .010, "hole", None, 24)
        pop()
    # Tail: two red lights, a white plate for the biggest sticker, a bumper.
    for s in (-1, 1):
        cyl((s * .185, .335, -.640), .052, .04, "chrome", .046, 24, .008, R(180, "X"))
        ball((s * .185, .335, -.656), (.038, .038, .022), "red", None, 16, 8)
    box((0, .330, -.640), (.205, .150, .03), "white", .022, None, 2)
    star(.052, .012, "yellow", frame((0, .328, -.656), (0, 0, -1)))
    bar = spline([(-.27, .175, -.60), (-.20, .175, -.690), (0, .175, -.725), (.20, .175, -.690), (.27, .175, -.60)], 6)
    tube(bar, .032, "white", 12)
    for p in (bar[0], bar[-1]):
        ball(p, (.032, .032, .032), "white", None, 12, 8)
    # Steering column.
    tube([(0, .43, .30), WHEEL_AT], .016, "steel", 8, None, (1, 0, 0))
    pop()
    return finish("body", 42)


PIPE_END = Vector((.28, .65, -.79))
WHEEL_AT = Vector((0, .575, .150))
WHEEL_TILT = 62.0   # degrees between the steering wheel's axis and straight up


def steering(parent):
    """Built flat (axis = local up), then tilted toward the driver."""
    push(GAME)
    ring = [(.118 * math.cos(math.tau * k / 32), 0, .105 * math.sin(math.tau * k / 32)) for k in range(32)]
    tube(ring, .0175, "dark", 10, None, (0, 1, 0), True)
    for a in (90, 210, 330):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        tube([(0, 0, 0), (c * .115, 0, -s * .102)], .012, "chrome", 8)
    cyl((0, .004, 0), .036, .03, "yellow", None, 24, .008, R(-90, "X"))
    pop()
    obj = finish("steering", 42)
    obj.parent = parent
    obj.rotation_mode = "XYZ"
    obj.matrix_local = GAME @ T(*WHEEL_AT) @ R(-WHEEL_TILT, "X") @ GAME.inverted()
    return obj


def marker(name, parent, at, normal, size=1.0, up=(0, 1, 0)):
    """An empty for the game: local z out of the kart, y up (in the game's axes). For stickers the
    size is their width in metres."""
    o = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(o)
    o.parent = parent
    o.matrix_local = GAME @ frame(at, normal, up) @ Matrix.Scale(size, 4) @ GAME.inverted()
    return o


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(ROOT, "assets/models/karts/kart.glb"))
    args = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    begin(COL, KIND, "gloss")
    b = body()
    parts = [b, steering(b)]
    for label, spec in (("front", FRONT), ("back", REAR)):
        for lr, side in (("left", 1), ("right", -1)):
            parts.append(wheel("wheel-%s-%s" % (label, lr), spec, side))
    for s, lr in ((1, "left"), (-1, "right")):
        parts.append(marker("sticker-" + lr, b, (s * .474, .240, .035), (s, 0, 0), .17))
        x, y, z, r, _w = FRONT
        a = math.radians(112)   # on top of the mudguard, a little toward the camera behind
        n = Vector((0, math.sin(a), math.cos(a)))
        parts.append(marker("sticker-fender-" + lr, b, Vector((s * x, y, z)) + n * (r + .078), n, .15, (0, 0, 1)))
        parts.append(marker("exhaust-" + lr, b, (PIPE_END.x * s, PIPE_END.y, PIPE_END.z), (0, 0, -1)))
    parts.append(marker("sticker-back", b, (0, .330, -.664), (0, 0, -1), .20))
    bonnet = on_top(0, .575, .030)
    parts.append(marker("sticker-bonnet", b, bonnet.translation, bonnet.col[2].to_3d(), .16, (0, 0, 1)))
    export(parts, args.out)
