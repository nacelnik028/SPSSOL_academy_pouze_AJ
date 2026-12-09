"""Keeps the normal maps of the baked models beside the glTF but out of it.

The PC assigns <model>_normal.png at run time (scripts/world/ModelNormals.gd). The PICO
lights per vertex, has no use for the maps and its export filters leave them out of the
APK (about 16 MB of ASTC). Called by tools/blender/server_room_models.py (and so by the
office and furniture scripts) and tools/blender/characters.py right after the export;
plain Python without bpy, so it also runs on its own:

    python tools/blender/gltf_normals.py assets/models/*/*.gltf

The file is written in the layout of the Blender exporter (tabs, no spaces), so a glTF
without a normal map stays byte for byte the same.
"""
import json
import sys

TEXTURE_KEYS = ("baseColorTexture", "metallicRoughnessTexture")
MATERIAL_KEYS = ("normalTexture", "occlusionTexture", "emissiveTexture")


def texture_refs(material):
    """Every {"index": n} of a material (PBR block and top level)."""
    refs = [material[key] for key in MATERIAL_KEYS if key in material]
    pbr = material.get("pbrMetallicRoughness", {})
    refs += [pbr[key] for key in TEXTURE_KEYS if key in pbr]
    return refs


def strip(path):
    """Drops normalTexture and the textures and images nothing uses any more. Returns the
    file names of the dropped images (they stay on disk)."""
    with open(path, encoding="utf-8", newline="") as handle:
        raw = handle.read()
    data = json.loads(raw)
    materials = data.get("materials", [])
    if not any("normalTexture" in material for material in materials):
        return []
    for material in materials:
        material.pop("normalTexture", None)
    textures = data.get("textures", [])
    images = data.get("images", [])
    used = sorted({ref["index"] for material in materials for ref in texture_refs(material)})
    texture_map = {old: new for new, old in enumerate(used)}
    for material in materials:
        for ref in texture_refs(material):
            ref["index"] = texture_map[ref["index"]]
    kept_textures = [textures[old] for old in used]
    used_images = sorted({texture["source"] for texture in kept_textures})
    image_map = {old: new for new, old in enumerate(used_images)}
    for texture in kept_textures:
        texture["source"] = image_map[texture["source"]]
    dropped = [images[old].get("uri", "") for old in range(len(images)) if old not in image_map]
    data["textures"] = kept_textures
    data["images"] = [images[old] for old in used_images]
    text = json.dumps(data, indent="\t", separators=(",", ":"), ensure_ascii=False)
    if raw.endswith("\n"):
        text += "\n"
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(text)
    return dropped


if __name__ == "__main__":
    for name in sys.argv[1:]:
        print(name, "->", strip(name) or "no normal map")
