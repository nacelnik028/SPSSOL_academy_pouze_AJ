"""Grime of the rooms: assets/textures/grime/grime_atlas.png (deterministic, no sources).

    python -I tools/build_grime_textures.py
Then import once: <console exe> --headless --path . --import

One 1024 px image, 2 x 2 cells of 512 px, white = no change. scripts/world/Grime.gd lays
them as multiply decals (unshaded, BLEND_MODE_MUL), so they darken whatever light the
surface gets, on the PC and on the PICO alike:
  0 scuff   floor wear where people walk and chairs roll (soft streaks and grit)
  1 stain   a dried spill or a water mark with a darker rim
  2 smudge  hand grime around door controls and handles
  3 wheel   arcs of chair casters under a desk
Every cell fades to white well inside its border, so mipmaps never mix the cells.
"""
import os

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "textures", "grime", "grime_atlas.png")
CELL = 512


def blur(a, radius):
    image = Image.fromarray(np.clip(a * 255.0, 0, 255).astype(np.uint8))
    return np.asarray(image.filter(ImageFilter.GaussianBlur(radius)), np.float32) / 255.0


def noise(rng, cells, radius):
    """Smooth value noise in 0..1 (bicubic upsampling of a random grid, then a blur)."""
    grid = rng.random((cells, cells)).astype(np.float32)
    image = Image.fromarray((grid * 255).astype(np.uint8)).resize((CELL, CELL), Image.BICUBIC)
    a = np.asarray(image, np.float32) / 255.0
    return blur(a, radius) if radius > 0 else a


def window(power=2.0, inner=0.55):
    """1 in the middle, 0 from 92 % of the half width outwards."""
    y, x = np.mgrid[0:CELL, 0:CELL].astype(np.float32)
    d = np.hypot(x - CELL / 2 + 0.5, y - CELL / 2 + 0.5) / (CELL / 2)
    return np.clip((0.92 - d) / (0.92 - inner), 0.0, 1.0) ** power


def scuff(rng):
    y, x = np.mgrid[0:CELL, 0:CELL].astype(np.float32) / CELL
    streaks = np.zeros((CELL, CELL), np.float32)
    for _ in range(14):
        angle = rng.normal(0.0, 0.18)
        offset = rng.uniform(0.2, 0.8)
        width = rng.uniform(0.006, 0.03)
        across = (y - offset) * np.cos(angle) - (x - 0.5) * np.sin(angle)
        streaks += rng.uniform(0.3, 1.0) * np.exp(-(across / width) ** 2)
    streaks = blur(streaks / streaks.max(), 2.0)
    grit = (rng.random((CELL, CELL)).astype(np.float32) > 0.985) * rng.random((CELL, CELL)).astype(np.float32)
    cloud = noise(rng, 6, 18)
    dark = 0.55 * streaks * noise(rng, 10, 6) + 0.35 * cloud ** 2 + 0.25 * blur(grit, 0.8)
    return 1.0 - 0.32 * np.clip(dark, 0.0, 1.0) * window(1.6, 0.35)


def stain(rng):
    y, x = np.mgrid[0:CELL, 0:CELL].astype(np.float32) / CELL - 0.5
    wobble = noise(rng, 7, 10) - 0.5
    r = np.hypot(x, y) + 0.12 * wobble
    edge = 0.3
    body = np.clip((edge - r) / 0.04, 0.0, 1.0)
    rim = np.exp(-((r - edge + 0.01) / 0.012) ** 2)
    dark = 0.18 * body * (0.6 + 0.4 * noise(rng, 12, 4)) + 0.45 * rim
    return 1.0 - 0.38 * np.clip(blur(dark, 1.5), 0.0, 1.0) * window(1.0, 0.7)


def smudge(rng):
    cloud = noise(rng, 5, 22) * noise(rng, 14, 6)
    prints = (noise(rng, 40, 2) > 0.62).astype(np.float32) * noise(rng, 8, 8)
    dark = 0.75 * cloud + 0.3 * blur(prints, 2.0)
    return 1.0 - 0.34 * np.clip(dark, 0.0, 1.0) * window(1.4, 0.3)


def wheel(rng):
    y, x = np.mgrid[0:CELL, 0:CELL].astype(np.float32) / CELL - 0.5
    r = np.hypot(x, y)
    a = np.arctan2(y, x)
    dark = np.zeros((CELL, CELL), np.float32)
    for _ in range(9):
        radius = rng.uniform(0.12, 0.38)
        start = rng.uniform(-np.pi, np.pi)
        length = rng.uniform(0.6, 2.2)
        arc = ((a - start) % (2 * np.pi)) < length
        dark += rng.uniform(0.4, 1.0) * arc * np.exp(-((r - radius) / 0.006) ** 2)
    dark = blur(dark, 1.2) * (0.5 + 0.5 * noise(rng, 9, 5)) + 0.2 * noise(rng, 5, 20) ** 2
    return 1.0 - 0.3 * np.clip(dark, 0.0, 1.0) * window(1.2, 0.5)


def main():
    rng = np.random.default_rng(20261205)
    cells = [scuff(rng), stain(rng), smudge(rng), wheel(rng)]
    atlas = np.ones((CELL * 2, CELL * 2), np.float32)
    for index, cell in enumerate(cells):
        x, y = (index % 2) * CELL, (index // 2) * CELL
        atlas[y:y + CELL, x:x + CELL] = cell
    # Slightly warm grime (dust and skin oil), never a coloured cast.
    rgb = np.stack([atlas, atlas ** 1.04, atlas ** 1.1], -1)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    Image.fromarray(np.clip(rgb * 255.0 + 0.5, 0, 255).astype(np.uint8)).save(OUT, optimize=True)
    import_path = OUT + ".import"
    if not os.path.exists(import_path):
        with open(import_path, "w", encoding="utf-8", newline="\n") as handle:
            handle.write("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\n"
                         "compress/mode=2\nmipmaps/generate=true\ndetect_3d/compress_to=0\n")
    print("GRIME atlas %s, min %.3f" % (os.path.relpath(OUT, ROOT), float(atlas.min())))


if __name__ == "__main__":
    main()
