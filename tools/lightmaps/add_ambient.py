"""Step 2b of tools/bake_lightmaps.ps1: puts the scene's flat ambient light into the baked
light maps (assets/lightmaps/<area>_<pc|mobile>.exr).

Godot leaves the environment's ambient light out on lightmapped surfaces (the shaders
skip it under USE_LIGHTMAP), so without this step every lightmapped wall would lose the
fill light the rooms were designed with (8ca6b9 x 0.32) and the hub would go almost
black. Run in Blender 5.1 for its OpenImageIO (no user preferences are touched):

  blender -b --factory-startup --python tools/lightmaps/add_ambient.py

The ambient (linear colour x energy) comes from assets/lightmaps/lightmaps.json
(export_bake_scene.gd reads it from the WorldEnvironment). Maps for the PICO hold
irradiance: the ambient is simply added. PC maps are directional (L0 and three L1
layers per atlas slice; the shader scales the decoded L1 by L0, so the L1 layers are
rescaled to keep the directional part as baked). Every map gets the attribute
academy:ambient and is never lifted twice; the manifest records the value per bake
(tests/baked_lighting.gd checks it). LightmapBaker.gd lifts the probes the same way.
"""
import json, os, sys
import numpy as np
import OpenImageIO as oiio

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MANIFEST = os.path.join(ROOT, "assets", "lightmaps", "lightmaps.json")
MARK = "academy:ambient"

def lift(path, ambient, directional):
	source = oiio.ImageInput.open(path)
	if source is None: raise SystemExit("Cannot open %s: %s" % (path, oiio.geterror()))
	spec = source.spec()
	if spec.get_string_attribute(MARK):
		source.close()
		return "already"
	pixels = source.read_image(oiio.FLOAT)
	source.close()
	width, height, channels = spec.width, spec.height, spec.nchannels
	layers = height//width
	image = np.asarray(pixels, np.float32).reshape(layers, width, width, channels)
	add = np.zeros(channels, np.float32); add[:3] = ambient
	if directional:
		if layers % 4: raise SystemExit("%s: %d layers is not a multiple of 4" % (path, layers))
		for s in range(0, layers, 4):
			l0 = image[s, :, :, :3]
			lifted = l0+add[:3]
			ratio = np.where(lifted > 1e-6, l0/np.maximum(lifted, 1e-6), 0.0)
			for k in (1, 2, 3):
				image[s+k, :, :, :3] = (image[s+k, :, :, :3]-0.5)*ratio+0.5
			image[s, :, :, :3] = lifted
	else:
		image[:, :, :, :3] += add[:3]
	out_spec = oiio.ImageSpec(spec)
	out_spec.attribute(MARK, json.dumps([round(float(v), 4) for v in ambient]))
	target = oiio.ImageOutput.create(path)
	if not target.open(path, out_spec): raise SystemExit("Cannot write %s: %s" % (path, target.geterror()))
	if not target.write_image(image.reshape(height, width, channels)): raise SystemExit("Cannot write %s: %s" % (path, target.geterror()))
	target.close()
	return "lifted"

def main():
	manifest = json.load(open(MANIFEST, encoding="utf-8"))
	done = 0
	for area, entry in manifest["areas"].items():
		ambient = [float(v) for v in entry.get("ambient", [0, 0, 0])]
		for kind, bake in entry.get("bakes", {}).items():
			path = os.path.join(ROOT, bake["path"].replace("res://", "")).replace(".lmbake", ".exr")
			directional = bool(entry["settings"][kind]["directional"])
			state = lift(path, ambient, directional)
			bake["ambient_added"] = ambient
			print("AMBIENT", area, kind, state, ambient, flush=True)
			done += 1
	with open(MANIFEST, "w", encoding="utf-8", newline="\n") as handle:
		handle.write(json.dumps(manifest, indent="\t", sort_keys=True))
	print("AMBIENT DONE", done, flush=True)

main()
