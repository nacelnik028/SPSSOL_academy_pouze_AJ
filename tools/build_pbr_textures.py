"""Build the AA/AAA textures of the academy from the CC0 sources in tools/cc0_sources/.

    python -I tools/fetch_cc0_sources.py      # once: download the sources (~370 MB, CC0)
    python -I tools/build_pbr_textures.py      # every set
    python -I tools/build_pbr_textures.py --only carpet,plaster --preview test-output/pbr-preview.png
Then import once: <console exe> --headless --path . --import

Output in assets/textures/pbr/ (JPEG 4:4:4, deterministic):
  <kind>_albedo.jpg  1024 px, PC. Structure in colour with a neutral mean; the hue stays
                     albedo_color of RoomSurfaces (palette and sign contrast unchanged).
  <kind>_normal.jpg  1024 px, PC. OpenGL normal map (Godot convention, green up).
  <kind>_orm.jpg     1024 px, PC. R ambient occlusion, G absolute roughness, B unused.
  <kind>_mobile.jpg   512 px, PICO. Albedo with baked occlusion and relief: the PICO profile
                     lights per vertex, where normal and roughness maps have no effect.
  floor_*            tile images of assets/materials/server_floor.gdshader (01, 02, hub).
  detail_*           micro detail of the procedural objects of Geometry.gd (PC only).
  photo_city*.jpg    360 degree band of a CC0 night HDRI for the framed pictures of the hub
                     corridor and the hotel (panorama.gdshader, photo = 1); _mobile for the PICO.
Plus scripts/world/SurfaceTextures.gd (generated catalogue: period in metres and colour
gain per kind) and assets/textures/pbr/CREDITS.md. Patterned surfaces (ceiling tiles,
carpet and vinyl tiles, airport tiles, boards, slats, ribs, stripes, rug) keep the joint
layout of tools/build_room_textures.gd, so they still line up with the geometry.
"""
import argparse
import math
import os
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "cc0_sources")
OUT = os.path.join(ROOT, "assets", "textures", "pbr")
CATALOG = os.path.join(ROOT, "scripts", "world", "SurfaceTextures.gd")
SURFACES = os.path.join(ROOT, "scripts", "world", "RoomSurfaces.gd")
PC = 1024
MOBILE = 512
# Linear mean of the old grey images (0.9 sRGB): the colour gain brings every set back to it.
OLD_MEAN = 0.787
LUMA = np.array([0.2126, 0.7152, 0.0722], np.float32)
# Relief baked into the PICO albedo, light from the upper left.
LIGHT = np.array([-0.42, 0.55, 0.72], np.float32)
JPEG_QUALITY = 93

PROVIDERS = {
    "polyhaven": ("Poly Haven", "https://polyhaven.com/a/"),
    "ambientcg": ("ambientCG", "https://ambientcg.com/view?id="),
}
PROVIDER_OF = {
    "white_plaster_02": "polyhaven", "blue_metal_plate": "polyhaven", "book_pattern": "polyhaven",
    "oak_veneer_01": "polyhaven", "wood_table_001": "polyhaven", "plywood": "polyhaven",
    "brown_leather": "polyhaven", "concrete_floor_worn_001": "polyhaven", "shanghai_bund": "polyhaven",
}


class Recipe:
    """How one kind is made. src_m: metres of one source repeat; others grade the result."""

    def __init__(self, source, src_m, *, metres=None, turn=0, contrast=0.8, broad=0.5, chroma=0.15,
                 mean=OLD_MEAN, normal=1.0, spread=0.06, ao=0.7, relief=0.22, pattern=None, size=PC, own=False,
                 balance=None, balance_amount=0.85):
        self.source, self.src_m, self.metres, self.turn, self.own = source, src_m, metres, turn, own
        # own kinds only: white balance of the source towards this sRGB hex (the designed hue),
        # the variation between bricks, boards or stones stays as in the source.
        self.balance, self.balance_amount = balance, balance_amount
        self.contrast, self.broad, self.chroma, self.mean = contrast, broad, chroma, mean
        self.normal, self.spread, self.ao, self.relief = normal, spread, ao, relief
        self.pattern, self.size = pattern, size


# metres=None keeps the period of RoomSurfaces.KINDS (patterned kinds must keep it).
RECIPES = {
    # 01 / 02
    "carpet": Recipe("Carpet012", 1.0, contrast=0.65, chroma=0.35, normal=0.6, spread=0.04, ao=0.45, pattern="carpet"),
    "metal_panel": Recipe("blue_metal_plate", 2.0, contrast=0.8, broad=0.6, chroma=0.3, normal=0.7, spread=0.07),
    "plaster": Recipe("white_plaster_02", 2.0, contrast=0.7, broad=0.5, chroma=0.25, normal=0.6, spread=0.04, ao=0.35),
    "ceiling_tile": Recipe("OfficeCeiling001", 3.6, chroma=0.2, normal=1.2, spread=0.03, pattern="ceiling"),
    "laminate": Recipe("Plastic011", 1.0, contrast=0.8, chroma=0.3, normal=0.6, spread=0.05),
    "fabric": Recipe("book_pattern", 0.25, contrast=0.9, chroma=0.4, normal=1.0, spread=0.04, turn=1),
    "powder": Recipe("Plastic018B", 0.5, contrast=0.7, broad=0.55, chroma=0.3, normal=0.45, spread=0.06),
    "wood_hpl": Recipe("oak_veneer_01", 1.0, turn=1, contrast=0.95, chroma=1.0, mean=0.6, normal=0.5, spread=0.05, own=True),
    # Desk tops of 02 and 03: the same oak veneer, finer and lighter, lacquered (low spread).
    "desk_wood": Recipe("oak_veneer_01", 1.2, turn=1, contrast=0.85, chroma=0.85, mean=0.66, normal=0.35, spread=0.03, own=True),
    # 03
    "linoleum": Recipe("Plastic018B", 1.0, contrast=0.75, chroma=0.35, normal=0.5, spread=0.06, pattern="linoleum"),
    "whiteboard": Recipe("Plastic010", 2.0, contrast=0.4, chroma=0.15, mean=0.75, normal=0.25, spread=0.02, pattern="whiteboard"),
    "cork": Recipe("Cork003", 0.5, contrast=1.0, chroma=1.0, mean=0.6, normal=1.0, spread=0.05, own=True),
    "paper": Recipe("Paper001", 0.5, contrast=0.8, chroma=0.2, mean=0.75, normal=0.7, spread=0.03),
    # 04
    # The source is a pale yellow brick: balanced to the terracotta of the restaurant (a86f52),
    # stored darker (mean 0.32) so the saturated red does not clip; the gain restores the brightness.
    "brick": Recipe("Bricks105", 1.5, metres=1.5, contrast=1.0, chroma=1.0, mean=0.32, normal=1.0, spread=0.06, ao=0.9, own=True,
                    balance="a86f52"),
    "wood": Recipe("wood_table_001", 1.0, turn=1, contrast=0.95, chroma=1.0, mean=0.55, normal=0.6, spread=0.05, pattern="boards", own=True),
    "wood_slats": Recipe("oak_veneer_01", 0.5, turn=1, contrast=0.95, chroma=1.0, mean=0.6, normal=0.6, spread=0.05, pattern="slats", own=True),
    "parquet": Recipe("WoodFloor034", 1.2, contrast=0.95, chroma=1.0, mean=0.55, normal=0.8, spread=0.06, ao=0.8, own=True),
    "marble": Recipe("Marble021", 1.6, contrast=1.0, broad=0.6, chroma=1.0, mean=0.7, normal=0.3, spread=0.03, own=True),
    "wallpaper": Recipe("Paper001", 0.4, contrast=0.8, chroma=0.3, mean=0.72, normal=0.8, spread=0.04, pattern="wallpaper"),
    "rug": Recipe("Carpet012", 0.5, contrast=0.75, chroma=0.5, mean=0.6, normal=0.7, spread=0.03, ao=0.5, pattern="rug"),
    "leather": Recipe("brown_leather", 0.5, contrast=1.0, chroma=1.0, mean=0.6, normal=0.9, spread=0.08, own=True),
    "airport_tile": Recipe("Terrazzo004", 0.6, contrast=0.8, chroma=0.4, mean=0.72, normal=0.5, spread=0.05, pattern="airport", size=1020),
    "rubber": Recipe("Rubber004", 0.5, contrast=0.8, chroma=0.2, mean=0.6, normal=0.8, spread=0.05, pattern="ribs"),
    "linen": Recipe("book_pattern", 0.2, contrast=0.8, chroma=0.2, mean=0.75, normal=0.8, spread=0.03),
    "slate": Recipe("concrete_floor_worn_001", 1.2, contrast=0.75, broad=0.8, chroma=0.5, mean=0.6, normal=0.35, spread=0.05,
                    pattern="chalkboard"),
    # 05 and the hub
    "esd_vinyl": Recipe("Plastic018B", 0.6, contrast=0.7, chroma=0.35, normal=0.5, spread=0.05, pattern="esd"),
    "plywood": Recipe("plywood", 1.2, turn=1, contrast=0.55, broad=0.5, chroma=0.35, normal=0.45, spread=0.04, pattern="plywood"),
    "lamella": Recipe("oak_veneer_01", 1.0, contrast=0.95, chroma=1.0, mean=0.6, normal=0.5, spread=0.05, own=True),
}


# --- colour and images -------------------------------------------------------------------
def lin(x):
    x = np.clip(x, 0.0, None)
    return np.where(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055) ** 2.4).astype(np.float32)


def srgb(x):
    x = np.clip(x, 0.0, 1.0)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055).astype(np.float32)


def save(path, a):
    data = (np.clip(a, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    Image.fromarray(data).save(path, "JPEG", quality=JPEG_QUALITY, subsampling=0)


def import_settings(path, normal=False):
    if os.path.exists(path + ".import"):
        return
    lines = ["[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "", "[params]", "",
             "compress/mode=2", "compress/high_quality=false", "compress/lossy_quality=0.7",
             "compress/normal_map=%d" % (1 if normal else 2), "mipmaps/generate=true", "mipmaps/limit=-1",
             "roughness/mode=0", "process/fix_alpha_border=true", "process/premult_alpha=false",
             "process/size_limit=0", "detect_3d/compress_to=0", ""]
    with open(path + ".import", "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines))


# --- resampling ----------------------------------------------------------------------------
def _plane(p, w, h):
    return np.asarray(Image.fromarray(p.astype(np.float32), "F").resize((w, h), Image.LANCZOS), np.float32)


def _resize_planes(a, w, h):
    if a.ndim == 2:
        return _plane(a, w, h)
    return np.stack([_plane(a[..., c], w, h) for c in range(a.shape[2])], axis=2)


def resize(a, w, h):
    """Periodic Lanczos resize: the result tiles as seamlessly as the source."""
    H, W = a.shape[:2]
    if (W, H) == (w, h):
        return a.astype(np.float32).copy()
    ux, uy = W // math.gcd(W, w), H // math.gcd(H, h)
    mx = ux * math.ceil((3.0 * W / w + 3.0) / ux)
    my = uy * math.ceil((3.0 * H / h + 3.0) / uy)
    p = np.pad(a, ((my, my), (mx, mx)) + ((0, 0),) * (a.ndim - 2), mode="wrap")
    tw, th = (W + 2 * mx) * w // W, (H + 2 * my) * h // H
    ox, oy = mx * w // W, my * h // H
    return _resize_planes(p, tw, th)[oy:oy + h, ox:ox + w]


def lowpass(a, factor):
    H, W = a.shape[:2]
    return resize(resize(a, max(W // factor, 2), max(H // factor, 2)), W, H)


def tile(a, nx, ny):
    return np.tile(a, (ny, nx) + (1,) * (a.ndim - 2))


def take(a, x0, y0, w, h, ox, oy):
    """w x h window of the periodic map a, starting at (x0+ox, y0+oy)."""
    H, W = a.shape[:2]
    rows = (np.arange(y0, y0 + h) + oy) % H
    cols = (np.arange(x0, x0 + w) + ox) % W
    return a[np.ix_(rows, cols)]


# --- normals -------------------------------------------------------------------------------
def decode(rgb):
    return rgb * 2.0 - 1.0


def normalised(n):
    return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)


def height_normal(h, k):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    return normalised(np.stack([-dx * k, dy * k, np.ones_like(h)], axis=-1))


def whiteout(n1, n2):
    return normalised(np.stack([n1[..., 0] + n2[..., 0], n1[..., 1] + n2[..., 1], n1[..., 2] * n2[..., 2]], axis=-1))


# --- sources ---------------------------------------------------------------------------------
_sources = {}
_maps = {}


def source(asset):
    if asset in _sources:
        return _sources[asset]
    folder = os.path.join(SRC, asset)
    if not os.path.isdir(folder):
        sys.exit("Chybí zdroj %s: spusť python -I tools/fetch_cc0_sources.py" % asset)
    files = sorted(os.listdir(folder))

    def pick(*keys):
        for key in keys:
            for name in files:
                if key in name:
                    return os.path.join(folder, name)
        return None

    def read(path, mode):
        return None if path is None else np.asarray(Image.open(path).convert(mode), np.float32) / 255.0

    maps = {"albedo": read(pick("_Color.", "_diff_", "_albedo_"), "RGB"),
            "normal": read(pick("_NormalGL.", "_nor_gl_"), "RGB"),
            "rough": read(pick("_Roughness.", "_rough_"), "L"),
            "ao": read(pick("_AmbientOcclusion.", "_ao_"), "L"),
            "height": read(pick("_Displacement.", "_disp_"), "L")}
    if maps["albedo"] is None:  # book_pattern has no colour map: its occlusion carries the weave
        maps["albedo"] = np.repeat(maps["ao"][..., None] ** 0.6, 3, axis=2)
    if maps["ao"] is None:  # cavities from the height map
        h = maps["height"]
        maps["ao"] = np.clip(1.0 - 2.5 * np.maximum(lowpass(h, 16) - h, 0.0), 0.0, 1.0)
    _sources[asset] = maps
    return maps


def turn_maps(maps, k):
    k %= 4
    if k == 0:
        return maps
    out = {}
    for key, a in maps.items():
        r = np.rot90(a, k, axes=(0, 1)).copy()
        if key == "normal":  # rotate the vectors with the image (x right, y up)
            n = decode(r)
            for _ in range(k):
                n = np.stack([-n[..., 1], n[..., 0], n[..., 2]], axis=-1)
            r = n * 0.5 + 0.5
        out[key] = r
    return out


def maps_at(asset, period_px, k=0):
    """Source maps resized so one source repeat is period_px square, turned by k quarter turns."""
    key = (asset, period_px, k % 4)
    if key not in _maps:
        base = {name: resize(a, period_px, period_px) for name, a in source(asset).items()}
        _maps[key] = turn_maps(base, k)
    return _maps[key]


def empty(size):
    return {"albedo": np.zeros((size, size, 3), np.float32), "normal": np.zeros((size, size, 3), np.float32),
            "rough": np.zeros((size, size), np.float32), "ao": np.zeros((size, size), np.float32),
            "height": np.zeros((size, size), np.float32)}


def fill(dst, src, x0, y0, w, h, ox, oy):
    for name in dst:
        dst[name][y0:y0 + h, x0:x0 + w] = take(src[name], x0, y0, w, h, ox, oy)


def edge_distance(size, cells):
    """Pixel-centre distance to the nearest cell edge along x and y (cells per image)."""
    pitch = size / cells
    c = (np.arange(size) + 0.5) % pitch
    d = np.minimum(c, pitch - c)
    return d[None, :].repeat(size, 0), d[:, None].repeat(size, 1)


def line_mask(d, width):
    return np.clip(width * 0.5 - d + 0.5, 0.0, 1.0)


# --- patterns --------------------------------------------------------------------------------
# Each returns (maps, joint): maps hold sRGB albedo, normal rgb, roughness, occlusion and a
# height map in source units; joint = dict(mask, albedo, rough, ao, depth) or None.
def isotropic(kind, r, size, metres):
    reps = metres / r.src_m
    n = int(round(reps))
    if abs(reps - n) > 1e-6 or size % n:
        raise ValueError("%s: period %.3f m does not fit %d repeats of %.3f m" % (kind, metres, n, r.src_m))
    m = maps_at(r.source, size // n, r.turn)
    return {name: tile(a, n, n) for name, a in m.items()}


def pattern_quarter_tiles(r, size, rng, cells, turns):
    """cells x cells tiles, each from the source with a random offset and its quarter turn."""
    out = empty(size)
    pitch = size // cells
    src_px = int(round(r.src_m * size / r._metres))
    for ty in range(cells):
        for tx in range(cells):
            k = turns(tx, ty)
            src = maps_at(r.source, src_px, k)
            ox, oy = int(rng.integers(0, src_px)), int(rng.integers(0, src_px))
            fill(out, src, tx * pitch, ty * pitch, pitch, pitch, ox, oy)
    return out


def carpet(kind, r, size, rng):
    out = pattern_quarter_tiles(r, size, rng, 2, lambda tx, ty: 0 if (tx + 2 * ty) in (0, 3) else 1)
    # The quarter turn reads as a tone step between tiles (pile direction); the broad grade
    # halves it, so about +-4 % in the game like the former image.
    pitch = size // 2
    for ty in range(2):
        for tx in range(2):
            out["albedo"][ty * pitch:(ty + 1) * pitch, tx * pitch:(tx + 1) * pitch] *= 1.09 if (tx + ty) % 2 else 0.92
    dx, dy = edge_distance(size, 2)
    mask = np.maximum(line_mask(dx, 2.0), line_mask(dy, 2.0))
    return out, {"mask": mask, "albedo": 0.8, "rough": 1.0, "ao": 0.55, "depth": 2.0}


def ceiling(kind, r, size, rng):
    """2 x 2 lay-in tiles of 0.6 m with white T-bars, interiors cut from the source's 6 x 6 grid."""
    s = source(r.source)
    src_size = s["albedo"].shape[0]
    cell = src_size / 6.0
    margin = int(cell * 0.06)
    out = empty(size)
    pitch = size // 2
    picks = rng.permutation(36)[:4]
    for index, (tx, ty) in enumerate([(0, 0), (1, 0), (0, 1), (1, 1)]):
        cx, cy = divmod(int(picks[index]), 6)
        x0, y0 = int(cx * cell) + margin, int(cy * cell) + margin
        w = int(cell) - 2 * margin
        k = int(rng.integers(0, 4))
        crop = {name: a[y0:y0 + w, x0:x0 + w] for name, a in s.items()}
        crop = turn_maps({name: _resize_planes(a, pitch, pitch) for name, a in crop.items()}, k)
        for name in out:
            out[name][ty * pitch:(ty + 1) * pitch, tx * pitch:(tx + 1) * pitch] = crop[name]
    dx, dy = edge_distance(size, 2)
    d = np.minimum(dx, dy)
    tbar = 0.012 * size / 1.2
    bar = np.clip(tbar - d + 0.5, 0.0, 1.0)
    shadow = np.clip(tbar + 3.0 - d + 0.5, 0.0, 1.0) * (1.0 - bar)
    out["height"] = out["height"] * (1.0 - bar) - 2.0 * bar  # T-bar a little below the tile face
    mean = out["albedo"].reshape(-1, 3).mean(0)
    out["albedo"] = out["albedo"] * (1.0 - bar[..., None]) + np.minimum(mean * 1.08, 1.0) * bar[..., None]
    out["normal"] = out["normal"] * (1.0 - bar[..., None]) + np.array([0.5, 0.5, 1.0]) * bar[..., None]
    out["ao"] = out["ao"] * (1.0 - bar) + bar
    return out, {"mask": shadow, "albedo": 0.82, "rough": None, "ao": 0.7, "depth": 0.0,
                 "bar": bar, "bar_rough": 0.45}


def airport(kind, r, size, rng):
    out = pattern_quarter_tiles(r, size, rng, 3, lambda tx, ty: int((tx * 7 + ty * 3) % 4))
    tone = np.ones((size, size), np.float32)
    pitch = size // 3
    for ty in range(3):
        for tx in range(3):
            tone[ty * pitch:(ty + 1) * pitch, tx * pitch:(tx + 1) * pitch] = 1.0 + (rng.random() - 0.5) * 0.06
    out["albedo"] *= tone[..., None]
    dx, dy = edge_distance(size, 3)
    mask = np.maximum(line_mask(dx, 2.5), line_mask(dy, 2.5))
    return out, {"mask": mask, "albedo": 0.62, "rough": 0.85, "ao": 0.6, "depth": 3.0}


def esd(kind, r, size, rng):
    along = lambda tx, ty: 0 if (tx + 2 * ty) in (0, 3) else 1
    out = pattern_quarter_tiles(r, size, rng, 2, along)
    pitch = size // 2
    fibres = np.zeros((size, size), np.float32)
    for ty in range(2):
        for tx in range(2):
            noise = rng.random((pitch, pitch)).astype(np.float32)
            streak = resize(resize(noise, pitch, 24), pitch, pitch)  # long streaks along x
            streak = (streak - streak.mean()) / max(streak.std(), 1e-4)
            f = np.clip((streak - 1.1) / 1.2, 0.0, 1.0)
            if along(tx, ty):
                f = f.T
            fibres[ty * pitch:(ty + 1) * pitch, tx * pitch:(tx + 1) * pitch] = f
    out["albedo"] *= (1.0 - 0.18 * fibres)[..., None]
    dx, dy = edge_distance(size, 2)
    mask = np.maximum(line_mask(dx, 1.8), line_mask(dy, 1.8))
    return out, {"mask": mask, "albedo": 0.72, "rough": 0.8, "ao": 0.6, "depth": 1.5}


def boards(kind, r, size, rng):
    """Eight boards of 0.125 m along x, each from its own place of the source, tone per board."""
    count = 8
    pitch = size // count
    src_px = int(round(r.src_m * size / r._metres))
    src = maps_at(r.source, src_px, r.turn)
    out = empty(size)
    for b in range(count):
        fill(out, src, 0, b * pitch, size, pitch, int(rng.integers(0, src_px)), int(rng.integers(0, src_px)))
        out["albedo"][b * pitch:(b + 1) * pitch] *= 1.0 + (rng.random() - 0.5) * 0.14
    y = (np.arange(size) + 0.5) % pitch
    d = np.minimum(y, pitch - y)[:, None].repeat(size, 1)
    return out, {"mask": line_mask(d, 2.0), "albedo": 0.55, "rough": 0.8, "ao": 0.55, "depth": 2.5}


def slats(kind, r, size, rng):
    """Four bench slats per image with 20 % dark gaps and rounded edges."""
    count = 4
    pitch = size // count
    src_px = int(round(r.src_m * size / r._metres))
    src = maps_at(r.source, src_px, r.turn)
    out = empty(size)
    for b in range(count):
        fill(out, src, 0, b * pitch, size, pitch, int(rng.integers(0, src_px)), int(rng.integers(0, src_px)))
    y = (np.arange(size) + 0.5) % pitch
    gap = pitch * 0.2
    face = np.clip((y - gap) / 4.0, 0.0, 1.0) * np.clip((pitch - y) / 4.0, 0.0, 1.0)  # rounded edges
    face = face[:, None].repeat(size, 1)
    out["height"] = out["height"] * face + (face - 1.0) * 6.0
    return out, {"mask": 1.0 - face, "albedo": 0.28, "rough": 0.9, "ao": 0.25, "depth": 0.0, "bevel": 6.0}


def ribs(kind, r, size, rng):
    out = isotropic(kind, r, size, r._metres)
    x = np.arange(size, dtype=np.float32)
    rib = 0.5 + 0.5 * np.cos(2.0 * math.pi * x * 16.0 / size)
    rib = rib[None, :].repeat(size, 0)
    out["height"] = out["height"] * 0.3 + rib * 4.0
    out["ao"] = out["ao"] * (0.72 + 0.28 * rib)
    out["albedo"] *= (0.9 + 0.1 * rib)[..., None]
    return out, None


def wallpaper(kind, r, size, rng):
    out = isotropic(kind, r, size, r._metres)
    stripe = size // 16
    x = np.arange(size)
    band = ((x // stripe) % 2).astype(np.float32)[None, :].repeat(size, 0)
    cx = (np.arange(size) % (stripe * 2) - stripe)[None, :].repeat(size, 0)
    cy = (np.arange(size) % (stripe * 2) - stripe)[:, None].repeat(size, 1)
    cell = ((np.arange(size) // (stripe * 2))[None, :] + (np.arange(size) // (stripe * 2))[:, None]) % 2 == 0
    diamond = np.abs(cx) + np.abs(cy)
    shade = 1.0 - 0.05 * band
    shade = np.where(cell & (diamond < 18) & (diamond > 10), 0.9, shade)
    shade = np.where(cell & (diamond <= 10), 1.03, shade)
    out["albedo"] *= shade[..., None]
    out["satin"] = band  # lower roughness on every second stripe
    # Embossed print: the diamond ring stands out, the stripes meet in a slight step.
    ring = (cell & (diamond < 18) & (diamond > 10)).astype(np.float32)
    out["emboss"] = lowpass(ring * 1.6 + band * 0.5, 2)
    return out, None


def rug(kind, r, size, rng):
    out = isotropic(kind, r, size, r._metres)
    cell = size // 4
    cx = (np.arange(size) % cell - cell // 2)[None, :].repeat(size, 0)
    cy = (np.arange(size) % cell - cell // 2)[:, None].repeat(size, 1)
    d = np.abs(cx) + np.abs(cy)
    value = np.full((size, size), 0.78, np.float32)
    rings = np.where(((d // 12) % 2) == 0, 0.86, 0.74)
    value = np.where(d < 100, rings, value)
    value = np.where(d < 52, 0.62, value)
    value = np.where(d < 36, 1.0, value)
    value = np.where((d > cell // 2 - 16) & (d < cell // 2 + 4), 0.95, value)
    out["albedo"] *= (value / 0.82)[..., None]
    # Carved pile: the motif is cut a little deeper than the field.
    out["emboss"] = lowpass(np.where(value < 0.8, -1.2, 0.0).astype(np.float32), 2)
    return out, None


def linoleum(kind, r, size, rng):
    out = isotropic(kind, r, size, r._metres)
    marble = maps_at("Marble021", size)["albedo"]
    lum = (lin(marble) * LUMA).sum(-1)
    lum = lum / lum.mean()
    out["albedo"] = srgb(lin(out["albedo"]) * (1.0 + 0.35 * (lum - 1.0))[..., None])
    return out, None


def whiteboard(kind, r, size, rng):
    out = isotropic(kind, r, size, r._metres)
    smudge = maps_at("Plastic018B", size // 2)["rough"]
    smudge = tile(lowpass(smudge, 8), 2, 2)
    smudge = (smudge - smudge.mean()) / max(smudge.std(), 1e-4)
    out["rough"] = out["rough"] + 0.06 * smudge  # ghosting of wiped marker
    out["albedo"] *= (1.0 - 0.025 * np.clip(smudge, 0.0, 3.0))[..., None]
    return out, None


def chalkboard(kind, r, size, rng):
    """Slate board: a haze of wiped chalk in long horizontal sweeps, matt where it lies."""
    out = isotropic(kind, r, size, r._metres)
    noise = rng.random((48, 6)).astype(np.float32)
    sweep = resize(noise, size, size)  # 6 samples across, 48 down: long strokes along x
    sweep = (sweep - sweep.mean()) / max(float(sweep.std()), 1e-4)
    broad = lowpass(rng.random((size, size)).astype(np.float32), 64)
    broad = (broad - broad.mean()) / max(float(broad.std()), 1e-4)
    haze = np.clip(0.35 + 0.25 * sweep + 0.2 * broad, 0.0, 1.0)
    out["albedo"] *= (1.0 + 0.3 * haze)[..., None]
    out["rough"] = out["rough"] + 0.4 * float(out["rough"].std()) * haze
    return out, None


def plywood(kind, r, size, rng):
    out = isotropic(kind, r, size, r._metres)
    x = (np.arange(size) + 0.5) % size
    d = np.minimum(x, size - x)[None, :].repeat(size, 0)
    return out, {"mask": line_mask(d, 2.0), "albedo": 0.6, "rough": 0.9, "ao": 0.5, "depth": 2.0}


PATTERNS = {"carpet": carpet, "ceiling": ceiling, "airport": airport, "esd": esd, "boards": boards,
            "slats": slats, "ribs": ribs, "wallpaper": wallpaper, "rug": rug, "chalkboard": chalkboard, "linoleum": linoleum,
            "whiteboard": whiteboard, "plywood": plywood}


# --- grading -------------------------------------------------------------------------------
def grade_albedo(rgb, r):
    """Graded detail. Painted kinds keep a neutral mean (the hue comes from albedo_color in the
    game) with a share (chroma) of the source's colour variation; own=True kinds (wood, stone,
    leather, cork) keep the source's own colour and the game keeps only the brightness."""
    l = lin(rgb)
    lum = np.maximum((l * LUMA).sum(-1), 1e-4)
    lum_n = lum / lum.mean()
    if r.own:
        channel = l / lum.mean()
    else:
        channel = l / np.maximum(l.reshape(-1, 3).mean(0), 1e-4)
    x = lum_n[..., None] + r.chroma * (channel - lum_n[..., None])
    log = np.log(np.clip(x, 0.02, None))
    low = lowpass(log, 32)
    x = np.exp(low * r.broad + (log - low) * r.contrast)
    if r.own and r.balance:
        # After the grading (broad would halve a cast made before it).
        target = lin(np.array([int(r.balance[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32))
        source = x.reshape(-1, 3).mean(0)
        factor = (target / float((target * LUMA).sum())) / (source / float((source * LUMA).sum()))
        x = x * factor ** r.balance_amount
    x = x / (x * LUMA).sum(-1).mean() * r.mean
    return np.clip(x, 0.0, 1.0)


def finish(kind, r, maps, joint):
    size = maps["albedo"].shape[0]
    albedo = grade_albedo(maps["albedo"], r)
    n = decode(maps["normal"])
    n[..., :2] *= r.normal
    n = normalised(n)
    rough_src = maps["rough"]
    z = (rough_src - rough_src.mean()) / max(float(rough_src.std()), 0.02)
    rough = r._rough + r.spread * z
    if "satin" in maps:
        rough = rough - 0.22 * maps["satin"]
    ao = 1.0 - r.ao * (1.0 - maps["ao"])
    if joint is not None:
        mask = joint["mask"]
        soft = np.clip(lowpass(mask, 4) * 1.6, 0.0, 1.0)
        albedo = albedo * (1.0 - mask * (1.0 - joint["albedo"]))[..., None]
        if joint.get("rough") is not None:
            rough = rough * (1.0 - mask) + joint["rough"] * mask
        ao = ao * (1.0 - np.maximum(mask, soft * 0.6) * (1.0 - joint["ao"]))
        if joint.get("depth"):
            n = whiteout(n, height_normal(-mask * joint["depth"], 1.0))
        if "bar" in joint:
            rough = rough * (1.0 - joint["bar"]) + joint["bar_rough"] * joint["bar"]
            n = whiteout(n, height_normal(-joint["bar"] * 2.0, 1.0))
        if "bevel" in joint:
            n = whiteout(n, height_normal(maps["height"] - maps["height"].min(), 0.6))
    if kind == "rubber":
        n = whiteout(n, height_normal(maps["height"], 0.8))
    if "emboss" in maps:  # printed or carved relief of a pattern (wallpaper, rug)
        n = whiteout(n, height_normal(maps["emboss"], 1.0))
        ao = ao * np.clip(1.0 + 0.08 * (maps["emboss"] - maps["emboss"].mean()), 0.85, 1.0)
    rough = np.clip(rough, 0.04, 1.0)
    shade = np.clip((n @ LIGHT) / LIGHT[2], 0.0, 2.0)
    mobile = albedo * (ao ** 0.8)[..., None] * (1.0 + r.relief * (shade - 1.0))[..., None]
    mean = float((albedo * LUMA).sum(-1).mean())
    return {"albedo": srgb(albedo), "normal": n * 0.5 + 0.5,
            "orm": np.stack([ao, rough, np.zeros_like(ao)], axis=-1),
            "mobile": srgb(resize(mobile, MOBILE, MOBILE)), "mean": mean}


# --- kinds from RoomSurfaces.gd ----------------------------------------------------------------
def parse_kinds():
    text = open(SURFACES, encoding="utf-8").read()
    kinds = {}
    for m in re.finditer(r'"(\w+)": \[([\d.]+), ([\d.]+), ([\d.]+), Color\("(\w+)"\), ([\d.]+)\]', text):
        kinds[m.group(1)] = {"metres": float(m.group(2)), "rough": float(m.group(3)), "colour": m.group(5)}
    return kinds


def build_kind(kind, kinds, preview):
    r = RECIPES[kind]
    r._metres = r.metres if r.metres else kinds[kind]["metres"]
    r._rough = kinds[kind]["rough"]
    rng = np.random.default_rng(abs(hash_seed(kind)))
    size = r.size
    if r.pattern:
        result = PATTERNS[r.pattern](kind, r, size, rng)
        maps, joint = result if isinstance(result, tuple) else (result, None)
    else:
        maps, joint = isotropic(kind, r, size, r._metres), None
    out = finish(kind, r, maps, joint)
    for name in ("albedo", "normal", "orm", "mobile"):
        path = os.path.join(OUT, "%s_%s.jpg" % (kind, name))
        save(path, out[name])
        import_settings(path, normal=(name == "normal"))
    if preview is not None:
        preview.append((kind, out, kinds[kind]["colour"]))
    gain = OLD_MEAN / max(out["mean"], 1e-3)
    return {"metres": r._metres, "gain": round(gain, 4), "source": r.source, "own": r.own}


def hash_seed(text):
    value = 2166136261
    for ch in text.encode("utf-8"):
        value = ((value ^ ch) * 16777619) & 0xFFFFFFFF
    return value


# --- floor tiles and object detail -----------------------------------------------------------
def build_floor():
    """Tile images of server_floor.gdshader (one 0.6 m tile, sampled in tile UVs)."""
    m = maps_at("Terrazzo004", PC)
    lum = (lin(m["albedo"]) * LUMA).sum(-1)
    low = lowpass(lum, 16)
    speck = (lum - low) / max(float((lum - low).std()), 1e-4)
    speck = np.clip(0.5 + 0.2 * speck, 0.0, 1.0)
    n = decode(m["normal"])
    n[..., :2] *= 0.5
    n = normalised(n)
    # Only the fine roughness grain: the source's broad worn streaks read as dirty smudges
    # once a whole floor repeats the tile (shader: roughness x 0.7 + 0.6 G).
    rough = m["rough"] - lowpass(m["rough"], 8)
    rough_rel = np.clip(0.5 + 0.12 * rough / max(float(rough.std()), 0.02), 0.0, 1.0)
    ao = 1.0 - 0.6 * (1.0 - m["ao"])
    shade = np.clip((n @ LIGHT) / LIGHT[2], 0.0, 2.0)
    mobile = np.clip(0.5 + (speck - 0.5) * 1.0 + 0.08 * (shade - 1.0) - 0.15 * (1.0 - ao), 0.0, 1.0)
    outputs = {"floor_speckle": np.repeat(speck[..., None], 3, 2), "floor_normal": n * 0.5 + 0.5,
               "floor_orm": np.stack([ao, rough_rel, np.zeros_like(ao)], -1),
               "floor_speckle_mobile": np.repeat(resize(mobile, MOBILE, MOBILE)[..., None], 3, 2)}
    for name, image in outputs.items():
        path = os.path.join(OUT, name + ".jpg")
        save(path, image)
        import_settings(path, normal=name.endswith("normal"))


def build_detail():
    """Micro detail of Geometry.material(): brushed metal, painted and dark plastic parts (PC only)."""
    # G is a roughness multiplier around DETAIL_ROUGHNESS (0.85) of Geometry.gd.
    # plastic: textured housings of computers, monitors and keyboards (fine stipple).
    specs = {"metal": ("Metal012", 0.85, 0.08, 0.6), "paint": ("Plastic018B", 0.85, 0.06, 0.35),
             "plastic": ("Plastic010", 0.85, 0.09, 1.0)}
    for name, (asset, rough_target, spread, strength) in specs.items():
        m = maps_at(asset, 512)
        n = decode(m["normal"])
        n[..., :2] *= strength
        n = normalised(n)
        rough = m["rough"]
        z = (rough - rough.mean()) / max(float(rough.std()), 0.02)
        rough = np.clip(rough_target + spread * z, 0.5, 1.0)
        ao = 1.0 - 0.4 * (1.0 - m["ao"])
        for suffix, image in (("normal", n * 0.5 + 0.5), ("orm", np.stack([ao, rough, np.zeros_like(ao)], -1))):
            path = os.path.join(OUT, "detail_%s_%s.jpg" % (name, suffix))
            save(path, image)
            import_settings(path, normal=suffix == "normal")


# --- photographic pictures -----------------------------------------------------------------
# Framed pictures of the hub corridor and the hotel of 04 (panorama.gdshader, photo = 1): a
# 360 degree band of a CC0 night HDRI, periodic, so a frame never shows a seam. Elevation
# PHOTO_BAND in degrees; one image is 360 degrees wide (photo_period metres in the shader).
PHOTO_SOURCE = "shanghai_bund"
PHOTO_BAND = (-12.0, 33.0)


def read_hdr(path):
    """Radiance RGBE with the new run-length scanlines (Poly Haven .hdr): linear float RGB."""
    data = open(path, "rb").read()
    pos = 0
    while True:
        end = data.index(b"\n", pos)
        line, pos = data[pos:end], end + 1
        if not line.strip():
            break
    end = data.index(b"\n", pos)
    parts, pos = data[pos:end].split(), end + 1
    if parts[0] != b"-Y" or parts[2] != b"+X":
        sys.exit("%s: nečekaná orientace %s" % (path, parts))
    h, w = int(parts[1]), int(parts[3])
    raw = np.zeros((h, w, 4), np.uint8)
    view = memoryview(data)
    for y in range(h):
        if data[pos] != 2 or data[pos + 1] != 2:
            sys.exit("%s: jen nové RLE řádky" % path)
        pos += 4
        for c in range(4):
            row, x = bytearray(w), 0
            while x < w:
                n = data[pos]
                pos += 1
                if n > 128:
                    n -= 128
                    row[x:x + n] = bytes((data[pos],)) * n
                    pos += 1
                else:
                    row[x:x + n] = view[pos:pos + n]
                    pos += n
                x += n
            raw[y, :, c] = np.frombuffer(bytes(row), np.uint8)
    e = raw[..., 3].astype(np.int32)
    scale = np.where(e > 0, np.ldexp(1.0, e - 136), 0.0).astype(np.float32)
    return (raw[..., :3].astype(np.float32) + 0.5) * scale[..., None]


def aces(x):
    """Narkowicz fit of the ACES filmic curve (linear in, linear display out)."""
    return np.clip((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0)


def build_photos():
    folder = os.path.join(SRC, PHOTO_SOURCE)
    if not os.path.isdir(folder):
        sys.exit("Chybí zdroj %s: spusť python -I tools/fetch_cc0_sources.py" % PHOTO_SOURCE)
    name = next(n for n in sorted(os.listdir(folder)) if n.endswith(".hdr"))
    rgb = read_hdr(os.path.join(folder, name))
    h, w = rgb.shape[:2]
    top = int(round((90.0 - PHOTO_BAND[1]) / 180.0 * h))
    bottom = int(round((90.0 - PHOTO_BAND[0]) / 180.0 * h))
    band = rgb[top:bottom]
    # Exposure from the log-average luminance of the band, filmic curve, sRGB. Key 0.11 (not
    # the usual 0.18) keeps a night sky: brighter, the city glow washes the framed print out.
    lum = (band * LUMA).sum(-1)
    exposure = 0.11 / float(np.exp(np.log(lum + 1e-4).mean()))
    display = aces(band * exposure)
    for suffix, width in (("", w), ("_mobile", w // 2)):
        height = width * (bottom - top) // w
        path = os.path.join(OUT, "photo_city%s.jpg" % suffix)
        save(path, srgb(resize(display, width, height)))
        import_settings(path)
    return {"width": w, "height": bottom - top}

# --- catalogue, credits, preview ---------------------------------------------------------------
def write_catalog(entries):
    lines = ["extends RefCounted", "",
             "# Generated by tools/build_pbr_textures.py from the CC0 sources (tools/fetch_cc0_sources.py).",
             "# Do not edit by hand. Per kind: metres covered by one image, the colour gain that",
             "# brings the graded albedo back to the brightness of the old grey images and own: the",
             "# image carries its own colour (RoomSurfaces keeps only the brightness of albedo_color).",
             'const FOLDER := "res://assets/textures/pbr/"', "const SETS := {"]
    for kind in sorted(entries):
        e = entries[kind]
        lines.append('\t"%s": {"metres": %s, "gain": %s, "own": %s},' % (kind, repr(e["metres"]), repr(e["gain"]), "true" if e["own"] else "false"))
    lines += ["}", ""]
    with open(CATALOG, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines))


def write_credits(entries):
    used = {}
    for kind, e in sorted(entries.items()):
        used.setdefault(e["source"], []).append(kind)
    used.setdefault("Terrazzo004", []).append("floor_* (server_floor.gdshader)")
    used.setdefault("Marble021", []).append("linoleum (marbling)")
    used.setdefault("Plastic018B", []).append("detail_paint, whiteboard (smudges)")
    used.setdefault("Metal012", []).append("detail_metal")
    used.setdefault("Plastic010", []).append("detail_plastic (počítače, monitory, klávesnice)")
    used.setdefault(PHOTO_SOURCE, []).append("photo_city (obrazy v chodbě a v hotelu, HDRI)")
    lines = ["# Textury povrchů a předmětů (AA/AAA)", "",
             "Vytvořeno nástrojem `tools/build_pbr_textures.py` ze zdrojů staženích `tools/fetch_cc0_sources.py`.",
             "Všechny zdroje mají licenci **CC0 1.0** (volné dílo, bez povinného uvedení autora); původ uvádíme",
             "pro dohledatelnost.", "", "| Zdroj | Sada | Použití |", "|---|---|---|"]
    for asset in sorted(used, key=str.lower):
        provider = PROVIDER_OF.get(asset, "ambientcg")
        label, url = PROVIDERS[provider]
        lines.append("| %s | [%s](%s%s) | %s |" % (label, asset, url, asset, ", ".join(sorted(set(used[asset])))))
    lines.append("")
    with open(os.path.join(OUT, "CREDITS.md"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines))


def write_preview(path, items):
    cell = 256
    sheet = Image.new("RGB", (cell * 3, (cell + 16) * len(items)), (24, 24, 24))
    from PIL import ImageDraw
    draw = ImageDraw.Draw(sheet)
    for i, (kind, out, colour) in enumerate(items):
        tint = np.array([int(colour[j:j + 2], 16) / 255.0 for j in (0, 2, 4)], np.float32)
        if RECIPES[kind].own:
            tint = srgb(np.full(3, float((lin(tint) * LUMA).sum()), np.float32))
        tinted = srgb(lin(out["albedo"]) * lin(tint) * (OLD_MEAN / max(out["mean"], 1e-3)))
        mobile = srgb(lin(out["mobile"]) * lin(tint) * (OLD_MEAN / max(out["mean"], 1e-3)))
        for j, image in enumerate((tinted, out["normal"], mobile)):
            tile_image = Image.fromarray((np.clip(image, 0, 1) * 255).astype(np.uint8)).resize((cell, cell))
            sheet.paste(tile_image, (j * cell, i * (cell + 16)))
        draw.text((4, i * (cell + 16) + cell + 2), "%s: PC barva, normála, PICO" % kind, fill=(255, 220, 0))
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    sheet.save(path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", default="")
    parser.add_argument("--preview", default="")
    args = parser.parse_args()
    os.makedirs(OUT, exist_ok=True)
    kinds = parse_kinds()
    missing = sorted(set(kinds) - set(RECIPES) - {"apron"})
    if missing:
        sys.exit("Chybí recept pro: " + ", ".join(missing))
    selected = [k for k in RECIPES if not args.only or k in args.only.split(",")]
    preview = [] if args.preview else None
    entries = {}
    for kind in selected:
        entries[kind] = build_kind(kind, kinds, preview)
        print("PBR %-13s gain %.3f  %s" % (kind, entries[kind]["gain"], RECIPES[kind].source), flush=True)
    if not args.only or "floor" in args.only.split(","):
        build_floor()
        print("PBR floor tiles")
    if not args.only or "detail" in args.only.split(","):
        build_detail()
        print("PBR object detail")
    if not args.only or "photo" in args.only.split(","):
        size = build_photos()
        print("PBR photo_city %dx%d" % (size["width"], size["height"]))
    if not args.only:
        write_catalog(entries)
        write_credits(entries)
    if preview:
        write_preview(args.preview, preview)
    print("PBR TEXTURES: %d kinds" % len(entries))


if __name__ == "__main__":
    main()
