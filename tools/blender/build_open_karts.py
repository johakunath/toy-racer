"""Build the open toy vehicles a driver sits in: motorrad, oldtimer, buggy, feuerwehr,
rakete, badewanne, rennwagen, krankenwagen, zug.

    blender -b --python tools/blender/build_open_karts.py -- --out assets/models/karts [--only buggy]

Each .glb holds "body" and four "wheel-..." objects with their origin on the axle, as KartVisual
wants them. All coordinates in this file are the game's: x to the side, y up, z forward, metres.
The material "paint" takes the player's colour in the game (KartDef.paint_key, KartPaint).
"""
import argparse
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--out", required=True)
ap.add_argument("--only", default="")
args = ap.parse_args(argv)

# name: (sRGB hex, roughness, metal)
COLOURS = {
    "paint": ("4431c9", 0.3, 0.0), "red": ("e02418", 0.28, 0.0), "white": ("f7f7f3", 0.32, 0.0),
    "black": ("1b1c21", 0.75, 0.0), "dark": ("33363f", 0.5, 0.0), "grey": ("8c93a0", 0.4, 0.2),
    "chrome": ("dfe4ec", 0.16, 0.85), "gold": ("f2b632", 0.2, 0.8), "yellow": ("ffc61a", 0.35, 0.0),
    "orange": ("ff7a14", 0.35, 0.0), "blue": ("1f8cf0", 0.2, 0.0), "lamp": ("fff3c4", 0.15, 0.0),
    "glass": ("9fdcff", 0.1, 0.0), "foam": ("ffffff", 0.6, 0.0), "water": ("6fd0f2", 0.1, 0.0),
    "seat": ("4a3326", 0.7, 0.0), "flame": ("ff9a1c", 0.3, 0.0), "green": ("35b24a", 0.35, 0.0),
    "tail": ("ff3b2f", 0.2, 0.0), "navy": ("1b2f7e", 0.3, 0.0), "lime": ("93d11f", 0.3, 0.0), "leaf": ("5fa612", 0.35, 0.0),
    "cream": ("fff1cf", 0.3, 0.0), "coral": ("ff4a1f", 0.28, 0.0), "tan": ("c98d52", 0.8, 0.0), "coal": ("22242b", 0.55, 0.0),
    "blanket": ("ffd84a", 0.8, 0.0), "clear": ("a9e4ff", 0.06, 0.0),
}
SEE_THROUGH = {"clear": 0.17}
MATS = {}
PARTS = []


def linear(hexa):
    out = []
    for k in (0, 2, 4):
        c = int(hexa[k:k + 2], 16) / 255.0
        out.append(((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92)
    return (*out, 1.0)


def mat(name):
    if name not in MATS:
        hexa, rough, metal = COLOURS[name]
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = linear(hexa)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        if name in SEE_THROUGH:
            b.inputs["Alpha"].default_value = SEE_THROUGH[name]
            m.blend_method = "BLEND"
        MATS[name] = m
    return MATS[name]


def G(p):
    """Game to Blender."""
    return Vector((p[0], -p[2], p[1]))


def sharp(me, angle):
    """Edges steeper than this many degrees stay edges (Blender 4.1 dropped auto smooth)."""
    if hasattr(me, "use_auto_smooth"):
        me.use_auto_smooth = True
        me.auto_smooth_angle = math.radians(angle)
    else:
        me.set_sharp_from_angle(angle=math.radians(angle))


def add(verts, faces, colour, bevel=0.0, smooth=True, angle=38.0, steps=3):
    me = bpy.data.meshes.new("part")
    me.from_pydata([G(v) for v in verts], [], faces)
    me.validate()
    o = bpy.data.objects.new("part", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    for other in bpy.context.selected_objects:
        other.select_set(False)
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.00005)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    me.materials.append(mat(colour))
    for p in me.polygons:
        p.use_smooth = smooth
    sharp(me, angle)
    if bevel > 0.0:
        b = o.modifiers.new("Bevel", "BEVEL")
        b.width = bevel
        b.segments = steps
        b.limit_method = "ANGLE"
        b.angle_limit = math.radians(35)
        b.harden_normals = True
    PARTS.append(o)
    return o


def apply(o):
    bpy.context.view_layer.objects.active = o
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def turn(rx=0.0, ry=0.0, rz=0.0):
    """Rotation in game axes, degrees."""
    return Matrix.Rotation(math.radians(ry), 3, "Y") @ Matrix.Rotation(math.radians(rx), 3, "X") @ Matrix.Rotation(math.radians(rz), 3, "Z")


def box(at, size, colour, bevel=0.02, rot=None):
    h = Vector(size) * 0.5
    r = rot or Matrix.Identity(3)
    v = [Vector(at) + r @ Vector((x * h.x, y * h.y, z * h.z)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return add(v, f, colour, bevel)


def ring(c, u, v, r, n, r2=None):
    r2 = r if r2 is None else r2
    return [c + u * math.cos(2 * math.pi * k / n) * r + v * math.sin(2 * math.pi * k / n) * r2 for k in range(n)]


def loops(rings, colour, caps=True, closed=False, bevel=0.0, angle=38.0):
    n = len(rings[0])
    verts = [p for r in rings for p in r]
    faces = []
    m = len(rings)
    for j in range(m if closed else m - 1):
        a, b = j * n, ((j + 1) % m) * n
        for k in range(n):
            faces.append((a + k, a + (k + 1) % n, b + (k + 1) % n, b + k))
    if caps and not closed:
        faces.append(tuple(range(n)))
        faces.append(tuple(range((m - 1) * n, m * n)))
    return add(verts, faces, colour, bevel, angle=angle)


def frame(d):
    d = d.normalized()
    u = d.cross(Vector((0, 1, 0)))
    if u.length < 0.01:
        u = d.cross(Vector((1, 0, 0)))
    u.normalize()
    return u, d.cross(u).normalized()


def cyl(a, b, r, colour, r2=None, n=32, bevel=0.008):
    a, b = Vector(a), Vector(b)
    u, v = frame(b - a)
    return loops([ring(a, u, v, r, n), ring(b, u, v, r if r2 is None else r2, n)], colour, bevel=bevel)


def lathe(a, axis, profile, colour, n=40, angle=38.0, caps=True):
    """profile: [(distance along the axis, radius), ...]"""
    a, axis = Vector(a), Vector(axis).normalized()
    u, v = frame(axis)
    return loops([ring(a + axis * d, u, v, max(r, 0.0004), n) for d, r in profile], colour, caps, angle=angle)


def smooth_path(points, per=8, closed=False):
    pts = [Vector(p) for p in points]
    out = []
    m = len(pts)
    for k in range(m if closed else m - 1):
        p0 = pts[(k - 1) % m] if closed or k > 0 else pts[0]
        p1, p2 = pts[k], pts[(k + 1) % m]
        p3 = pts[(k + 2) % m] if closed or k + 2 < m else pts[-1]
        for j in range(per):
            t = j / per
            out.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    if not closed:
        out.append(pts[-1])
    return out


def tube(points, r, colour, n=12, per=8, closed=False, smooth=True):
    path = smooth_path(points, per, closed) if smooth else [Vector(p) for p in points]
    m = len(path)
    rings = []
    u = None
    for k in range(m):
        a = path[(k - 1) % m] if closed or k > 0 else path[k]
        b = path[(k + 1) % m] if closed or k + 1 < m else path[k]
        d = (b - a).normalized()
        if u is None:
            u, v = frame(d)
        else:
            u = (u - d * u.dot(d)).normalized()
            v = d.cross(u).normalized()
        rings.append(ring(path[k], u, v, r, n))
    return loops(rings, colour, closed=closed, angle=60)


def ball(at, radii, colour, n=24):
    r = (radii,) * 3 if isinstance(radii, (int, float)) else radii
    rows = n // 2
    rings = []
    for j in range(rows + 1):
        e = -math.pi / 2 + math.pi * j / rows
        rings.append([Vector((at[0] + math.cos(2 * math.pi * k / n) * math.cos(e) * r[0], at[1] + math.sin(e) * r[1],
                              at[2] + math.sin(2 * math.pi * k / n) * math.cos(e) * r[2])) for k in range(n)])
    return loops(rings, colour, caps=False, angle=80)


def egg_ring(cx, cy, cz, hw, hh, power, n, axis="z"):
    """A rounded rectangle (superellipse) across z (or lying flat, axis y)."""
    out = []
    for k in range(n):
        a = 2 * math.pi * k / n
        c, s = math.cos(a), math.sin(a)
        x = math.copysign(abs(c) ** (2.0 / power), c) * hw
        y = math.copysign(abs(s) ** (2.0 / power), s) * hh
        out.append(Vector((cx + x, cy + y, cz)) if axis == "z" else Vector((cx + x, cy, cz + y)))
    return out


def loft(sections, colour, power=3.0, n=48, per=5, axis="z", angle=50.0):
    """sections: [(place on the axis, centre across, half width, half height or length)]"""
    path = smooth_path([(s[0], s[1], s[2]) for s in sections], per)
    last = smooth_path([(s[3], 0, 0) for s in sections], per)
    rings = []
    for p, q in zip(path, last):
        if axis == "z":
            rings.append(egg_ring(0, p.y, p.x, max(p.z, 0.001), max(q.x, 0.001), power, n))
        else:
            rings.append(egg_ring(0, p.x, p.y, max(p.z, 0.001), max(q.x, 0.001), power, n, "y"))
    return loops(rings, colour, angle=angle)


def cut(o, tool):
    PARTS.remove(tool)
    m = o.modifiers.new("Cut", "BOOLEAN")
    m.object = tool
    m.operation = "DIFFERENCE"
    m.solver = "EXACT"
    apply(o)
    bpy.data.objects.remove(tool)
    return o


def extrude(outline, x0, x1, colour, bevel=0.01):
    """A flat shape in the z/y plane, given thickness across x."""
    n = len(outline)
    v = [Vector((x, y, z)) for x in (x0, x1) for z, y in outline]
    f = [tuple(range(n)), tuple(range(n, 2 * n))] + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
    return add(v, f, colour, bevel)


def join(name, origin=(0, 0, 0)):
    """Everything built since the last join becomes one object."""
    for o in PARTS:
        apply(o)
        if hasattr(o.data, "calc_normals_split"):
            o.data.calc_normals_split()
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in PARTS:
        o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = o.data.name = name
    o.data.transform(Matrix.Translation(-G(origin)))
    o.location = G(origin)
    PARTS.clear()
    return o


OFFSET = 0.0  # letters thicker by this much (for a rim), when it is set


def text(words, at, right, up, size, colour, deep=0.006):
    """Raised letters centred on `at`; `right` and `up` are the directions as the reader sees them."""
    right, up = Vector(right).normalized(), Vector(up).normalized()
    out = right.cross(up)
    c = bpy.data.curves.new("text", "FONT")
    c.body = words
    c.align_x, c.align_y = "CENTER", "CENTER"
    c.size = size
    c.extrude = deep
    c.offset = OFFSET or (0.0 if "M" in words else size * 0.008)  # thicker letters; an M fills up
    c.resolution_u = 3
    o = bpy.data.objects.new("text", c)
    bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    v = [Vector(at) + right * p.co.x + up * p.co.y + out * p.co.z for p in me.vertices]
    f = [tuple(p.vertices) for p in me.polygons]
    bpy.data.objects.remove(o)
    return add(v, f, colour, smooth=False)


def roundel(at, out, up, r, words, disc="white", ink="black", grow=1.5):
    """A round plate with a number on it."""
    at, out, up = Vector(at), Vector(out).normalized(), Vector(up)
    up = (up - out * up.dot(out)).normalized()
    lathe(at - out * 0.02, out, [(0, r), (0.024, r), (0.028, r * 0.92), (0.029, 0.0)], disc, 40)
    text(words, at + out * 0.009, up.cross(out), up, r * grow, ink)


def heart(at, out, up, r, colour):
    at, out, up = Vector(at), Vector(out).normalized(), Vector(up).normalized()
    right = up.cross(out)
    pts = []
    for k in range(36):
        t = 2 * math.pi * k / 36
        x = 16 * math.sin(t) ** 3 / 17.0
        y = (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17.0
        pts.append(at + right * x * r + up * y * r)
    n = len(pts)
    add([p - out * 0.01 for p in pts] + [p + out * 0.012 for p in pts], [tuple(range(n)), tuple(range(n, 2 * n))] + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], colour, 0.004)


# --- Wheels ----------------------------------------------------------------------------------

def tyre(at, r, w, side, colour="black", hub="chrome", rim=0.58, knobs=0, spokes=0, cap="gold", band=""):
    """A round, fat tyre with a rim; the hub looks to `side`."""
    a = Vector(at) - Vector((w / 2, 0, 0))
    e = w * 0.24
    prof = [(0.0, r * rim), (0.004, r * 0.80), (e * 0.35, r * 0.93), (e, r * 0.99), (w * 0.5, r), (w - e, r * 0.99), (w - e * 0.35, r * 0.93),
            (w - 0.004, r * 0.80), (w, r * rim)]
    lathe(a, (1, 0, 0), prof, colour, 44, 60, False)
    o = Vector(at) + Vector((side * w * 0.5, 0, 0))
    d = Vector((side, 0, 0))
    lathe(o - d * 0.05, d, [(0.0, r * rim), (0.055, r * rim), (0.055, r * (rim - 0.08)), (0.012, r * (rim - 0.13)), (0.02, r * 0.16),
                            (0.055, r * 0.15), (0.06, r * 0.1)], hub, 36, 30)
    lathe(o - d * 0.0, d, [(0.0, r * 0.13), (0.014, r * 0.12), (0.02, r * 0.05)], cap, 20)
    if band:   # a coloured ring on the tyre's side, like a slick's
        lathe(o - d * 0.004, d, [(0, r * 0.80), (0.006, r * 0.79), (0.006, r * 0.71), (0, r * 0.70)], band, 40)
    for k in range(spokes):
        t = 2 * math.pi * k / spokes
        c = o - d * 0.018 + Vector((0, math.cos(t), math.sin(t))) * r * 0.32
        box(c, (0.03, r * 0.38, r * 0.13), hub, 0.008, turn(rx=math.degrees(t)))
    for k in range(knobs):
        for row in (-1, 0, 1):
            t = 2 * math.pi * (k + (0.5 if row == 0 else 0.0)) / knobs
            c = Vector(at) + Vector((row * w * 0.31, math.cos(t) * r * (0.985 if row == 0 else 0.955), math.sin(t) * r * (0.985 if row == 0 else 0.955)))
            box(c, (w * 0.26, 0.035, r * 0.17), colour, 0.007, turn(rx=math.degrees(t))).modifiers[0].segments = 1


def wheels(front, back):
    """front/back: dict(x, y, z, r, w, ...) for the pair."""
    for name, d in (("front", front), ("back", back)):
        x, y, z = d.pop("at")
        for side, label in ((1, "left"), (-1, "right")):
            tyre((x * side, y, z), side=side, **d)
            join("wheel-%s-%s" % (name, label), (x * side, y, z))


def headlight(at, r, rim="chrome", tilt=0.0):
    d = Vector((0, tilt, 1))
    lathe(Vector(at) - d * r * 0.8, d, [(0, r * 0.45), (r * 0.35, r * 0.95), (r * 0.8, r * 1.1), (r * 0.95, r * 1.08), (r * 0.95, r * 0.9)], rim, 28)
    lathe(Vector(at) - d * r * 0.1, d, [(0, r * 0.92), (r * 0.12, r * 0.86), (r * 0.26, r * 0.55), (r * 0.32, 0.0)], "lamp", 28, 70)


def seat(at, w, tall, colour="seat"):
    x, y, z = at
    box((x, y, z), (w, 0.07, w * 0.95), colour, 0.03)
    box((x, y + tall * 0.5, z - w * 0.48), (w, tall, 0.08), colour, 0.035, turn(rx=-10))


# --- The vehicles ----------------------------------------------------------------------------

def buggy():
    hull = loft([(-0.60, 0.335, 0.17, 0.08), (-0.52, 0.335, 0.235, 0.125), (-0.2, 0.33, 0.275, 0.145), (0.15, 0.325, 0.27, 0.14),
                 (0.42, 0.32, 0.215, 0.12), (0.66, 0.30, 0.15, 0.085), (0.76, 0.29, 0.09, 0.05)], "paint", 3.4)
    cut(hull, loft([(-0.36, 0.62, 0.18, 0.27), (-0.25, 0.60, 0.205, 0.31), (0.1, 0.60, 0.20, 0.31), (0.24, 0.62, 0.16, 0.26)], "dark", 4))
    tube([(-0.2, 0.468, 0.20), (0.0, 0.475, 0.235), (0.2, 0.468, 0.20), (0.215, 0.475, -0.05), (0.2, 0.468, -0.32), (0, 0.462, -0.36), (-0.2, 0.468, -0.32), (-0.215, 0.475, -0.05)],
         0.018, "black", closed=True)
    # A white racing stripe along the nose.
    for x in (-0.045, 0.045):
        tube([(x, 0.462, 0.28), (x, 0.443, 0.42), (x, 0.405, 0.58), (x, 0.372, 0.70)], 0.016, "white", 10)
    # Mudguards.
    for s in (-1, 1):
        for z, r, w in ((0.47, 0.245, 0.17), (-0.43, 0.305, 0.22)):
            y = 0.2 if z > 0 else 0.25
            rows = []
            for k in range(15):
                t = math.radians(-12 + 150 * k / 14) if z > 0 else math.radians(25 + 140 * k / 14)
                c = Vector((s * 0.40, y + math.sin(t) * r, z + math.cos(t) * r))
                out = Vector((0, math.sin(t), math.cos(t)))
                side = Vector((1, 0, 0))
                rows.append([c - side * w / 2 - out * 0.012, c + side * w / 2 - out * 0.012, c + side * w * 0.46 + out * 0.016, c - side * w * 0.46 + out * 0.016])
            loops(rows, "paint", bevel=0.009, angle=30)
            tube([(s * 0.2, y + 0.08, z), (s * 0.34, y + r - 0.02, z)], 0.014, "dark", 8)
    # Tubes: a hoop behind the driver, a low windscreen frame, side bars.
    hoop = [(-0.27, 0.42, -0.42), (-0.275, 0.7, -0.44), (-0.22, 0.98, -0.45), (0, 1.03, -0.45), (0.22, 0.98, -0.45), (0.275, 0.7, -0.44), (0.27, 0.42, -0.42)]
    tube(hoop, 0.024, "white")
    for s in (-1, 1):
        tube([(s * 0.23, 0.93, -0.45), (s * 0.2, 0.66, -0.6), (s * 0.17, 0.40, -0.66)], 0.02, "white")
        tube([(s * 0.27, 0.52, -0.43), (s * 0.31, 0.50, -0.1), (s * 0.28, 0.47, 0.25)], 0.02, "white")
    tube([(-0.21, 0.43, 0.27), (-0.2, 0.6, 0.22), (-0.12, 0.66, 0.2), (0.12, 0.66, 0.2), (0.2, 0.6, 0.22), (0.21, 0.43, 0.27)], 0.018, "white")
    tube([(-0.19, 0.26, 0.70), (-0.17, 0.27, 0.83), (0.17, 0.27, 0.83), (0.19, 0.26, 0.70)], 0.024, "chrome")
    for x in (-0.13, 0.13):
        headlight((x, 0.44, 0.60), 0.068)
    for x in (-0.12, 0.0, 0.12):
        headlight((x, 1.09, -0.43), 0.045, "yellow")
    # The engine at the back.
    box((0, 0.36, -0.66), (0.24, 0.16, 0.16), "grey", 0.02)
    for x in (-0.14, 0.14):
        for k in range(4):
            box((x, 0.37, -0.60 - k * 0.035), (0.1, 0.13, 0.016), "chrome", 0.004)
        tube([(x * 0.7, 0.30, -0.70), (x, 0.28, -0.80), (x * 1.3, 0.38, -0.86), (x * 1.35, 0.56, -0.88)], 0.032, "chrome", 16)
        cyl((x * 1.35, 0.56, -0.88), (x * 1.36, 0.60, -0.885), 0.04, "chrome")
    lathe((0, 0.45, -0.66), (0, 1, 0), [(0, 0.075), (0.05, 0.08), (0.06, 0.07), (0.065, 0.0)], "gold", 24)
    # A flag on a whip, a small bucket and spade on the back.
    tube([(-0.25, 0.5, -0.55), (-0.27, 0.9, -0.6), (-0.29, 1.32, -0.68)], 0.008, "dark", 8)
    extrude([(-0.68, 1.32), (-0.66, 1.17), (-0.95, 1.215)], -0.293, -0.283, "orange", 0.003)
    seat((0, 0.24, -0.05), 0.32, 0.34)
    join("body")
    wheels(dict(at=(0.42, 0.20, 0.47), r=0.20, w=0.15, hub="yellow", knobs=16, spokes=5, cap="chrome"),
           dict(at=(0.42, 0.255, -0.43), r=0.255, w=0.21, hub="yellow", knobs=18, spokes=5, cap="chrome"))


def feuerwehr():
    # Low front with an open cab, a box behind, all rounded.
    front = loft([(0.02, 0.33, 0.30, 0.17), (0.3, 0.33, 0.305, 0.17), (0.6, 0.325, 0.30, 0.16), (0.74, 0.30, 0.27, 0.125), (0.77, 0.29, 0.22, 0.09)], "red", 6)
    cut(front, box((0, 0.56, 0.17), (0.46, 0.44, 0.42), "dark", 0.05))
    hull = box((0, 0.42, -0.42), (0.64, 0.42, 0.74), "red", 0.05)
    cut(hull, box((0, 0.62, -0.06), (0.46, 0.5, 0.26), "dark", 0.05))
    box((0, 0.175, 0.0), (0.58, 0.07, 1.40), "dark", 0.02)
    # White band and gold line all round.
    for s in (-1, 1):
        box((s * 0.312, 0.30, 0.36), (0.012, 0.055, 0.66), "white", 0.003)
        box((s * 0.322, 0.30, -0.42), (0.012, 0.055, 0.70), "white", 0.003)
        box((s * 0.322, 0.605, -0.42), (0.012, 0.018, 0.68), "gold", 0.003)
        # Roller shutters.
        for bay in (-0.59, -0.27):
            box((s * 0.319, 0.455, bay), (0.02, 0.22, 0.27), "grey", 0.006)
            for k in range(8):
                box((s * 0.33, 0.362 + k * 0.026, bay), (0.012, 0.019, 0.25), "chrome", 0.004)
            box((s * 0.338, 0.36, bay), (0.014, 0.014, 0.09), "dark", 0.004)
        # A step and a hand rail beside the driver.
        box((s * 0.33, 0.185, 0.17), (0.08, 0.03, 0.3), "chrome", 0.01)
        tube([(s * 0.315, 0.50, 0.0), (s * 0.335, 0.55, 0.05), (s * 0.335, 0.55, 0.27), (s * 0.315, 0.50, 0.33)], 0.012, "chrome")
        headlight((s * 0.2, 0.36, 0.775), 0.062)
        box((s * 0.2, 0.255, 0.76), (0.1, 0.035, 0.03), "orange", 0.01)
        box((s * 0.25, 0.36, -0.795), (0.07, 0.11, 0.02), "tail", 0.008)
    # Grille, bumper, golden bell.
    for k in range(5):
        box((0, 0.30 + k * 0.03, 0.775), (0.2, 0.014, 0.03), "chrome", 0.005)
    box((0, 0.205, 0.80), (0.62, 0.075, 0.07), "chrome", 0.03)
    lathe((0, 0.47, 0.66), (0, 1, 0), [(0.0, 0.066), (0.012, 0.062), (0.04, 0.044), (0.075, 0.036), (0.092, 0.018), (0.096, 0.0)], "gold", 28, 50)
    # Windscreen frame with blue lamps on its corners.
    tube([(-0.255, 0.47, 0.42), (-0.25, 0.68, 0.38), (-0.2, 0.73, 0.37), (0.2, 0.73, 0.37), (0.25, 0.68, 0.38), (0.255, 0.47, 0.42)], 0.02, "white")
    for s in (-1, 1):
        lathe((s * 0.20, 0.745, 0.37), (0, 1, 0), [(0, 0.052), (0.014, 0.052)], "chrome", 24)
        lathe((s * 0.20, 0.755, 0.37), (0, 1, 0), [(0, 0.044), (0.05, 0.042), (0.074, 0.028), (0.082, 0.0)], "blue", 24, 60)
        lathe((s * 0.24, 0.63, -0.72), (0, 1, 0), [(0, 0.044), (0.05, 0.042), (0.074, 0.028), (0.082, 0.0)], "blue", 24, 60)
    # Turntable and ladder, pointing up and back.
    lathe((0, 0.62, -0.42), (0, 1, 0), [(0, 0.17), (0.03, 0.17), (0.04, 0.15), (0.07, 0.13)], "grey", 32)
    d = Vector((0, 0.42, -0.9)).normalized()
    foot = Vector((0, 0.70, -0.22))
    for length, x, lift in ((0.86, 0.115, 0.0), (0.78, 0.08, 0.035)):
        start = foot + Vector((0, lift, 0)) + d * (0.0 if lift == 0.0 else 0.32)
        for s in (-1, 1):
            tube([start + Vector((s * x, 0, 0)), start + Vector((s * x, 0, 0)) + d * length], 0.015, "chrome", 10, smooth=False)
        for k in range(8):
            p = start + d * (0.05 + k * (length - 0.1) / 7)
            tube([p - Vector((x, 0, 0)), p + Vector((x, 0, 0))], 0.01, "chrome", 8, smooth=False)
    # The hose on its reel at the back.
    cyl((-0.13, 0.42, -0.83), (0.13, 0.42, -0.83), 0.045, "grey")
    for x in (-0.14, 0.14):
        cyl((x - 0.01, 0.42, -0.83), (x + 0.01, 0.42, -0.83), 0.115, "chrome")
    for k in range(6):
        x = -0.105 + k * 0.042
        tube([(x, 0.42 + math.sin(t) * 0.075, -0.83 + math.cos(t) * 0.075) for t in [2 * math.pi * j / 10 for j in range(10)]], 0.021, "yellow", 8, 3, True)
    seat((0, 0.27, 0.06), 0.36, 0.3, "black")
    join("body")
    w = dict(r=0.165, w=0.13, hub="white", rim=0.6, spokes=0, cap="red")
    wheels(dict(at=(0.30, 0.165, 0.47), **w), dict(at=(0.30, 0.165, -0.46), **w))


def rakete():
    hull = loft([(-0.66, 0.40, 0.145, 0.145), (-0.55, 0.40, 0.21, 0.21), (-0.2, 0.40, 0.265, 0.26), (0.2, 0.40, 0.26, 0.255), (0.5, 0.40, 0.205, 0.2), (0.62, 0.40, 0.168, 0.165)], "white", 2.0, 48, 6)
    cut(hull, loft([(-0.34, 0.80, 0.16, 0.30), (-0.24, 0.78, 0.19, 0.34), (0.08, 0.78, 0.19, 0.34), (0.22, 0.80, 0.15, 0.30)], "dark", 3))
    lathe((0, 0.40, 0.61), (0, 0, 1), [(0, 0.172), (0.06, 0.155), (0.14, 0.122), (0.22, 0.078), (0.28, 0.038), (0.30, 0.0)], "paint", 48, 60)
    ball((0, 0.40, 0.925), 0.038, "gold")
    for z, r in ((0.60, 0.176), (-0.47, 0.237)):
        lathe((0, 0.40, z - 0.022), (0, 0, 1), [(0, r - 0.01), (0.004, r + 0.006), (0.04, r + 0.004), (0.044, r - 0.012)], "gold", 48)
    # Fins: two out to the sides, one on top, with a round edge.
    fin = [(-0.28, 0.0), (-0.45, 0.17), (-0.66, 0.30), (-0.80, 0.33), (-0.78, 0.20), (-0.66, 0.0)]
    extrude([(z, 0.60 + y) for z, y in fin], -0.018, 0.018, "paint", 0.012)
    for s in (-1, 1):
        pts = [Vector((s * (0.19 + y), 0.40 - y * 0.15, z)) for z, y in fin]
        n = len(pts)
        up = Vector((0, 0.018, 0))
        add([p - up for p in pts] + [p + up for p in pts], [tuple(range(n)), tuple(range(n, 2 * n))] + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], "paint", 0.012)
        ball((s * 0.525, 0.35, -0.80), 0.032, "gold", 16)
        # Portholes.
        for z, r in ((0.36, 0.052), (0.21, 0.04)):
            x = 0.232 if z > 0.3 else 0.255
            d = Vector((s, 0.12, 0.1 if z > 0.3 else 0.0)).normalized()
            c = Vector((s * x, 0.42, z))
            lathe(c - d * 0.02, d, [(0, r * 1.35), (0.03, r * 1.35), (0.036, r * 1.2), (0.036, r)], "gold", 28)
            lathe(c - d * 0.02, d, [(0, r), (0.03, r), (0.042, r * 0.6), (0.045, 0.0)], "blue", 28, 70)
        # Boosters under the fins.
        lathe((s * 0.30, 0.27, -0.70), (0, 0, 1), [(0, 0.05), (0.05, 0.068), (0.32, 0.068), (0.42, 0.04), (0.47, 0.0)], "yellow", 28, 60)
        lathe((s * 0.30, 0.27, -0.69), (0, 0, -1), [(0, 0.045), (0.05, 0.062), (0.052, 0.05), (0.02, 0.03)], "dark", 24)
        lathe((s * 0.30, 0.27, -0.70), (0, 0, -1), [(0, 0.03), (0.05, 0.034), (0.13, 0.0)], "flame", 20, 70)
    # The main jet.
    lathe((0, 0.40, -0.64), (0, 0, -1), [(0, 0.125), (0.05, 0.12), (0.15, 0.185), (0.16, 0.185), (0.155, 0.165), (0.05, 0.10)], "dark", 40)
    lathe((0, 0.40, -0.70), (0, 0, -1), [(0, 0.09), (0.07, 0.125), (0.13, 0.11), (0.22, 0.05), (0.27, 0.0)], "flame", 32, 70)
    lathe((0, 0.40, -0.72), (0, 0, -1), [(0, 0.05), (0.11, 0.085), (0.19, 0.05), (0.34, 0.0)], "yellow", 28, 70)
    # A clear little windscreen and stars.
    tube([(-0.17, 0.60, 0.17), (-0.145, 0.70, 0.13), (0, 0.745, 0.11), (0.145, 0.70, 0.13), (0.17, 0.60, 0.17)], 0.016, "gold")
    # Axles.
    for z in (0.36, -0.36):
        for s in (-1, 1):
            tube([(s * 0.12, 0.26, z), (s * 0.24, 0.17, z), (s * 0.32, 0.135, z)], 0.026, "chrome", 12)
    seat((0, 0.24, -0.02), 0.3, 0.36, "red")
    join("body")
    w = dict(r=0.14, w=0.10, hub="yellow", rim=0.62, spokes=0, cap="red")
    wheels(dict(at=(0.36, 0.14, 0.36), **w), dict(at=(0.36, 0.14, -0.36), **w))


def badewanne():
    # A free-standing tub: colour outside, white inside, a fat rolled rim.
    tub = loft([(0.17, 0.0, 0.17, 0.40), (0.19, 0.0, 0.225, 0.47), (0.30, 0.0, 0.285, 0.57), (0.44, 0.0, 0.32, 0.64), (0.56, 0.0, 0.335, 0.665)], "paint", 2.8, 56, 5, "y")
    inner = loft([(0.24, 0.0, 0.17, 0.40), (0.30, 0.0, 0.245, 0.52), (0.44, 0.0, 0.285, 0.60), (0.60, 0.0, 0.305, 0.635)], "white", 2.8, 56, 5, "y")
    inner.data.materials.clear()
    inner.data.materials.append(mat("white"))
    cut(tub, inner)
    tube([p for p in egg_ring(0, 0.565, 0, 0.325, 0.655, 2.8, 40, "y")], 0.034, "white", 14, 1, True)
    water = loops([egg_ring(0, 0.47, 0, 0.29, 0.60, 2.8, 48, "y"), egg_ring(0, 0.475, 0, 0.29, 0.60, 2.8, 48, "y")], "water")
    # Foam: heaps of bubbles round the edge, over the rim here and there.
    import random
    rng = random.Random(7)
    for k in range(74):
        a = 2 * math.pi * k / 74 + rng.uniform(-0.1, 0.1)
        q = rng.uniform(0.66, 0.96)
        x, z = math.cos(a) * 0.285 * q, math.sin(a) * 0.60 * q
        r = rng.uniform(0.045, 0.085)
        ball((x, 0.49 + rng.uniform(0.0, 0.055), z), (r, r * 0.9, r), "foam", 14)
    for x, z in ((0.34, 0.2), (0.345, 0.27), (-0.34, -0.25), (-0.345, -0.16), (-0.33, 0.40), (0.33, -0.42), (0.12, -0.69), (0.04, -0.70)):
        for k in range(3):
            ball((x * (1.0 + 0.04 * k), 0.59 - k * 0.075, z + 0.03 * math.sin(k * 2 + x * 9)), 0.062 - k * 0.012, "foam", 14)
    # Tap at the front: pipe, spout, two handles.
    tube([(0, 0.56, 0.69), (0, 0.72, 0.69), (0, 0.80, 0.65), (0, 0.79, 0.57), (0, 0.735, 0.545)], 0.03, "gold", 16)
    cyl((0, 0.735, 0.545), (0, 0.715, 0.54), 0.038, "gold")
    cyl((-0.13, 0.64, 0.69), (0.13, 0.64, 0.69), 0.022, "gold")
    for s, c in ((-1, "red"), (1, "blue")):
        for t in (0, 60, 120):
            cyl(Vector((s * 0.14, 0.64, 0.69)) - turn(rx=t) @ Vector((0, 0.05, 0)), Vector((s * 0.14, 0.64, 0.69)) + turn(rx=t) @ Vector((0, 0.05, 0)), 0.012, "gold", n=12)
        ball((s * 0.155, 0.64, 0.69), 0.024, c, 16)
    # The rubber duck sits on the foam beside the tap.
    dx, dz = 0.15, 0.42
    ball((dx, 0.60, dz), (0.085, 0.07, 0.105), "yellow")
    ball((dx, 0.71, dz + 0.045), 0.062, "yellow")
    ball((dx, 0.625, dz - 0.10), (0.035, 0.035, 0.05), "yellow", 16)
    ball((dx, 0.70, dz + 0.108), (0.032, 0.013, 0.034), "orange", 16)
    for s in (-1, 1):
        ball((dx + s * 0.03, 0.728, dz + 0.092), 0.011, "black", 12)
        ball((dx + s * 0.075, 0.61, dz - 0.01), (0.02, 0.042, 0.062), "yellow", 16)
    # A back brush across the rear rim and golden lion's-foot brackets to the axles.
    tube([(-0.24, 0.62, -0.60), (0.12, 0.62, -0.655)], 0.016, "orange", 12, smooth=False)
    box((0.21, 0.62, -0.668), (0.2, 0.05, 0.085), "orange", 0.02, turn(ry=8))
    box((0.21, 0.655, -0.668), (0.18, 0.04, 0.07), "foam", 0.008, turn(ry=8))
    for s in (-1, 1):
        for z in (0.38, -0.40):
            tube([(s * 0.23, 0.36, z), (s * 0.33, 0.33, z), (s * 0.32, 0.22, z), (s * 0.355, 0.15, z)], 0.03, "gold", 14)
    # Four white dots per side, like a children's bath.
    for s in (-1, 1):
        for z, y in ((-0.34, 0.36), (-0.12, 0.44), (0.1, 0.35), (0.30, 0.44)):
            p = Vector((s * 0.305 if y < 0.4 else s * 0.322, y, z))
            lathe(p - Vector((s * 0.02, 0, 0)), (s, 0.12 if y < 0.4 else 0.05, 0), [(0, 0.042), (0.012, 0.042), (0.016, 0.034), (0.017, 0.0)], "white", 24)
    join("body")
    w = dict(r=0.15, w=0.11, hub="gold", rim=0.6, spokes=6, cap="white")
    wheels(dict(at=(0.385, 0.15, 0.38), **w), dict(at=(0.385, 0.15, -0.40), **w))


def kart():
    # A real go-kart: tube frame, nose, side pods, bucket seat, engine beside it.
    box((0, 0.125, -0.02), (0.40, 0.03, 0.98), "dark", 0.012)
    for s in (-1, 1):
        tube([(s * 0.21, 0.13, -0.52), (s * 0.22, 0.13, 0.0), (s * 0.19, 0.13, 0.40), (s * 0.12, 0.14, 0.60)], 0.024, "chrome")
        # Side pods, rounded, with a white stripe and an air intake.
        pod = loft([(-0.17, 0.19, 0.055, 0.055), (-0.12, 0.195, 0.082, 0.085), (0.05, 0.195, 0.085, 0.085), (0.12, 0.185, 0.07, 0.065), (0.15, 0.18, 0.045, 0.04)], "paint", 4)
        pod.data.transform(Matrix.Translation(G((s * 0.345, 0, 0))))
        box((s * 0.432, 0.20, -0.02), (0.012, 0.035, 0.2), "white", 0.004)
        tube([(s * 0.24, 0.15, -0.14), (s * 0.40, 0.12, -0.13), (s * 0.41, 0.12, 0.10), (s * 0.24, 0.15, 0.12)], 0.016, "chrome")
    # The nose with a bumper, and a steering column fairing with a star plate.
    nose = loft([(0.36, 0.20, 0.13, 0.05), (0.46, 0.21, 0.24, 0.075), (0.60, 0.195, 0.335, 0.075), (0.72, 0.17, 0.33, 0.055), (0.78, 0.155, 0.27, 0.03)], "paint", 3.6)
    tube([(-0.36, 0.13, 0.56), (-0.35, 0.115, 0.76), (0, 0.11, 0.85), (0.35, 0.115, 0.76), (0.36, 0.13, 0.56)], 0.028, "white")
    for x in (-0.05, 0.05):
        tube([(x, 0.293, 0.46), (x, 0.276, 0.60), (x, 0.233, 0.72)], 0.014, "white", 10)
    for s in (-1, 1):
        headlight((s * 0.225, 0.215, 0.735), 0.05, "chrome", 0.25)
    fair = loft([(0.20, 0.30, 0.10, 0.13), (0.28, 0.32, 0.135, 0.165), (0.38, 0.26, 0.13, 0.12), (0.50, 0.21, 0.11, 0.06)], "paint", 3)
    d = Vector((0, 0.75, 0.66)).normalized()
    c = Vector((0, 0.415, 0.392))
    lathe(c, d, [(0, 0.082), (0.012, 0.082), (0.016, 0.07), (0.017, 0.0)], "white", 32)
    u, v = frame(d)
    star = [c + d * 0.02 + (v * math.cos(math.pi * k / 5) + u * math.sin(math.pi * k / 5)) * (0.062 if k % 2 == 0 else 0.028) for k in range(10)]
    add(star + [p + d * 0.008 for p in star], [tuple(range(10)), tuple(range(10, 20))] + [(k, (k + 1) % 10, 10 + (k + 1) % 10, 10 + k) for k in range(10)], "yellow", 0.003)
    # Steering wheel.
    a = Vector((0, 0.50, 0.17))
    d = Vector((0, 0.62, -0.78)).normalized()
    u, v = frame(d)
    tube([(0, 0.32, 0.30), tuple(a)], 0.014, "chrome", 10, smooth=False)
    tube(ring(a, u, v, 0.095, 16), 0.016, "black", 10, 2, True)
    lathe(a - d * 0.01, d, [(0, 0.034), (0.02, 0.034), (0.026, 0.02), (0.028, 0.0)], "red", 20)
    for k in range(3):
        t = 2 * math.pi * k / 3 + math.pi / 2
        tube([a, a + (u * math.cos(t) + v * math.sin(t)) * 0.092], 0.009, "chrome", 8, smooth=False)
    # Bucket seat.
    shell = loft([(-0.36, 0.40, 0.19, 0.24), (-0.31, 0.37, 0.205, 0.245), (-0.10, 0.28, 0.205, 0.13), (0.10, 0.235, 0.185, 0.085)], "paint", 4)
    cut(shell, loft([(-0.31, 0.48, 0.155, 0.26), (-0.24, 0.45, 0.165, 0.25), (-0.06, 0.40, 0.165, 0.19), (0.16, 0.40, 0.155, 0.17)], "black", 4))
    box((0, 0.215, -0.10), (0.30, 0.05, 0.30), "black", 0.02)
    box((0, 0.40, -0.295), (0.29, 0.30, 0.05), "black", 0.024, turn(rx=-8))
    # Engine on the right, tank on the left, a chrome exhaust, rear bumper.
    box((-0.13, 0.27, -0.50), (0.17, 0.14, 0.15), "grey", 0.02)
    for k in range(5):
        box((-0.13, 0.355 + k * 0.024, -0.50), (0.15, 0.012, 0.13), "chrome", 0.004)
    lathe((-0.13, 0.475, -0.50), (0, 1, 0), [(0, 0.03), (0.02, 0.045), (0.05, 0.045), (0.06, 0.03), (0.062, 0.0)], "gold", 20)
    tube([(-0.13, 0.30, -0.56), (-0.16, 0.30, -0.66), (-0.2, 0.36, -0.72), (-0.2, 0.47, -0.76)], 0.036, "chrome", 16)
    cyl((-0.2, 0.47, -0.76), (-0.2, 0.50, -0.77), 0.044, "chrome")
    cyl((0.06, 0.28, -0.48), (0.22, 0.28, -0.48), 0.082, "red", bevel=0.02)
    lathe((0.14, 0.355, -0.48), (0, 1, 0), [(0, 0.026), (0.02, 0.026), (0.022, 0.0)], "chrome", 18)
    tube([(-0.30, 0.17, -0.56), (-0.30, 0.18, -0.68), (0, 0.18, -0.70), (0.30, 0.18, -0.68), (0.30, 0.17, -0.56)], 0.026, "white")
    box((0, 0.20, -0.715), (0.22, 0.1, 0.018), "paint", 0.008)
    for s in (-1, 1):
        lathe((s * 0.235, 0.19, -0.70), (0, 0, -1), [(0, 0.03), (0.016, 0.028), (0.022, 0.0)], "tail", 18, 60)
    cyl((-0.33, 0.2, -0.40), (0.33, 0.2, -0.40), 0.02, "chrome")
    cyl((-0.33, 0.18, 0.34), (0.33, 0.18, 0.34), 0.018, "chrome")
    join("body")
    wheels(dict(at=(0.385, 0.18, 0.34), r=0.18, w=0.16, hub="yellow", spokes=5, cap="chrome"),
           dict(at=(0.40, 0.205, -0.40), r=0.205, w=0.21, hub="yellow", spokes=5, cap="chrome"))


def wire_wheel(at, r, w, side):
    a = Vector(at) - Vector((w / 2, 0, 0))
    lathe(a, (1, 0, 0), [(0.012, r * 0.8), (0.0, r * 0.86), (w * 0.2, r * 0.97), (w * 0.5, r), (w * 0.8, r * 0.97), (w, r * 0.86), (w - 0.012, r * 0.8)], "black", 44, 60)
    lathe(a, (1, 0, 0), [(0.012, r * 0.81), (0.006, r * 0.76), (w * 0.5, r * 0.72), (w - 0.006, r * 0.76), (w - 0.012, r * 0.81)], "chrome", 44, 60)
    c = Vector(at)
    x = Vector((side, 0, 0))
    lathe(c - x * w * 0.4, x, [(0, r * 0.15), (w * 0.8, r * 0.15), (w * 0.98, r * 0.12), (w * 1.05, 0.0)], "gold", 20, 50)
    for k in range(18):
        t = 2 * math.pi * k / 18
        e = 0.28 if k % 2 else -0.28
        q = t + (0.35 if k % 4 < 2 else -0.35)
        tube([c + Vector((side * w * e, math.cos(q) * r * 0.13, math.sin(q) * r * 0.13)), c + Vector((0, math.cos(t) * r * 0.74, math.sin(t) * r * 0.74))], 0.0055, "chrome", 6, smooth=False)


def oldtimer():
    # A racer of the 1930s: long bonnet, boat tail, wire wheels, pipes along the side.
    hull = loft([(-0.80, 0.33, 0.02, 0.05), (-0.70, 0.33, 0.09, 0.12), (-0.48, 0.34, 0.185, 0.17), (-0.18, 0.34, 0.235, 0.175), (0.10, 0.335, 0.225, 0.17), (0.40, 0.33, 0.19, 0.155), (0.68, 0.325, 0.16, 0.14)], "paint", 2.7)
    cut(hull, loft([(-0.36, 0.64, 0.15, 0.26), (-0.27, 0.62, 0.18, 0.31), (0.02, 0.62, 0.18, 0.31), (0.12, 0.64, 0.14, 0.26)], "dark", 3))
    tube([(-0.17, 0.495, 0.10), (0, 0.525, 0.13), (0.17, 0.495, 0.10), (0.205, 0.475, -0.12), (0.165, 0.50, -0.34), (0, 0.52, -0.37), (-0.165, 0.50, -0.34), (-0.205, 0.475, -0.12)], 0.02, "seat", closed=True)
    # The horseshoe grille.
    lathe((0, 0.325, 0.665), (0, 0, 1), [(0, 0.158), (0.05, 0.158), (0.056, 0.146), (0.05, 0.128), (0.03, 0.125)], "chrome", 48)
    lathe((0, 0.325, 0.68), (0, 0, 1), [(0, 0.13), (0.012, 0.128), (0.013, 0.0)], "black", 40)
    for k in range(7):
        x = -0.09 + k * 0.03
        h = math.sqrt(max(0.0, 0.122 ** 2 - x * x))
        tube([(x, 0.325 - h, 0.70), (x, 0.325 + h, 0.70)], 0.006, "chrome", 8, smooth=False)
    ball((0, 0.50, 0.69), (0.018, 0.03, 0.018), "gold", 14)
    # Bonnet: hinge line, two leather straps, louvres.
    tube([(0, 0.508, 0.20), (0, 0.498, 0.42), (0, 0.468, 0.66)], 0.008, "chrome", 8)
    for z, hw, hh, cy in ((0.24, 0.212, 0.166, 0.333), (0.52, 0.176, 0.149, 0.328)):
        ringpts = egg_ring(0, cy, z, hw + 0.006, hh + 0.006, 2.7, 40)
        ringb = egg_ring(0, cy, z + 0.03, hw + 0.003, hh + 0.003, 2.7, 40)
        out = egg_ring(0, cy, z, hw + 0.014, hh + 0.014, 2.7, 40)
        outb = egg_ring(0, cy, z + 0.03, hw + 0.011, hh + 0.011, 2.7, 40)
        loops([ringpts, out, outb, ringb], "seat", closed=True)
    for s in (-1, 1):
        for k in range(6):
            box((s * (0.199 - k * 0.0035), 0.38, 0.30 + k * 0.034), (0.02, 0.07, 0.012), "dark", 0.004, turn(rz=-s * 14))
        # Pipes on the driver's right sweep back; the left side has the hand brake.
        headlight((s * 0.215, 0.44, 0.66), 0.068, "chrome")
        tube([(s * 0.13, 0.36, 0.63), (s * 0.215, 0.39, 0.645)], 0.012, "chrome", 8, smooth=False)
        # Cycle wings over the front wheels.
        rows = []
        for k in range(13):
            t = math.radians(20 + 145 * k / 12)
            c = Vector((s * 0.385, 0.21 + math.sin(t) * 0.24, 0.42 + math.cos(t) * 0.24))
            out = Vector((0, math.sin(t), math.cos(t)))
            side = Vector((1, 0, 0))
            rows.append([c - side * 0.06 - out * 0.008, c + side * 0.06 - out * 0.008, c + side * 0.05 + out * 0.014, c - side * 0.05 + out * 0.014])
        loops(rows, "paint", bevel=0.007, angle=30)
        tube([(s * 0.18, 0.28, 0.42), (s * 0.30, 0.36, 0.42), (s * 0.35, 0.45, 0.42)], 0.01, "chrome", 8)
    for k in range(4):
        z = 0.50 - k * 0.085
        tube([(-0.16, 0.30, z), (-0.235, 0.29, z - 0.01), (-0.262, 0.255, z - 0.05)], 0.019, "chrome", 12)
    tube([(-0.262, 0.262, 0.47), (-0.268, 0.245, 0.10), (-0.268, 0.24, -0.35), (-0.268, 0.24, -0.86)], 0.03, "chrome", 16)
    cyl((-0.268, 0.24, -0.86), (-0.268, 0.24, -0.92), 0.04, "chrome")
    tube([(0.25, 0.34, -0.05), (0.262, 0.46, -0.02), (0.262, 0.58, -0.05)], 0.011, "chrome", 8)
    ball((0.262, 0.59, -0.052), 0.02, "seat", 14)
    # Aero screen, white roundel with a star on the tail sides, spare wheel, filler cap.
    glass = [(-0.13, 0.515, 0.15), (-0.12, 0.60, 0.11), (0, 0.635, 0.10), (0.12, 0.60, 0.11), (0.13, 0.515, 0.15)]
    tube(glass, 0.011, "chrome", 10)
    for s in (-1, 1):
        d = Vector((s, 0.16, 0.0 if s > 0 else 0.0)).normalized()
        c = Vector((s * 0.212, 0.375, -0.42))
        d = Vector((s * 0.93, 0.18, -0.32)).normalized()
        lathe(c - d * 0.025, d, [(0, 0.088), (0.018, 0.088), (0.022, 0.078), (0.023, 0.0)], "white", 32)
        u, v = frame(d)
        star = [c + (v * math.cos(math.pi * k / 5) + u * math.sin(math.pi * k / 5)) * (0.066 if k % 2 == 0 else 0.03) for k in range(10)]
        add(star + [p + d * 0.006 for p in star], [tuple(range(10)), tuple(range(10, 20))] + [(k, (k + 1) % 10, 10 + (k + 1) % 10, 10 + k) for k in range(10)], "red", 0.002)
    lathe((0, 0.495, -0.50), (0, 1, -0.25), [(0, 0.045), (0.02, 0.045), (0.03, 0.035), (0.032, 0.0)], "gold", 24)
    for z in (0.42, -0.42):
        cyl((-0.36, 0.22, z), (0.36, 0.22, z), 0.02, "dark")
    for s in (-1, 1):
        tube([(s * 0.24, 0.205, 0.18), (s * 0.24, 0.19, 0.42), (s * 0.24, 0.205, 0.64)], 0.014, "dark", 8)
    seat((0, 0.25, -0.10), 0.29, 0.26)
    a = Vector((0, 0.545, 0.06))
    d = Vector((0, 0.5, -0.86)).normalized()
    u, v = frame(d)
    tube([(0, 0.44, 0.24), tuple(a)], 0.012, "chrome", 8, smooth=False)
    tube(ring(a, u, v, 0.09, 16), 0.013, "seat", 10, 2, True)
    for k in range(4):
        t = math.pi * k / 2 + math.pi / 4
        tube([a, a + (u * math.cos(t) + v * math.sin(t)) * 0.088], 0.007, "chrome", 8, smooth=False)
    join("body")
    for name, z, r, w in (("front", 0.42, 0.21, 0.09), ("back", -0.42, 0.225, 0.11)):
        for side, label in ((1, "left"), (-1, "right")):
            wire_wheel((side * 0.385, r, z), r, w, side)
            join("wheel-%s-%s" % (name, label), (side * 0.385, r, z))


def motorrad():
    # A friendly cruiser. The game leans "motorcycle", steers "fork" (origin on the front axle).
    axle_f, axle_b = Vector((0, 0.20, 0.47)), Vector((0, 0.205, -0.42))
    tank = loft([(-0.08, 0.475, 0.05, 0.045), (0.0, 0.485, 0.095, 0.075), (0.12, 0.50, 0.125, 0.092), (0.22, 0.505, 0.10, 0.08), (0.29, 0.50, 0.045, 0.045)], "paint", 2.4)
    for s in (-1, 1):
        d = Vector((s, 0.25, 0.0)).normalized()
        c = Vector((s * 0.112, 0.52, 0.12))
        lathe(c - d * 0.012, d, [(0, 0.044), (0.014, 0.043), (0.018, 0.034), (0.019, 0.0)], "white", 28)
    lathe((0, 0.578, 0.13), (0, 1, 0.1), [(0, 0.03), (0.018, 0.03), (0.024, 0.02), (0.025, 0.0)], "chrome", 20)
    # Saddle in two steps, rear mudguard, tail light, rack with a rolled blanket.
    loft([(-0.42, 0.47, 0.10, 0.03), (-0.36, 0.465, 0.135, 0.045), (-0.20, 0.45, 0.14, 0.05), (-0.06, 0.45, 0.10, 0.05), (0.0, 0.455, 0.06, 0.035)], "seat", 3)
    rows = []
    for k in range(15):
        a = math.radians(38 + 150 * k / 14)
        out = Vector((0, math.sin(a), math.cos(a)))
        c = axle_b + out * 0.235
        x = Vector((1, 0, 0))
        rows.append([c - x * 0.095 - out * 0.02, c - x * 0.09 + out * 0.008, c - x * 0.04 + out * 0.024, c + x * 0.04 + out * 0.024, c + x * 0.09 + out * 0.008, c + x * 0.095 - out * 0.02, c + x * 0.08 - out * 0.012, c - x * 0.08 - out * 0.012])
    loops(rows, "paint", angle=50)
    lathe((0, 0.30, -0.672), (0, 0.1, -1), [(0, 0.036), (0.02, 0.034), (0.03, 0.02), (0.032, 0.0)], "tail", 22, 60)
    cyl((-0.15, 0.535, -0.47), (0.15, 0.535, -0.47), 0.052, "red", bevel=0.014)
    for x in (-0.08, 0.08):
        cyl((x - 0.012, 0.535, -0.47), (x + 0.012, 0.535, -0.47), 0.056, "yellow")
        tube([(x, 0.46, -0.40), (x, 0.478, -0.47), (x, 0.47, -0.55)], 0.011, "chrome", 8)
    # Side bags with buckles.
    for s in (-1, 1):
        box((s * 0.155, 0.345, -0.43), (0.085, 0.16, 0.24), "seat", 0.03)
        box((s * 0.165, 0.405, -0.43), (0.085, 0.07, 0.25), "seat", 0.025)
        for z in (-0.49, -0.37):
            box((s * 0.211, 0.375, z), (0.01, 0.06, 0.024), "gold", 0.004)
    # Frame, engine with two finned cylinders, pipes.
    for s in (-1, 1):
        tube([(s * 0.04, 0.50, 0.24), (s * 0.075, 0.30, 0.22), (s * 0.085, 0.15, 0.12), (s * 0.085, 0.14, -0.12), (s * 0.075, 0.205, -0.42)], 0.017, "dark", 10)
        tube([(s * 0.05, 0.43, -0.20), (s * 0.085, 0.30, -0.32), (s * 0.08, 0.205, -0.42)], 0.018, "chrome", 10)
        cyl((s * 0.10, 0.155, -0.02), (s * 0.20, 0.155, -0.02), 0.018, "black")
        lathe((s * 0.075, 0.235, -0.03), (s, 0, 0), [(0, 0.085), (0.03, 0.082), (0.045, 0.06), (0.05, 0.02), (0.052, 0.0)], "chrome", 30)
    box((0, 0.235, 0.0), (0.16, 0.16, 0.25), "grey", 0.04)
    for z, lean in ((0.085, 26), (-0.075, -26)):
        r = turn(rx=lean)
        for k in range(6):
            c = Vector((0, 0.315, z)) + r @ Vector((0, k * 0.02, 0))
            u, v = r @ Vector((1, 0, 0)), r @ Vector((0, 0, 1))
            n = r @ Vector((0, 1, 0))
            loops([ring(c - n * 0.005, u, v, 0.066, 28), ring(c + n * 0.005, u, v, 0.066, 28)], "chrome", bevel=0.002)
    tube([(0.07, 0.36, 0.13), (0.125, 0.30, 0.17), (0.135, 0.19, 0.08), (0.14, 0.165, -0.15), (0.15, 0.175, -0.40), (0.155, 0.20, -0.66)], 0.028, "chrome", 16)
    tube([(0.07, 0.36, -0.05), (0.13, 0.30, -0.02), (0.145, 0.235, -0.13), (0.15, 0.225, -0.30), (0.155, 0.255, -0.62)], 0.026, "chrome", 16)
    body = join("body", (0, 0.10, 0))
    # The fork turns with the handlebars: legs, lamp, bars, front mudguard.
    head = Vector((0, 0.60, 0.27))
    for s in (-1, 1):
        a = axle_f + Vector((s * 0.085, 0, 0))
        b = head + Vector((s * 0.07, 0, 0))
        tube([a, a.lerp(b, 0.5)], 0.024, "chrome", 14, smooth=False)
        tube([a.lerp(b, 0.42), b], 0.018, "chrome", 14, smooth=False)
        tube([(s * 0.02, 0.62, 0.27), (s * 0.10, 0.68, 0.27), (s * 0.19, 0.73, 0.20), (s * 0.26, 0.70, 0.09)], 0.014, "chrome", 12)
        tube([(s * 0.225, 0.717, 0.147), (s * 0.268, 0.694, 0.075)], 0.022, "black", 12, smooth=False)
        tube([(s * 0.18, 0.73, 0.21), (s * 0.23, 0.80, 0.21)], 0.007, "chrome", 8, smooth=False)
        lathe((s * 0.235, 0.81, 0.215), (0, 0, -1), [(0, 0.02), (0.012, 0.036), (0.02, 0.036), (0.022, 0.03), (0.022, 0.0)], "chrome", 22)
        headlight((s * 0.125, 0.545, 0.33), 0.035, "chrome")
    cyl(head - Vector((0.085, 0, 0)), head + Vector((0.085, 0, 0)), 0.024, "chrome")
    headlight((0, 0.57, 0.385), 0.078)
    rows = []
    for k in range(12):
        a = math.radians(25 + 125 * k / 11)
        out = Vector((0, math.sin(a), math.cos(a)))
        c = axle_f + out * 0.226
        x = Vector((1, 0, 0))
        rows.append([c - x * 0.07 - out * 0.016, c - x * 0.066 + out * 0.006, c + x * 0.066 + out * 0.006, c + x * 0.07 - out * 0.016, c + x * 0.058 - out * 0.01, c - x * 0.058 - out * 0.01])
    loops(rows, "white", angle=50)
    cyl(axle_f - Vector((0.105, 0, 0)), axle_f + Vector((0.105, 0, 0)), 0.02, "gold")
    fork = join("fork", tuple(axle_f))
    front = None
    for name, at, r, w in (("wheel-front", axle_f, 0.20, 0.11), ("wheel-back", axle_b, 0.205, 0.145)):
        for s in (-1, 1):
            wire_wheel(tuple(at), r, w, s)
        wheel = join(name, tuple(at))
    lean = bpy.data.objects.new("motorcycle", None)
    bpy.context.scene.collection.objects.link(lean)
    bpy.context.view_layer.update()
    for o in list(bpy.data.objects):
        if o != lean and o != fork:
            o.parent = lean
    fork.parent = body
    fork.matrix_parent_inverse = Matrix.Translation(-body.location)


def rennwagen():
    # A single-seater: needle nose, wings front and back, side pods, slicks.
    hull = loft([(-0.76, 0.27, 0.06, 0.07), (-0.62, 0.285, 0.12, 0.125), (-0.40, 0.30, 0.205, 0.165), (-0.12, 0.295, 0.225, 0.165), (0.12, 0.28, 0.195, 0.145),
                 (0.36, 0.25, 0.135, 0.105), (0.60, 0.205, 0.09, 0.068), (0.80, 0.165, 0.055, 0.038), (0.86, 0.155, 0.025, 0.02)], "paint", 3.0, 52)
    cut(hull, loft([(-0.36, 0.64, 0.16, 0.30), (-0.28, 0.60, 0.185, 0.32), (0.02, 0.60, 0.18, 0.32), (0.13, 0.64, 0.13, 0.28)], "dark", 3.4))
    tube([(-0.17, 0.425, 0.12), (0, 0.432, 0.155), (0.17, 0.425, 0.12), (0.205, 0.44, -0.12), (0.18, 0.465, -0.35), (0, 0.47, -0.385), (-0.18, 0.465, -0.35), (-0.205, 0.44, -0.12)], 0.02, "black", closed=True)
    # Headrest fairing that runs out into the tail, with an air scoop on top.
    loft([(-0.72, 0.36, 0.02, 0.05), (-0.60, 0.42, 0.045, 0.09), (-0.46, 0.475, 0.08, 0.12), (-0.385, 0.485, 0.095, 0.115)], "paint", 2.6)
    box((0, 0.50, -0.375), (0.16, 0.15, 0.035), "black", 0.016)
    # White stripe from the nose to the screen, thin gold lines beside it.
    for x, r, c in ((-0.022, 0.015, "white"), (0.0, 0.016, "white"), (0.022, 0.015, "white"), (-0.052, 0.006, "gold"), (0.052, 0.006, "gold")):
        q = 1.0 - abs(x) * 1.1
        tube([(x, 0.402 * q + 0.004, 0.18), (x, 0.352 * q + 0.004, 0.36), (x, 0.268 * q + 0.004, 0.60), (x * 0.6, 0.198, 0.80)], r, c, 10)
    roundel((0, 0.325, 0.475), (0, 0.93, 0.36), (0, 0.36, -0.93), 0.078, "7")
    # The low screen.
    rows = []
    for k in range(13):
        a = math.radians(-78 + 156 * k / 12)
        x, z = math.sin(a) * 0.185, 0.03 + math.cos(a) * 0.13
        h = 0.085 + 0.045 * math.cos(a)
        rows.append([Vector((x, 0.42, z)), Vector((x * 0.93, 0.42 + h, z - 0.045)), Vector((x * 0.93 * 0.97, 0.42 + h, z - 0.052)), Vector((x * 0.97, 0.42, z - 0.008))])
    loops(rows, "clear")
    tube([tuple(q[1]) for q in rows], 0.008, "chrome", 8, 2)
    for s in (-1, 1):
        # Side pods with a dark mouth, a number and gills.
        pod = loft([(-0.50, 0.21, 0.03, 0.05), (-0.40, 0.215, 0.07, 0.085), (-0.12, 0.22, 0.105, 0.105), (0.06, 0.22, 0.105, 0.105), (0.13, 0.22, 0.095, 0.098)], "paint", 4.5)
        pod.data.transform(Matrix.Translation(G((s * 0.285, 0, 0))))
        box((s * 0.29, 0.22, 0.13), (0.155, 0.155, 0.03), "black", 0.02)
        for k in range(4):
            box((s * 0.29, 0.166 + k * 0.036, 0.14), (0.15, 0.007, 0.02), "chrome", 0.002)
        roundel((s * 0.392, 0.23, -0.05), (s, 0, 0), (0, 1, 0), 0.072, "7")
        for k in range(4):
            box((s * (0.375 - k * 0.012), 0.24, -0.22 - k * 0.04), (0.02, 0.085, 0.012), "dark", 0.004, turn(rx=18))
        box((s * 0.30, 0.108, -0.14), (0.24, 0.02, 0.62), "dark", 0.008)
        # Front wing halves with an end plate, a flap above and a strut.
        box((s * 0.25, 0.085, 0.80), (0.36, 0.02, 0.17), "white", 0.009, turn(rx=4))
        box((s * 0.27, 0.125, 0.745), (0.32, 0.016, 0.075), "paint", 0.007, turn(rx=20))
        box((s * 0.437, 0.125, 0.78), (0.018, 0.125, 0.24), "paint", 0.008)
        box((s * 0.448, 0.12, 0.79), (0.006, 0.03, 0.16), "gold", 0.002)
        box((s * 0.045, 0.125, 0.79), (0.014, 0.07, 0.10), "white", 0.005)
        # Wishbones.
        for z, x, y in ((0.46, 0.10, 0.22), (-0.47, 0.10, 0.26)):
            for dz in (-0.10, 0.10):
                for dy in (0.0, 0.07):
                    tube([(s * x, y + dy, z + dz), (s * 0.34, 0.18 + dy * 0.7, z)], 0.010, "chrome", 8, smooth=False)
            tube([(s * x, y + 0.09, z - 0.02), (s * 0.27, 0.17, z - 0.01)], 0.017, "yellow", 10, smooth=False)
        # Mirrors on stalks.
        tube([(s * 0.18, 0.41, 0.10), (s * 0.27, 0.465, 0.11)], 0.008, "chrome", 8, smooth=False)
        ball((s * 0.295, 0.475, 0.11), (0.048, 0.03, 0.026), "paint", 18)
        box((s * 0.295, 0.475, 0.088), (0.07, 0.036, 0.008), "chrome", 0.003)
        # Exhausts sweep out beside the tail.
        for k in range(3):
            tube([(s * 0.10, 0.36, -0.44 - k * 0.055), (s * 0.165, 0.385, -0.46 - k * 0.055), (s * 0.18, 0.365, -0.54 - k * 0.04)], 0.018, "chrome", 12)
        tube([(s * 0.18, 0.365, -0.52), (s * 0.175, 0.36, -0.66), (s * 0.165, 0.375, -0.80)], 0.03, "chrome", 16)
        lathe((s * 0.165, 0.375, -0.79), (0, 0.1, -1), [(0, 0.03), (0.01, 0.041), (0.06, 0.041), (0.06, 0.03), (0.02, 0.026)], "chrome", 24)
        # Rear wing: end plates and swan-neck struts.
        box((s * 0.335, 0.525, -0.76), (0.02, 0.27, 0.27), "paint", 0.01)
        box((s * 0.347, 0.545, -0.76), (0.006, 0.05, 0.2), "white", 0.002)
        tube([(s * 0.09, 0.30, -0.68), (s * 0.11, 0.42, -0.74), (s * 0.11, 0.55, -0.75)], 0.015, "dark", 10)
    box((0, 0.565, -0.75), (0.66, 0.022, 0.19), "white", 0.01, turn(rx=-9))
    box((0, 0.625, -0.845), (0.66, 0.085, 0.018), "paint", 0.008, turn(rx=-24))
    text("TURBO", (0, 0.627, -0.862), (-1, 0, 0), (0, 0.91, -0.4), 0.075, "white", 0.004)
    # Gearbox, rain light, diffuser.
    box((0, 0.235, -0.765), (0.13, 0.12, 0.09), "grey", 0.02)
    lathe((0, 0.265, -0.80), (0, 0, -1), [(0, 0.034), (0.02, 0.032), (0.03, 0.018), (0.032, 0.0)], "tail", 22, 60)
    box((0, 0.12, -0.70), (0.46, 0.016, 0.2), "dark", 0.006, turn(rx=14))
    for k in range(5):
        box((-0.18 + k * 0.09, 0.135, -0.73), (0.01, 0.07, 0.17), "dark", 0.003)
    for z in (0.46, -0.47):
        cyl((-0.35, 0.19 if z < 0 else 0.17, z), (0.35, 0.19 if z < 0 else 0.17, z), 0.016, "dark")
    seat((0, 0.225, -0.13), 0.3, 0.24, "black")
    a = Vector((0, 0.455, 0.045))
    d = Vector((0, 0.45, -0.89)).normalized()
    u, v = frame(d)
    tube([(0, 0.40, 0.16), tuple(a)], 0.011, "dark", 8, smooth=False)
    tube(ring(a, u, v, 0.078, 16, 0.062), 0.013, "black", 10, 2, True)
    box(a, (0.09, 0.045, 0.02), "red", 0.008, turn(rx=-27))
    join("body")
    wheels(dict(at=(0.405, 0.172, 0.46), r=0.172, w=0.17, hub="gold", rim=0.60, spokes=6, cap="red", band="yellow"),
           dict(at=(0.42, 0.205, -0.47), r=0.205, w=0.23, hub="gold", rim=0.58, spokes=6, cap="red", band="yellow"))


def krankenwagen():
    # White van with a glass roof on a hinge (the horn flips it), so the driver can always be seen;
    # behind the seat a teddy lies tucked up on the stretcher.
    hull = loft([(-0.745, 0.325, 0.29, 0.155), (-0.71, 0.33, 0.315, 0.18), (-0.3, 0.33, 0.322, 0.182), (0.3, 0.33, 0.322, 0.182), (0.60, 0.325, 0.312, 0.172), (0.70, 0.30, 0.285, 0.14), (0.735, 0.285, 0.24, 0.11)], "white", 7, 64)
    cut(hull, box((0, 0.55, -0.12), (0.54, 0.62, 1.06), "cream", 0.04))
    box((0, 0.165, 0.0), (0.60, 0.075, 1.36), "coral", 0.03)
    box((0, 0.245, -0.12), (0.53, 0.02, 1.04), "dark", 0.004)
    # Rail round the opening.
    tube([(-0.29, 0.507, -0.66), (0.29, 0.507, -0.66), (0.295, 0.507, 0.40), (-0.295, 0.507, 0.40)], 0.019, "coral", 12, 1, True, False)
    for s in (-1, 1):
        # Two rows of checks along the side.
        for k in range(15):
            for row in range(2):
                box((s * 0.322, 0.395 + row * 0.036, -0.605 + k * 0.078 + (0.039 if row else 0.0)), (0.012, 0.034, 0.038), "coral", 0.002)
        heart((s * 0.325, 0.30, -0.175), (s, 0, 0), (0, 1, 0), 0.052, "red")
        text("112", (s * 0.324, 0.295, 0.0), (0, 0, -s), (0, 1, 0), 0.115, "blue", 0.006)
        # Door: seams, handle, step, arch trims.
        for z in (0.115, 0.42):
            box((s * 0.322, 0.355, z), (0.006, 0.26, 0.008), "grey", 0.001)
        box((s * 0.330, 0.345, 0.19), (0.014, 0.018, 0.07), "chrome", 0.005)
        box((s * 0.325, 0.185, 0.02), (0.07, 0.025, 0.30), "chrome", 0.009)
        for z in (0.45, -0.43):
            tube([(s * 0.315, 0.165 + math.sin(math.radians(a)) * 0.182, z + math.cos(math.radians(a)) * 0.182) for a in range(0, 181, 15)], 0.02, "coral", 10, 1)
            lathe((s * 0.300, 0.165, z), (s, 0, 0), [(0, 0.176), (0.016, 0.176), (0.017, 0.0)], "coal", 40)
        # Lamps front and back.
        headlight((s * 0.215, 0.315, 0.735), 0.056)
        box((s * 0.215, 0.225, 0.735), (0.09, 0.03, 0.03), "orange", 0.009)
        box((s * 0.245, 0.34, -0.742), (0.055, 0.12, 0.022), "tail", 0.009)
        box((s * 0.245, 0.255, -0.742), (0.055, 0.035, 0.022), "orange", 0.007)
        # Mirrors.
        tube([(s * 0.30, 0.50, 0.42), (s * 0.375, 0.53, 0.44), (s * 0.385, 0.57, 0.44)], 0.010, "chrome", 8)
        box((s * 0.388, 0.61, 0.44), (0.05, 0.095, 0.03), "coral", 0.013)
        box((s * 0.388, 0.61, 0.424), (0.036, 0.075, 0.008), "chrome", 0.003)
    # Face: grille like a smile, bumper, lettering, heart.
    for k in range(4):
        box((0, 0.265 + k * 0.024, 0.742), (0.20 - k * 0.012, 0.012, 0.022), "chrome", 0.004)
    box((0, 0.17, 0.745), (0.62, 0.075, 0.07), "coral", 0.03)
    box((0, 0.17, 0.783), (0.30, 0.03, 0.012), "white", 0.004)
    heart((0, 0.488, 0.625), (0, 0.95, 0.31), (0, 0.31, -0.95), 0.075, "red")
    # Dashboard, wheel, a little radio.
    box((0, 0.455, 0.36), (0.52, 0.09, 0.13), "dark", 0.03)
    for x, c in ((-0.17, "yellow"), (-0.12, "green"), (0.16, "tail")):
        ball((x, 0.503, 0.345), 0.014, c, 12)
    a = Vector((0.0, 0.50, 0.245))
    d = Vector((0, 0.6, -0.8)).normalized()
    u, v = frame(d)
    tube([(0, 0.44, 0.33), tuple(a)], 0.012, "chrome", 8, smooth=False)
    tube(ring(a, u, v, 0.085, 16), 0.014, "black", 10, 2, True)
    for k in range(3):
        t = 2 * math.pi * k / 3 + math.pi / 2
        tube([a, a + (u * math.cos(t) + v * math.sin(t)) * 0.083], 0.008, "chrome", 8, smooth=False)
    seat((0, 0.265, 0.03), 0.34, 0.22, "blue")
    # The stretcher: mattress, pillow, a teddy under a yellow blanket.
    box((0, 0.335, -0.42), (0.34, 0.07, 0.44), "white", 0.03)
    box((0, 0.375, -0.57), (0.26, 0.05, 0.12), "blue", 0.022)
    ball((0, 0.42, -0.36), (0.125, 0.065, 0.17), "blanket", 24)
    box((0, 0.375, -0.33), (0.33, 0.045, 0.25), "blanket", 0.02)
    ball((0, 0.455, -0.555), (0.082, 0.075, 0.078), "tan", 24)
    ball((0, 0.475, -0.495), (0.036, 0.028, 0.03), "cream", 16)
    ball((0, 0.488, -0.468), (0.013, 0.010, 0.010), "black", 12)
    for s in (-1, 1):
        ball((s * 0.066, 0.515, -0.575), (0.03, 0.03, 0.018), "tan", 16)
        ball((s * 0.03, 0.505, -0.492), 0.0095, "black", 12)
        ball((s * 0.13, 0.43, -0.44), (0.036, 0.034, 0.055), "tan", 16)
    box((0.045, 0.527, -0.548), (0.05, 0.016, 0.045), "white", 0.006, turn(rz=-28))
    box((0.045, 0.533, -0.548), (0.013, 0.012, 0.047), "coral", 0.002, turn(rz=-28))
    # Back doors.
    box((0, 0.35, -0.742), (0.008, 0.25, 0.012), "grey", 0.001)
    for s in (-1, 1):
        box((s * 0.035, 0.33, -0.752), (0.014, 0.075, 0.018), "chrome", 0.005)
        heart((s * 0.125, 0.40, -0.742), (0, 0, -1), (0, 1, 0), 0.045, "red")
    box((0, 0.17, -0.745), (0.60, 0.07, 0.05), "coral", 0.022)
    text("AUA!", (0, 0.172, -0.772), (-1, 0, 0), (0, 1, 0), 0.062, "white", 0.004)
    # Hinge for the roof.
    cyl((-0.25, 0.51, -0.70), (0.25, 0.51, -0.70), 0.018, "chrome")
    join("body")
    # The roof: a white frame with glass on top, in front and at the sides.
    y0, y1 = 0.525, 0.955
    corners = [(0.285, 0.395), (0.285, -0.665)]
    for s in (-1, 1):
        front = [(s * 0.292, y0, 0.455), (s * 0.285, y0 + 0.22, 0.40), (s * 0.268, y1 - 0.03, 0.325)]
        tube(front, 0.028, "white", 14)
        tube([(s * 0.292, y0, -0.68), (s * 0.290, y0 + 0.25, -0.67), (s * 0.268, y1 - 0.03, -0.62)], 0.028, "white", 14)
        tube([(s * 0.293, y0, 0.05), (s * 0.268, y1 - 0.03, 0.05)], 0.020, "white", 12, smooth=False)
        tube([(s * 0.268, y1 - 0.03, 0.325), (s * 0.270, y1 - 0.02, -0.15), (s * 0.268, y1 - 0.03, -0.62)], 0.030, "white", 14)
        for z0, z1, t0, t1 in ((0.07, 0.43, 0.07, 0.315), (-0.66, 0.03, -0.605, 0.03)):
            add([(s * 0.294, y0 + 0.005, z0), (s * 0.294, y0 + 0.005, z1), (s * 0.270, y1 - 0.045, t1), (s * 0.270, y1 - 0.045, t0),
                 (s * 0.286, y0 + 0.005, z0), (s * 0.286, y0 + 0.005, z1), (s * 0.262, y1 - 0.045, t1), (s * 0.262, y1 - 0.045, t0)],
                [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 3, 7, 4)], "clear")
    tube([(-0.292, y0 + 0.005, 0.455), (0.292, y0 + 0.005, 0.455)], 0.018, "white", 12, smooth=False)
    tube([(-0.268, y1 - 0.03, 0.325), (0.268, y1 - 0.03, 0.325)], 0.030, "white", 14, smooth=False)
    tube([(-0.268, y1 - 0.03, -0.62), (0.268, y1 - 0.03, -0.62)], 0.030, "white", 14, smooth=False)
    tube([(-0.268, y1 - 0.02, -0.13), (0.268, y1 - 0.02, -0.13)], 0.018, "white", 12, smooth=False)
    box((0, y1 - 0.022, -0.147), (0.50, 0.014, 0.92), "clear", 0.004)
    add([(-0.285, y0 + 0.01, 0.458), (0.285, y0 + 0.01, 0.458), (0.26, y1 - 0.05, 0.337), (-0.26, y1 - 0.05, 0.337),
         (-0.285, y0 + 0.01, 0.450), (0.285, y0 + 0.01, 0.450), (0.26, y1 - 0.05, 0.329), (-0.26, y1 - 0.05, 0.329)],
        [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 3, 7, 4)], "clear")
    # The light bar, two lamps at the back, a siren horn.
    box((0, y1 + 0.022, 0.275), (0.44, 0.03, 0.10), "white", 0.012)
    for s in (-1, 1):
        lathe((s * 0.155, y1 + 0.034, 0.275), (0, 1, 0), [(0, 0.05), (0.055, 0.047), (0.08, 0.032), (0.088, 0.0)], "blue", 26, 60)
        lathe((s * 0.21, y1 - 0.002, -0.60), (0, 1, 0), [(0, 0.044), (0.045, 0.042), (0.068, 0.028), (0.075, 0.0)], "blue", 24, 60)
    lathe((0, y1 + 0.062, 0.24), (0, 0, 1), [(0, 0.016), (0.05, 0.02), (0.085, 0.042), (0.088, 0.042), (0.075, 0.02)], "gold", 24)
    join("roof", (0, 0.51, -0.70))
    w = dict(r=0.15, w=0.13, hub="white", rim=0.6, spokes=5, cap="coral", band="white")
    wheels(dict(at=(0.318, 0.15, 0.45), **w), dict(at=(0.318, 0.15, -0.43), **w))


def zug():
    # The green engine, now a proper steam engine with a face: boiler, chimney, bell, coal at the back.
    box((0, 0.225, 0.0), (0.52, 0.09, 1.42), "navy", 0.03)
    box((0, 0.275, 0.0), (0.64, 0.03, 1.44), "navy", 0.012)
    box((0, 0.297, 0.0), (0.62, 0.014, 1.42), "gold", 0.005)
    # Boiler with golden bands.
    lathe((0, 0.485, 0.02), (0, 0, 1), [(0, 0.05), (0.0, 0.195), (0.01, 0.20), (0.52, 0.20), (0.53, 0.195), (0.53, 0.05)], "lime", 56, 30)
    for z in (0.07, 0.24, 0.41):
        lathe((0, 0.485, z), (0, 0, 1), [(0, 0.198), (0.003, 0.207), (0.025, 0.207), (0.028, 0.198)], "gold", 56)
    # Smoke box and face.
    lathe((0, 0.485, 0.54), (0, 0, 1), [(0, 0.206), (0.004, 0.213), (0.10, 0.213), (0.115, 0.204), (0.115, 0.0)], "navy", 56, 40)
    lathe((0, 0.485, 0.65), (0, 0, 1), [(0, 0.185), (0.012, 0.183), (0.03, 0.155), (0.04, 0.10), (0.043, 0.0)], "cream", 56, 60)
    for k in range(10):
        t = 2 * math.pi * k / 10 + 0.31
        ball((math.cos(t) * 0.196, 0.485 + math.sin(t) * 0.196, 0.655), 0.0105, "gold", 12)
    for s in (-1, 1):
        ball((s * 0.066, 0.53, 0.684), (0.036, 0.046, 0.016), "white", 22)
        ball((s * 0.060, 0.527, 0.697), (0.021, 0.029, 0.010), "black", 18)
        ball((s * 0.053, 0.538, 0.706), (0.0075, 0.009, 0.004), "white", 10)
        tube([(s * 0.10, 0.588, 0.672), (s * 0.068, 0.602, 0.682), (s * 0.036, 0.592, 0.690)], 0.0085, "navy", 8)
        ball((s * 0.112, 0.462, 0.679), (0.027, 0.020, 0.008), "coral", 16)
    ball((0, 0.487, 0.70), (0.028, 0.024, 0.026), "coral", 18)
    tube([(-0.074, 0.440, 0.684), (-0.040, 0.412, 0.692), (0, 0.402, 0.695), (0.040, 0.412, 0.692), (0.074, 0.440, 0.684)], 0.009, "red", 10)
    # Chimney, steam dome, bell.
    lathe((0, 0.67, 0.56), (0, 1, 0), [(0, 0.075), (0.02, 0.058), (0.12, 0.053), (0.17, 0.08), (0.21, 0.092), (0.225, 0.09), (0.225, 0.066), (0.15, 0.04), (0.148, 0.0)], "navy", 36, 40)
    lathe((0, 0.67, 0.56), (0, 1, 0), [(0.186, 0.082), (0.19, 0.092), (0.205, 0.0955), (0.21, 0.09)], "gold", 36)
    lathe((0, 0.67, 0.17), (0, 1, 0), [(0, 0.078), (0.02, 0.062), (0.05, 0.062), (0.08, 0.05), (0.098, 0.025), (0.102, 0.0)], "gold", 32, 60)
    tube([(-0.055, 0.675, 0.36), (-0.055, 0.76, 0.36), (0.055, 0.76, 0.36), (0.055, 0.675, 0.36)], 0.009, "chrome", 8, smooth=False)
    lathe((0, 0.752, 0.36), (0, -1, 0), [(0, 0.010), (0.012, 0.026), (0.045, 0.034), (0.066, 0.05), (0.07, 0.05), (0.06, 0.03)], "gold", 28)
    ball((0, 0.677, 0.36), 0.013, "red", 12)
    # The cab: open on top, low at the back.
    hull = box((0, 0.44, -0.26), (0.60, 0.29, 0.56), "lime", 0.045)
    cut(hull, box((0, 0.58, -0.255), (0.48, 0.46, 0.45), "dark", 0.03))
    front = box((0, 0.63, -0.005), (0.58, 0.22, 0.05), "lime", 0.02)
    for s in (-1, 1):
        cut(front, cyl((s * 0.165, 0.645, -0.05), (s * 0.165, 0.645, 0.05), 0.068, "dark", bevel=0))
    for s in (-1, 1):
        lathe((s * 0.165, 0.645, -0.035), (0, 0, 1), [(0, 0.066), (0, 0.082), (0.06, 0.082), (0.06, 0.066)], "gold", 30, caps=False)
        lathe((s * 0.165, 0.645, -0.006), (0, 0, 1), [(0, 0.0), (0, 0.068), (0.006, 0.068), (0.006, 0.0)], "clear", 30)
        tube([(s * 0.27, 0.735, -0.005), (s * 0.29, 0.70, -0.06), (s * 0.292, 0.605, -0.13), (s * 0.292, 0.595, -0.50), (s * 0.27, 0.59, -0.535)], 0.019, "gold", 12)
        # Side: number, lines, grab rails, steps.
        roundel((s * 0.303, 0.455, -0.26), (s, 0, 0), (0, 1, 0), 0.075, "4", "cream", "navy")
        for z in (-0.44, -0.08):
            box((s * 0.302, 0.455, z), (0.008, 0.17, 0.012), "gold", 0.002)
        for y in (0.375, 0.535):
            box((s * 0.302, y, -0.26), (0.008, 0.012, 0.37), "gold", 0.002)
        tube([(s * 0.21, 0.57, 0.05), (s * 0.225, 0.57, 0.08), (s * 0.225, 0.57, 0.50), (s * 0.21, 0.57, 0.53)], 0.009, "chrome", 8)
        # Water tanks beside the boiler, cylinders with pistons.
        box((s * 0.252, 0.375, 0.20), (0.11, 0.14, 0.34), "leaf", 0.03)
        lathe((s * 0.252, 0.44, 0.27), (0, 1, 0), [(0, 0.028), (0.016, 0.028), (0.022, 0.018), (0.023, 0.0)], "gold", 20)
        cyl((s * 0.30, 0.185, 0.50), (s * 0.30, 0.185, 0.66), 0.058, "navy", bevel=0.012)
        cyl((s * 0.30, 0.185, 0.655), (s * 0.30, 0.185, 0.672), 0.040, "gold")
        # Lamps on the frame, buffers.
        headlight((s * 0.235, 0.375, 0.70), 0.052, "gold")
        for z, d in ((0.70, 1), (-0.71, -1)):
            cyl((s * 0.20, 0.225, z), (s * 0.20, 0.225, z + d * 0.045), 0.026, "chrome")
            lathe((s * 0.20, 0.225, z + d * 0.04), (0, 0, d), [(0, 0.05), (0.014, 0.052), (0.024, 0.04), (0.027, 0.0)], "coral", 26, 60)
        lathe((s * 0.235, 0.365, -0.722), (0, 0, -1), [(0, 0.034), (0.018, 0.032), (0.027, 0.018), (0.03, 0.0)], "tail", 22, 60)
    # Cow catcher.
    for k in range(7):
        x = -0.21 + k * 0.07
        tube([(x, 0.205, 0.715), (x * 1.12, 0.07, 0.83 - abs(x) * 0.35)], 0.013, "coral", 8, smooth=False)
    tube([(-0.25, 0.062, 0.755), (0, 0.062, 0.845), (0.25, 0.062, 0.755)], 0.016, "coral", 10)
    # Coal bunker with a heap, and a coupling.
    hull = box((0, 0.42, -0.625), (0.56, 0.23, 0.17), "lime", 0.035)
    cut(hull, box((0, 0.55, -0.625), (0.48, 0.25, 0.10), "dark", 0.01))
    import random
    rng = random.Random(3)
    for k in range(46):
        r = rng.uniform(0.028, 0.046)
        box((rng.uniform(-0.215, 0.215), 0.50 + rng.uniform(0, 0.055), rng.uniform(-0.665, -0.585)), (r * 1.5, r * 1.3, r * 1.4), "coal", 0.008, turn(rng.uniform(0, 90), rng.uniform(0, 90), rng.uniform(0, 90)))
    text("TUT TUT", (0, 0.425, -0.713), (-1, 0, 0), (0, 1, 0), 0.085, "cream", 0.005)
    tube([(0, 0.225, -0.71), (0, 0.215, -0.78), (0, 0.25, -0.80)], 0.016, "chrome", 10)
    # Inside: levers, dials.
    for x, c in ((-0.13, "red"), (0.0, "yellow"), (0.13, "blue")):
        tube([(x, 0.40, -0.05), (x, 0.52, -0.075)], 0.008, "chrome", 8, smooth=False)
        ball((x, 0.53, -0.077), 0.018, c, 14)
    seat((0, 0.32, -0.27), 0.32, 0.18, "seat")
    join("body")
    # Six wheels, all straight ahead (no "front" in the names: they do not steer).
    for name, z, r in (("a", 0.36, 0.125), ("b", 0.05, 0.155), ("c", -0.30, 0.155)):
        for side, label in ((1, "left"), (-1, "right")):
            at = Vector((side * 0.30, r, z))
            d = Vector((side, 0, 0))
            lathe(at - d * 0.04, d, [(0, r * 0.7), (0, r * 1.06), (0.012, r * 1.06), (0.016, r), (0.06, r * 0.98), (0.064, r * 0.93), (0.064, r * 0.80), (0.03, r * 0.78), (0.03, 0.0)], "coral", 44, 30)
            lathe(at + d * 0.0245, d, [(0, r * 0.94), (0.003, r * 0.935), (0.003, r * 0.83), (0, r * 0.82)], "cream", 40, caps=False)
            for k in range(10):
                t = 2 * math.pi * k / 10
                tube([at + d * 0.008, at + d * 0.008 + Vector((0, math.cos(t), math.sin(t))) * r * 0.82], 0.0115, "cream", 8, smooth=False)
            lathe(at, d, [(0, r * 0.24), (0.034, r * 0.22), (0.042, r * 0.12), (0.044, 0.0)], "gold", 22)
            c = at + Vector((0, r * 0.5, 0))
            lathe(c, d, [(0, 0.024), (0.036, 0.022), (0.042, 0.012), (0.043, 0.0)], "chrome", 16)
            join("wheel-%s-%s" % (name, label), tuple(at))


# The Kart itself comes from build_kart.py. The flat go-kart of 23 Dec 2026 is kept as "gokart" and is
# only built when asked for (--only gokart): the big toys do not fit into its seat.
SPARE = {"gokart": kart}
VEHICLES = {"motorrad": motorrad, "oldtimer": oldtimer, "buggy": buggy, "feuerwehr": feuerwehr, "rakete": rakete, "badewanne": badewanne,
            "rennwagen": rennwagen, "krankenwagen": krankenwagen, "zug": zug}


def export(name, folder):
    """Writes the scene as <folder>/<name>.glb and says how big it got."""
    tris = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.data.calc_loop_triangles()
            tris += len(o.data.loop_triangles)
        o.select_set(True)
    path = os.path.join(os.path.abspath(folder), name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False)
    print("KART OK: %s, %d triangles, objects %s" % (name, tris, sorted(o.name for o in bpy.data.objects)))


def build_all(makers, only, folder):
    for name, make in makers.items():
        if only and only != name:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        MATS.clear()
        PARTS.clear()
        make()
        export(name, folder)


if __name__ == "__main__":  # build_rescue_toys.py borrows the helpers above
    build_all(SPARE if args.only in SPARE else VEHICLES, args.only, args.out)
