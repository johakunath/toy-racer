"""Turns the pictures of tools/album_art.gd into stickers: cut to the thing, a white rim round it, 320 px.

    python tools/make_album_stickers.py <folder with the pictures> [--only id,id]

Writes assets/stickers/album/<id>.png. The soft shadow under a sticker is drawn by the game.
"""
import argparse
import pathlib

from PIL import Image, ImageChops, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/stickers/album"
SIZE = 320
RIM = 13          # px of the finished sticker


def sticker(source: Image.Image) -> Image.Image:
    source = source.convert("RGBA")
    box = source.getchannel("A").point(lambda a: 255 if a > 20 else 0).getbbox()
    thing = source.crop(box)
    room = SIZE - 2 * RIM - 6
    scale = room / max(thing.size)
    # Premultiplied, so no dark edge comes from the transparent pixels.
    thing = thing.convert("RGBa").resize((max(1, round(thing.width * scale)), max(1, round(thing.height * scale))), Image.LANCZOS).convert("RGBA")
    page = Image.new("RGBA", (SIZE * 2, SIZE * 2))
    big = thing.resize((thing.width * 2, thing.height * 2), Image.BILINEAR)
    page.paste(big, ((SIZE * 2 - big.width) // 2, (SIZE * 2 - big.height) // 2))
    alpha = page.getchannel("A").point(lambda a: 255 if a > 90 else 0)
    # The rim: a round brush along the edge, and small holes are closed like on a real sticker.
    rim = alpha
    for _ in range(RIM * 2 // 4):
        rim = rim.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.6)).point(lambda a: 255 if a > 110 else 0)
    rim = rim.filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.MinFilter(17)).filter(ImageFilter.GaussianBlur(3)).point(lambda a: max(0, min(255, (a - 96) * 4)))
    white = Image.new("RGBA", page.size, (255, 255, 255, 255))
    white.putalpha(rim)
    out = Image.alpha_composite(white, page)
    out.putalpha(ImageChops.lighter(rim, page.getchannel("A")))
    return out.convert("RGBa").resize((SIZE, SIZE), Image.LANCZOS).convert("RGBA")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", type=pathlib.Path)
    parser.add_argument("--only", default="")
    args = parser.parse_args()
    only = [x for x in args.only.split(",") if x]
    OUT.mkdir(parents=True, exist_ok=True)
    n = 0
    for file in sorted(args.folder.glob("*.png")):
        if only and file.stem not in only:
            continue
        sticker(Image.open(file)).save(OUT / file.name, optimize=True)
        n += 1
    print(f"{n} stickers in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
