"""Cut the built-in driver helmet out of Kenney's racing car (race.glb), so our toy driver sits
in the cockpit without clipping into it. The helmet is not a node of its own: it is a few loose
parts of the "body" mesh (a white half-round shell, its top and a red stripe on top). Every loose
part that lies completely inside HELMET_BOX goes; the rest of the car (cockpit, fin, wings,
wheels) stays. The original file is kept; the result is written next to it.

    blender -b --python tools/blender/remove_helmet.py -- \
        --in assets/kenney_car_kit/race.glb --out assets/kenney_car_kit/race-open.glb

Prints how many loose parts and vertices were removed (17 parts, 81 vertices on 1 Dec 2026).
"""
import argparse
import os
import sys

import bmesh
import bpy
from mathutils import Vector

# Blender space of the imported model (Z up, the car's nose towards -Y), metres.
HELMET_BOX = (Vector((-0.26, -0.11, 0.38)), Vector((0.26, 0.21, 0.64)))
# Loose parts lower than this are the cockpit rim, not the helmet (it sits on top of the rim).
MIN_TOP = 0.52
# Where the fin's front ends once the helmet is gone (Blender Y range).
FIN_FRONT_Y = (0.09, 0.21)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--in", dest="src", required=True)
ap.add_argument("--out", required=True)
args = ap.parse_args(argv)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.src))
body = bpy.data.objects["body"]
bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()


def inside(co: Vector) -> bool:
    lo, hi = HELMET_BOX
    return all(lo[i] <= co[i] <= hi[i] for i in range(3))


seen: set[int] = set()
doomed = []
parts = 0
for v in bm.verts:
    if v.index in seen:
        continue
    island = []
    stack = [v]
    seen.add(v.index)
    while stack:
        x = stack.pop()
        island.append(x)
        for e in x.link_edges:
            o = e.other_vert(x)
            if o.index not in seen:
                seen.add(o.index)
                stack.append(o)
    if all(inside(x.co) for x in island) and max(x.co.z for x in island) >= MIN_TOP:
        doomed.extend(island)
        parts += 1

bmesh.ops.delete(bm, geom=doomed, context="VERTS")

# The red fin behind the helmet ran over its top; cut there, its front is open. Kenney meshes
# keep every face apart (no shared vertices), so there is no hole to fill: build the front face
# from the fin's corner points at the cut and give it the fin's own palette colour (UV).
import math

corners = {}
fin_uv = None
uv_layer = bm.loops.layers.uv.active
for f in bm.faces:
    for loop in f.loops:
        co = loop.vert.co
        if abs(co.x) <= 0.08 and FIN_FRONT_Y[0] <= co.y <= FIN_FRONT_Y[1] and co.z >= 0.36:
            corners[(round(co.x, 3), round(co.z, 3))] = co.y
            if fin_uv is None and uv_layer is not None:
                fin_uv = loop[uv_layer].uv.copy()
filled = 0
if len(corners) >= 3:
    cx = sum(k[0] for k in corners) / len(corners)
    cz = sum(k[1] for k in corners) / len(corners)
    ring = sorted(corners, key=lambda k: math.atan2(k[1] - cz, k[0] - cx))
    y = min(corners.values())
    verts = [bm.verts.new((k[0], y, k[1])) for k in ring]
    face = bm.faces.new(verts)
    face.normal_update()
    if face.normal.y > 0.0:  # must look forward (-Y), out of the fin
        face.normal_flip()
    if uv_layer is not None and fin_uv is not None:
        for loop in face.loops:
            loop[uv_layer].uv = fin_uv
    face.material_index = 0
    filled = 1
print(f"HELMET closed the fin front with {filled} face ({len(corners)} corners)")
bm.to_mesh(body.data)
bm.free()
print(f"HELMET removed {parts} loose parts, {len(doomed)} vertices")

bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.out), export_format="GLB", export_yup=True)
print("HELMET wrote", args.out)
