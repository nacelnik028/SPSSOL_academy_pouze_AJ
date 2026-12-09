"""Characters of 04 / Konverzace v angličtině: skinned, textured people.

Run in Blender 5.1 with the MPFB 2 extension installed (it is enabled for this
process only; no user preferences are changed or saved):
  blender -b --factory-startup --python tools/blender/characters.py -- [--only emma,oliver] [--preview <dir>] [--fast]

Each character is assembled by MPFB from MakeHuman system assets (CC0: body,
skin, eyes, eyebrows, eyelashes, teeth, tongue, hair, clothes and shoes), posed
with relaxed arms, and turned into one game mesh:
- body faces hidden by the clothes are deleted, heavy parts are decimated;
- every part keeps its artist UVs as the bake source and gets a new UV layer in
  one shared atlas: islands are repacked with a margin (mirrored and stacked
  source islands are separated) and checked, so no two faces share a texel;
- the source textures (tinted per role) are baked into that atlas: albedo with
  ambient occlusion multiplied in (the PICO 4 lights per vertex), alpha for hair,
  eyebrows and eyelashes, a tangent normal map (PC) and occlusion/roughness;
- the MakeHuman default rig is reduced to the bones the game animates (spine,
  arms, legs, neck, head, jaw, eyes and eyelids); the weights of every removed
  bone go to its nearest kept ancestor, so the mesh deforms exactly as before;
- an empty "Badge" on the chest (found by a ray against the clothes) carries the
  name badge in the game.
Outputs: assets/models/characters/<id>.gltf + .bin + <id>_albedo/_normal/_orm.png
with Godot .import files (VRAM compression, mipmaps).
"""
import bpy, bmesh, math, os, sys, json, time, functools
print = functools.partial(print, flush=True)
import numpy as np
from mathutils import Vector, Quaternion, Matrix
from bpy_extras import bmesh_utils
import addon_utils

ARGS = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(name, default=None):
	return ARGS[ARGS.index(name)+1] if name in ARGS and ARGS.index(name)+1 < len(ARGS) else default
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models", "characters")
WORK = os.path.join(ROOT, "test-output", "characters_bake")
PREVIEW = arg("--preview")
FAST = "--fast" in ARGS
BAKE = 1024 if FAST else 2048 # bake resolution, saved at SIZE (supersampled)
SIZE = 1024

def darker(hex_colour, factor):
	return "".join("%02x" % int(int(hex_colour[i:i+2], 16)*factor) for i in (0, 2, 4))

def lin(hex_colour):
	c = [int(hex_colour[i:i+2], 16)/255.0 for i in (0, 2, 4)]
	return tuple(v/12.92 if v <= 0.04045 else ((v+0.055)/1.055)**2.4 for v in c)

# ---------------------------------------------------------------- characters
# phenotype: MakeHuman macros (gender 0 female .. 1 male; age 0.5 = 25 years,
# 0.75 ~ 48 years). tint: [hex, mode, strength] per clothes asset; "suit" tints
# the darker cloth and keeps light shirts, "all" multiplies the whole texture.
FEMALE_BROWS = "eyebrow010"
CHARACTERS = {
	"emma": {"gender": 0.0, "age": 0.5, "weight": 0.45, "height": 0.45, "race": (0.05, 0.9, 0.05),
		"skin": "young_caucasian_female", "eyes": "brownlight", "brows": "eyebrow003", "lashes": "eyelashes02",
		"hair": "ponytail01", "hair_tint": ("4a2e1c", 0.8),
		"clothes": [("female_elegantsuit01", ("21385a", "suit", 0.9)), ("shoes03", None)]},
	"oliver": {"gender": 1.0, "age": 0.66, "weight": 0.55, "height": 0.55, "race": (0.05, 0.9, 0.05),
		"skin": "middleage_caucasian_male", "eyes": "blue", "brows": "eyebrow012", "lashes": "eyelashes01",
		"hair": "short02", "hair_tint": ("3a2c22", 0.6),
		"clothes": [("male_elegantsuit01", ("2b2f36", "suit", 0.6)), ("shoes04", None)]},
	"sophie": {"gender": 0.0, "age": 0.48, "weight": 0.42, "height": 0.62, "race": (0.85, 0.1, 0.05),
		"skin": "young_asian_female", "eyes": "brown", "brows": "eyebrow006", "lashes": "eyelashes03",
		"hair": "braid01", "hair_tint": ("1e1612", 0.85),
		"clothes": [("female_elegantsuit01", ("1d4e6b", "suit", 0.95)), ("shoes03", None)]},
	"grace": {"gender": 0.0, "age": 0.55, "weight": 0.5, "height": 0.5, "race": (0.05, 0.1, 0.85),
		"skin": "young_african_female", "eyes": "brown", "brows": "eyebrow007", "lashes": "eyelashes02",
		"hair": "afro01", "hair_tint": ("1a1310", 0.7),
		"clothes": [("female_elegantsuit01", ("4c5b2f", "suit", 0.95)), ("shoes03", None)]},
	"daniel": {"gender": 1.0, "age": 0.56, "weight": 0.55, "height": 0.42, "race": (0.05, 0.1, 0.85),
		"skin": "young_african_male", "eyes": "brown", "brows": "eyebrow004", "lashes": "eyelashes01",
		"hair": "short04", "hair_tint": ("15100d", 0.8),
		"clothes": [("male_casualsuit05", ("33393f", "all", 0.85)), ("shoes03", None)]},
	"noah": {"gender": 1.0, "age": 0.46, "weight": 0.5, "height": 0.52, "race": (0.15, 0.8, 0.05),
		"skin": "young_caucasian_male2", "eyes": "grey", "brows": "eyebrow001", "lashes": "eyelashes01",
		"hair": "short02", "hair_tint": ("6b4630", 0.55),
		"clothes": [("male_casualsuit01", ("2b3f5c", "all", 0.7)), ("shoes04", None)]},
	"james": {"gender": 1.0, "age": 0.52, "weight": 0.45, "height": 0.5, "race": (0.8, 0.15, 0.05),
		"skin": "young_asian_male", "eyes": "brown", "brows": "eyebrow008", "lashes": "eyelashes01",
		"hair": "short01", "hair_tint": ("1a1412", 0.9),
		"clothes": [("male_elegantsuit01", ("1b1d22", "suit", 0.85)), ("shoes04", None)]},
	"lucy": {"gender": 0.0, "age": 0.7, "weight": 0.5, "height": 0.48, "race": (0.05, 0.9, 0.05),
		"skin": "middleage_caucasian_female", "eyes": "green", "brows": "eyebrow011", "lashes": "eyelashes02",
		"hair": "ponytail01", "hair_tint": ("2a1d1c", 0.85),
		"clothes": [("female_elegantsuit01", ("4a2f3a", "suit", 0.95)), ("shoes03", None)]},
}
# Parts drawn with alpha clipping (two-sided): hair cards, eyebrows,
# eyelashes and the eyes (the cornea shell is transparent in the eye texture).
CUTOUT = ("hair", "brows", "lashes", "eyes")
# Alpha cards neither cast nor receive baked occlusion (the occlusion bake
# cannot see through them: it would print their outline onto the skin); the
# eyes get a constant (their cornea shell would darken the iris).
AO_FREE = ("hair", "brows", "lashes")
EYE_OCCLUSION = 0.9
# Teeth and tongue sit inside the closed mouth: the bake would make them grey.
MOUTH_OCCLUSION = 0.8
# Scalp under the hair (scalp_tint): hair within SCALP_REACH m of the skin; the
# coverage from SCALP_FROM to SCALP_FULL blends the skin (up to SCALP_MAX)
# towards the hair colour x SCALP_SHADE.
SCALP_REACH = 0.012
SCALP_FROM = 0.1
SCALP_FULL = 0.55
SCALP_MAX = 0.9
SCALP_SHADE = 0.55
# Alpha contrast (smoothstep from, to) of the hair and eyebrow cards; eyelashes keep theirs.
HAIR_ALPHA = (0.15, 0.6)
BROW_ALPHA = (0.1, 0.5)
ONLY = (arg("--only") or ",".join(CHARACTERS)).split(",")

# Bones the game animates; every other bone is merged into its nearest kept ancestor.
KEEP = {"root", "spine05", "spine04", "spine03", "spine02", "spine01", "neck01", "neck02", "head", "jaw",
	"pelvis.L", "pelvis.R", "upperleg01.L", "upperleg01.R", "lowerleg01.L", "lowerleg01.R", "foot.L", "foot.R",
	"clavicle.L", "clavicle.R", "shoulder01.L", "shoulder01.R", "upperarm01.L", "upperarm01.R",
	"lowerarm01.L", "lowerarm01.R", "wrist.L", "wrist.R",
	"eye.L", "eye.R", "orbicularis03.L", "orbicularis03.R", "orbicularis04.L", "orbicularis04.R"}

# Face budget per part after posing (quads and triangles counted as faces);
# the body keeps its head and hands and is decimated elsewhere (hidden by the
# counter or the clothes).
BUDGET = {"eyes": 520, "teeth": 900, "tongue": 160, "hair": 1800, "brows": 200, "lashes": 200, "shoes": 560, "clothes": 2800}
# Body tiers by the bone that drives a vertex most: eyelids and lips keep
# their loops (they move), the rest of the head, the hands and what is left
# of the limbs are decimated symmetrically (left/right stay mirror images).
BODY_TIERS = [
	(("orbicularis", "oris", "levator05", "levator06", "eye.", "oculi01", "risorius03"), 1.0),
	(("head", "jaw", "neck", "special", "temporalis", "levator", "oculi", "risorius", "tongue"), 0.55),
	(("wrist", "finger", "metacarpal"), 0.4),
	((), 0.3),
]

# Texel density per part (relative; the face and the eyes are seen closest).
DENSITY = {"face": 2.6, "eyes": 3.0, "hands": 1.0, "skin_low": 0.25, "upper": 0.9, "lower": 0.3,
	"shoes": 0.15, "hair": 0.55, "brows": 4.0, "lashes": 2.0, "mouth": 0.35}

# ---------------------------------------------------------------- scene

def reset():
	for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
	for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.armatures, bpy.data.lights, bpy.data.cameras, bpy.data.actions):
		for item in list(coll): coll.remove(item)
	# Shape keys and node groups of the previous character go with the orphans.
	bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)
	scene = bpy.context.scene
	scene.render.engine = "CYCLES"
	prefs = bpy.context.preferences.addons["cycles"].preferences
	for kind in ("OPTIX", "CUDA"):
		try:
			prefs.compute_device_type = kind
			prefs.get_devices()
			if any(d.type == kind for d in prefs.devices):
				for d in prefs.devices: d.use = d.type == kind
				scene.cycles.device = "GPU"
				break
		except TypeError: pass
	scene.cycles.seed = 0
	scene.cycles.use_denoising = False
	if scene.world is None: scene.world = bpy.data.worlds.new("World")
	scene.world.light_settings.distance = 0.12
	scene.render.bake.margin = 16
	scene.render.bake.margin_type = "EXTEND"
	scene.render.bake.target = "IMAGE_TEXTURES"
	return scene

def mpfb():
	if addon_utils.enable("bl_ext.blender_org.mpfb", default_set=True) is None:
		raise SystemExit("MPFB 2 is not installed in this Blender (Extensions > MPFB).")
	from bl_ext.blender_org.mpfb.services.humanservice import HumanService
	from bl_ext.blender_org.mpfb.services.assetservice import AssetService
	return HumanService, AssetService

def select(objects, active=None):
	if bpy.context.object and bpy.context.object.mode != "OBJECT": bpy.ops.object.mode_set(mode="OBJECT")
	for o in bpy.context.view_layer.objects: o.select_set(o in objects)
	bpy.context.view_layer.objects.active = active or (objects[0] if objects else None)

# ---------------------------------------------------------------- build

def build_human(cid, spec):
	HumanService, AssetService = mpfb()
	info = HumanService._create_default_human_info_dict()
	asian, caucasian, african = spec["race"]
	info["phenotype"].update({"gender": spec["gender"], "age": spec["age"], "muscle": 0.5, "weight": spec["weight"],
		"proportions": 0.75, "height": spec["height"], "cupsize": 0.45, "firmness": 0.55,
		"race": {"asian": asian, "caucasian": caucasian, "african": african}})
	info.update({"name": cid, "rig": "default", "eyes": "high-poly/high-poly.mhclo",
		"eyebrows": spec["brows"]+"/"+spec["brows"]+".mhclo", "eyelashes": spec["lashes"]+"/"+spec["lashes"]+".mhclo",
		"teeth": "teeth_base/teeth_base.mhclo", "tongue": "tongue01/tongue01.mhclo",
		"hair": spec["hair"]+"/"+spec["hair"]+".mhclo",
		"clothes": [name+"/"+name+".mhclo" for name, tint in spec["clothes"]],
		"skin_mhmat": spec["skin"]+"/"+spec["skin"]+".mhmat", "skin_material_type": "MAKESKIN", "eyes_material_type": "MAKESKIN"})
	settings = HumanService.get_default_deserialization_settings()
	settings["subdiv_levels"] = 0
	base = HumanService.deserialize_from_dict(info, settings)
	rig = base.parent if base.parent and base.parent.type == "ARMATURE" else next(o for o in bpy.data.objects if o.type == "ARMATURE")


	parts = [o for o in bpy.data.objects if o.type == "MESH" and o.parent == rig]
	return rig, base, parts

def part_kind(o):
	"""body / clothes:<name> / hair / brows / lashes / eyes / teeth / tongue."""
	suffix = o.name.split(".", 1)[1] if "." in o.name else o.name
	if suffix == "body": return "body"
	if suffix == "high-poly": return "eyes"
	if suffix.startswith("eyebrow"): return "brows"
	if suffix.startswith("eyelashes"): return "lashes"
	if suffix.startswith("teeth"): return "teeth"
	if suffix.startswith("tongue"): return "tongue"
	if suffix.startswith("shoes"): return "shoes:"+suffix
	for kind in ("afro", "bob", "braid", "long", "ponytail", "short"):
		if suffix.startswith(kind): return "hair"
	return "clothes:"+suffix

def source_images(o):
	"""Diffuse, normal and AO images of the part's MPFB material."""
	found = {"diffuse": None, "normal": None, "ao": None}
	m = o.data.materials[0] if o.data.materials else None
	if m is None or m.node_tree is None: return found
	for n in m.node_tree.nodes:
		if n.type != "TEX_IMAGE" or n.image is None: continue
		path = n.image.filepath.lower()
		if "normal" in path or "_nm" in path or "bump" in path: found["normal"] = n.image
		elif path.endswith("_ao.png") or "_ao." in path or "occlusion" in path: found["ao"] = n.image
		elif found["diffuse"] is None: found["diffuse"] = n.image
	return found

def set_eye_colour(eyes, colour):
	from bl_ext.blender_org.mpfb.services.locationservice import LocationService
	path = None
	for root in (LocationService.get_user_data("eyes"), LocationService.get_mpfb_data("eyes")):
		candidate = os.path.join(root, "materials", colour+".mhmat")
		if os.path.exists(candidate): path = candidate; break
	if path is None: return
	texture = None
	with open(path, encoding="utf-8") as handle:
		for line in handle:
			if line.lower().startswith("diffusetexture"): texture = line.split(None, 1)[1].strip()
	if texture is None: return
	image_path = os.path.join(os.path.dirname(path), os.path.basename(texture))
	if not os.path.exists(image_path): return
	img = bpy.data.images.load(image_path, check_existing=True)
	for n in eyes.data.materials[0].node_tree.nodes:
		if n.type == "TEX_IMAGE" and n.image is not None and "eye" in n.image.filepath.lower(): n.image = img

def pose_arms(rig, gender):
	"""Relaxed arms: upper arms down beside the body, forearms slightly forward."""
	select([rig]); bpy.ops.object.mode_set(mode="POSE")
	bones = rig.data.bones
	def aim(name, end_name, direction, use_tail=True):
		bone = bones[name]; end = bones[end_name]
		pb = rig.pose.bones[name]
		head = (rig.matrix_world @ pb.head)
		tail = rig.matrix_world @ (rig.pose.bones[end_name].tail if use_tail else rig.pose.bones[end_name].head)
		current = (tail-head).normalized()
		delta = current.rotation_difference(direction.normalized())
		# Armature-space rotation -> pose bone local rotation.
		pose_matrix = pb.matrix.to_quaternion()
		local = pb.rotation_quaternion.copy() if pb.rotation_mode == "QUATERNION" else pb.rotation_euler.to_quaternion()
		pb.rotation_mode = "QUATERNION"
		pb.rotation_quaternion = (pose_matrix.inverted() @ delta @ pose_matrix) @ local
		bpy.context.view_layer.update()
	spread = 0.10 if gender < 0.5 else 0.14
	for side, sx in (("L", 1.0), ("R", -1.0)):
		aim("upperarm01."+side, "upperarm02."+side, Vector((sx*spread, -0.04, -1.0)))
		aim("lowerarm01."+side, "lowerarm02."+side, Vector((sx*0.05, -0.42, -1.0)))
		aim("wrist."+side, "finger3-1."+side, Vector((sx*0.02, -0.25, -1.0)), use_tail=False)
		# Fingers relaxed: each segment bent a little towards the palm.
		for f in range(2, 6):
			for s in (1, 2, 3):
				name = "finger%d-%d.%s" % (f, s, side)
				if name not in rig.pose.bones: continue
				pb = rig.pose.bones[name]; pb.rotation_mode = "XYZ"
				pb.rotation_euler = (math.radians(14 if s == 1 else 18), 0, 0)
		bpy.context.view_layer.update()
	bpy.ops.object.mode_set(mode="OBJECT")

def bake_pose(rig, parts):
	"""Apply shape keys, masks and the pose to the meshes; the pose becomes the rest pose."""
	for o in parts:
		select([o])
		bpy.ops.object.convert(target="MESH")
	select([rig]); bpy.ops.object.mode_set(mode="POSE")
	bpy.ops.pose.select_all(action="SELECT")
	bpy.ops.pose.armature_apply(selected=False)
	bpy.ops.object.mode_set(mode="OBJECT")

def delete_loose_groups(o, groups):
	me = o.data
	indices = [o.vertex_groups[g].index for g in groups if g in o.vertex_groups]
	if not indices: return
	bm = bmesh.new(); bm.from_mesh(me)
	deform = bm.verts.layers.deform.verify()
	doomed = [v for v in bm.verts if any(i in v[deform] and v[deform][i] > 0.5 for i in indices)]
	bmesh.ops.delete(bm, geom=doomed, context="VERTS")
	bm.to_mesh(me); bm.free()

def decimate(o, ratio):
	if ratio >= 0.999: return
	select([o])
	mod = o.modifiers.new("decimate", "DECIMATE"); mod.ratio = ratio; mod.use_collapse_triangulate = False
	bpy.ops.object.modifier_apply(modifier=mod.name)

def body_tiers(o):
	"""Tier index per vertex: the finest tier any of its bones (weight > 20 %) belongs to."""
	def tier_of(name):
		for index, (prefixes, ratio) in enumerate(BODY_TIERS):
			if not prefixes or name.startswith(prefixes): return index
		return len(BODY_TIERS)-1
	group_tier = {g.index: tier_of(g.name) for g in o.vertex_groups if not g.name.startswith(("Delete.", "joint-", "helper", "Helper"))}
	tiers = []
	for v in o.data.vertices:
		total = sum(g.weight for g in v.groups if g.group in group_tier) or 1.0
		found = [group_tier[g.group] for g in v.groups if g.group in group_tier and g.weight/total > 0.2]
		tiers.append(min(found) if found else len(BODY_TIERS)-1)
	return tiers

def decimate_body(o):
	"""Decimate each tier's faces (all of whose vertices lie in that tier or coarser)."""
	for index, (prefixes, ratio) in enumerate(BODY_TIERS):
		if ratio >= 0.999: continue
		tiers = body_tiers(o)
		select([o])
		bpy.ops.object.mode_set(mode="EDIT")
		bm = bmesh.from_edit_mesh(o.data)
		bm.verts.ensure_lookup_table()
		for f in bm.faces: f.select_set(all(tiers[v.index] == index for v in f.verts))
		bm.select_flush_mode()
		bmesh.update_edit_mesh(o.data)
		bpy.ops.mesh.decimate(ratio=ratio, use_symmetry=True, symmetry_axis="X")
		bpy.ops.mesh.select_all(action="DESELECT")
		bpy.ops.object.mode_set(mode="OBJECT")

def budget(o, kind):
	faces = len(o.data.polygons)
	limit = BUDGET.get(kind.split(":")[0])
	if limit and faces > limit: decimate(o, limit/float(faces))

def reduce_rig(rig, meshes):
	"""Merge the weights of bones outside KEEP into the nearest kept ancestor and delete them."""
	bones = rig.data.bones
	def keeper(name):
		b = bones[name]
		while b is not None and b.name not in KEEP: b = b.parent
		return b.name if b else "root"
	target = {b.name: keeper(b.name) for b in bones}
	for o in meshes:
		groups = {g.name: g for g in o.vertex_groups}
		weights = {}
		for v in o.data.vertices:
			acc = {}
			for g in v.groups:
				name = o.vertex_groups[g.group].name
				if name not in target: continue
				acc[target[name]] = acc.get(target[name], 0.0)+g.weight
			weights[v.index] = acc
		for g in list(o.vertex_groups):
			if g.name in target: o.vertex_groups.remove(g)
		for name in sorted(KEEP):
			group = o.vertex_groups.new(name=name)
			for index, acc in weights.items():
				if name in acc and acc[name] > 1e-5: group.add([index], acc[name], "REPLACE")
	select([rig]); bpy.ops.object.mode_set(mode="EDIT")
	edit = rig.data.edit_bones
	for b in list(edit):
		if b.name in KEEP:
			p = b.parent
			while p is not None and p.name not in KEEP: p = p.parent
			b.parent = p
	for b in list(edit):
		if b.name not in KEEP: edit.remove(b)
	bpy.ops.object.mode_set(mode="OBJECT")
	for b in rig.data.bones: b.use_deform = True

# ---------------------------------------------------------------- materials (bake sources)

class Source:
	"""Bake network of one part: source textures in the part's own UVs, target in the atlas."""
	def __init__(self, o, kind, tint):
		self.kind = kind
		self.images = source_images(o)
		self.m = bpy.data.materials.new("bake_"+o.name)
		try: self.m.use_nodes = True
		except AttributeError: pass
		nt = self.m.node_tree; nt.nodes.clear()
		self.nt = nt
		self.out = nt.nodes.new("ShaderNodeOutputMaterial")
		uv = nt.nodes.new("ShaderNodeUVMap"); uv.uv_map = "source"
		# Hair is matte: the cards would otherwise shine like a plastic helmet.
		self.rough = {"body": 0.52, "eyes": 0.08, "teeth": 0.3, "tongue": 0.45, "hair": 0.8, "brows": 0.8, "lashes": 0.8}.get(kind.split(":")[0], 0.82)
		if kind.startswith("shoes"): self.rough = 0.4
		def tex(img, colour):
			node = nt.nodes.new("ShaderNodeTexImage"); node.image = img
			img.colorspace_settings.name = "sRGB" if colour else "Non-Color"
			nt.links.new(uv.outputs["UV"], node.inputs["Vector"])
			return node
		self.colour = None; self.alpha = None
		if self.images["diffuse"] is not None:
			d = tex(self.images["diffuse"], True)
			self.colour = d.outputs["Color"]; self.alpha = d.outputs["Alpha"]
			if tint is not None and tint[1] == "solid":
				# Eyebrows and eyelashes: the texture gives the shape (alpha), the colour is the hair's.
				rgb = nt.nodes.new("ShaderNodeRGB"); rgb.outputs[0].default_value = (*lin(tint[0]), 1.0)
				self.colour = rgb.outputs[0]
			elif tint is not None: self.colour = self.tinted(self.colour, tint)
		self.ao = tex(self.images["ao"], False).outputs["Color"] if self.images["ao"] is not None else None
		self.normal = None
		if self.images["normal"] is not None:
			n = tex(self.images["normal"], False)
			nm = nt.nodes.new("ShaderNodeNormalMap"); nm.uv_map = "source"; nm.inputs["Strength"].default_value = 1.0
			nt.links.new(n.outputs["Color"], nm.inputs["Color"])
			self.normal = nm.outputs["Normal"]
		self.emit = nt.nodes.new("ShaderNodeEmission")
		self.height = None
		self.bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
		if self.normal is not None: nt.links.new(self.normal, self.bsdf.inputs["Normal"])
		self.target = nt.nodes.new("ShaderNodeTexImage")
		auv = nt.nodes.new("ShaderNodeUVMap"); auv.uv_map = "atlas"
		nt.links.new(auv.outputs["UV"], self.target.inputs["Vector"])
		o.data.materials.clear(); o.data.materials.append(self.m)

	def tinted(self, colour, tint):
		"""suit: darker cloth takes the role colour (light shirts stay); all: whole texture.
		The cloth keeps its light and shade: colour x luminance / mean luminance
		(mean over the opaque texels of the source, contrast softened to 75 %)."""
		hex_colour, mode, strength = tint
		nt = self.nt
		mean = mean_luminance(self.images["diffuse"], dark_only=mode == "suit")
		bw = nt.nodes.new("ShaderNodeRGBToBW"); nt.links.new(colour, bw.inputs[0])
		soft = nt.nodes.new("ShaderNodeMapRange"); soft.clamp = False
		soft.inputs["From Min"].default_value = 0.0; soft.inputs["From Max"].default_value = mean
		soft.inputs["To Min"].default_value = 0.25; soft.inputs["To Max"].default_value = 1.0
		nt.links.new(bw.outputs[0], soft.inputs["Value"])
		gain = nt.nodes.new("ShaderNodeMath"); gain.operation = "MAXIMUM"; gain.inputs[1].default_value = 0.0
		nt.links.new(soft.outputs["Result"], gain.inputs[0])
		col = nt.nodes.new("ShaderNodeMix"); col.data_type = "RGBA"; col.blend_type = "MULTIPLY"; col.inputs["Factor"].default_value = 1.0
		nt.links.new(gain.outputs[0], col.inputs[6]); col.inputs[7].default_value = (*lin(hex_colour), 1.0)
		amount = nt.nodes.new("ShaderNodeMath"); amount.operation = "MULTIPLY"; amount.inputs[1].default_value = strength
		if mode == "suit":
			# Fade out on light parts (shirt, collar): smoothstep on luminance.
			ramp = nt.nodes.new("ShaderNodeMapRange"); ramp.interpolation_type = "SMOOTHSTEP"
			ramp.inputs["From Min"].default_value = 0.55; ramp.inputs["From Max"].default_value = 0.30
			nt.links.new(bw.outputs[0], ramp.inputs["Value"])
			nt.links.new(ramp.outputs["Result"], amount.inputs[0])
		else:
			amount.inputs[0].default_value = 1.0
		mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"
		nt.links.new(amount.outputs[0], mix.inputs["Factor"])
		nt.links.new(colour, mix.inputs[6]); nt.links.new(col.outputs[2], mix.inputs[7])
		return mix.outputs[2]

	def show(self, channel):
		nt = self.nt
		for link in list(self.out.inputs["Surface"].links): nt.links.remove(link)
		for link in list(self.emit.inputs["Color"].links): nt.links.remove(link)
		if channel == "bsdf":
			if self.colour is not None: nt.links.new(self.colour, self.bsdf.inputs["Base Color"])
			nt.links.new(self.bsdf.outputs[0], self.out.inputs["Surface"])
			return
		value = {"colour": self.colour, "alpha": self.alpha, "ao": self.ao}.get(channel)
		if channel == "rough": self.emit.inputs["Color"].default_value = (self.rough,)*3+(1.0,)
		elif channel == "body": self.emit.inputs["Color"].default_value = (1.0,)*3+(1.0,) if self.kind == "body" else (0.0, 0.0, 0.0, 1.0)
		elif channel == "cards":
			# R: hair, G: eyebrows, B: eyelashes (alpha contrast in compose).
			self.emit.inputs["Color"].default_value = (float(self.kind == "hair"), float(self.kind == "brows"), float(self.kind == "lashes"), 1.0)
		elif channel == "height":
			# World height of the texel (the skin above the eyes takes the scalp tint).
			if self.height is None:
				geo = nt.nodes.new("ShaderNodeNewGeometry")
				xyz = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(geo.outputs["Position"], xyz.inputs[0])
				self.height = xyz.outputs["Z"]
			nt.links.new(self.height, self.emit.inputs["Color"])
		elif channel == "mask":
			# R: cards without occlusion (hair, eyebrows, eyelashes); G: the eyes; B: teeth and tongue.
			self.emit.inputs["Color"].default_value = (1.0 if self.kind in AO_FREE else 0.0, 1.0 if self.kind == "eyes" else 0.0,
				1.0 if self.kind in ("teeth", "tongue") else 0.0, 1.0)
		elif value is None:
			fallback = {"colour": (0.5, 0.5, 0.5, 1), "alpha": (1, 1, 1, 1), "ao": (1, 1, 1, 1)}[channel]
			if channel == "alpha" and self.kind in ("body", "eyes", "teeth", "tongue") or self.kind.startswith(("clothes", "shoes")): fallback = (1, 1, 1, 1)
			self.emit.inputs["Color"].default_value = fallback
		else:
			if channel == "alpha":
				if self.kind == "brows":
					# Sparse strands: stronger alpha, so the clip keeps the brow's shape.
					boost = nt.nodes.new("ShaderNodeMath"); boost.operation = "MULTIPLY"; boost.use_clamp = True
					# (1.8 with the 0.5 clip; the game clips at 0.3 with alpha to coverage.)
					boost.inputs[1].default_value = 1.25
					nt.links.new(value, boost.inputs[0]); nt.links.new(boost.outputs[0], self.emit.inputs["Color"])
				elif self.kind in CUTOUT: nt.links.new(value, self.emit.inputs["Color"])
				else: self.emit.inputs["Color"].default_value = (1, 1, 1, 1)
			else: nt.links.new(value, self.emit.inputs["Color"])
		nt.links.new(self.emit.outputs[0], self.out.inputs["Surface"])

def mean_luminance(img, dark_only=False):
	"""Mean linear luminance of the opaque texels (dark_only: the cloth below 0.45, not the shirt)."""
	w, h = img.size
	a = np.empty(w*h*4, np.float32); img.pixels.foreach_get(a)
	a = a.reshape(-1, 4)[::7]
	lum = a[:, 0]*0.2126+a[:, 1]*0.7152+a[:, 2]*0.0722
	keep = a[:, 3] > 0.5
	if dark_only: keep &= lum < 0.45
	return float(max(0.02, lum[keep].mean() if keep.any() else 0.2))

# ---------------------------------------------------------------- atlas

def island_density(kind, centre, height):
	if kind == "body":
		if centre.z > height*0.86: return DENSITY["face"]
		if centre.z > height*0.80: return DENSITY["upper"]
		if centre.z > height*0.42 and abs(centre.x) > height*0.12: return DENSITY["hands"]
		return DENSITY["skin_low"]
	if kind == "eyes": return DENSITY["eyes"]
	if kind == "hair": return DENSITY["hair"]
	if kind == "brows": return DENSITY["brows"]
	if kind == "lashes": return DENSITY["lashes"]
	if kind in ("teeth", "tongue"): return DENSITY["mouth"]
	if kind.startswith("shoes"): return DENSITY["shoes"]
	return DENSITY["upper"] if centre.z > height*0.5 else DENSITY["lower"]

def atlas_uv(o, kinds, height, margin=0.004):
	"""New UV layer 'atlas': source islands at even texel density x part weight, repacked."""
	me = o.data
	atlas = me.uv_layers.new(name="atlas")
	me.uv_layers.active = atlas
	select([o])
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.uv.select_all(action="SELECT")
	bpy.ops.uv.average_islands_scale()
	bm = bmesh.from_edit_mesh(me)
	uv = bm.loops.layers.uv["atlas"]
	islands = bmesh_utils.bmesh_linked_uv_islands(bm, uv)
	for island in islands:
		area = sum(f.calc_area() for f in island) or 1e-9
		centre3 = sum((f.calc_center_median()*f.calc_area() for f in island), Vector())/area
		w = math.sqrt(island_density(kinds[island[0].material_index], centre3, height))
		centre = sum((l[uv].uv for f in island for l in f.loops), Vector((0, 0)))/sum(len(f.loops) for f in island)
		for f in island:
			for l in f.loops: l[uv].uv = centre+(l[uv].uv-centre)*w
	bmesh.update_edit_mesh(me)
	bpy.ops.uv.pack_islands(rotate=True, scale=True, merge_overlap=False, margin_method="FRACTION", margin=margin, shape_method="CONCAVE")
	bpy.ops.object.mode_set(mode="OBJECT")

def check_uv(o, size, layer="atlas"):
	"""Rasterise every UV triangle; count texels claimed by two different islands."""
	me = o.data
	bm = bmesh.new(); bm.from_mesh(me)
	uv = bm.loops.layers.uv[layer]
	islands = bmesh_utils.bmesh_linked_uv_islands(bm, uv)
	owner = np.full((size, size), -1, np.int32)
	overlap = 0; outside = 0; used = 0
	for index, island in enumerate(islands):
		mask = np.zeros((size, size), bool)
		for f in island:
			pts = [l[uv].uv.copy() for l in f.loops]
			for p in pts:
				if p.x < 0 or p.x > 1 or p.y < 0 or p.y > 1: outside += 1
			for i in range(1, len(pts)-1):
				a, b, c = pts[0]*size, pts[i]*size, pts[i+1]*size
				x0, x1 = int(max(0, math.floor(min(a.x, b.x, c.x)))), int(min(size-1, math.ceil(max(a.x, b.x, c.x))))
				y0, y1 = int(max(0, math.floor(min(a.y, b.y, c.y)))), int(min(size-1, math.ceil(max(a.y, b.y, c.y))))
				if x1 < x0 or y1 < y0: continue
				xs, ys = np.meshgrid(np.arange(x0, x1+1)+0.5, np.arange(y0, y1+1)+0.5)
				d = (b.y-c.y)*(a.x-c.x)+(c.x-b.x)*(a.y-c.y)
				if abs(d) < 1e-12: continue
				l1 = ((b.y-c.y)*(xs-c.x)+(c.x-b.x)*(ys-c.y))/d
				l2 = ((c.y-a.y)*(xs-c.x)+(a.x-c.x)*(ys-c.y))/d
				inside = (l1 >= 0) & (l2 >= 0) & (1-l1-l2 >= 0)
				mask[y0:y1+1, x0:x1+1] |= inside
		clash = mask & (owner >= 0)
		overlap += int(clash.sum())
		owner[mask & (owner < 0)] = index
		used += int(mask.sum())
	bm.free()
	return {"islands": len(islands), "overlap_texels": overlap, "outside_points": outside, "coverage": round(used/float(size*size), 3)}

# ---------------------------------------------------------------- bake

def bake_all(o, sources, size):
	scene = bpy.context.scene
	select([o])
	o.data.uv_layers.active = o.data.uv_layers["atlas"]
	results = {}
	def image(name):
		img = bpy.data.images.new(name, size, size, alpha=False, float_buffer=True)
		img.colorspace_settings.name = "Non-Color"
		for s in sources:
			s.target.image = img
			s.nt.nodes.active = s.target
		return img
	def pixels(img):
		a = np.empty(size*size*4, np.float32); img.pixels.foreach_get(a)
		return a.reshape(size, size, 4)
	for channel in ("colour", "alpha", "rough", "ao", "mask", "body", "height", "cards"):
		img = image("bake_"+channel)
		for s in sources: s.show(channel)
		scene.cycles.samples = 4 if FAST else 8
		t = time.time()
		bpy.ops.object.bake(type="EMIT", margin=16, margin_type="EXTEND", use_clear=True)
		results[channel] = pixels(img)[:, :, :3].copy()
		print("BAKE", o.name, channel, "%.1f s" % (time.time()-t))
	for s in sources: s.show("bsdf")
	img = image("bake_occlusion")
	scene.cycles.samples = 32 if FAST else 128
	t = time.time()
	# Occlusion on a copy without the alpha cards and the eyes.
	solid = o.copy(); solid.data = o.data.copy(); solid.name = o.name+"_solid"
	bpy.context.scene.collection.objects.link(solid)
	free = {i for i, s in enumerate(sources) if s.kind in AO_FREE or s.kind in ("eyes", "teeth", "tongue")}
	bm = bmesh.new(); bm.from_mesh(solid.data)
	bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in free], context="FACES")
	bm.to_mesh(solid.data); bm.free()
	solid.modifiers.clear()
	select([solid])
	o.hide_render = True
	bpy.ops.object.bake(type="AO", margin=16, margin_type="EXTEND", use_clear=True)
	o.hide_render = False
	bpy.data.objects.remove(solid, do_unlink=True)
	select([o])
	results["occlusion"] = pixels(img)[:, :, 0].copy()
	print("BAKE", o.name, "occlusion", "%.1f s" % (time.time()-t))
	# Scalp: the hair seen from the skin (selected to active, rays from 1.2 cm out
	# along the skin normal: only hair lying on the head, not a lock hanging over
	# the forehead). The alpha of the strand that the ray meets is the coverage,
	# its colour tints the skin under and along the hairline.
	hair_parts = {i for i, s in enumerate(sources) if s.kind == "hair"}
	if hair_parts:
		def part_copy(keep, suffix):
			c = o.copy(); c.data = o.data.copy(); c.name = o.name+suffix
			bpy.context.scene.collection.objects.link(c)
			bm = bmesh.new(); bm.from_mesh(c.data)
			bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index not in keep], context="FACES")
			bm.to_mesh(c.data); bm.free()
			c.modifiers.clear()
			return c
		hair = part_copy(hair_parts, "_hair")
		skin = part_copy({i for i, s in enumerate(sources) if s.kind == "body"}, "_skin")
		skin.data.uv_layers.active = skin.data.uv_layers["atlas"]
		o.hide_render = True
		select([hair, skin], skin)
		scene.cycles.samples = 4 if FAST else 8
		for channel in ("alpha", "colour"):
			img = image("bake_scalp_"+channel)
			for s in sources: s.show(channel)
			t = time.time()
			# (The margin also fills other parts' texels: scalp_tint keeps only the skin.)
			bpy.ops.object.bake(type="EMIT", use_selected_to_active=True, cage_extrusion=SCALP_REACH, max_ray_distance=SCALP_REACH*2,
				margin=16, margin_type="EXTEND", use_clear=True)
			results["scalp_"+channel] = pixels(img)[:, :, :3].copy()
			print("BAKE", o.name, "scalp", channel, "%.1f s" % (time.time()-t))
		for s in sources: s.show("bsdf")
		o.hide_render = False
		bpy.data.objects.remove(hair, do_unlink=True)
		bpy.data.objects.remove(skin, do_unlink=True)
		select([o])
	img = image("bake_normal")
	scene.cycles.samples = 4 if FAST else 8
	t = time.time()
	bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT", margin=16, margin_type="EXTEND", use_clear=True)
	results["normal"] = pixels(img)[:, :, :3].copy()
	print("BAKE", o.name, "normal", "%.1f s" % (time.time()-t))
	return results

def to_srgb(c):
	c = np.clip(c, 0.0, 1.0)
	return np.where(c <= 0.0031308, c*12.92, 1.055*np.power(c, 1/2.4)-0.055)

def downsample(a, size):
	f = a.shape[0]//size
	if f <= 1: return a
	return a.reshape(size, f, size, f, *a.shape[2:]).mean(axis=(1, 3))

def save_png(name, rgba, folder):
	h, w = rgba.shape[:2]
	channels = rgba.shape[2]
	img = bpy.data.images.new(name, w, h, alpha=channels == 4)
	img.colorspace_settings.name = "Non-Color"
	full = np.ones((h, w, 4), np.float32); full[:, :, :channels] = np.clip(rgba, 0, 1)
	img.pixels.foreach_set(full.ravel())
	path = os.path.join(folder, name+".png")
	img.filepath_raw = path; img.file_format = "PNG"
	img.alpha_mode = "STRAIGHT"
	img.save()
	bpy.data.images.remove(img)
	return path

def box_blur(a, r):
	"""Separable box blur with edge clamping (r texels each side)."""
	for axis in (0, 1):
		pad = [(0, 0)]*a.ndim; pad[axis] = (r+1, r)
		c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis)
		hi = np.take(c, np.arange(2*r+1, c.shape[axis]), axis=axis)
		lo = np.take(c, np.arange(0, c.shape[axis]-2*r-1), axis=axis)
		a = (hi-lo)/(2*r+1)
	return a

def bleed(rgb, alpha):
	"""Colour of partly transparent texels from their opaque neighbours (no light
	fringes where the clip and the mipmaps reach the edge of hair and eyebrows)."""
	solid = (alpha > 0.9).astype(np.float32)
	fill = rgb*solid[:, :, None]
	weight = solid.copy()
	result_fill = np.zeros_like(rgb); result_weight = np.zeros_like(alpha)
	for r in (1, 2, 4, 8, 16):
		w = box_blur(weight, r); f = box_blur(fill, r)
		take = (result_weight < 1e-4) & (w > 1e-4)
		result_fill[take] = f[take]/w[take][:, None]
		result_weight[take] = 1.0
	t = np.clip((alpha-0.2)/0.7, 0, 1)[:, :, None]
	mixed = np.where(result_weight[:, :, None] > 0, result_fill*(1-t)+rgb*t, rgb)
	return np.where(alpha[:, :, None] < 0.9, mixed, rgb)

def scalp_tint(baked, eye_z):
	"""Skin under the hair takes the hair colour in shade, softly along the hairline
	(blurred coverage), so the clip edge of the cards meets dark skin, not a pale
	band. Only skin texels above the eyes (a fringe over the face casts no tint)."""
	colour = baked["colour"]
	if "scalp_alpha" not in baked: return colour
	# Blur only over skin texels (normalised by the skin mask): no pale rim along
	# the seams of the scalp island.
	body = (baked["body"][:, :, 0] > 0.5).astype(np.float32)
	a = np.clip(baked["scalp_alpha"][:, :, 0], 0, 1)*body
	r = max(2, BAKE//400)
	def blur(x): return box_blur(box_blur(x, r), r)
	weight = np.maximum(blur(body), 1e-4)
	cover = blur(a)/weight
	hair = blur(baked["scalp_colour"]*a[:, :, None])/np.maximum(cover*weight, 1e-4)[:, :, None]
	above = np.clip((baked["height"][:, :, 0]-eye_z)/0.03, 0, 1)
	# Smoothstep on the coverage: single strands leave no grey patch on the skin.
	x = np.clip((np.maximum(cover, a)-SCALP_FROM)/(SCALP_FULL-SCALP_FROM), 0, 1)
	t = (x*x*(3-2*x)*SCALP_MAX*above*body)[:, :, None]
	return colour*(1-t)+hair*SCALP_SHADE*t

def compose(name, baked, folder, eye_z, ao_strength=0.65):
	baked["colour"] = scalp_tint(baked, eye_z)
	occ = np.clip(baked["occlusion"], 0, 1)
	mask = baked["mask"]
	occ = np.where(mask[:, :, 0] > 0.5, 1.0, np.where(mask[:, :, 1] > 0.5, EYE_OCCLUSION, np.where(mask[:, :, 2] > 0.5, MOUTH_OCCLUSION, occ)))
	src_ao = np.clip(baked["ao"][:, :, 0], 0, 1)
	ao = occ*src_ao
	shade = (1.0-ao_strength*(1.0-ao))[:, :, None]
	rgb = downsample(to_srgb(baked["colour"]*shade), SIZE)
	# Thin strands (eyebrows, eyelashes, hair tips) survive the reduction: the
	# alpha of a block is the mean of its mean and its maximum.
	a = np.clip(baked["alpha"][:, :, 0], 0, 1)
	f = a.shape[0]//SIZE
	alpha = downsample(a, SIZE) if f <= 1 else 0.5*(downsample(a, SIZE)+a.reshape(SIZE, f, SIZE, f).max(axis=(1, 3)))
	# Hair and eyebrows: steeper alpha. The game smooths the clip edge with alpha
	# to coverage, where a half transparent strand would read as a grey smudge on
	# the skin; now a strand is there or not and only its edge is soft.
	cards = downsample(baked["cards"], SIZE)
	for channel, (lo, hi) in ((0, HAIR_ALPHA), (1, BROW_ALPHA)):
		x = np.clip((alpha-lo)/(hi-lo), 0, 1)
		alpha = np.where(cards[:, :, channel] > 0.5, x*x*(3-2*x), alpha)
	rgb = bleed(rgb, alpha)
	albedo = np.concatenate([rgb, alpha[:, :, None]], -1)
	orm = downsample(np.stack([ao, np.clip(baked["rough"][:, :, 0], 0.04, 1), np.zeros_like(ao)], -1), SIZE)
	normal = downsample(baked["normal"], SIZE)
	return {"albedo": save_png(name+"_albedo", albedo, folder), "orm": save_png(name+"_orm", orm, folder),
		"normal": save_png(name+"_normal", normal, folder)}

# ---------------------------------------------------------------- export

def export_materials(name, paths):
	"""opaque: skin, clothes, eyes, mouth; cutout: hair, eyebrows, eyelashes (alpha clip, two-sided)."""
	result = {}
	for key in ("opaque", "cutout"):
		m = bpy.data.materials.new(name+"_"+key)
		try: m.use_nodes = True
		except AttributeError: pass
		m.use_backface_culling = key == "opaque"
		nt = m.node_tree; nt.nodes.clear()
		out = nt.nodes.new("ShaderNodeOutputMaterial"); bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
		nt.links.new(bsdf.outputs[0], out.inputs["Surface"])
		def tex(path, colour):
			img = bpy.data.images.load(path, check_existing=True)
			img.colorspace_settings.name = "sRGB" if colour else "Non-Color"
			node = nt.nodes.new("ShaderNodeTexImage"); node.image = img
			return node
		albedo = tex(paths["albedo"], True)
		nt.links.new(albedo.outputs["Color"], bsdf.inputs["Base Color"])
		if key == "cutout":
			clip = nt.nodes.new("ShaderNodeMath"); clip.operation = "ROUND"
			nt.links.new(albedo.outputs["Alpha"], clip.inputs[0])
			nt.links.new(clip.outputs[0], bsdf.inputs["Alpha"])
			try: m.surface_render_method = "DITHERED"
			except (AttributeError, TypeError): pass
		orm = tex(paths["orm"], False)
		split = nt.nodes.new("ShaderNodeSeparateColor")
		nt.links.new(orm.outputs["Color"], split.inputs[0])
		nt.links.new(split.outputs["Green"], bsdf.inputs["Roughness"])
		nt.links.new(split.outputs["Blue"], bsdf.inputs["Metallic"])
		normal = tex(paths["normal"], False)
		nmap = nt.nodes.new("ShaderNodeNormalMap")
		nt.links.new(normal.outputs["Color"], nmap.inputs["Color"])
		nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
		result[key] = m
	return result

IMPORT_TEXTURE = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/normal_map={normal}
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
process/fix_alpha_border=true
process/premult_alpha=false
process/size_limit=0
detect_3d/compress_to=1
"""

def strip_normal_map(gltf_path):
	"""The normal map stays beside the glTF, out of it (tools/blender/gltf_normals.py)."""
	import importlib.util
	spec = importlib.util.spec_from_file_location("gltf_normals", os.path.join(os.path.dirname(os.path.abspath(__file__)), "gltf_normals.py"))
	module = importlib.util.module_from_spec(spec)
	spec.loader.exec_module(module)
	return module.strip(gltf_path)

def export(name, rig, o, badge):
	select([rig, o, badge], rig)
	os.makedirs(OUT, exist_ok=True)
	bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name+".gltf"), export_format="GLTF_SEPARATE", use_selection=True,
		export_apply=False, export_yup=True, export_texcoords=True, export_normals=True, export_tangents=True,
		export_materials="EXPORT", export_image_format="AUTO", export_texture_dir="", export_cameras=False,
		export_skins=True, export_def_bones=False, export_animations=False, export_morph=False, export_extras=False,
		export_rest_position_armature=True)
	strip_normal_map(os.path.join(OUT, name+".gltf"))

def import_files(paths):
	for key, path in paths.items():
		target = os.path.join(OUT, os.path.basename(path)+".import")
		if not os.path.exists(target):
			with open(target, "w", encoding="utf-8", newline="\n") as handle: handle.write(IMPORT_TEXTURE.format(normal=1 if key == "normal" else 0))

# ---------------------------------------------------------------- assemble

def make_badge(rig, o, height):
	"""Empty on the left chest, on the outside of the clothes, parented to the chest bone."""
	depsgraph = bpy.context.evaluated_depsgraph_get()
	spine = rig.data.bones["spine01"]
	z = (rig.matrix_world @ spine.head_local).z+0.02
	x = height*0.058
	hit = None
	for dz in (0.0, -0.02, 0.02, -0.04):
		ok, location, normal, index = o.ray_cast(Vector((x, -1.0, z+dz)), Vector((0, 1, 0)), depsgraph=depsgraph)
		if ok: hit = (location, normal); break
	if hit is None: raise SystemExit("Badge ray missed the clothes of "+o.name)
	location, normal = hit
	normal = normal.normalized()
	badge = bpy.data.objects.new("Badge", None)
	bpy.context.scene.collection.objects.link(badge)
	badge.empty_display_size = 0.05
	world = Matrix.Translation(location+normal*0.004) @ normal.to_track_quat("-Y", "Z").to_matrix().to_4x4()
	badge.parent = rig; badge.parent_type = "BONE"; badge.parent_bone = "spine01"
	bpy.context.view_layer.update()
	badge.matrix_world = world
	return badge

def assemble(cid, spec):
	started = time.time()
	rig, base, parts = build_human(cid, spec)
	print("STAGE build", cid, "%.1f s" % (time.time()-started))
	eyes = next((p for p in parts if part_kind(p) == "eyes"), None)
	if eyes is not None: set_eye_colour(eyes, spec["eyes"])
	pose_arms(rig, spec["gender"])
	bake_pose(rig, parts)
	print("STAGE pose", cid, "%.1f s" % (time.time()-started))
	height = max((rig.matrix_world @ Vector(c)).z for p in parts for c in p.bound_box)
	tints = {name: tint for name, tint in spec["clothes"]}
	tints[spec["hair"]] = (spec["hair_tint"][0], "all", spec["hair_tint"][1])
	sources = []; kinds = []
	for p in parts:
		kind = part_kind(p)
		if kind == "body":
			# Hidden body under the clothes and the helper geometry are gone after
			# convert (masks); delete loose leftovers of the delete groups too.
			delete_loose_groups(p, [g.name for g in p.vertex_groups if g.name.startswith("Delete.")])
			before = len(p.data.polygons)
			decimate_body(p)
			print("PART", p.name, kind, before, "->", len(p.data.polygons))
		else:
			before = len(p.data.polygons)
			budget(p, kind)
			print("PART", p.name, kind, before, "->", len(p.data.polygons))
		suffix = p.name.split(".", 1)[1]
		tint = tints.get(suffix)
		if kind == "hair": tint = tints.get(spec["hair"])
		if kind == "brows": tint = (darker(spec["hair_tint"][0], 0.75), "solid", 1.0)
		if kind == "lashes": tint = ("100c0a", "solid", 1.0)
		p.data.uv_layers[0].name = "source"
		while len(p.data.uv_layers) > 1: p.data.uv_layers.remove(p.data.uv_layers[1])
		sources.append(Source(p, kind, tint)); kinds.append(kind)
	# One mesh: material index i = sources[i].
	rig.name = cid+"_rig"
	select(parts, parts[0])
	bpy.ops.object.join()
	o = bpy.context.object
	o.name = cid
	o.data.name = cid
	# Material order after join follows the joined objects; map indices to kinds by material.
	kind_of = {s.m.name: s.kind for s in sources}
	kinds = [kind_of[m.name] for m in o.data.materials]
	sources = [next(s for s in sources if s.m == m) for m in o.data.materials]
	print("STAGE join", cid, len(o.data.polygons), "faces", "%.1f s" % (time.time()-started))
	atlas_uv(o, kinds, height)
	uv = check_uv(o, BAKE)
	uv_out = check_uv(o, SIZE)
	print("UV", cid, uv, uv_out)
	if uv["overlap_texels"] > 0 or uv["outside_points"] > 0 or uv_out["overlap_texels"] > 0:
		raise SystemExit("UV islands of %s overlap or leave the 0-1 square: %s %s" % (cid, uv, uv_out))
	print("STAGE uv", cid, "%.1f s" % (time.time()-started))
	baked = bake_all(o, sources, BAKE)
	os.makedirs(WORK, exist_ok=True)
	os.makedirs(OUT, exist_ok=True)
	eye_z = (rig.matrix_world @ rig.data.bones["eye.L"].head_local).z
	paths = compose(cid, baked, OUT, eye_z)
	print("STAGE bake", cid, "%.1f s" % (time.time()-started))
	# Game materials: cutout for hair, eyebrows, eyelashes; opaque for the rest.
	materials = export_materials(cid, paths)
	# (materials.clear() resets the face indices: remember them first.)
	cutout = {i for i, k in enumerate(kinds) if k in CUTOUT}
	flags = [1 if f.material_index in cutout else 0 for f in o.data.polygons]
	o.data.materials.clear(); o.data.materials.append(materials["opaque"]); o.data.materials.append(materials["cutout"])
	for f, flag in zip(o.data.polygons, flags): f.material_index = flag
	o.data.uv_layers.remove(o.data.uv_layers["source"])
	o.data.uv_layers.active = o.data.uv_layers["atlas"]
	reduce_rig(rig, [o])
	# Re-attach the mesh to the reduced rig (armature modifier was applied by convert).
	o.parent = rig
	mod = o.modifiers.new("Armature", "ARMATURE"); mod.object = rig
	badge = make_badge(rig, o, height)
	export(cid, rig, o, badge)
	import_files(paths)
	tris = sum(len(p.vertices)-2 for p in o.data.polygons)
	head = rig.matrix_world @ rig.data.bones["head"].head_local
	report = {"triangles": tris, "bones": len(rig.data.bones), "height": round(height, 3), "head_z": round(head.z, 3),
		"uv": uv, "uv_export": uv_out, "texture": SIZE, "seconds": round(time.time()-started, 1),
		"assets": {"skin": spec["skin"], "hair": spec["hair"], "clothes": [c for c, t in spec["clothes"]], "eyebrows": spec["brows"], "eyelashes": spec["lashes"], "eyes": spec["eyes"]}}
	print("CHARACTER", cid, json.dumps(report))
	try: bpy.ops.wm.save_as_mainfile(filepath=os.path.join(WORK, cid+".blend"), check_existing=False, copy=True)
	except RuntimeError as error: print("BLEND not saved", cid, error)
	if PREVIEW:
		os.makedirs(PREVIEW, exist_ok=True)
		preview(o, cid, PREVIEW, height)
	return report

def preview(o, name, folder, height):
	scene = bpy.context.scene
	cam_data = bpy.data.cameras.new("cam"); cam = bpy.data.objects.new("cam", cam_data)
	scene.collection.objects.link(cam); scene.camera = cam
	lights = []
	for name_l, loc, energy, size in (("key", (1.4, -2.2, 2.4), 160, 1.5), ("fill", (-2.0, -1.6, 1.6), 60, 2.5), ("rim", (0.4, 2.0, 2.4), 120, 1.5)):
		light_data = bpy.data.lights.new(name_l, "AREA"); light_data.energy = energy; light_data.size = size
		light = bpy.data.objects.new(name_l, light_data); light.location = Vector(loc)
		light.rotation_euler = (Vector((0, 0, height*0.8))-light.location).to_track_quat("-Z", "Y").to_euler()
		scene.collection.objects.link(light); lights.append(light)
	scene.world.color = (0.05, 0.055, 0.06)
	scene.cycles.samples = 48; scene.cycles.use_denoising = True
	for shot, target, distance, lens, w, h in (("full", height*0.55, 3.4, 50, 720, 1080), ("face", height*0.93, 0.85, 85, 900, 900)):
		cam.location = Vector((0.12*distance, -distance, target+0.02*distance))
		cam.rotation_euler = (Vector((0, 0, target))-cam.location).to_track_quat("-Z", "Y").to_euler()
		cam_data.lens = lens
		scene.render.resolution_x = w; scene.render.resolution_y = h
		scene.render.filepath = os.path.join(folder, "%s_%s.png" % (name, shot))
		bpy.ops.render.render(write_still=True)
	for item in [cam]+lights: bpy.data.objects.remove(item, do_unlink=True)

def main():
	report = {}
	os.makedirs(WORK, exist_ok=True)
	report_path = os.path.join(WORK, "report.json")
	if os.path.exists(report_path):
		with open(report_path, encoding="utf-8") as handle: report = json.load(handle)
	for cid in ONLY:
		if cid in report and "--skip-done" in ARGS: continue
		reset()
		report[cid] = assemble(cid, CHARACTERS[cid])
		with open(report_path, "w", encoding="utf-8") as handle: json.dump(report, handle, indent=1)
	print("CHARACTERS", json.dumps({k: {"triangles": v["triangles"], "overlap": v["uv"]["overlap_texels"]} for k, v in report.items()}))

main()
