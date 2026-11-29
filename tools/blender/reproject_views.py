"""Repaint part of a Pixal3D model's texture from its four drawings (a doubled nose, extra eyes, teeth
in the wrong place), and optionally lift dark textures.

    blender -b --python tools/blender/reproject_views.py -- --in assets/models/toys/robbe.glb
        --out assets/models/toys/robbe.glb --views art/toys/turnaround --id robbe
        --box 0,1,0,0.5,0.6,1 [--feather 0.15] [--use front,left,right] [--image front=<png>]
        [--lift 0.8] [--sat 1.1] [--only-lift]

Pixal3D blends the four views into one texture and sometimes paints a feature twice: the nose from
the front view and again where the side view put it. This paints the texels inside --box again,
each from the ONE drawing that looks at it most squarely (weights cos^6), and only where that
drawing really sees the surface (a ray toward the camera hits nothing). The drawings are fitted to
the model by their outlines, like the Pixal3D input.

--box x0,x1,y0,y1,z0,z1 in shares of the model's box: x from its right (-X) to its left (+X), y from
its front (the nose, -Y) to its back, z from the bottom to the top. The edge blends over --feather.
--mode erase-hue paints texels of --hue over the same way (red teeth tips, a yellow knob).
--mode erase-dark | erase-light paints dark dots (an extra pair of eyes) or white specks (teeth outside the
mouth) inside the box over with the box's usual colour; --mode recolor turns --hue texels into --color
(a pink nose brown).
--mode shrink --scale F makes the part inside the box smaller (a head), toward the middle of the box's
back face (where it joins the body), fading over the feather so nothing tears.
--image view=<png> uses another picture for a view (an edited drawing: a brown nose).
--lift G brightens the whole texture (value ** G, G < 1 lifts darks more than lights) and --sat
scales its saturation. Pixal3D textures come out darker than the drawings.
"""
import argparse
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument("--in", dest="src", required=True)
ap.add_argument("--out", required=True)
ap.add_argument("--views", default="art/toys/turnaround")
ap.add_argument("--id", default="")
ap.add_argument("--box", default="")
ap.add_argument("--feather", type=float, default=0.15)
ap.add_argument("--use", default="front,left,right")
ap.add_argument("--image", action="append", default=[], help="view=<png>: another picture for that view")
ap.add_argument("--lift", type=float, default=1.0)
ap.add_argument("--sat", type=float, default=1.0)
ap.add_argument("--keep-tone", action="store_true",
                help="project: match the patch's brightness and colour strength to the texture it covers")
ap.add_argument("--mode", default="project", choices=["project", "erase-dark", "erase-light", "erase-hue", "recolor", "shrink"],
                help="project: paint from the drawings; erase-dark / erase-light: paint dark dots or light "
                     "teeth inside the box over with the box's usual colour; recolor: --hue texels to --color")
ap.add_argument("--dark", type=float, default=0.6, help="erase-dark: texels below this share of the usual brightness")
ap.add_argument("--smooth", type=int, default=0,
                help="also smooth the shape inside the box this many rounds (a raised extra nose or eye)")
ap.add_argument("--scale", type=float, default=0.85, help="shrink: size of the part inside the box")
ap.add_argument("--pivot", default="back", choices=["back", "bottom"],
                help="shrink toward the box's back face (a head on its neck) or its bottom (a knob)")
ap.add_argument("--light", type=float, default=0.2, help="erase-light: texels this much above the usual brightness")
ap.add_argument("--usual-hue", default="", help="erase modes: take the fill colour only from texels of this hue "
                                               "range (h0,h1), e.g. the belly's lime on a dino's throat")
ap.add_argument("--hue", default="340,28", help="recolor: hue range in degrees (wraps), saturation over 0.12")
ap.add_argument("--color", default="4a2c1c", help="recolor: the new colour (hex), shading kept")
args = ap.parse_args(argv)

# Camera direction (from the camera toward the toy) and the screen's right for each view; up is +Z.
# The toy faces -Y; its own left is +X ("left" shows that side, nose pointing left in the picture).
VIEWS = {
    "front": (Vector((0, 1, 0)), Vector((1, 0, 0))),
    "left": (Vector((-1, 0, 0)), Vector((0, 1, 0))),
    "right": (Vector((1, 0, 0)), Vector((0, -1, 0))),
    "back": (Vector((0, -1, 0)), Vector((-1, 0, 0))),
}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.src))
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
me = obj.data
mw = obj.matrix_world
verts = np.array([tuple(mw @ v.co) for v in me.vertices])
lo, hi = verts.min(0), verts.max(0)
mat = obj.material_slots[0].material
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
img = bsdf.inputs["Base Color"].links[0].from_node.image
W_, H_ = img.size
tex = np.array(img.pixels[:], dtype=np.float32).reshape(H_, W_, 4)


def load_view(view):
    """The drawing for a view, cut to its toy box, plus the model's box seen from that view."""
    custom = dict(s.split("=", 1) for s in args.image)
    path = custom.get(view, os.path.join(args.views, "%s-%s.png" % (args.id, view)))
    im = bpy.data.images.load(os.path.abspath(path))
    w, h = im.size
    d = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]   # rows from the top
    ys, xs = np.where(d[..., 3] > 0.1)
    _, right = VIEWS[view]
    sx = verts @ np.array(right)
    return {"d": d, "box": (xs.min(), xs.max(), ys.min(), ys.max()), "sx": (sx.min(), sx.max()),
            "dir": VIEWS[view][0], "right": np.array(right)}


def sample(v, p):
    """Drawing colour (RGBA) where the points p (N x 3) appear in view v."""
    d, (bx0, bx1, by0, by1) = v["d"], v["box"]
    nx = (p @ v["right"] - v["sx"][0]) / (v["sx"][1] - v["sx"][0])
    ny = (hi[2] - p[:, 2]) / (hi[2] - lo[2])
    px = np.clip((bx0 + nx * (bx1 - bx0)).astype(int), 0, d.shape[1] - 1)
    py = np.clip((by0 + ny * (by1 - by0)).astype(int), 0, d.shape[0] - 1)
    return d[py, px]


def hsv(rgb):
    mx, mn = rgb.max(-1), rgb.min(-1)
    dl = mx - mn
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / np.maximum(dl, 1e-6)) % 6,
                 np.where(mx == g, (b - r) / np.maximum(dl, 1e-6) + 2, (r - g) / np.maximum(dl, 1e-6) + 4)) * 60
    return h, np.where(mx > 1e-6, dl / np.maximum(mx, 1e-6), 0), mx


if args.box:
    box = [float(x) for x in args.box.split(",")]
    project = args.mode == "project"
    texels = args.mode not in ("shrink",)
    views = {name: load_view(name) for name in args.use.split(",")} if project else {}
    painted_parts = []   # (ix, iy, colour, mask) painted from the drawings
    picked = []          # (ix, iy, mask) of the texels in the box, for the other modes
    bvh = BVHTree.FromObject(obj, bpy.context.evaluated_depsgraph_get())
    # Box in model units, x from -X to +X, y from the front (-Y), z from the bottom.
    span = hi - lo
    bmin = np.array([lo[0] + box[0] * span[0], lo[1] + box[2] * span[1], lo[2] + box[4] * span[2]])
    bmax = np.array([lo[0] + box[1] * span[0], lo[1] + box[3] * span[1], lo[2] + box[5] * span[2]])
    feather = np.maximum((bmax - bmin) * args.feather, 1e-4)
    uv = me.uv_layers.active.data
    me.calc_loop_triangles()
    painted = 0
    for tri in (me.loop_triangles if texels else []):
        p3 = verts[list(tri.vertices)]
        if (p3.max(0) < bmin - feather).any() or (p3.min(0) > bmax + feather).any():
            continue
        n = mw.to_3x3() @ Vector(tri.normal)
        facing = {k: max(0.0, -n.dot(v["dir"])) for k, v in views.items()}
        if project and max(facing.values()) < 0.2:
            continue
        t = np.array([tuple(uv[i].uv) for i in tri.loops]) * [W_, H_]
        x0, x1 = int(np.floor(t[:, 0].min())) - 1, int(np.ceil(t[:, 0].max())) + 1
        y0, y1 = int(np.floor(t[:, 1].min())) - 1, int(np.ceil(t[:, 1].max())) + 1
        gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, W_)), np.arange(max(y0, 0), min(y1, H_)))
        if gx.size == 0:
            continue
        px, py = gx.ravel() + 0.5, gy.ravel() + 0.5
        (ax, ay), (bx, by), (cx, cy) = t
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-9:
            continue
        l1 = ((by - cy) * (px - cx) + (cx - bx) * (py - cy)) / den
        l2 = ((cy - ay) * (px - cx) + (ax - cx) * (py - cy)) / den
        l3 = 1 - l1 - l2
        inside = (l1 > -0.08) & (l2 > -0.08) & (l3 > -0.08)
        if not inside.any():
            continue
        lam = np.stack([l1[inside], l2[inside], l3[inside]], 1)
        pts = lam @ p3
        # Soft box: 1 inside, falling to 0 over the feather outside.
        out = np.maximum(np.maximum(bmin - pts, pts - bmax), 0) / feather
        m = np.clip(1.0 - out.max(1), 0.0, 1.0)
        keep = m > 0
        if not keep.any():
            continue
        pts, m = pts[keep], m[keep]
        ix, iy = gx.ravel()[inside][keep], gy.ravel()[inside][keep]
        if not project:
            picked.append((ix, iy, m))
            continue
        acc = np.zeros((len(pts), 3), np.float32)
        wsum = np.zeros(len(pts), np.float32)
        for k, v in views.items():
            if facing[k] < 0.2:
                continue
            col = sample(v, pts)
            seen = np.ones(len(pts), bool)
            to_cam = -v["dir"]
            for j, p in enumerate(pts):
                hit = bvh.ray_cast(Vector(p) + to_cam * 0.002, to_cam)
                seen[j] = hit[0] is None
            w = (facing[k] ** 6) * col[:, 3] * seen
            acc += col[:, :3] * w[:, None]
            wsum += w
        good = wsum > 1e-4
        if not good.any():
            continue
        col = acc[good] / wsum[good, None]
        mm = (m[good] * np.clip(wsum[good] / 0.05, 0, 1))[:, None]
        painted_parts.append((ix[good], iy[good], col, mm))
        painted += int(good.sum())
    if project and painted_parts:
        ix = np.concatenate([p[0] for p in painted_parts])
        iy = np.concatenate([p[1] for p in painted_parts])
        col = np.concatenate([p[2] for p in painted_parts])
        mm = np.concatenate([p[3] for p in painted_parts])
        if args.keep_tone:
            # The drawings are lighter or darker than the model's texture: give the patch the
            # brightness and colour strength the texture had there (hue untouched), so no edge shows.
            _, s0, v0 = hsv(tex[iy, ix, :3])
            _, s1, v1 = hsv(col)
            kv = np.mean(v0) / max(np.mean(v1), 1e-3)
            ks = np.mean(s0) / max(np.mean(s1), 1e-3)
            grey = col.max(-1, keepdims=True)
            col = np.clip((grey + (col - grey) * ks) * kv, 0, 1)
            print("REPROJECT TONE: brightness x%.2f, colour strength x%.2f" % (kv, ks))
        tex[iy, ix, :3] = tex[iy, ix, :3] * (1 - mm) + col * mm
        print("REPROJECT: %d texels painted from %s" % (painted, ",".join(views)))
    if not project and texels:
        ix = np.concatenate([p[0] for p in picked])
        iy = np.concatenate([p[1] for p in picked])
        m = np.concatenate([p[2] for p in picked])
        # A texel may lie in two triangles: keep its strongest mask.
        key = iy * W_ + ix
        order = np.lexsort((-m, key))
        first = np.ones(len(order), bool)
        first[1:] = key[order][1:] != key[order][:-1]
        ix, iy, m = ix[order][first], iy[order][first], m[order][first]
        rgb = tex[iy, ix, :3]
        h, sat, val = hsv(rgb)
        if args.mode == "recolor":
            h0, h1 = (float(x) for x in args.hue.split(","))
            hit = ((h >= h0) | (h <= h1)) if h0 > h1 else ((h >= h0) & (h <= h1))
            hit &= sat > 0.12
            target = np.array([int(args.color[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
            shade = val[hit] / max(np.median(val[hit]), 1e-3) if hit.any() else val[hit]
            new = np.clip(target[None, :] * shade[:, None], 0, 1)
        else:
            med_v = np.median(val)
            if args.mode == "erase-hue":
                h0, h1 = (float(x) for x in args.hue.split(","))
                hit = (((h >= h0) | (h <= h1)) if h0 > h1 else ((h >= h0) & (h <= h1))) & (sat > 0.2)
            elif args.mode == "erase-dark":
                hit = val < args.dark * med_v
            else:
                hit = (val > med_v + args.light) & (sat < 0.35)
            # Grow the specks a little: their soft rims are part of them.
            grid = np.zeros((H_, W_), bool)
            grid[iy[hit], ix[hit]] = True
            grown = grid.copy()
            for dy in (-2, -1, 0, 1, 2):
                for dx in (-2, -1, 0, 1, 2):
                    grown |= np.roll(np.roll(grid, dy, 0), dx, 1)
            hit = grown[iy, ix]
            pool = ~hit
            if args.usual_hue:
                u0, u1 = (float(x) for x in args.usual_hue.split(","))
                pool &= (((h >= u0) | (h <= u1)) if u0 > u1 else ((h >= u0) & (h <= u1))) & (sat > 0.2)
            usual = np.median(rgb[pool], 0) if pool.any() else rgb.mean(0)
            # Keep the fabric's light and shade: the usual colour at the texel's own brightness nearby.
            new = np.repeat(usual[None, :], hit.sum(), 0)
        mm = m[hit][:, None]
        tex[iy[hit], ix[hit], :3] = tex[iy[hit], ix[hit], :3] * (1 - mm) + new * mm
        print("REPROJECT %s: %d of %d texels changed" % (args.mode, int(hit.sum()), len(m)))

if args.lift != 1.0 or args.sat != 1.0:
    rgb = np.clip(tex[..., :3], 0, 1)
    mx = rgb.max(-1, keepdims=True)
    grey = rgb.mean(-1, keepdims=True)
    rgb = grey + (rgb - grey) * args.sat                       # saturation around the grey
    rgb = np.clip(rgb, 0, 1)
    mx2 = np.maximum(rgb.max(-1, keepdims=True), 1e-6)
    rgb = rgb * (mx2 ** args.lift) / mx2                        # lift the value, keep the hue
    tex[..., :3] = np.clip(rgb, 0, 1)
    print("REPROJECT LIFT: value ** %.2f, saturation x%.2f" % (args.lift, args.sat))

def fill_gutters(rounds=6):
    """Texels outside every UV triangle take their neighbours' colour, so seams show no old lines."""
    cover = np.zeros((H_, W_), bool)
    uvl = me.uv_layers.active.data
    me.calc_loop_triangles()
    for tri in me.loop_triangles:
        t = np.array([tuple(uvl[i].uv) for i in tri.loops]) * [W_, H_]
        x0, x1 = max(int(t[:, 0].min()), 0), min(int(t[:, 0].max()) + 2, W_)
        y0, y1 = max(int(t[:, 1].min()), 0), min(int(t[:, 1].max()) + 2, H_)
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        (ax, ay), (bx, by), (cx, cy) = t
        den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-12:
            continue
        l1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
        l2 = ((cy - ay) * (gx - cx) + (ax - cx) * (gy - cy)) / den
        inside = (l1 >= -0.02) & (l2 >= -0.02) & (1 - l1 - l2 >= -0.02)
        cover[y0:y1, x0:x1] |= inside
    known = cover.copy()
    for _ in range(rounds):
        acc = np.zeros((H_, W_, 3), np.float32)
        cnt = np.zeros((H_, W_), np.float32)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            k = np.roll(np.roll(known, dy, 0), dx, 1)
            acc += np.roll(np.roll(tex[..., :3], dy, 0), dx, 1) * k[..., None]
            cnt += k
        grow = (~known) & (cnt > 0)
        tex[grow, :3] = acc[grow] / cnt[grow, None]
        known |= grow


if args.box and args.mode == "shrink":
    near = verts[(np.abs(verts[:, 1] - bmax[1]) < 0.03 * span[1]) & (verts[:, 2] >= bmin[2]) & (verts[:, 2] <= bmax[2])]
    pivot = np.array([(bmin[0] + bmax[0]) / 2, bmax[1], near[:, 2].mean() if len(near) else (bmin[2] + bmax[2]) / 2])
    if args.pivot == "bottom":
        pivot = np.array([(bmin[0] + bmax[0]) / 2, (bmin[1] + bmax[1]) / 2, bmin[2]])
    inv = mw.inverted()
    for v in me.vertices:
        p = np.array(tuple(mw @ v.co))
        out = np.maximum(np.maximum(bmin - p, p - bmax), 0) / feather
        w = float(np.clip(1.0 - out.max(), 0.0, 1.0))
        if w > 0:
            q = pivot + (p - pivot) * (1.0 + (args.scale - 1.0) * w)
            v.co = inv @ Vector(tuple(q))
    me.update()
    print("REPROJECT SHRINK: part x%.2f toward %s" % (args.scale, np.round(pivot, 3)))

if args.box and args.smooth > 0:
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    inv = mw.inverted()
    bm.verts.ensure_lookup_table()
    w = []
    for v in bm.verts:
        p = np.array(tuple(mw @ v.co))
        out = np.maximum(np.maximum(bmin - p, p - bmax), 0) / feather
        w.append(float(np.clip(1.0 - out.max(), 0.0, 1.0)))
    # Vertices split at UV seams sit on the same spot: move them as one, or the mesh tears open.
    key = {}
    for v in bm.verts:
        key.setdefault(tuple(round(c, 6) for c in v.co), []).append(v)
    groups = list(key.values())
    gid = {v: g for g, vs in enumerate(groups) for v in vs}
    nbrs = [set() for _ in groups]
    for g, vs in enumerate(groups):
        for v in vs:
            for e in v.link_edges:
                o = gid[e.other_vert(v)]
                if o != g:
                    nbrs[g].add(o)
    gw = [max(w[v.index] for v in vs) for vs in groups]
    pos = [vs[0].co.copy() for vs in groups]
    for _ in range(args.smooth):
        new = list(pos)
        for g in range(len(groups)):
            if gw[g] > 0 and nbrs[g]:
                avg = sum((pos[o] for o in nbrs[g]), pos[g] * 0) / len(nbrs[g])
                new[g] = pos[g].lerp(avg, 0.5 * gw[g])
        pos = new
    for g, vs in enumerate(groups):
        for v in vs:
            v.co = pos[g]
    bm.to_mesh(me)
    bm.free()
    me.update()
    print("REPROJECT SMOOTH: %d rounds on %d vertices" % (args.smooth, sum(1 for x in w if x > 0)))

if args.box:
    fill_gutters()

img.pixels[:] = tex.ravel()
img.update()
img.pack()
bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.out), export_format="GLB", export_yup=True,
                          export_apply=True, export_animations=False)
print("REPROJECT OK:", os.path.abspath(args.out))
