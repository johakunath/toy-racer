"""Shared kit for toy models built from simple shapes in Blender (town buildings, karts).

Parts are added one by one (box, prism, cyl, ball, tube, loft ...) and end up in one mesh with
bevels and clean normals. All colours sit in one small palette texture, so a whole building costs
only as many draw calls as it has kinds of surface (KINDS), however many colours it uses.
(Not vertex colours: Godot 4.7 imported them, but left them switched off on some materials.)

    from toy_kit import *
    begin(COLOURS, {"glass": "shiny"})
    box((0, 0, 1), (2, 2, 2), "red")
    obj = finish("house")
    export([obj], "house.glb")

`push(matrix)` / `pop()` move the frame that parts are placed in. Metres, Blender axes: Z up,
the front of a model faces -Y (glTF and Godot +Z).
"""
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

## Kind of surface -> (roughness, metallic, emission strength, alpha)
KINDS = {
    "matte": (.5, 0, 0, 1), "shiny": (.18, 0, 0, 1), "glow": (.5, 0, .35, 1), "rubber": (.85, 0, 0, 1),
    "gloss": (.3, 0, 0, 1), "metal": (.28, .45, 0, 1), "light": (.2, 0, .9, 1), "screen": (.08, 0, 0, .45),
    "clear": (.12, 0, 0, .20),
}
CTX = [Matrix.Identity(4)]
_S = {}


def begin(colours, kinds=None, default="matte"):
    """Start a model. `colours`: name -> hex. `kinds`: name -> kind of surface."""
    _S.update(colours=colours, names=list(colours), kinds=kinds or {}, default=default, bm=bmesh.new())
    CTX[:] = [Matrix.Identity(4)]


def push(m):
    CTX.append(CTX[-1] @ m)


def pop():
    CTX.pop()


def T(x, y, z):
    return Matrix.Translation((x, y, z))


def R(deg, axis):
    return Matrix.Rotation(math.radians(deg), 4, axis)


def linear(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [((x + .055) / 1.055) ** 2.4 if x > .04045 else x / 12.92 for x in c] + [1.0]


def colour_index(name):
    return _S["names"].index(name)


def add(bm, colour=None, m=None):
    """Move a finished part into the model. colour None: the faces carry colour_index() already."""
    bm.transform(CTX[-1] @ (m or Matrix.Identity(4)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)   # after the transform: some parts are mirrored
    if colour is not None:
        k = colour_index(colour)
        for f in bm.faces:
            f.material_index = k
    tmp = bpy.data.meshes.new("t")
    bm.to_mesh(tmp)
    _S["bm"].from_mesh(tmp)
    bpy.data.meshes.remove(tmp)
    bm.free()


def soften(bm, w, seg=2, angle=30):
    if w > 0:
        edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(angle)]
        bmesh.ops.bevel(bm, geom=edges, offset=w, segments=seg, affect="EDGES", profile=.5, clamp_overlap=True)


def box(c, s, colour, bevel=.06, m=None, seg=0):
    seg = seg or (2 if bevel > .09 else 1)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bm.transform(Matrix.Diagonal((*s, 1)))
    soften(bm, bevel, seg)
    add(bm, colour, T(*c) @ (m or Matrix.Identity(4)))


def prism(pts, depth, colour, bevel=0.0, m=None, seg=2):
    """Outline in (x, z), extruded along y, centred."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, -depth / 2, z)) for x, z in pts])
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)], vec=(0, depth, 0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    soften(bm, bevel, seg)
    add(bm, colour, m)


def cyl(c, r, h, colour, r2=None, n=16, bevel=0.0, m=None, seg=2):
    """A cylinder or cone along z (r at the bottom, r2 at the top)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=h)
    soften(bm, bevel, seg, 50)
    add(bm, colour, T(*c) @ (m or Matrix.Identity(4)))


def ball(c, s, colour, m=None, u=12, v=8):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1.0)
    add(bm, colour, T(*c) @ (m or Matrix.Identity(4)) @ Matrix.Diagonal((*s, 1)))


def spline(pts, n):
    """A smooth line through the points, n steps between two of them."""
    out = []
    for i in range(len(pts) - 1):
        p = [Vector(pts[max(0, min(len(pts) - 1, i + k))]) for k in (-1, 0, 1, 2)]
        for j in range(n):
            t = j / n
            out.append(.5 * ((2 * p[1]) + (p[2] - p[0]) * t + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * t * t
                             + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * t ** 3))
    return out + [Vector(pts[-1])]


def tube(path, radius, colour, n=10, m=None, up=(0, 1, 0), closed=False, colour_at=None):
    """A round bar along a path; radius: a number or radius(t), t 0..1. `up`: any direction the
    path never runs along. colour_at(t): a colour name per ring."""
    path = [Vector(p) for p in path]
    rad = radius if callable(radius) else (lambda t: radius)
    bm, rings, up, last = bmesh.new(), [], Vector(up), len(path) - 1
    for i, p in enumerate(path):
        a, b = (path[(i + 1) % len(path)], path[i - 1]) if closed else (path[min(i + 1, last)], path[max(i - 1, 0)])
        d = (a - b).normalized()
        s = up.cross(d).normalized()
        q = d.cross(s)
        r = rad(i / last)
        rings.append([bm.verts.new(p + (s * math.cos(w) + q * math.sin(w)) * r) for w in (math.tau * k / n for k in range(n))])
    pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
    for i, (r0, r1) in enumerate(pairs):
        k0 = colour_index(colour_at(i / len(pairs)) if colour_at else colour)
        for k in range(n):
            bm.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k])).material_index = k0
    if not closed:
        for ring, c in ((rings[0], 0.0), (rings[-1], .999)):
            bm.faces.new(ring).material_index = colour_index(colour_at(c) if colour_at else colour)
    add(bm, None, m)


def lathe(profile, colour_at, n=32, m=None):
    """Turns a closed outline [(distance from the axis, along the axis)] about the x axis.
    colour_at(k): colour name of the band between outline points k and k + 1."""
    bm = bmesh.new()
    rings = [[bm.verts.new((x, r * math.cos(math.tau * j / n), r * math.sin(math.tau * j / n))) for r, x in profile] for j in range(n)]
    for j in range(n):
        for k in range(len(profile)):
            a, b = rings[j], rings[(j + 1) % n]
            q = (k + 1) % len(profile)
            bm.faces.new((a[k], a[q], b[q], b[k])).material_index = colour_index(colour_at(k))
    add(bm, None, m)


def finish(name, sharp=48.0, origin=(0, 0, 0)):
    """Close the model: one object, smooth with sharp corners kept, the origin moved to `origin`."""
    bm, names = _S["bm"], _S["names"]
    bm.transform(T(*(-Vector(origin))))
    bm.normal_update()
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(sharp)
    kind_of = {c: _S["kinds"].get(c, _S["default"]) for c in names}
    used = {names[f.material_index] for f in bm.faces}
    kinds = [k for k in KINDS if k in {kind_of[c] for c in used}]
    me = bpy.data.meshes.new(name)
    for k in kinds:
        me.materials.append(_material(k))
    bm.to_mesh(me)
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        # Every corner of a face at the same spot of the palette: no blur and no bleeding.
        cell = ((p.material_index + .5) / len(names), .5)
        for li in p.loop_indices:
            uv.data[li].uv = cell
        p.material_index = kinds.index(kind_of[names[p.material_index]])
    obj = bpy.data.objects.new(name, me)
    obj.location = origin
    bpy.context.scene.collection.objects.link(obj)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    mod = obj.modifiers.new("wn", "WEIGHTED_NORMAL")
    mod.keep_sharp = True
    bpy.ops.object.modifier_apply(modifier="wn")
    bm.free()
    _S["bm"] = bmesh.new()
    print("PART %-18s tris=%d surfaces=%d size=%s" % (name, sum(len(p.vertices) - 2 for p in me.polygons), len(kinds), [round(x, 2) for x in obj.dimensions]))
    return obj


def _palette():
    img = bpy.data.images.get("palette")
    if img is None:
        row = []
        for h in _S["colours"].values():
            row += [int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, 1.0] * 8
        img = bpy.data.images.new("palette", len(_S["colours"]) * 8, 8)
        img.pixels = row * 8
        img.pack()
    return img


def _material(kind):
    mat = bpy.data.materials.get("toy_" + kind)
    if mat:
        return mat
    rough, metal, glow, alpha = KINDS[kind]
    mat = bpy.data.materials.new("toy_" + kind)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    b = nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Alpha"].default_value = alpha
    if alpha < 1:
        mat.surface_render_method = "BLENDED"
    if glow:
        b.inputs["Emission Color"].default_value = linear("ffc95a" if kind == "glow" else "fff0c0")
        b.inputs["Emission Strength"].default_value = glow
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = _palette()
    links.new(tex.outputs["Color"], b.inputs["Base Color"])
    return mat


def export(objects, path):
    for o in bpy.data.objects:
        o.select_set(o in objects)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_animations=False)
