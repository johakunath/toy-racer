"""Draws the leaf pictures for the game's trees and bushes (assets/surfaces/leaves.webp, needles.webp).

leaves.webp   2 x 2 different clusters of broad leaves
needles.webp  2 fir branches side by side, stem at the bottom
Red = how light, green = a random number per leaf, blue = depth in the cluster (dark inside),
alpha = the shape. The shader adds the colour. Run: tools/.venv/Scripts/python.exe tools/make_foliage_textures.py
"""
import math
import pathlib
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "surfaces"
BIG = 1024      # drawn this large per cluster, then shrunk
SMALL = 256


def leaf(draw: ImageDraw.ImageDraw, x: float, y: float, angle: float, length: float, width: float, light: int, number: int, depth: int) -> None:
    ca, sa = math.cos(angle), math.sin(angle)

    def at(u: float, v: float) -> tuple:
        return (x + (u * ca - v * sa), y + (u * sa + v * ca))

    left, right = [], []
    for i in range(13):
        t = i / 12.0
        w = width * math.sin(math.pi * t ** 0.8) * (1.0 - 0.25 * t)
        left.append(at(t * length, w))
        right.append(at(t * length, -w))
    # A dark outline separates the leaf from those below, one half catches more light.
    draw.polygon(left + right[::-1], fill=(max(light - 62, 0), number, max(depth - 40, 0), 255), outline=(max(light - 90, 0), number, max(depth - 60, 0), 255))
    inner_l = [at(i / 12.0 * length * 0.97, width * 0.88 * math.sin(math.pi * (i / 12.0) ** 0.8) * (1 - 0.25 * i / 12.0)) for i in range(13)]
    inner_r = [at(i / 12.0 * length * 0.97, -width * 0.88 * math.sin(math.pi * (i / 12.0) ** 0.8) * (1 - 0.25 * i / 12.0)) for i in range(13)]
    mid = [at(i / 12.0 * length * 0.97, 0) for i in range(13)]
    draw.polygon(inner_l + mid[::-1], fill=(light, number, depth, 255))
    draw.polygon(inner_r + mid[::-1], fill=(max(light - 26, 0), number, depth, 255))
    draw.line(mid, fill=(min(light + 26, 255), number, depth, 255), width=5)


def cluster(rng: random.Random) -> Image.Image:
    image = Image.new("RGBA", (BIG, BIG), (110, 128, 60, 0))
    draw = ImageDraw.Draw(image)
    c = BIG / 2
    # From the outside in: every ring lies over the one before.
    for ring, (radius, count, size, light, depth) in enumerate([
            (330, 26, 150, 120, 120), (255, 24, 160, 145, 150), (170, 18, 165, 170, 190), (85, 11, 165, 195, 225), (10, 6, 160, 215, 255)]):
        for i in range(count):
            a = math.tau * (i + rng.random()) / count
            r = radius * rng.uniform(0.75, 1.12)
            length = size * rng.uniform(0.8, 1.2)
            x, y = c + math.cos(a) * r, c + math.sin(a) * r
            turn = a + rng.uniform(-0.9, 0.9)
            x -= math.cos(turn) * length * 0.45
            y -= math.sin(turn) * length * 0.45
            leaf(draw, x, y, turn, length, length * rng.uniform(0.24, 0.31), int(light + rng.uniform(-22, 22)), rng.randrange(256), depth)
    return image


def branch(rng: random.Random) -> Image.Image:
    image = Image.new("RGBA", (BIG, BIG * 2), (90, 128, 60, 0))
    draw = ImageDraw.Draw(image)

    def twig(x0: float, y0: float, x1: float, y1: float, needle: float, light: int) -> None:
        length = math.hypot(x1 - x0, y1 - y0)
        steps = int(length / 8)
        base = math.atan2(y1 - y0, x1 - x0)
        for layer in range(2):
            for i in range(steps):
                t = i / steps
                x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                for side in (-1, 1):
                    a = base + side * rng.uniform(0.45, 0.95)
                    n = needle * (1.0 - 0.45 * t) * rng.uniform(0.75, 1.15)
                    tone = int(light + layer * 45 + 40 * t + rng.uniform(-25, 25))
                    draw.line([(x, y), (x + math.cos(a) * n, y + math.sin(a) * n)],
                              fill=(max(min(tone, 255), 0), rng.randrange(256), 130 + layer * 80, 255), width=11)
        draw.line([(x0, y0), (x1, y1)], fill=(70, 20, 120, 255), width=9)

    c = BIG / 2
    top, foot = 70, BIG * 2 - 20
    for i in range(11):
        t = i / 11.0
        y = foot - (foot - top) * (0.06 + 0.86 * t)
        reach = 400 * (1.0 - t) ** 0.8 * (0.6 + 0.4 * min(1.0, t * 5)) + 60
        for side in (-1, 1):
            twig(c, y, c + side * reach * rng.uniform(0.85, 1.05), y - reach * rng.uniform(0.55, 0.8), 92, 95)
    twig(c, foot, c, top, 105, 105)
    return image


def shrink(image: Image.Image, size: tuple) -> Image.Image:
    # Colours spread under the transparent edge, so no dark fringe appears at the rim.
    alpha = image.getchannel("A")
    spread = image.convert("RGB")
    for radius in (4, 10, 24):
        blurred = image.convert("RGBa").filter(ImageFilter.GaussianBlur(radius)).convert("RGBA")
        spread.paste(blurred.convert("RGB"), mask=alpha.point(lambda a: 0 if a else 255) if radius == 4 else
                     Image.eval(blurred.getchannel("A"), lambda a: 0))
    small = spread.resize(size, Image.LANCZOS)
    small.putalpha(alpha.resize(size, Image.LANCZOS))
    return small


if __name__ == "__main__":
    rng_ = random.Random(4)
    sheet = Image.new("RGBA", (SMALL * 2, SMALL * 2))
    for k in range(4):
        sheet.paste(shrink(cluster(rng_), (SMALL, SMALL)), ((k % 2) * SMALL, (k // 2) * SMALL))
    sheet.save(OUT / "leaves.webp", quality=92, method=6, exact=True)
    sheet = Image.new("RGBA", (SMALL * 2, SMALL * 2))
    for k in range(2):
        sheet.paste(shrink(branch(rng_), (SMALL, SMALL * 2)), (k * SMALL, 0))
    sheet.save(OUT / "needles.webp", quality=92, method=6, exact=True)
    print("leaves, needles")
