"""Draws the wax crayon pictures of "Strecke malen" (assets/crayon/*.png): cut out of paper with a
white rim, 512 x 512, standing on the lower edge. Everything is drawn by this script.

    python tools/make_crayon_art.py [folder]        (needs Pillow and numpy)
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 512
BIG = SIZE * 2
PAPER = (253, 251, 243)


def smooth_noise(rng, cells):
    small = Image.fromarray((rng.random((cells, cells)) * 255).astype("uint8"))
    return np.asarray(small.resize((BIG, BIG), Image.BICUBIC), dtype=np.float32) / 255.0


class Sheet:
    """A drawing in units of 0..100 (x to the right, y up from the ground)."""

    def __init__(self, seed):
        self.dice = random.Random(seed)
        rng = np.random.default_rng(seed)
        # The tooth of the paper: wax only stays on its bumps.
        self.tooth = 0.62 * smooth_noise(rng, 300) + 0.38 * smooth_noise(rng, 110)
        self.color = np.zeros((BIG, BIG, 3), dtype=np.float32) + np.array(PAPER, dtype=np.float32)
        self.shape = Image.new("L", (BIG, BIG), 0)

    def px(self, p):
        return (p[0] / 100.0 * BIG, BIG - p[1] / 100.0 * BIG)

    def wobble(self, points, much=0.7, closed=False):
        """Rounds a line through the points and lets the hand shake a little."""
        pts = list(points)
        out = []
        n = len(pts)
        last = n if closed else n - 1
        phase = [self.dice.uniform(0, 6.28) for _ in range(4)]
        for i in range(last):
            p0, p1 = pts[(i - 1) % n] if closed or i > 0 else pts[i], pts[i]
            p2 = pts[(i + 1) % n]
            p3 = pts[(i + 2) % n] if closed or i + 2 < n else p2
            for k in range(14):
                t = k / 14.0
                q = []
                for a in range(2):
                    q.append(0.5 * ((2 * p1[a]) + (p2[a] - p0[a]) * t + (2 * p0[a] - 5 * p1[a] + 4 * p2[a] - p3[a]) * t * t
                                    + (3 * p1[a] - p0[a] - 3 * p2[a] + p3[a]) * t ** 3))
                s = len(out) * 0.16
                out.append((q[0] + much * math.sin(s * 1.3 + phase[0]) * 0.6 + much * math.sin(s * 3.1 + phase[1]) * 0.3,
                            q[1] + much * math.sin(s * 1.7 + phase[2]) * 0.6 + much * math.sin(s * 2.7 + phase[3]) * 0.3))
        out.append(out[0] if closed else pts[-1])
        return out

    def wax(self, mask, color, press=1.0):
        """Rubs wax over the paper where the mask is."""
        m = np.asarray(mask, dtype=np.float32) / 255.0
        cover = np.clip((m * (0.78 + 0.5 * press) - self.tooth * 0.95) * 4.2, 0.0, 1.0) * np.clip(m * 3.0, 0, 1)
        tone = 1.0 + (self.tooth - 0.5)[..., None] * -0.22
        c = np.array(color, dtype=np.float32)[None, None, :] * tone
        a = (cover * 0.93)[..., None]
        self.color = self.color * (1 - a) + np.clip(c, 0, 255) * a

    def fill(self, points, color, angle=35.0, gap=1.9, press=0.62, rounded=True):
        """Scribbles a shape full with strokes in one direction."""
        poly = self.wobble(points, 0.5, True) if rounded else list(points)
        inside = Image.new("L", (BIG, BIG), 0)
        ImageDraw.Draw(inside).polygon([self.px(p) for p in poly], fill=255)
        self.shape = ImageChops.lighter(self.shape, inside)
        strokes = Image.new("L", (BIG, BIG), 0)
        draw = ImageDraw.Draw(strokes)
        a = math.radians(angle)
        along, across = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
        k = -80.0
        while k < 80.0:
            tilt = self.dice.uniform(-0.05, 0.05)
            line = []
            for j in range(-8, 9):
                u = j * 10.0
                v = k + tilt * u + math.sin(j * 0.7 + k) * 0.35
                line.append(self.px((50 + along[0] * u + across[0] * v, 50 + along[1] * u + across[1] * v)))
            draw.line(line, fill=int(self.dice.uniform(170, 255)), width=int(gap * self.dice.uniform(0.75, 1.25) / 100.0 * BIG), joint="curve")
            k += gap * self.dice.uniform(0.8, 1.12)
        strokes = strokes.filter(ImageFilter.GaussianBlur(1.6))
        # A soft layer under the strokes, so the shape reads from far away.
        self.wax(inside.point(lambda v: int(v * 0.72)), color, 0.1)
        self.wax(ImageChops.multiply(strokes, inside.filter(ImageFilter.GaussianBlur(2.0))), color, press)

    def line(self, points, color, width=2.6, closed=False, much=0.6, press=0.95):
        path = [self.px(p) for p in (self.wobble(points, much, closed) if len(points) > 2 or closed else points)]
        strokes = Image.new("L", (BIG, BIG), 0)
        draw = ImageDraw.Draw(strokes)
        w = width / 100.0 * BIG
        for i in range(len(path) - 1):
            thick = w * (0.86 + 0.2 * math.sin(i * 0.21) + self.dice.uniform(-0.05, 0.05))
            draw.line([path[i], path[i + 1]], fill=255, width=max(int(thick), 1))
            r = thick / 2
            draw.ellipse([path[i + 1][0] - r, path[i + 1][1] - r, path[i + 1][0] + r, path[i + 1][1] + r], fill=255)
        self.shape = ImageChops.lighter(self.shape, strokes)
        self.wax(strokes.filter(ImageFilter.GaussianBlur(1.8)), color, press)

    def shaped(self, points, color, edge, angle=35.0, width=2.6, gap=1.9):
        self.fill(points, color, angle, gap)
        self.line(points, edge, width, True)

    def dot(self, x, y, r, color):
        self.line([(x - r * 0.1, y), (x + r * 0.1, y)], color, r * 2.0)

    def picture(self, rim=2.6):
        cut = self.shape.filter(ImageFilter.GaussianBlur(rim / 100.0 * BIG * 0.55)).point(lambda v: 255 if v > 22 else 0)
        # No holes in the paper: whatever cannot be reached from outside is filled.
        pad = Image.new("L", (BIG + 2, BIG + 2), 0)
        pad.paste(cut, (1, 1))
        ImageDraw.floodfill(pad, (0, 0), 128)
        cut = pad.crop((1, 1, BIG + 1, BIG + 1)).point(lambda v: 0 if v == 128 else 255)
        rgb = Image.fromarray(np.clip(self.color, 0, 255).astype("uint8"))
        rgb.putalpha(cut)
        # The colour of the rim runs on beyond the cut, so no dark seam shows when it is small.
        return rgb.resize((SIZE, SIZE), Image.LANCZOS)


def ring(cx, cy, rx, ry, n=10, start=0.0, end=360.0):
    out = []
    for i in range(n):
        a = math.radians(start + (end - start) * i / (n if end - start >= 360 else n - 1))
        out.append((cx + rx * math.cos(a), cy + ry * math.sin(a)))
    return out


GREEN, DARK_GREEN, LIME = (62, 176, 66), (24, 112, 48), (140, 205, 58)
RED, DARK_RED, PINK = (230, 58, 44), (158, 28, 30), (250, 118, 168)
BLUE, DARK_BLUE, SKY = (44, 122, 226), (24, 62, 150), (118, 190, 246)
YELLOW, ORANGE, GOLD = (255, 205, 34), (250, 138, 30), (222, 150, 14)
BROWN, DARK_BROWN, SKIN = (158, 98, 48), (98, 56, 28), (250, 204, 158)
PURPLE, GREY, INK = (146, 82, 204), (150, 156, 170), (44, 46, 62)


def face(s, x, y, size=1.0, color=INK):
    s.dot(x - 5.5 * size, y, 1.6 * size, color)
    s.dot(x + 5.5 * size, y, 1.6 * size, color)
    s.line([(x - 5 * size, y - 5 * size), (x, y - 8 * size), (x + 5 * size, y - 5 * size)], color, 1.9 * size, much=0.2)


def baum(s):
    s.shaped([(44, 1), (45, 20), (43, 38), (57, 38), (55, 20), (57, 1)], BROWN, DARK_BROWN, 86)
    crown = [(18, 52), (12, 66), (24, 82), (44, 93), (64, 91), (82, 78), (87, 60), (76, 45), (58, 38), (36, 40)]
    s.shaped(crown, GREEN, DARK_GREEN, 40, 3.0)
    for x, y in [(33, 60), (52, 76), (68, 62), (44, 50)]:
        s.line([(x - 7, y), (x, y + 5), (x + 7, y)], LIME, 2.2)
    for x, y in [(28, 72), (60, 54), (72, 74), (42, 66)]:
        s.dot(x, y, 3.2, RED)


def tanne(s):
    s.shaped([(45, 1), (45, 18), (55, 18), (55, 1)], BROWN, DARK_BROWN, 88)
    for base, wide, top in [(16, 36, 50), (38, 29, 72), (60, 21, 95)]:
        s.fill([(50 - wide, base), (50, top), (50 + wide, base), (50, base + 4)], (38, 140, 62), 62, rounded=False)
        s.line([(50 - wide, base), (50, top), (50 + wide, base)], DARK_GREEN, 2.8, much=0.3)
        s.line([(50 - wide, base), (50 - wide * 0.45, base + 5), (50, base + 1), (50 + wide * 0.45, base + 5), (50 + wide, base)], DARK_GREEN, 2.4, much=0.3)


def blume(s, petal=PINK, edge=(196, 40, 104), middle=YELLOW):
    s.line([(50, 1), (48, 20), (51, 42)], GREEN, 4.4)
    s.shaped([(49, 14), (36, 20), (26, 34), (40, 31), (49, 20)], GREEN, DARK_GREEN, 20, 2.0)
    s.shaped([(50, 20), (64, 26), (74, 41), (60, 37), (50, 28)], GREEN, DARK_GREEN, 70, 2.0)
    for k in range(6):
        a = math.radians(k * 60 + 30)
        s.shaped(ring(50 + 19 * math.cos(a), 64 + 19 * math.sin(a), 11, 11, 8), petal, edge, k * 60, 2.4)
    s.shaped(ring(50, 64, 11.5, 11.5, 9), middle, GOLD, 30, 2.4)
    face(s, 50, 66, 0.7)


def haus(s):
    s.fill([(16, 2), (16, 52), (84, 52), (84, 2)], YELLOW, 48, rounded=False)
    s.line([(16, 52), (16, 2), (84, 2), (84, 52)], GOLD, 2.8, much=0.0)
    s.shaped([(66, 60), (66, 84), (76, 84), (76, 60)], BROWN, DARK_BROWN, 88, 2.2)
    s.fill([(6, 50), (50, 92), (94, 50)], RED, 135, rounded=False)
    s.line([(6, 50), (50, 92), (94, 50), (6, 50)], DARK_RED, 3.2, much=0.0)
    s.fill([(42, 2), (42, 30), (58, 30), (58, 2)], BROWN, 88, rounded=False)
    s.line([(42, 2), (42, 30), (58, 30), (58, 2)], DARK_BROWN, 2.4, much=0.0)
    s.dot(54.5, 15, 1.4, YELLOW)
    for x in (28, 72):
        s.fill([(x - 8, 26), (x - 8, 42), (x + 8, 42), (x + 8, 26)], SKY, 40, rounded=False)
        s.line([(x - 8, 26), (x - 8, 42), (x + 8, 42), (x + 8, 26), (x - 8, 26)], DARK_BLUE, 2.2, much=0.0)
        s.line([(x, 26), (x, 42)], DARK_BLUE, 1.8)
        s.line([(x - 8, 34), (x + 8, 34)], DARK_BLUE, 1.8)
    s.shaped(ring(50, 66, 7, 7, 8), SKY, DARK_BLUE, 30, 2.2)


def pilz(s):
    s.shaped([(39, 2), (40, 24), (38, 42), (62, 42), (60, 24), (62, 2)], (250, 232, 200), (196, 158, 110), 86, 2.6)
    s.shaped([(9, 42), (14, 66), (32, 84), (52, 88), (72, 82), (88, 64), (91, 42), (50, 37)], RED, DARK_RED, 30, 3.0)
    for x, y, r in [(30, 62, 6), (52, 74, 6.5), (72, 58, 6), (50, 52, 4.6), (18, 50, 3.6), (84, 48, 3.2)]:
        s.fill(ring(x, y, r, r, 8), (255, 253, 246), 10, 1.2, 1.4)
    face(s, 50, 27, 0.72)


def dino(s):
    body = [(8, 26), (20, 34), (32, 50), (46, 56), (56, 60), (60, 78), (70, 90), (86, 88), (93, 78), (86, 70), (74, 68), (74, 50),
            (70, 32), (68, 18), (68, 2), (57, 2), (55, 16), (42, 16), (40, 2), (29, 2), (28, 18), (18, 22)]
    s.shaped(body, GREEN, DARK_GREEN, 25, 3.0)
    for x, y in [(24, 41), (36, 55), (48, 62), (56, 74), (62, 88)]:
        s.shaped([(x - 5, y - 3), (x - 3, y + 9), (x + 5, y + 1)], ORANGE, (196, 84, 14), 60, 2.0)
    s.fill([(48, 22), (46, 36), (56, 46), (66, 44), (64, 24)], LIME, 80)
    s.dot(79, 82, 2.0, INK)
    s.line([(80, 74), (86, 75), (91, 79)], INK, 1.8)


def katze(s):
    s.line([(74, 14), (90, 20), (90, 40), (82, 46)], ORANGE, 6.0)
    s.shaped([(24, 3), (22, 26), (34, 46), (64, 46), (76, 26), (74, 3)], ORANGE, (188, 84, 12), 80, 2.8)
    s.shaped([(22, 56), (20, 92), (36, 80), (62, 80), (78, 92), (77, 56), (62, 42), (36, 42)], ORANGE, (188, 84, 12), 25, 2.8)
    s.fill([(38, 5), (36, 24), (50, 32), (62, 24), (60, 5)], (255, 226, 176), 86)
    face(s, 49, 65, 1.25)
    for side in (-1, 1):
        for k in (0, 1):
            s.line([(49 + side * 14, 58 - k * 4), (49 + side * 31, 61 - k * 8)], INK, 1.3)
        s.line([(49 + side * 10, 3), (49 + side * 10, 12)], (188, 84, 12), 2.0)


def rakete(s):
    s.shaped([(38, 14), (50, 0), (62, 14), (56, 20), (44, 20)], ORANGE, RED, 88, 2.4)
    s.shaped([(34, 18), (16, 10), (22, 34), (34, 42)], BLUE, DARK_BLUE, 60, 2.6)
    s.shaped([(66, 18), (84, 10), (78, 34), (66, 42)], BLUE, DARK_BLUE, 120, 2.6)
    s.shaped([(34, 18), (30, 44), (36, 72), (50, 97), (64, 72), (70, 44), (66, 18)], (236, 238, 244), GREY, 84, 3.0)
    s.fill([(37, 73), (50, 96), (63, 73)], RED, 30)
    s.line([(36, 72), (50, 75), (64, 72)], DARK_RED, 2.6)
    s.shaped(ring(50, 54, 9.5, 9.5, 9), SKY, DARK_BLUE, 35, 2.8)
    s.line([(33, 28), (50, 31), (67, 28)], RED, 3.4)


def schnecke(s):
    s.shaped([(6, 4), (10, 14), (30, 18), (62, 16), (74, 30), (78, 50), (90, 48), (92, 30), (86, 10), (70, 2), (30, 2)], (246, 206, 120), GOLD, 15, 2.8)
    s.shaped(ring(44, 40, 27, 27, 11), PURPLE, (92, 40, 150), 40, 3.0)
    s.line([(44 + r * math.cos(a), 40 + r * math.sin(a)) for r, a in [(20 - k * 1.45, k * 0.75) for k in range(13)]], (250, 214, 90), 3.2, much=0.2)
    s.line([(80, 50), (76, 66)], GOLD, 2.4)
    s.line([(87, 49), (90, 65)], GOLD, 2.4)
    s.dot(76, 67, 2.6, INK)
    s.dot(90, 66, 2.6, INK)
    s.line([(81, 36), (85, 33), (90, 36)], INK, 1.8)


def auto(s):
    s.shaped([(10, 14), (12, 33), (26, 40), (35, 62), (65, 62), (76, 40), (89, 33), (90, 14)], BLUE, DARK_BLUE, 12, 3.0)
    s.shaped([(32, 40), (39, 55), (48, 55), (48, 40)], (214, 238, 252), DARK_BLUE, 50, 2.2)
    s.shaped([(53, 40), (53, 55), (62, 55), (70, 40)], (214, 238, 252), DARK_BLUE, 50, 2.2)
    for x in (27, 74):
        s.shaped(ring(x, 14, 12, 12, 10), INK, (20, 20, 30), 30, 2.4)
        s.fill(ring(x, 14, 5, 5, 8), (232, 234, 240), 30, 1.2, 1.2)
    s.dot(85, 28, 2.8, YELLOW)


def eis(s):
    s.fill([(34, 40), (50, 2), (66, 40)], (232, 170, 84), 50, rounded=False)
    for k in range(4):
        s.line([(36 + k * 8, 40), (46 + k * 3, 14 + abs(k - 1.5) * 6)], BROWN, 1.6)
    s.line([(33, 41), (50, 2), (67, 41)], BROWN, 2.8, much=0.0)
    s.shaped(ring(37, 52, 15, 14, 9), PINK, (206, 52, 112), 30, 2.8)
    s.shaped(ring(63, 52, 15, 14, 9), (150, 220, 160), DARK_GREEN, 60, 2.8)
    s.shaped(ring(50, 71, 16, 15, 9), (255, 236, 150), GOLD, 20, 2.8)
    s.dot(50, 88, 4.4, RED)
    face(s, 50, 73, 0.8)


def sonne(s):
    for k in range(12):
        a = math.radians(k * 30 + 8)
        s.line([(50 + 32 * math.cos(a), 50 + 32 * math.sin(a)), (50 + 46 * math.cos(a), 50 + 46 * math.sin(a))], ORANGE if k % 2 else YELLOW, 5.0)
    s.shaped(ring(50, 50, 27, 27, 12), YELLOW, ORANGE, 30, 3.4)
    for x in (35, 65):
        s.fill(ring(x, 44, 5, 4, 8), (255, 158, 90), 30, 1.4, 0.9)
    face(s, 50, 55, 1.5)


def wolke(s):
    cloud = [(8, 40), (6, 54), (18, 63), (28, 74), (46, 76), (58, 70), (74, 72), (86, 62), (95, 50), (88, 36), (50, 32), (18, 32)]
    s.shaped(cloud, (206, 230, 250), (92, 154, 222), 12, 3.2, 3.0)
    face(s, 50, 56, 1.1, (44, 84, 150))


def regenbogen(s):
    for k, c in enumerate([RED, ORANGE, YELLOW, GREEN, BLUE, PURPLE]):
        r = 46 - k * 5.0
        s.line([(50 + r * math.cos(math.radians(a)), 2 + r * 1.55 * math.sin(math.radians(a))) for a in range(0, 181, 12)], c, 5.4, much=0.4)


def vogel(s):
    s.shaped([(16, 40), (30, 58), (52, 62), (72, 54), (78, 40), (60, 26), (36, 26)], (255, 110, 84), DARK_RED, 20, 2.8)
    s.shaped([(74, 44), (92, 40), (76, 34)], YELLOW, GOLD, 10, 2.2)
    s.shaped([(36, 48), (24, 74), (52, 70), (60, 50)], YELLOW, GOLD, 80, 2.4)
    s.shaped([(18, 40), (4, 52), (6, 34)], YELLOW, GOLD, 80, 2.4)
    s.dot(66, 47, 2.4, INK)


def flagge(s):
    """The chequered flag at the start of the sheet."""
    s.line([(22, 1), (22, 50), (23, 96)], DARK_BROWN, 5.0)
    s.line([(22, 1), (22, 50), (23, 96)], GOLD, 2.6)
    s.fill([(25, 93), (55, 88), (92, 94), (91, 52), (56, 46), (25, 51)], (245, 245, 240), 20)
    for row in range(4):
        for col in range(6):
            if (row + col) % 2 == 0:
                x, y = 25 + col * 11.1, 82 - row * 10.4 + 2.6 * math.cos(col * 0.95)
                s.fill([(x, y), (x + 11, y), (x + 11, y + 10.4), (x, y + 10.4)], (36, 36, 46), 60, 1.7, 0.7, False)
    s.line([(25, 93), (55, 88), (92, 94), (91, 52), (56, 46), (25, 51)], INK, 2.4, True)
    s.dot(23, 96, 3.4, RED)


def herz(s):
    s.shaped([(50, 14), (14, 48), (14, 72), (30, 84), (46, 78), (50, 68), (54, 78), (70, 84), (86, 72), (86, 48)], RED, DARK_RED, 40, 3.2)
    face(s, 50, 58, 1.2)


PICTURES = [baum, tanne, blume, haus, pilz, dino, katze, rakete, schnecke, auto, eis, herz, sonne, wolke, regenbogen, vogel, flagge]


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets" / "crayon"
    out.mkdir(parents=True, exist_ok=True)
    for k, draw in enumerate(PICTURES):
        sheet = Sheet(100 + k)
        draw(sheet)
        sheet.picture().save(out / f"{draw.__name__}.png", optimize=True)
    print(f"{len(PICTURES)} crayon pictures in {out}")


if __name__ == "__main__":
    main()
