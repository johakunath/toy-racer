"""Koba as a driver: the same model, sitting so that he fits into a kart's cockpit.

    blender -b --python tools/blender/seat_koba.py -- [--sheet <png prefix>]

assets/models/toys/loewe.glb (lying on the floor, tail stretched out behind) becomes
assets/models/toys/loewe_fahrer.glb: the tail curls up along his back, where the chase camera
sees it, and the hind legs are tucked in. Blender axes: he faces -Y.
"""
import argparse
import math
import os
import sys

import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOYS = os.path.join(ROOT, "assets/models/toys")
TAIL_Y, TAIL_X, TAIL_Z = .10, .060, .050      # where the tail starts to bend, its middle line
BEND, RADIUS = math.radians(116), .062
LEG_X, LEG_TUCK, LEG_Z = .14, .45, .30        # beyond LEG_X the hind legs move in, below LEG_Z

ap = argparse.ArgumentParser()
ap.add_argument("--out", default=os.path.join(TOYS, "loewe_fahrer.glb"))
args = ap.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(TOYS, "loewe.glb"))
obj = next(o for o in bpy.data.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = obj.data
if me.has_custom_normals:
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
# glTF splits the mesh along its texture seams: weld it, or it would shade in facets.
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=.0001)
bpy.ops.mesh.mark_sharp(clear=True)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.shade_smooth()
for v in me.vertices:
    x, y, z = v.co
    if y > .17 or (y > TAIL_Y and abs(x - TAIL_X) < .085 and z < .15):
        s, up = y - TAIL_Y, z - TAIL_Z
        a = min(s / RADIUS, BEND)
        rest = max(0.0, s - BEND * RADIUS)
        y = TAIL_Y + RADIUS * math.sin(a) + rest * math.cos(a) - up * math.sin(a)
        z = TAIL_Z + RADIUS * (1 - math.cos(a)) + rest * math.sin(a) + up * math.cos(a)
    elif abs(x) > LEG_X and z < LEG_Z:
        k = min(1.0, (LEG_Z - z) / .10)       # fades out toward the hips
        x = math.copysign(LEG_X + (abs(x) - LEG_X) * (1 - (1 - LEG_TUCK) * k), x)
    v.co = (x, y, z)
me.update()
bpy.ops.export_scene.gltf(filepath=args.out, export_format="GLB", use_selection=True, export_yup=True, export_animations=False)
print("KOBA written", args.out)
