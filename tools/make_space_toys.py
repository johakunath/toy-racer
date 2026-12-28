"""The toys of the track Sternenbahn: planets with faces, aliens, a teddy astronaut, a rocket, a flying
saucer, a smiling star. Built like the dinosaurs (soft shapes that melt together): see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_space_toys.py [--only moon]

Writes assets/models/space/<name>.glb. Metres; figures stand on y = 0 and look along +Z, planets are
centred on the origin with their face along +Z. SpaceLife moves the parts.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, belly, line, rgb, smile, sphere, spots, v

OUT = os.path.join(soft.ROOT, "assets", "models", "space")


def on_sphere(seed, count, r, size, keep=lambda q: True, gap=1.15):
    """Places on a ball of radius r with sizes, well apart."""
    rng = np.random.default_rng(seed)
    out = []
    for _ in range(9000):
        q = rng.normal(size=3)
        q *= r / np.linalg.norm(q)
        s = rng.uniform(*size) ** 1.0
        if keep(q / r) and all(np.linalg.norm(q - a) > (s + b) * gap for a, b in out):
            out.append((q, s))
        if len(out) >= count:
            break
    return out


def noise(p, seed, scale):
    """Soft lumps between -1 and 1: a few waves in random directions."""
    rng = np.random.default_rng(seed)
    total = np.zeros(len(p))
    for _ in range(14):
        d = rng.normal(size=3)
        total += np.sin(p @ d / scale + rng.uniform(0, 6.28))
    return total / 5.0


def face(part, r, eyes="open", s=1.0, color="3a2f55", cheeks="ff8fa8", up=0.1):
    """A face on the ball: big eyes (or sleeping lids), cheeks and a smile."""
    def at(x, y, k=1.0):
        q = v(x, y, 0)
        return np.array([x, y, np.sqrt(max(1 - q @ q, 0.01))]) * r * k
    for e in (1, -1):
        if eyes == "open":
            c = at(e * 0.27 * s, up + 0.1 * s, 0.985)
            part.eye(c, r * 0.125 * s, c / np.linalg.norm(c) + v(-e * 0.12, -0.02, 0.2))
        else:
            pts = [at(e * 0.28 * s + dx * s, up + 0.08 * s + dy * s, 1.002) for dx, dy in ((-0.12, 0.03), (-0.06, -0.035), (0, -0.055), (0.06, -0.035), (0.12, 0.03))]
            part.paint.append(line(color, pts, r * 0.018 * s))
            for dx, dy in ((-0.075, -0.03), (0, -0.055), (0.075, -0.03)):
                part.paint.append(line(color, [at(e * 0.28 * s + dx * s, up + 0.08 * s + dy * s, 1.002), at(e * 0.28 * s + dx * 1.35 * s, up + 0.08 * s + dy * s - 0.05 * s, 1.002)], r * 0.011 * s))
        part.paint.append(spots(cheeks, [at(e * 0.42 * s, up - 0.13 * s)], [r * 0.085 * s]))
    pts = [at(x * s, up - 0.17 * s - y * s, 1.002) for x, y in ((-0.17, -0.03), (-0.09, 0.035), (0, 0.06), (0.09, 0.035), (0.17, -0.03))]
    part.paint.append(line(color, pts, r * 0.02 * s))


def in_face(q, up=0.05, wide=0.62, high=0.42):
    return q[2] > 0 and abs(q[0]) < wide and abs(q[1] - up) < high


def moon():
    r = 17.0
    ball = Part("body", res=120, tris=16000)
    ball.ball((0, 0, 0), r, "e9e4d6", 0.5)
    holes = on_sphere(4, 46, r, (1.0, 3.9), lambda q: not in_face(q))
    for q, s in holes:
        ball.ball(q * 0.985, (s * 1.18,) * 3 if s < 1.2 else (s * 1.12,) * 3, "f3eee0", 1.2) if s > 2.0 else None
    for q, s in holes:
        n = q / np.linalg.norm(q)
        ball.cut(q + n * s * 0.55, s * 1.05, "c9c3b6", 0.7)

    def dust(p, n, cols):
        w = np.clip(noise(p, 3, 3.4) * 0.5 + 0.35, 0, 1)[:, None]
        return cols * (1 - 0.2 * w) + rgb("bdb6cc") * 0.2 * w
    ball.paint.append(dust)
    face(ball, r, "shut")
    return [ball]


def mars():
    r = 15.0
    ball = Part("body", res=110, tris=14000)
    ball.ball((0, 0, 0), r, "e2603a", 0.5)
    for q, s in on_sphere(11, 24, r, (1.0, 3.2), lambda q: not in_face(q)):
        n = q / np.linalg.norm(q)
        ball.cut(q + n * s * 0.6, s * 1.05, "b8432a", 0.7)
    for q, s in on_sphere(12, 16, r, (1.4, 3.0), lambda q: not in_face(q)):
        ball.ball(q * 0.97, s, "f08050", 2.0)

    def land(p, n, cols):
        w = np.clip((noise(p, 5, 4.2) - 0.25) / 0.12, 0, 1)[:, None]
        cols = cols * (1 - 0.55 * w) + rgb("c24b2c") * 0.55 * w
        cap = np.clip((p[:, 1] - r * 0.86 - 0.5 * noise(p, 6, 1.6)) / 0.35, 0, 1)[:, None]
        return cols * (1 - cap) + rgb("fff4ea") * cap
    ball.paint.append(land)
    face(ball, r, "open", 0.95, "5a1f1a", "ff9a7a")
    return [ball]


def saturn():
    r = 14.0
    ball = Part("body", res=80, tris=6000)
    ball.ball((0, 0, 0), (r, r * 0.95, r), "f6b862", 0.5)
    tones = [rgb(c) for c in ("f6b862", "ffd894", "ef9a4a", "ffe6b4", "f3ac58", "e98a44", "ffcf80")]

    def belts(p, n, cols):
        y = p[:, 1] + 0.35 * np.sin(p[:, 0] * 0.55) * np.cos(p[:, 2] * 0.45) + 0.2 * noise(p, 8, 1.3)
        u = (y + r) / (2 * r) * 9.0
        k = np.floor(u).astype(int)
        t = np.clip((u - k - 0.86) / 0.14, 0, 1)[:, None]
        a, b = np.array([tones[i % 7] for i in k]), np.array([tones[(i + 1) % 7] for i in k])
        return a * (1 - t) + b * t
    ball.paint.append(belts)
    face(ball, r, "open", 1.0, "6a3320", "ff8f78", 0.16)
    return [ball]


def earth():
    r = 10.0
    ball = Part("body", res=80, tris=7000)
    ball.ball((0, 0, 0), r, "2f8fe8", 0.5)

    def land(p, n, cols):
        q = p / r
        h = noise(p, 21, 2.6) + 0.35 * noise(p, 22, 1.0) - 1.2 * np.clip(1 - np.hypot(q[:, 0] / 0.62, (q[:, 1] - 0.03) / 0.42), 0, 1) * (q[:, 2] > 0)
        shore = np.clip((h - 0.12) / 0.05, 0, 1)[:, None]
        cols = cols * (1 - shore) + rgb("ffe39a") * shore
        green = np.clip((h - 0.22) / 0.06, 0, 1)[:, None]
        cols = cols * (1 - green) + rgb("55c04e") * green
        hills = np.clip((h - 0.75) / 0.1, 0, 1)[:, None]
        cols = cols * (1 - hills) + rgb("2f9a48") * hills
        ice = np.clip((np.abs(q[:, 1]) - 0.88 - 0.03 * noise(p, 23, 0.8)) / 0.03, 0, 1)[:, None]
        return cols * (1 - ice) + rgb("ffffff") * ice
    ball.paint.append(land)
    for q, s in on_sphere(31, 11, r, (0.9, 1.5), lambda q: not in_face(q) and abs(q[1]) < 0.75, 2.0):
        side = np.cross(q / r, v(0, 1, 0))
        side /= np.linalg.norm(side)
        for k in (-1.1, -0.2, 0.8):
            c = (q + side * s * k)
            c *= (r + 0.25) / np.linalg.norm(c)
            ball.extra.append(sphere(c, s * (0.62 + 0.2 * (k == -0.2)), rgb("ffffff"), (c / np.linalg.norm(c), 0.4)))
    face(ball, r, "open", 1.0, "143a7a", "ff9ab8")
    return [ball]


def star():
    p = Part("body", res=95, tris=4200)
    for k in range(5):
        a = np.radians(90 + 72 * k)
        p.cone((0, 0, 0), (np.cos(a) * 1.02, np.sin(a) * 1.02, 0), 0.52, 0.16, "ffcf2e", 0.42)
    p.ball((0, 0, 0), (0.72, 0.72, 0.5), "ffd94a", 0.3)
    for e in (1, -1):
        p.eye((e * 0.25, 0.14, 0.62), 0.15, (e * 0.05, 0.0, 1))
    p.paint = [spots("ff9a5c", [(0.42, -0.1, 0.61), (-0.42, -0.1, 0.61)], [0.11, 0.11])]
    smile(p, [(0.17, -0.1, 0.71), (0.09, -0.17, 0.713), (0.0, -0.19, 0.715)], 0.03, "8a4a10")
    return [p]


def alien_green():
    """One big eye, two feelers, long arms."""
    A, B = "7ed957", "d9f7a8"
    body = Part("body", res=95, tris=6000)
    body.ball((0, 1.0, 0), (0.62, 0.8, 0.55), A, 0.4).ball((0, 1.85, 0.04), (0.78, 0.68, 0.68), A, 0.35)
    for s in (1, -1):
        body.ball((s * 0.3, 0.16, 0.16), (0.27, 0.18, 0.4), A, 0.2)
        body.tube([(s * 0.3, 2.35, 0), (s * 0.45, 2.75, 0), (s * 0.42, 3.05, 0.08)], [0.09, 0.06, 0.06], A, 0.12)
        body.ball((s * 0.42, 3.12, 0.1), 0.17, "ffd23c", 0.05)
    body.eye((0, 1.98, 0.5), 0.42, (0, 0.02, 1), A)
    body.paint = [belly(B, 1.1, 0.01, lambda p: (p[:, 2] > 0.1) * np.clip((1 - np.hypot(p[:, 0] / 0.42, (p[:, 1] - 0.95) / 0.55)) / 0.08 + 0.5, 0, 1)),
                  spots("ff8f9a", [(0.6, 1.62, 0.42), (-0.6, 1.62, 0.42)], [0.14, 0.14])]
    smile(body, [(0.3, 1.5, 0.6), (0.15, 1.42, 0.66), (0, 1.4, 0.68)], 0.03, "2c4a20")
    return [body] + arms(A, 0.56, 1.3)


def arms(color, x, y, reach=0.75, r=0.15):
    out = []
    for name, s in (("arm_l", 1), ("arm_r", -1)):
        a = Part(name, (s * x, y, 0), res=55, tris=1200)
        a.tube([(s * x, y, 0), (s * (x + reach * 0.5), y - 0.12, 0.08), (s * (x + reach), y + 0.12, 0.12)], [r, r * 0.85, r * 0.9], color, 0.15)
        for k in (-1, 0, 1):
            a.ball((s * (x + reach + 0.1), y + 0.2 + 0.08 * (1 - abs(k)), 0.12 + 0.14 * k), r * 0.62, color, 0.12)
        out.append(a)
    return out


def alien_purple():
    """Three eyes on stalks, a wide grin and a skirt of tentacles."""
    A, B = "a86bf0", "e9ccff"
    body = Part("body", res=100, tris=7000)
    body.ball((0, 1.15, 0), (0.85, 0.85, 0.75), A, 0.4)
    for k in range(7):
        a = 2 * np.pi * k / 7
        body.tube([(np.cos(a) * 0.55, 0.65, np.sin(a) * 0.5), (np.cos(a) * 0.85, 0.24, np.sin(a) * 0.8), (np.cos(a) * 1.1, 0.16, np.sin(a) * 1.05)], [0.24, 0.17, 0.12], A, 0.2)
    for x, y, r in ((-0.52, 2.2, 0.27), (0, 2.5, 0.33), (0.52, 2.2, 0.27)):
        body.tube([(x * 0.7, 1.7, 0.1), (x, y, 0.1)], [0.13, 0.1], A, 0.15)
        body.ball((x, y, 0.1), r * 0.85, A, 0.12)
        body.eye((x, y + 0.03, 0.18), r, (x * 0.15, -0.05, 1), A)
    body.paint = [spots(B, [(0.6, 1.55, -0.3), (-0.5, 1.7, -0.2), (0.1, 1.5, -0.72), (0.75, 1.0, 0.35), (-0.78, 1.0, 0.3)], [0.17, 0.14, 0.2, 0.12, 0.12]),
                  spots("ff9ad0", [(0.52, 1.2, 0.62), (-0.52, 1.2, 0.62)], [0.13, 0.13])]
    smile(body, [(0.34, 1.16, 0.7), (0.17, 1.02, 0.76), (0, 0.98, 0.78)], 0.035, "3a1f5a")
    return [body] + arms(A, 0.75, 1.3, 0.7, 0.13)


def alien_blue():
    """Round and fluffy-eared, two big eyes."""
    A, B = "49c6e8", "d6f8ff"
    body = Part("body", res=95, tris=6000)
    body.ball((0, 1.05, 0), (0.92, 0.95, 0.82), A, 0.4)
    for s in (1, -1):
        body.ball((s * 0.36, 0.15, 0.2), (0.3, 0.17, 0.42), "ff8a3c", 0.12)
        body.tube([(s * 0.55, 1.7, 0), (s * 0.95, 2.15, -0.05), (s * 1.25, 2.1, -0.05)], [0.2, 0.17, 0.12], A, 0.2)
        body.eye((s * 0.33, 1.4, 0.68), 0.27, (s * 0.12, 0.02, 1), A)
    body.tube([(0, 1.9, 0), (0.05, 2.4, 0.05)], [0.08, 0.05], A, 0.1).ball((0.06, 2.5, 0.06), 0.15, "ff5a8a", 0.05)
    body.paint = [belly(B, 1.1, 0.01, lambda p: (p[:, 2] > 0.1) * np.clip((1 - np.hypot(p[:, 0] / 0.55, (p[:, 1] - 0.72) / 0.45)) / 0.08 + 0.5, 0, 1)),
                  spots("ff9ab8", [(0.68, 1.12, 0.55), (-0.68, 1.12, 0.55)], [0.13, 0.13])]
    smile(body, [(0.2, 1.08, 0.8), (0.1, 1.0, 0.82), (0, 0.98, 0.83)], 0.03, "10405a")
    return [body] + arms(A, 0.82, 1.1, 0.6, 0.14)


def astronaut():
    """A teddy in a space suit with an open round helmet."""
    W, F, M = "f6f7fb", "b9773c", "f0cf9a"
    body = Part("body", res=110, tris=9000)
    body.ball((0, 1.5, 0), (0.72, 0.85, 0.6), W, 0.3)
    for s in (1, -1):
        body.tube([(s * 0.34, 1.0, 0), (s * 0.42, 0.55, 0.05), (s * 0.44, 0.22, 0.12)], [0.33, 0.29, 0.3], W, 0.2)
        body.ball((s * 0.44, 0.14, 0.2), (0.31, 0.17, 0.42), "3d7be0", 0.08)
    body.ball((0, 1.65, -0.62), (0.52, 0.6, 0.28), "3d7be0", 0.12)
    body.ball((0, 2.72, -0.02), (0.92, 0.88, 0.86), W, 0.15).cut((0, 2.7, 0.62), (0.7, 0.66, 0.75), "2a3560", 0.08)
    body.ball((0, 2.2, 0), (0.66, 0.14, 0.62), "ff8a2a", 0.06)
    body.ball((0, 2.66, 0.1), (0.62, 0.58, 0.55), F, 0.06).ball((0, 2.52, 0.58), (0.27, 0.21, 0.2), M, 0.08)
    body.ball((0, 2.62, 0.77), (0.1, 0.075, 0.06), "2a1c14", 0.03)
    for s in (1, -1):
        body.ball((s * 0.4, 3.08, 0.2), (0.2, 0.2, 0.1), F, 0.05)
        body.eye((s * 0.23, 2.8, 0.52), 0.115, (s * 0.1, 0, 1))
    body.paint = [spots("ff4f5e", [(-0.2, 1.7, 0.58)], [0.09]), spots("ffd23c", [(0.05, 1.7, 0.6)], [0.09]), spots("4fd07a", [(0.3, 1.7, 0.56)], [0.09])]
    smile(body, [(0.12, 2.47, 0.76), (0.06, 2.43, 0.78), (0, 2.42, 0.785)], 0.02, "2a1c14")
    out = [body]
    for name, s in (("arm_l", 1), ("arm_r", -1)):
        a = Part(name, (s * 0.62, 1.95, 0), res=60, tris=1800)
        a.tube([(s * 0.62, 1.95, 0), (s * 1.0, 1.8, 0.1), (s * 1.35, 2.05, 0.2)], [0.27, 0.24, 0.23], W, 0.15)
        a.ball((s * 1.24, 1.97, 0.17), (0.12, 0.25, 0.25), "ff8a2a", 0.05).ball((s * 1.48, 2.14, 0.23), 0.25, "3d7be0", 0.06)
        out.append(a)
    return out


def rocket():
    """13 m from the engine to the nose; stands on its three fins."""
    W, R = "f7f7f2", "ee2f2a"
    body = Part("body", res=150, tris=15000)
    body.tube([(0, 2.0, 0), (0, 3.4, 0), (0, 6.0, 0), (0, 8.4, 0), (0, 10.4, 0)], [1.35, 1.85, 2.15, 1.85, 1.0], W, 0.3, 8)
    body.tube([(0, 10.2, 0), (0, 11.6, 0), (0, 12.8, 0)], [1.12, 0.62, 0.18], R, 0.25, 6)
    body.cone((0, 1.1, 0), (0, 1.9, 0), 1.1, 0.85, "5a6078", 0.12).cut((0, 0.35, 0), (0.85, 1.0, 0.85), "2c3044", 0.08)
    for k in range(3):
        a = np.radians(90 + 60 + 120 * k)
        d = v(np.cos(a), 0, np.sin(a))
        body.tube([d * 1.6 + v(0, 4.6, 0), d * 2.6 + v(0, 2.9, 0), d * 3.1 + v(0, 1.2, 0), d * 3.15 + v(0, 0.3, 0)], [0.32, 0.5, 0.42, 0.3], R, 0.4)
        body.tube([d * 1.5 + v(0, 3.4, 0), d * 2.3 + v(0, 2.0, 0)], [0.36, 0.36], R, 0.6)
    for y, r, z in ((7.3, 0.85, 2.02), (4.6, 0.55, 2.0)):
        body.ball((0, y, z - 0.12), (r * 1.28, r * 1.28, 0.32), "ffc21e", 0.05)
        body.ball((0, y, z + 0.06), (r, r, 0.26), "4fb4ff", 0.02)

    def trim(p, n, cols):
        for y0, y1, c in ((3.0, 3.35, "ffc21e"), (9.25, 9.55, "ffc21e"), (9.55, 9.9, "2f7be8")):
            on = (p[:, 1] > y0) & (p[:, 1] < y1) & (np.hypot(p[:, 0], p[:, 2]) < 2.25)
            cols[on] = rgb(c)
        glass = (np.hypot(p[:, 0] + 0.28, p[:, 1] - 7.6) < 0.22) & (p[:, 2] > 1.9)
        cols[glass] = rgb("ffffff")
        return cols
    body.paint.append(trim)
    return [body]


def ufo():
    """A saucer, 7 m wide; the glass dome and the lights are put on in the game."""
    body = Part("body", res=130, tris=9000)
    body.ball((0, 0.9, 0), (3.5, 0.62, 3.5), "ff7ac0", 0.3).ball((0, 0.45, 0), (2.1, 0.62, 2.1), "8a5cf0", 0.3)
    body.ball((0, 1.3, 0), (1.95, 0.42, 1.95), "ffd23c", 0.12).cut((0, 1.95, 0), (1.45, 0.6, 1.45), "5a3a9a", 0.1)

    def rim(p, n, cols):
        r = np.hypot(p[:, 0], p[:, 2])
        a = np.arctan2(p[:, 2], p[:, 0])
        d = np.hypot(r - 2.8, (a / (2 * np.pi) * 12 % 1.0 - 0.5) * 2 * np.pi / 12 * 2.8)
        cols[(d < 0.3) & (n[:, 1] > 0)] = rgb("fff3a0")
        return cols
    body.paint.append(rim)
    return [body]


ALL = {f.__name__: f for f in (moon, mars, saturn, earth, star, alien_green, alien_purple, alien_blue, astronaut, rocket, ufo)}
soft.SIZES.update({"moon": 2048, "mars": 1536, "saturn": 1536, "earth": 1024, "star": 512, "alien_green": 768, "alien_purple": 768, "alien_blue": 768})

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            soft.write(name, make(), OUT)
