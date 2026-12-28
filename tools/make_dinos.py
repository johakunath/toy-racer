"""The big toy dinosaurs of the track Dino-Vulkan, built from soft shapes that melt together.

    tools\\.venv\\Scripts\\python.exe tools\\make_dinos.py [--only trex]

Writes assets/models/dinos/<name>.glb. No drawing or photo is used. Needs numpy and
scikit-image and Pillow (in tools/requirements.txt), and three more:
    uv pip install --python tools/.venv/Scripts/python.exe trimesh fast-simplification xatlas

A dinosaur is a list of parts; every part that moves in the game (DinoLife) is a node of its own
with its origin in the joint. Metres, feet at y = 0, looking along +Z. The colours are painted into
one picture per dinosaur: every pixel asks the paint what colour its place on the body has.
"""
import argparse
import os

import fast_simplification
import numpy as np
import trimesh
import xatlas
from PIL import Image
from skimage import measure

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "models", "dinos")


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255.0


def v(*a):
    return np.array(a, float)


WHITE, BLACK = rgb("fffdf6"), rgb("17181f")


class Part:
    """Soft shapes melted together. Every shape has a colour; colours blend where shapes meet."""

    def __init__(self, name, pivot=(0, 0, 0), res=90, tris=5000, parent=None):
        self.name, self.pivot, self.res, self.tris, self.parent = name, v(*pivot), res, tris, parent
        self.shapes, self.cuts, self.paint, self.extra = [], [], [], []

    def cone(self, a, b, ra, rb, color, k=0.5):
        a, b = v(*a), v(*b)
        r = max(ra, rb)
        lo, hi = np.minimum(a, b) - r, np.maximum(a, b) + r

        def f(p):
            ab = b - a
            t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
            return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
        self.shapes.append((f, rgb(color), k, lo, hi))
        return self

    def tube(self, points, radii, color, k=0.5, steps=5):
        """A bent, tapering body part: a smooth line through `points`."""
        pts, r = smooth(points, radii, steps)
        for i in range(len(pts) - 1):
            self.cone(pts[i], pts[i + 1], r[i], r[i + 1], color, k)
        return self

    def ball(self, at, radii, color, k=0.5, turn=None):
        at = v(*at)
        rr = v(*radii) if np.ndim(radii) else v(radii, radii, radii)
        m = np.eye(3) if turn is None else rotation(*turn)
        reach = rr.max()

        def f(p):
            q = (p - at) @ m
            k0 = np.linalg.norm(q / rr, axis=-1)
            k1 = np.linalg.norm(q / (rr * rr), axis=-1)
            return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
        self.shapes.append((f, rgb(color), k, at - reach, at + reach))
        return self

    def cut(self, at, radii, color, k=0.15, turn=None):
        """Takes an egg shape away (a mouth, nostrils); the hole gets `color`."""
        n = len(self.shapes)
        self.ball(at, radii, color, k, turn)
        self.cuts.append(self.shapes.pop(n))
        return self

    def eye(self, at, r, look, lid=None):
        """A big friendly eye: white ball, black pupil with a light in it, and a lid."""
        at, look = v(*at), v(*look) / np.linalg.norm(look)
        up = v(0, 1, 0) - look * look[1]
        up /= np.linalg.norm(up)
        side = np.cross(up, look)

        def paint(p):
            n = (p - at) / r
            inside = lambda c, size: np.clip((size - np.linalg.norm(n - c / np.linalg.norm(c), axis=1)) / 0.03 + 0.5, 0, 1)[:, None]
            cols = np.tile(WHITE, (len(p), 1))
            for c, size, color in ((look, 0.78, rgb("4a2f22")), (look, 0.66, BLACK), (look + up * 0.36 + side * 0.2, 0.24, WHITE), (look - up * 0.3 - side * 0.22, 0.12, WHITE)):
                w = inside(c, size)
                cols = cols * (1 - w) + color * w
            return cols
        a, b, c, _ = sphere(at, r, WHITE, detail=3)
        self.extra.append((a, b, c, paint))
        if lid is not None:
            self.extra.append(sphere(at + v(0, 1, 0) * r * 0.3 - look * r * 0.22, r * 1.03, rgb(lid)))
        return self

    def spike(self, base, tip, r, color, sides=10, bend=(0, 0, 0)):
        """A horn, claw or tooth."""
        base, tip, bend = v(*base), v(*tip), v(*bend)
        rings, verts, faces = 7, [], []
        axis = (tip - base) / np.linalg.norm(tip - base)
        a = np.cross(axis, v(0.3, 0.9, 0.2))
        a /= np.linalg.norm(a)
        b = np.cross(axis, a)
        for i in range(rings):
            u = i / (rings - 1)
            c = base + (tip - base) * u + bend * 4 * u * (1 - u)
            w = r * (1 - u) ** 0.75 if i < rings - 1 else r * 0.1
            verts += [c + w * (a * np.cos(q) + b * np.sin(q)) for q in np.arange(sides) * 2 * np.pi / sides]
        verts.append(tip + axis * r * 0.12)
        for i in range(rings - 1):
            for s in range(sides):
                p, q = i * sides + s, i * sides + (s + 1) % sides
                faces += [(p, q, q + sides), (p, q + sides, p + sides)]
        top = (rings - 1) * sides
        faces += [(top + s, top + (s + 1) % sides, len(verts) - 1) for s in range(sides)]
        m = trimesh.Trimesh(np.array(verts), np.array(faces), process=False)
        m.fix_normals()
        self.extra.append((m.vertices.copy(), m.faces.copy(), m.vertex_normals.copy(), np.tile(rgb(color), (len(verts), 1))))
        return self

    def plate(self, points, thick, color, edge=None):
        """A flat rounded plate (stegosaurus), given as an outline of 3D points round its middle."""
        pts = np.array(points, float)
        mid = pts.mean(0)
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        n /= np.linalg.norm(n)
        verts, faces, norms, cols = [], [], [], []
        c0, c1 = rgb(color), rgb(edge or color)
        for s in (1, -1):
            o = len(verts)
            rows = [(0.0, 1.0), (0.55, 0.9), (0.82, 0.6), (1.0, 0.0)]
            for w, h in rows:
                for p in pts:
                    q = mid + (p - mid) * w
                    verts.append(q + n * s * thick * h)
                    d = (p - mid) / np.linalg.norm(p - mid)
                    nn = n * s * (1.0 - w * 0.75) + d * w * w
                    norms.append(nn / np.linalg.norm(nn))
                    cols.append(c0 if w < 0.8 else c1)
            m = len(pts)
            for r in range(3):
                for i in range(m):
                    a, b = o + r * m + i, o + r * m + (i + 1) % m
                    quad = [(a, b, b + m), (a, b + m, a + m)]
                    faces += quad if s > 0 else [f[::-1] for f in quad]
        verts, faces = np.array(verts), np.array(faces)
        # Outlines may run either way round: turn the faces along their normals.
        f = faces[len(faces) // 4]
        if np.cross(verts[f[1]] - verts[f[0]], verts[f[2]] - verts[f[0]]) @ np.array(norms)[f[0]] < 0:
            faces = faces[:, ::-1]
        self.extra.append((verts, faces, np.array(norms), np.array(cols)))
        return self

    def field(self, p):
        d = np.full(p.shape[:-1], 1e9)
        for f, _, k, _, _ in self.shapes:
            e = f(p)
            h = np.maximum(k - np.abs(d - e), 0.0) / k
            d = np.minimum(d, e) - h * h * k * 0.25
        for f, _, k, _, _ in self.cuts:
            e = -f(p)
            h = np.maximum(k - np.abs(d - e), 0.0) / k
            d = np.maximum(d, e) + h * h * k * 0.25
        return d

    def mesh(self):
        lo = np.min([s[3] for s in self.shapes], 0)
        hi = np.max([s[4] for s in self.shapes], 0)
        step = (hi - lo).max() / self.res
        swell = step * 3 + 0.5 * max(s[2] for s in self.shapes)   # melting shapes bulge past their own size
        lo, hi = lo - swell, hi + swell
        n = np.ceil((hi - lo) / step).astype(int) + 1
        grid = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * step for i in range(3)], indexing="ij"), -1)
        d = np.concatenate([self.field(g) for g in np.array_split(grid, 12)])
        vs, fs, _, _ = measure.marching_cubes(d, 0.0, spacing=(step,) * 3)
        vs = vs + lo
        if len(fs) > self.tris:
            vs, fs = fast_simplification.simplify(vs.astype(np.float32), fs.astype(np.int32), 1.0 - self.tris / len(fs))
            vs = vs.astype(float)
        e = step * 0.6
        g = np.stack([self.field(vs + v(*(e if i == j else 0 for j in range(3)))) - self.field(vs - v(*(e if i == j else 0 for j in range(3)))) for i in range(3)], -1)
        ns = g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
        tri = vs[fs]
        if (np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]) * ns[fs[:, 0]]).sum() < 0:
            fs = fs[:, ::-1]
        return [(vs, fs, ns, self.colors(step))] + self.extra

    def colors(self, step):
        """The paint as a function of places on the body (and their normals)."""
        def f(p, n):
            w = np.stack([np.exp(-np.maximum(s[0](p), 0) / (step * 1.6)) for s in self.shapes], 1) + 1e-9
            w = w ** 2
            cols = (w @ np.array([s[1] for s in self.shapes])) / w.sum(1, keepdims=True)
            for g, c, _, _, _ in self.cuts:
                cols[g(p) < step * 0.35] = c
            for paint in self.paint:
                cols = paint(p, n, cols)
            return cols
        return f


def rotation(rx, ry, rz):
    x, y, z = np.radians([rx, ry, rz])
    X = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Y = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Z = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return Y @ X @ Z


def smooth(points, radii, steps):
    P, R = np.array(points, float), np.array(radii, float)
    out, rad = [], []
    for i in range(len(P) - 1):
        a, b = P[i], P[i + 1]
        ta = (b - P[max(i - 1, 0)]) / (2 if i else 1)
        tb = (P[min(i + 2, len(P) - 1)] - a) / (2 if i + 2 < len(P) else 1)
        for s in range(steps):
            t = s / steps
            h = (2 * t**3 - 3 * t**2 + 1, t**3 - 2 * t**2 + t, -2 * t**3 + 3 * t**2, t**3 - t**2)
            out.append(h[0] * a + h[1] * ta + h[2] * b + h[3] * tb)
            rad.append(R[i] + (R[i + 1] - R[i]) * t)
    return np.array(out + [P[-1]]), np.array(rad + [R[-1]])


def sphere(at, r, color, squash=None, detail=2):
    m = trimesh.creation.icosphere(subdivisions=detail, radius=1.0)
    p, n = m.vertices * r, m.vertices.copy()
    if squash:
        axis, s = squash
        p = p + np.outer(p @ axis, axis) * (s - 1)
    return p + at, m.faces.copy(), n, np.tile(color, (len(p), 1))


# --- Paint -----------------------------------------------------------------------------------

def belly(color, start=-0.15, soft=0.5, where=None):
    """The underside in a lighter colour."""
    c = rgb(color)

    def f(p, n, cols):
        w = np.clip((start - n[:, 1]) / soft, 0, 1)
        if where is not None:
            w = w * where(p)
        w = (w * w * (3 - 2 * w))[:, None]
        return cols * (1 - w) + c * w
    return f


def spots(color, points, radii):
    c = rgb(color)

    def f(p, n, cols):
        w = np.zeros(len(p))
        for q, r in zip(points, radii):
            w = np.maximum(w, np.clip((r - np.linalg.norm(p - v(*q), axis=1)) / (r * 0.22) + 0.5, 0, 1))
        return cols * (1 - w[:, None]) + c * w[:, None]
    return f


def back_spots(color, seed, count, box, size, top=0.25):
    """Round spots scattered over the upper side: thrown on from above."""
    rng = np.random.default_rng(seed)
    lo, hi = v(*box[0]), v(*box[1])
    dots = []
    for _ in range(4000):
        q = lo + rng.random(3) * (hi - lo)
        r = rng.uniform(*size)
        if all(np.linalg.norm(q - a) > (r + b) * 1.25 for a, b in dots):
            dots.append((q, r))
        if len(dots) >= count:
            break
    c = rgb(color)

    def f(p, n, cols):
        w = np.zeros(len(p))
        for q, r in dots:
            w = np.maximum(w, np.clip((r - np.linalg.norm(p - q, axis=1)) / (r * 0.25) + 0.5, 0, 1))
        w = (w * np.clip((n[:, 1] - top + 0.25) / 0.25, 0, 1))[:, None]
        return cols * (1 - w) + c * w
    return f


def bands(color, along, period, width, top=0.0, phase=0.0):
    """Stripes over the back that end in a point on the flanks."""
    axis = v(*along)
    c = rgb(color)

    def f(p, n, cols):
        u = np.abs(((p @ axis) / period + phase) % 1.0 - 0.5) * 2
        reach = np.clip((n[:, 1] - top) / 0.6, 0, 1)
        w = np.clip((width * reach - u) / 0.12 + 0.5, 0, 1) * (reach > 0)
        return cols * (1 - w[:, None]) + c * w[:, None]
    return f


def line(color, points, r):
    """A painted line (a smile)."""
    pts, _ = smooth(points, [1] * len(points), 8)
    c = rgb(color)

    def f(p, n, cols):
        d = np.full(len(p), 1e9)
        for a, b in zip(pts[:-1], pts[1:]):
            ab = b - a
            t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
            d = np.minimum(d, np.linalg.norm(p - a - np.outer(t, ab), axis=1))
        w = np.clip((r - d) / (r * 0.5) + 0.5, 0, 1)[:, None]
        return cols * (1 - w) + c * w
    return f


def mirrored(f):
    f(1.0)
    f(-1.0)


def smile(part, points, r, color):
    """A mouth: a thin dark roll that follows the face on both sides."""
    for s in (1.0, -1.0):
        pts, _ = smooth([(x * s, y, z) for x, y, z in points], [r] * len(points), 6)
        for a, b in zip(pts[:-1], pts[1:]):
            m = trimesh.creation.cylinder(radius=r, segment=(a, b), sections=8)
            part.extra.append((m.vertices.copy(), m.faces.copy(), m.vertex_normals.copy(), np.tile(rgb(color), (len(m.vertices), 1))))
        for p in (pts[0], pts[-1]):
            part.extra.append(sphere(p, r, rgb(color)))


# --- The dinosaurs ---------------------------------------------------------------------------

def toes(p, at, r, color, forward=1.0, n=3):
    for k in range(n):
        x = (k - (n - 1) / 2) * r * 0.62
        p.extra.append(sphere(v(at[0] + x, r * 0.24, at[2] + forward * r * (0.92 - 0.12 * abs(k - (n - 1) / 2))), r * 0.3, rgb(color)))


def brachio():
    """A long-neck so big that the road runs through between its legs (6.4 m of air under it)."""
    A, B, S = "2fa9c4", "d9f3e2", "1678a0"
    body = Part("body", res=130, tris=15000)
    body.ball((0, 10.4, 0.5), (4.7, 3.7, 7.6), A, 1.6).ball((0, 10.9, 5.2), (4.1, 3.6, 4.6), A, 1.6).ball((0, 10.2, -4.6), (4.2, 3.5, 4.6), A, 1.6)
    for z, f in ((5.6, 0.5), (-5.2, 0.0)):
        for s in (1, -1):
            body.tube([(s * 3.6, 9.4, z), (s * 5.7, 6.2, z + f), (s * 6.3, 3.0, z + 0.1), (s * 6.4, 0.7, z + 0.2)], [2.5, 2.0, 1.45, 1.55], A, 1.1)
            body.ball((s * 6.4, 0.55, z + 0.45), (1.75, 0.62, 1.95), A, 0.6)
            toes(body, (s * 6.4, 0, z + 0.45), 1.75, "f4e6c4")
    body.tube([(0, 12.0, 6.6), (0, 14.2, 9.4)], [3.0, 2.35], A, 1.8)
    body.paint = [belly(B, -0.25, 0.5, lambda p: (p[:, 1] > 5.4).astype(float)),
                  back_spots(S, 3, 34, ((-5.2, 8, -8), (5.2, 14.6, 9)), (0.55, 1.1), 0.1)]
    neck = Part("neck", (0, 13.6, 8.8), res=120, tris=9000)
    neck.tube([(0, 13.4, 8.4), (0, 17.0, 10.9), (0, 21.0, 12.2), (0, 24.2, 12.8)], [2.45, 1.75, 1.35, 1.25], A, 0.9)
    neck.ball((0, 25.3, 13.4), (1.75, 1.6, 1.9), A, 0.9).ball((0, 24.9, 15.3), (1.55, 1.05, 1.7), A, 0.9).ball((0, 26.6, 12.9), (0.85, 0.75, 1.1), A, 0.8)
    for s in (1, -1):
        neck.ball((s * 0.75, 25.75, 16.2), 0.34, A, 0.35).cut((s * 0.8, 25.95, 16.55), (0.13, 0.13, 0.2), "125a78", 0.08)
        neck.eye((s * 1.42, 26.1, 13.9), 0.62, (s * 0.8, 0.12, 0.62), A)
    neck.paint = [belly(B, -0.05, 0.6, lambda p: np.clip((20.5 - p[:, 1]) / 3, 0, 1) + (p[:, 2] > 14.0) * 0.8),
                  back_spots(S, 5, 14, ((-2, 14, 7), (2, 24, 13)), (0.4, 0.75), -0.4),
                  spots("ff9f9a", [(1.5, 24.95, 14.75), (-1.5, 24.95, 14.75)], [0.42, 0.42])]
    smile(neck, [(1.38, 25.05, 15.2), (1.16, 24.72, 16.1), (0.65, 24.62, 16.75), (0.0, 24.6, 16.93)], 0.075, "0f4a66")
    tail = Part("tail", (0, 10.4, -8.0), res=120, tris=5000)
    tail.tube([(0, 10.4, -6.6), (0, 10.4, -10.5), (1.6, 9.0, -14.5), (5.4, 8.0, -18.0), (10.2, 9.2, -20.0), (13.6, 11.6, -20.6)], [3.0, 2.3, 1.5, 0.95, 0.55, 0.26], A, 0.8)
    tail.paint = [belly(B, -0.35, 0.5), back_spots(S, 9, 12, ((-2.5, 9, -14), (4, 13, -7)), (0.45, 0.85), 0.1)]
    return [body, neck, tail]


def trex():
    """A cheerful T-rex, 11 m tall, with a head that is much too big."""
    A, B, S = "58b947", "f3f0b8", "2c8a3c"
    body = Part("body", res=125, tris=13000)
    body.tube([(0, 3.4, -1.2), (0, 4.6, 0.0), (0, 6.3, 1.0), (0, 7.4, 1.4)], [2.35, 2.45, 2.05, 1.6], A, 1.0)
    body.tube([(0, 3.7, -1.6), (0, 2.9, -4.2), (0, 1.7, -7.0), (0.6, 1.2, -9.4), (1.8, 1.7, -11.2)], [2.1, 1.6, 1.0, 0.6, 0.24], A, 0.9)
    for s in (1, -1):
        body.ball((s * 1.85, 3.3, -0.5), (1.25, 1.95, 1.75), A, 0.8)
        body.tube([(s * 2.05, 2.4, 0.2), (s * 2.15, 1.2, -0.6), (s * 2.15, 0.5, -0.2)], [1.15, 0.72, 0.62], A, 0.5)
        body.ball((s * 2.2, 0.42, 0.75), (0.95, 0.44, 1.45), A, 0.4)
        for k in (-1, 0, 1):
            body.spike((s * 2.2 + k * 0.58, 0.38, 1.85 - 0.12 * abs(k)), (s * 2.2 + k * 0.62, 0.16, 2.65 - 0.14 * abs(k)), 0.24, "fff4d6")
    body.paint = [belly(B, 1.1, 0.01, lambda p: np.clip((p[:, 2] - (0.95 + 0.42 * (p[:, 1] - 4.4))) / 0.5, 0, 1) * np.clip((1.0 - np.hypot(p[:, 0] / 1.75, (p[:, 1] - 4.7) / 2.9)) / 0.06 + 0.5, 0, 1)),
                  bands(S, (0, -0.35, 1), 1.75, 0.62, -0.1, 0.2)]
    head = Part("head", (0, 7.6, 1.6), res=115, tris=10000)
    head.ball((0, 7.7, 1.7), 1.62, A, 0.8).ball((0, 9.2, 2.2), (2.0, 1.75, 2.0), A, 0.9).ball((0, 8.95, 4.3), (1.72, 1.12, 2.0), A, 0.9)
    for s in (1, -1):
        head.ball((s * 0.95, 10.35, 2.9), (0.72, 0.62, 0.8), A, 0.5)
        head.ball((s * 0.75, 9.85, 5.6), 0.42, A, 0.4).cut((s * 0.8, 10.02, 5.98), (0.15, 0.15, 0.22), "1f5c2c", 0.08)
        head.eye((s * 1.22, 10.25, 3.35), 0.64, (s * 0.55, 0.12, 0.85), A)
        for k in range(6):
            z = 3.35 + 0.5 * k
            x = 1.56 - 0.05 * k - 0.075 * k * k * 0.55
            head.spike((s * x, 8.2 + 0.05 * k, z), (s * (x - 0.03), 7.66 + 0.05 * k, z + 0.05), 0.24, "fffaf0")
    head.paint = [bands(S, (0, 0, 1), 1.3, 0.55, 0.45, 0.1), spots("ff9f8f", [(1.9, 8.8, 3.6), (-1.9, 8.8, 3.6)], [0.42, 0.42]),
                  belly("d9574f", -0.72, 0.15, lambda p: ((p[:, 2] > 3.0) & (p[:, 1] < 8.4)).astype(float))]
    jaw = Part("jaw", (0, 7.75, 2.4), res=90, tris=4500, parent="head")
    jaw.ball((0, 7.35, 4.0), (1.5, 0.62, 2.05), A, 0.5).ball((0, 7.4, 2.4), (1.35, 0.8, 1.1), A, 0.5)
    jaw.cut((0, 7.98, 4.25), (1.24, 0.5, 1.75), "a8323a", 0.12)
    tongue = Part("tongue", res=40, tris=700).ball((0, 7.56, 4.25), (0.72, 0.17, 1.35), "ff8f96")
    jaw.extra += tongue.mesh()
    for s in (1, -1):
        for k in range(5):
            z = 3.5 + 0.5 * k
            x = 1.3 - 0.04 * k - 0.05 * k * k
            jaw.spike((s * x, 7.6, z + 0.25), (s * x, 7.98, z + 0.28), 0.18, "fffaf0")
    jaw.paint = [belly(B, -0.2, 0.4)]
    arms = []
    for s, name in ((1, "arm_l"), (-1, "arm_r")):
        a = Part(name, (s * 1.55, 6.1, 2.2), res=60, tris=1500)
        a.tube([(s * 1.35, 6.2, 2.0), (s * 1.95, 5.5, 2.9), (s * 1.7, 5.5, 3.8)], [0.62, 0.42, 0.36], A, 0.3)
        for k in (-1, 1):
            a.spike((s * 1.7 + k * 0.17, 5.45, 4.05), (s * 1.62 + k * 0.24, 5.25, 4.5), 0.13, "fff4d6")
        arms.append(a)
    return [body, head, jaw] + arms


def tricera():
    """A round triceratops with a wide frill, 5.5 m tall."""
    A, B, S, F = "ff8a3c", "ffe9c0", "e2612a", "7a4fc4"
    body = Part("body", res=115, tris=11000)
    body.ball((0, 3.3, -0.6), (2.35, 2.1, 3.7), A, 1.0).ball((0, 3.5, 1.6), (1.9, 1.8, 2.0), A, 1.0)
    body.tube([(0, 3.4, -3.4), (0, 2.5, -5.4), (0.4, 1.6, -7.2), (1.2, 1.5, -8.4)], [1.6, 1.0, 0.5, 0.2], A, 0.8)
    for z in (1.7, -2.2):
        for s in (1, -1):
            body.tube([(s * 1.45, 2.7, z), (s * 1.75, 1.4, z + 0.1), (s * 1.75, 0.5, z + 0.1)], [1.15, 0.8, 0.78], A, 0.6)
            body.ball((s * 1.75, 0.35, z + 0.2), (0.92, 0.38, 1.0), A, 0.3)
            toes(body, (s * 1.75, 0, z + 0.2), 0.92, "fff1d2")
    body.paint = [belly(B, -0.3, 0.5, lambda p: (p[:, 1] > 1.3).astype(float)), back_spots(S, 7, 22, ((-2.4, 3, -4.5), (2.4, 5.6, 3)), (0.28, 0.6), 0.15)]
    head = Part("head", (0, 3.7, 3.0), res=125, tris=11000)
    head.ball((0, 4.9, 3.2), (3.0, 2.5, 0.5), F, 0.35, (-24, 0, 0))
    head.ball((0, 3.9, 3.0), 1.4, A, 0.6).ball((0, 3.65, 4.3), (1.45, 1.35, 1.75), A, 0.6).ball((0, 3.05, 5.8), (0.95, 0.95, 1.05), A, 0.6)
    head.ball((0, 2.75, 6.55), (0.5, 0.75, 0.62), "f6d79a", 0.25)
    for s in (1, -1):
        head.spike((s * 0.85, 4.75, 4.35), (s * 1.35, 6.5, 6.7), 0.42, "fff4dc", 14, (0, -0.35, 0.25))
        head.eye((s * 1.22, 4.05, 4.95), 0.5, (s * 0.72, 0.15, 0.68), A)
    head.spike((0, 3.75, 6.1), (0, 4.9, 6.75), 0.34, "fff4dc", 14, (0, 0, 0.08))
    turn = rotation(-24, 0, 0)
    dots = []
    for k in range(11):
        a = np.radians(-14 + 208 * k / 10)
        q = v(0, 4.9, 3.2) + turn @ v(np.cos(a) * 2.92, np.sin(a) * 2.42, 0)
        head.ball(q, 0.4, "ffd24a", 0.2)
        if 0 < k < 10:
            dots.append(v(0, 4.9, 3.2) + turn @ v(np.cos(a) * 2.2, np.sin(a) * 1.85, 0.42))
    head.paint = [spots("ffb0e0", dots, [0.36] * len(dots)), spots("ff6a5a", [(1.35, 3.25, 5.3), (-1.35, 3.25, 5.3)], [0.32, 0.32])]
    smile(head, [(1.24, 3.0, 5.3), (0.98, 2.62, 5.95), (0.5, 2.55, 6.5)], 0.06, "8a3a18")
    return [body, head]


def stego():
    """A stegosaurus with two rows of bright plates, 7 m tall."""
    A, B, S = "8c62d8", "f1e2ff", "6a3fb4"
    body = Part("body", res=125, tris=11000)
    body.tube([(0, 2.5, 4.4), (0, 3.4, 2.2), (0, 4.0, -0.6), (0, 3.4, -3.2), (0, 2.5, -5.4), (0, 2.0, -7.6), (0.5, 2.3, -9.6)], [0.95, 1.75, 2.3, 1.85, 1.05, 0.6, 0.3], A, 1.0)
    for z, h in ((2.2, 2.4), (-2.3, 2.9)):
        for s in (1, -1):
            body.tube([(s * 1.3, h, z), (s * 1.6, 1.3, z + 0.1), (s * 1.6, 0.5, z + 0.1)], [1.1, 0.75, 0.72], A, 0.6)
            body.ball((s * 1.6, 0.33, z + 0.2), (0.85, 0.36, 0.95), A, 0.3)
            toes(body, (s * 1.6, 0, z + 0.2), 0.85, "fff1d2")
    backs = [(2.9, 4.65, 0.75), (1.55, 5.45, 1.1), (0.0, 6.1, 1.4), (-1.6, 5.75, 1.3), (-3.1, 4.85, 1.0), (-4.5, 3.9, 0.72), (-5.8, 3.15, 0.5)]
    for k, (z, y, r) in enumerate(backs):
        for s in (1, -1):
            x, zz = s * 0.45, z - (0.35 if s > 0 else -0.35)
            lean = v(s * 0.32, 1, 0) / np.linalg.norm(v(s * 0.32, 1, 0))
            shape = [(-0.42, 0.0), (0.42, 0.0), (0.85, 0.75), (0.5, 1.35), (0.0, 1.75), (-0.5, 1.35), (-0.85, 0.75)]
            pts, _ = smooth([v(x, y - 0.55, zz) + v(0, 0, 1) * a * r + lean * b * r for a, b in shape + shape[:1]], [1] * 8, 3)
            body.plate(pts[:-1], 0.2, "ffc21e" if k % 2 == 0 else "ff8a2a", "ff6a2a" if k % 2 == 0 else "ffd24a")
    for z, d in ((-8.6, 1.0), (-9.4, 0.8)):
        for s in (1, -1):
            body.spike((0.35, 2.3, z), (0.35 + s * 1.5 * d, 3.2, z - 0.7), 0.24, "fff4dc")
    body.paint = [belly(B, -0.3, 0.5, lambda p: (p[:, 1] > 1.2).astype(float)), back_spots(S, 12, 26, ((-2.4, 2.4, -6), (2.4, 5.4, 4)), (0.25, 0.5), -0.15)]
    head = Part("head", (0, 2.4, 4.6), res=90, tris=5500)
    head.tube([(0, 2.4, 4.4), (0, 2.3, 5.4)], [0.85, 0.8], A, 0.5).ball((0, 2.45, 6.1), (0.98, 0.92, 1.05), A, 0.5).ball((0, 2.15, 7.05), (0.72, 0.62, 0.85), A, 0.5)
    for s in (1, -1):
        head.eye((s * 0.78, 2.85, 6.5), 0.38, (s * 0.72, 0.15, 0.68), A)
        head.cut((s * 0.26, 2.5, 7.78), (0.09, 0.09, 0.16), "44247a", 0.05)
    head.paint = [belly(B, -0.45, 0.4), spots("ff9fb8", [(0.88, 2.15, 6.75), (-0.88, 2.15, 6.75)], [0.24, 0.24])]
    smile(head, [(0.8, 2.12, 6.75), (0.62, 1.88, 7.35), (0.28, 1.82, 7.76), (0.0, 1.82, 7.86)], 0.05, "44247a")
    return [body, head]


def ptera():
    """A flying pteranodon, 9 m wide. The wings beat (nodes wing_l, wing_r)."""
    A, B, W = "f0503c", "ffe2b0", "ffb03a"
    body = Part("body", res=100, tris=6500)
    body.tube([(0, 0.0, -1.7), (0, 0.05, 0.2), (0, 0.5, 1.6), (0, 0.95, 2.4)], [0.35, 0.72, 0.5, 0.42], A, 0.5)
    body.ball((0, 1.2, 2.85), (0.62, 0.56, 0.75), A, 0.4)
    body.spike((0, 1.12, 3.3), (0, 0.8, 5.5), 0.36, "ffc84a", 14)
    body.spike((0, 1.5, 2.6), (0, 2.5, 0.9), 0.32, W, 12, (0, 0.2, 0))
    for s in (1, -1):
        body.eye((s * 0.46, 1.38, 3.1), 0.27, (s * 0.78, 0.15, 0.6), A)
        body.tube([(s * 0.3, -0.35, -1.2), (s * 0.35, -0.55, -2.2)], [0.2, 0.12], A, 0.2)
    body.paint = [belly(B, -0.2, 0.4)]
    parts = [body]
    for s, name in ((1, "wing_l"), (-1, "wing_r")):
        w = Part(name, (s * 0.5, 0.25, 0.2), res=110, tris=2600)
        w.tube([(s * 0.4, 0.25, 0.4), (s * 1.8, 0.5, 1.1), (s * 3.2, 0.45, 0.7), (s * 5.4, 0.2, -1.4)], [0.3, 0.24, 0.17, 0.08], A, 0.2)
        edge = [(0.3, 0.2, 0.4), (1.8, 0.42, 1.0), (3.2, 0.38, 0.6), (5.35, 0.18, -1.4), (3.5, 0.2, -1.0), (2.4, 0.15, -1.5), (1.3, 0.1, -1.2), (0.3, 0.05, -1.3)]
        verts, faces = [], []
        m = 14
        front, _ = smooth(edge[:4], [1] * 4, 6)
        back, _ = smooth([edge[7], edge[6], edge[5], edge[4], edge[3]], [1] * 5, 6)
        grab = lambda pts, u: np.array([np.interp(u, np.linspace(0, 1, len(pts)), pts[:, i]) for i in range(3)])
        for i in range(m + 1):
            for j in range(5):
                p = grab(front, i / m) * (1 - j / 4) + grab(back, i / m) * (j / 4)
                verts.append((s * p[0], p[1] + 0.16 * np.sin(np.pi * j / 4), p[2]))
        for i in range(m):
            for j in range(4):
                q = i * 5 + j
                faces += [(q, q + 1, q + 6), (q, q + 6, q + 5)]
        verts, faces = np.array(verts), np.array(faces)
        for turn in (1, -1):
            t = trimesh.Trimesh(verts, faces[:, ::turn], process=False)
            u = np.array([[j / 4.0] for i in range(m + 1) for j in range(5)])
            w.extra.append((verts + t.vertex_normals * 0.03, faces[:, ::turn], t.vertex_normals.copy(), rgb(W) * (1 - u) + rgb("ff7a2a") * u))
        parts.append(w)
    return parts


def baby(name, A, B, S):
    """A hatchling in the lower half of its egg; the upper half is a hat (node cap)."""
    def make():
        body = Part("body", (0, 0.5, 0), res=95, tris=6000)
        body.ball((0, 0.95, 0), (0.62, 0.7, 0.58), A, 0.3).ball((0, 1.95, 0.08), (0.72, 0.64, 0.66), A, 0.3).ball((0, 1.8, 0.58), (0.44, 0.33, 0.36), A, 0.25)
        for s in (1, -1):
            body.tube([(s * 0.5, 1.25, 0.2), (s * 0.78, 1.32, 0.5)], [0.17, 0.13], A, 0.15)
            body.eye((s * 0.36, 2.12, 0.52), 0.235, (s * 0.42, 0.12, 0.9), A)
        body.paint = [belly(B, 1.1, 0.01, lambda p: (p[:, 2] > 0.1) * np.clip((1.0 - np.hypot(p[:, 0] / 0.44, (p[:, 1] - 0.95) / 0.5)) / 0.08 + 0.5, 0, 1)),
                      spots("ff8f9a", [(0.56, 1.8, 0.52), (-0.56, 1.8, 0.52)], [0.14, 0.14])]
        smile(body, [(0.3, 1.72, 0.84), (0.14, 1.63, 0.92), (0.0, 1.61, 0.945)], 0.028, "5a2a2a")
        shell = Part("shell", res=70, tris=3000)
        shell.ball((0, 0.85, 0), (0.92, 1.12, 0.92), "fff3d8", 0.1)
        shell.cut((0, 2.45, 0), (2.2, 1.28, 2.2), "ffe6b4", 0.03).cut((0, 0.95, 0), (0.8, 1.02, 0.8), "ffe6b4", 0.03)
        for k in range(11):
            a = 2 * np.pi * k / 11
            shell.cut((np.cos(a) * 0.86, 1.2, np.sin(a) * 0.86), (0.17, 0.2, 0.17), "ffe6b4", 0.03)
        ring = [(np.cos(a) * 0.86, y, np.sin(a) * 0.86) for a, y in ((0.4, 0.75), (1.5, 0.45), (2.6, 0.8), (3.5, 0.4), (4.4, 0.8), (5.5, 0.45))]
        shell.paint = [spots(S, ring, [0.22, 0.2, 0.18, 0.22, 0.2, 0.2])]
        cap = Part("cap", (0, 2.2, 0), res=60, tris=2000)
        cap.ball((0, 1.72, 0), (0.86, 1.1, 0.86), "fff3d8", 0.1)
        cap.cut((0, 0.95, 0), (2.0, 1.32, 2.0), "ffe6b4", 0.03).cut((0, 1.66, 0), (0.78, 1.02, 0.78), "ffe6b4", 0.03)
        for k in range(9):
            a = 2 * np.pi * k / 9
            cap.cut((np.cos(a) * 0.74, 2.24, np.sin(a) * 0.74), (0.15, 0.16, 0.15), "ffe6b4", 0.03)
        cap.paint = [spots(S, [(0.4, 2.62, 0.3), (-0.45, 2.55, 0.2), (0.0, 2.6, -0.5)], [0.2, 0.18, 0.2])]
        return [body, shell, cap]
    make.__name__ = name
    return make


def skull():
    """The skull of the skeleton bridge: the road runs out between its jaws (11 m wide)."""
    A, D = "f6ecd2", "5b4a3a"
    top = Part("skull", res=150, tris=15000)
    top.ball((0, 10.4, 0.0), (5.6, 3.6, 4.6), A, 1.6).ball((0, 9.4, 5.6), (4.9, 2.3, 5.0), A, 1.8)
    for s in (1, -1):
        top.tube([(s * 5.0, 9.4, -1.6), (s * 5.7, 6.8, -2.2), (s * 5.8, 3.4, -1.6), (s * 5.75, 0.4, -0.8)], [1.2, 0.95, 0.85, 1.0], A, 0.8)
        top.ball((s * 3.6, 12.6, 1.6), (1.5, 0.8, 1.7), A, 0.9)
        top.cut((s * 4.4, 11.2, 2.3), (1.7, 1.35, 1.6), D, 0.35)
        top.cut((s * 1.5, 10.9, 9.7), (0.65, 0.6, 1.2), D, 0.25)
        top.cut((s * 4.9, 9.2, -0.4), (1.3, 1.1, 1.3), D, 0.35)
        for k in range(7):
            z = 1.6 + 1.25 * k
            x = 4.85 - 0.02 * k - 0.052 * k * k
            top.spike((s * x, 7.95 + 0.04 * k, z), (s * (x + 0.1), 6.1 + 0.1 * k, z + 0.1), 0.52 - 0.02 * k, "fffdf2", 12)
    top.cut((0, 5.4, 4.0), (4.4, 3.1, 9.0), "cdbb98", 0.5)
    for s in (1, -1):
        top.tube([(s * 5.7, 1.0, -0.6), (s * 5.75, 0.7, 4.0), (s * 5.4, 0.7, 8.4)], [0.95, 0.72, 0.6], A, 0.5)
        for k in range(5):
            z = 2.0 + 1.35 * k
            top.spike((s * 5.6, 1.15, z), (s * 5.45, 2.5, z + 0.1), 0.42, "fffdf2", 12)
    return [top]


ALL = {"brachio": brachio, "trex": trex, "tricera": tricera, "stego": stego, "ptera": ptera, "skull": skull,
       "baby_green": baby("baby_green", "7ed04a", "f6f6b8", "ff9f3c"), "baby_pink": baby("baby_pink", "ff8fb4", "ffe9d8", "5cc0e8"),
       "baby_blue": baby("baby_blue", "56b8ec", "e6f8f0", "ffc83c")}


def bake(pieces, size):
    """Unfolds all pieces onto one picture and paints it. Returns the pieces with UVs, and the picture."""
    atlas = xatlas.Atlas()
    for vs, fs, ns, _ in pieces:
        atlas.add_mesh(vs.astype(np.float32), np.asarray(fs).astype(np.uint32), ns.astype(np.float32))
    pack = xatlas.PackOptions()
    pack.resolution, pack.padding, pack.bilinear = size, 3, True
    charts = xatlas.ChartOptions()
    charts.max_iterations = 2
    atlas.generate(charts, pack)
    w, h = atlas.width, atlas.height
    image = np.zeros((h, w, 3))
    filled = np.zeros((h, w), bool)
    out = []
    for k, (vs, fs, ns, paint) in enumerate(pieces):
        back, ids, uv = atlas[k]
        px = uv * [w, h] if uv.max() <= 1.0001 else uv
        out.append((vs[back], ids.astype(int), ns[back], np.c_[px[:, 0] / w, px[:, 1] / h]))
        ys, xs, ps, qs = [], [], [], []
        for tri in ids:
            a, b, c = px[tri]
            lo = np.maximum(np.floor(np.minimum(np.minimum(a, b), c) - 1), 0).astype(int)
            hi = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int), [w - 1, h - 1])
            area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(area) < 1e-9:
                continue
            X, Y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
            x, y = X + 0.5, Y + 0.5
            u = ((b[0] - x) * (c[1] - y) - (c[0] - x) * (b[1] - y)) / area
            t = ((c[0] - x) * (a[1] - y) - (a[0] - x) * (c[1] - y)) / area
            s = 1 - u - t
            rim = 1.1 / max(np.sqrt(abs(area)), 1.0)
            ok = (u > -rim) & (t > -rim) & (s > -rim)
            bary = np.clip(np.stack([u[ok], t[ok], s[ok]], 1), 0, 1)
            bary /= bary.sum(1, keepdims=True)
            v3 = back[tri]
            ys.append(Y[ok]), xs.append(X[ok]), ps.append(bary @ vs[v3]), qs.append(bary @ ns[v3])
        if not ys:
            continue
        ys, xs, ps, qs = np.concatenate(ys), np.concatenate(xs), np.concatenate(ps), np.concatenate(qs)
        if callable(paint):
            cols = paint(ps) if paint.__code__.co_argcount == 1 else paint(ps, qs / np.maximum(np.linalg.norm(qs, axis=1, keepdims=True), 1e-9))
        else:
            cols = np.tile(paint[0], (len(ps), 1)) if np.ptp(paint, 0).max() < 1e-6 else nearest(ps, vs, paint)
        image[ys, xs] = cols
        filled[ys, xs] = True
    # Let the colours run a few pixels over the seams.
    for _ in range(6):
        total, n = np.zeros_like(image), np.zeros((h, w, 1))
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            m = np.roll(filled, (dy, dx), (0, 1))[..., None]
            total += np.roll(image, (dy, dx), (0, 1)) * m
            n += m
        new = ~filled & (n[..., 0] > 0)
        image[new] = (total / np.maximum(n, 1))[new]
        filled |= new
    image[~filled] = image[filled].mean(0)
    return out, Image.fromarray((np.clip(image, 0, 1) * 255).round().astype(np.uint8))


def nearest(ps, vs, cols):
    from scipy.spatial import cKDTree
    d, i = cKDTree(vs).query(ps, k=min(4, len(vs)))
    w = 1 / np.maximum(d, 1e-6) ** 2
    return (cols[i] * w[..., None]).sum(1) / w.sum(1, keepdims=True)


SIZES = {"brachio": 1536, "skull": 1024, "ptera": 768, "baby_green": 768, "baby_pink": 768, "baby_blue": 768}


def write(name, parts, folder=OUT):
    from trimesh.visual.material import PBRMaterial
    scene = trimesh.Scene()
    pieces, count = [], []
    for p in parts:
        mine = p.mesh()
        pieces += mine
        count.append(len(mine))
    total = sum(len(q[1]) for q in pieces)
    pieces, image = bake(pieces, SIZES.get(name, 1024))
    material = PBRMaterial(name="toy", baseColorTexture=image, metallicFactor=0.0, roughnessFactor=0.5)
    pivots = {p.name: p.pivot for p in parts}
    for p, n in zip(parts, count):
        mine, pieces = pieces[:n], pieces[n:]
        off = np.cumsum([0] + [len(q[0]) for q in mine[:-1]])
        m = trimesh.Trimesh(np.concatenate([q[0] for q in mine]) - p.pivot, np.concatenate([q[1] + o for q, o in zip(mine, off)]),
                            vertex_normals=np.concatenate([q[2] for q in mine]), process=False)
        uv = np.concatenate([q[3] for q in mine])
        m.visual = trimesh.visual.TextureVisuals(uv=np.c_[uv[:, 0], 1 - uv[:, 1]], material=material)
        at = np.eye(4)
        at[:3, 3] = p.pivot - (pivots[p.parent] if p.parent else 0)
        scene.add_geometry(m, node_name=p.name, geom_name=p.name, parent_node_name=p.parent, transform=at)
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, name + ".glb")
    scene.export(path)
    print("%-12s %6d triangles, %d parts, picture %d x %d, %d KB" % (name, total, len(parts), *image.size, os.path.getsize(path) // 1024))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            write(name, make())


if __name__ == "__main__":
    main()
