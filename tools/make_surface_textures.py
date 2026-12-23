"""Packs CC0 photo materials from ambientCG into the game's surface textures (assets/surfaces/).

Every surface becomes two small pictures, without a colour of its own, so the game keeps its toy
colours and only gains the feel of the material:
  <name>_detail.webp   R = light and dark (0.5 = no change), G = roughness, B = height
  <name>_normal.webp   bumps (OpenGL)

Run:  tools/.venv/Scripts/python.exe tools/make_surface_textures.py      (needs numpy, Pillow)
Downloads about 60 MB into a temporary folder; nothing is uploaded. Licence: CC0 (licenses/).
"""
import io
import pathlib
import urllib.request
import zipfile

import numpy as np
from PIL import Image

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "surfaces"
# name: (ambientCG id, contrast of light and dark, how much large blotches are flattened 0..1, size)
SURFACES = {
    "asphalt": ("Asphalt031", 0.15, 0.7, 1024),
    "grass": ("Grass005", 0.16, 0.8, 1024),
    "wood": ("Wood049", 0.15, 0.5, 1024),
    "veneer": ("Wood026", 0.15, 0.3, 1024),
    "fabric": ("Fabric061", 0.15, 0.9, 512),
    "linen": ("Fabric036", 0.13, 0.9, 1024),
    "carpet": ("Carpet016", 0.14, 0.9, 1024),
    "plaster": ("Plaster001", 0.05, 0.6, 1024),
    "rock": ("Rock030", 0.17, 0.5, 1024),
    "bark": ("Bark014", 0.17, 0.6, 1024),
    "cobble": ("PavingStones138", 0.16, 0.6, 1024),
    "soil": ("Ground054", 0.1, 0.7, 512),
}


def fetch(asset: str) -> dict:
    url = f"https://ambientcg.com/get?file={asset}_1K-JPG.zip"
    request = urllib.request.Request(url, headers={"User-Agent": "texture-packer"})
    data = urllib.request.urlopen(request, timeout=120).read()
    maps = {}
    with zipfile.ZipFile(io.BytesIO(data)) as bundle:
        for item in bundle.namelist():
            for kind in ("Color", "NormalGL", "Roughness", "Displacement"):
                if item.endswith(f"_{kind}.jpg"):
                    maps[kind] = Image.open(io.BytesIO(bundle.read(item)))
                    maps[kind].load()
    return maps


def blur_wrapped(a: np.ndarray, radius: float) -> np.ndarray:
    """Gaussian blur that wraps round the edges, so the texture stays seamless."""
    fy = np.fft.fftfreq(a.shape[0])[:, None]
    fx = np.fft.fftfreq(a.shape[1])[None, :]
    kernel = np.exp(-2.0 * (np.pi * radius) ** 2 * (fx * fx + fy * fy))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * kernel))


def grey(image: Image.Image, size: int) -> np.ndarray:
    return np.asarray(image.convert("L").resize((size, size), Image.LANCZOS), dtype=np.float64) / 255.0


def pack(name: str, asset: str, contrast: float, flatten: float, size: int) -> None:
    maps = fetch(asset)
    light = grey(maps["Color"], size)
    light -= (blur_wrapped(light, size / 14.0) - light.mean()) * flatten
    light = (light - light.mean()) / max(light.std(), 1e-4) * contrast + 0.5
    rough = grey(maps["Roughness"], size)
    height = grey(maps["Displacement"], size)
    lo, hi = np.percentile(height, [1, 99])
    height = (height - lo) / max(hi - lo, 1e-4)
    rgb = np.clip(np.dstack([light, rough, height]), 0.0, 1.0)
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((rgb * 255).astype(np.uint8)).save(OUT / f"{name}_detail.webp", quality=88, method=6)
    if name == "bark":  # trunks use an ordinary material: the light and dark alone as a picture
        Image.fromarray((np.clip(light * 1.5, 0.0, 1.0) * 255).astype(np.uint8)).save(OUT / "bark_grey.webp", quality=88)
    normal = maps["NormalGL"].convert("RGB").resize((size, size), Image.LANCZOS)
    normal.save(OUT / f"{name}_normal.webp", quality=90, method=6)
    print(name, asset, f"roughness {rough.mean():.2f}")


def fbm(size: int, rng: np.random.Generator, lowest: int, highest: int, falloff: float) -> np.ndarray:
    """Seamless cloudy noise, 0..1, from waves `lowest` to `highest` per picture."""
    freq = np.hypot(np.fft.fftfreq(size)[:, None], np.fft.fftfreq(size)[None, :]) * size
    band = np.where((freq >= lowest) & (freq <= highest), 1.0 / np.maximum(freq, 1.0) ** falloff, 0.0)
    noise = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((size, size))) * band))
    order = np.argsort(np.argsort(noise, axis=None)).reshape(noise.shape)  # even spread over 0..1
    return order / (noise.size - 1.0)


def noise_texture() -> None:
    """noise.webp: R = large patches, G = medium patches, B = fine grain, for every shader."""
    rng = np.random.default_rng(7)
    size = 512
    planes = [fbm(size, rng, 2, 40, 1.9), fbm(size, rng, 5, 120, 1.5), fbm(size, rng, 30, 256, 0.6)]
    Image.fromarray((np.dstack(planes) * 255).astype(np.uint8)).save(OUT / "noise.webp", quality=92, method=6)
    print("noise")


if __name__ == "__main__":
    noise_texture()
    for surface, (asset_id, contrast_, flatten_, size_) in SURFACES.items():
        pack(surface, asset_id, contrast_, flatten_, size_)
