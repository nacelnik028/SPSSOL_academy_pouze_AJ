"""Download the CC0 texture sources of the AA/AAA texture pass into tools/cc0_sources/.

    python -I tools/fetch_cc0_sources.py            # download what is missing
    python -I tools/fetch_cc0_sources.py --list     # print the catalogue only

Every set goes into its own folder tools/cc0_sources/<id>/. Only image files are kept
(zip members are checked against path tricks). tools/cc0_sources/ has a .gdignore and is
ignored by Git; tools/build_pbr_textures.py turns the sources into assets/textures/pbr/.
Sources (CC0): Poly Haven (polyhaven.com) and ambientCG (ambientcg.com).
"""
import hashlib
import io
import json
import os
import sys
import time
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, "tools", "cc0_sources")
UA = {"User-Agent": "spssol-academy-texture-fetch/1.0"}
# id: (provider, kind, resolution)
SOURCES = {
    "white_plaster_02": ("polyhaven", "texture", "2k"),
    "blue_metal_plate": ("polyhaven", "texture", "2k"),
    "book_pattern": ("polyhaven", "texture", "2k"),
    "oak_veneer_01": ("polyhaven", "texture", "2k"),
    "wood_table_001": ("polyhaven", "texture", "2k"),
    "plywood": ("polyhaven", "texture", "2k"),
    "brown_leather": ("polyhaven", "texture", "2k"),
    "concrete_floor_worn_001": ("polyhaven", "texture", "2k"),
    "OfficeCeiling001": ("ambientcg", "texture", "2K-JPG"),
    "Carpet012": ("ambientcg", "texture", "2K-JPG"),
    "Plastic011": ("ambientcg", "texture", "2K-JPG"),
    "Plastic010": ("ambientcg", "texture", "2K-JPG"),
    "Plastic018B": ("ambientcg", "texture", "2K-JPG"),
    "Cork003": ("ambientcg", "texture", "2K-JPG"),
    "Paper001": ("ambientcg", "texture", "2K-JPG"),
    "Bricks105": ("ambientcg", "texture", "2K-JPG"),
    "WoodFloor034": ("ambientcg", "texture", "2K-JPG"),
    "Marble021": ("ambientcg", "texture", "2K-JPG"),
    "Terrazzo004": ("ambientcg", "texture", "2K-JPG"),
    "Rubber004": ("ambientcg", "texture", "2K-JPG"),
    "Metal012": ("ambientcg", "texture", "2K-JPG"),
    "shanghai_bund": ("polyhaven", "hdri", "4k"),
    "derelict_airfield_01": ("polyhaven", "hdri", "4k"),
}
POLYHAVEN_MAPS = ("Diffuse", "nor_gl", "Rough", "AO", "Displacement")
IMAGE_EXT = (".jpg", ".jpeg", ".png", ".hdr", ".exr")


def get(url: str) -> bytes:
    for attempt in range(3):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as response:
                return response.read()
        except Exception:
            if attempt == 2:
                raise
            time.sleep(2)
    raise RuntimeError(url)


def get_json(url: str):
    return json.loads(get(url))


def save(folder: str, name: str, data: bytes):
    if os.path.basename(name) != name or not name.lower().endswith(IMAGE_EXT):
        raise ValueError("unexpected file name " + name)
    with open(os.path.join(folder, name), "wb") as handle:
        handle.write(data)


def fetch_polyhaven(asset: str, kind: str, resolution: str, folder: str) -> list:
    files = get_json("https://api.polyhaven.com/files/" + asset)
    records = []
    if kind == "hdri":
        entries = [("hdri", files["hdri"][resolution]["hdr"])]
    else:
        entries = [(m, files[m][resolution]["jpg"]) for m in POLYHAVEN_MAPS if m in files and resolution in files[m]]
    for map_name, entry in entries:
        data = get(entry["url"])
        if entry.get("md5") and hashlib.md5(data).hexdigest() != entry["md5"]:
            raise ValueError("md5 mismatch " + entry["url"])
        name = os.path.basename(entry["url"].split("?")[0])
        save(folder, name, data)
        records.append({"map": map_name, "file": name, "url": entry["url"], "bytes": len(data)})
    return records


def fetch_ambientcg(asset: str, resolution: str, folder: str) -> list:
    info = get_json("https://ambientcg.com/api/v2/full_json?id=%s&include=downloadData" % asset)
    link = None
    for category in info["foundAssets"][0]["downloadFolders"]["default"]["downloadFiletypeCategories"].values():
        for download in category["downloads"]:
            if download.get("attribute") == resolution:
                link = download["downloadLink"]
    if link is None:
        raise ValueError("no %s download for %s" % (resolution, asset))
    data = get(link)
    records = []
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        for member in archive.infolist():
            name = member.filename
            if member.is_dir() or "/" in name or "\\" in name or ".." in name:
                continue
            if not name.lower().endswith(IMAGE_EXT) or "preview" in name.lower():
                continue
            save(folder, name, archive.read(member))
            records.append({"file": name, "bytes": member.file_size})
    return [{"url": link, "zip_bytes": len(data), "files": records}]


def main():
    if "--list" in sys.argv:
        for asset, (provider, kind, resolution) in SOURCES.items():
            print(f"{provider:10} {kind:8} {resolution:7} {asset}")
        return
    os.makedirs(CACHE, exist_ok=True)
    open(os.path.join(CACHE, ".gdignore"), "a").close()
    manifest_path = os.path.join(CACHE, "sources.json")
    manifest = json.load(open(manifest_path, encoding="utf-8")) if os.path.exists(manifest_path) else {}
    total = 0
    for asset, (provider, kind, resolution) in SOURCES.items():
        folder = os.path.join(CACHE, asset)
        if asset in manifest and os.path.isdir(folder) and os.listdir(folder):
            continue
        os.makedirs(folder, exist_ok=True)
        started = time.time()
        if provider == "polyhaven":
            records = fetch_polyhaven(asset, kind, resolution, folder)
            page = ("https://polyhaven.com/a/" + asset)
        else:
            records = fetch_ambientcg(asset, resolution, folder)
            page = "https://ambientcg.com/view?id=" + asset
        size = sum(os.path.getsize(os.path.join(folder, f)) for f in os.listdir(folder))
        total += size
        manifest[asset] = {"provider": provider, "kind": kind, "resolution": resolution, "page": page,
                           "license": "CC0 1.0", "downloaded": time.strftime("%Y-%m-%d"), "records": records}
        json.dump(manifest, open(manifest_path, "w", encoding="utf-8"), indent=1)
        print(f"{asset:26} {size / 1e6:6.1f} MB  {time.time() - started:4.1f} s  {len(os.listdir(folder))} files", flush=True)
    print(f"CC0 SOURCES: {len(manifest)}/{len(SOURCES)} sets, {total / 1e6:.0f} MB downloaded now")


if __name__ == "__main__":
    main()
