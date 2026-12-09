"""Furniture of 04 / Konverzace v angličtině (hotel, airport, restaurant) in place of the
boxes of ConversationSets.gd: leather sofa and coffee table, leather suitcase (hotel);
beam seating, queue post and hard-shell suitcase (airport); bistro chair, bar stool,
pedestal table with a draped cloth and the bottles behind the bar (restaurant).

Run in Blender 5.1 (no user preferences are changed or saved):
  blender -b --factory-startup --python tools/blender/conversation_models.py -- [--only sofa,table,...] [--preview <abs dir>] [--fast]

Same steps as tools/blender/office_models.py with the helpers of server_room_models.py:
mid-poly parts in Godot coordinates, procedural Blender materials baked into one texture
set per asset (albedo with ambient occlusion, OpenGL normal map, metal/roughness), UV
islands checked for overlaps (any overlap stops the build), glTF + PNG with Godot .import
files in assets/models/conversation/. Every model is baked in its final colours (the
palette of ConversationSets.gd); the game tints nothing. Origins: on the floor below
the centre of the piece (bottles: on the lower shelf, suitcases: centre of the case);
seats face -Z with the back at +Z. The game keeps every collider of the procedural set
and only stops drawing the boxes a model replaces (ConversationModels.gd).
"""
import bpy, bmesh, os, sys, json, math, time, importlib.util, functools
print = functools.partial(print, flush=True)
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("server_room_models", os.path.join(HERE, "server_room_models.py"))
srm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(srm)
srm.OUT = os.path.join(srm.ROOT, "assets", "models", "conversation")
srm.WORK = os.path.join(srm.ROOT, "test-output", "conversation_bake")
box, cylinder, tube, G = srm.box, srm.cylinder, srm.tube, srm.G

# Palette of ConversationSets.gd (sRGB).
WALNUT = "5c4330"
BAR_WOOD = "5a3c2a"
OXBLOOD = "6b2f2a"
SOFA = "6b4430"
SEAT_BLUE = "2f4f6f"
CASE_BLUE = "2d4a5c"
CASE_RED = "8a2f3a"
LINEN = "f3f1ea"
MARBLE = "e9e4da"
BRASS = "c9a45c"
STEEL = "5d6870"

# ---------------------------------------------------------------- materials

def leather(name, hex_colour, rough=0.42, cells=150.0, crease=0.3, wear=0.16, tufted=False):
	"""Pebbled leather: voronoi grain with darker creases, soft mottling, rubbed lighter
	edges. tufted: deep buttoned dimples in a diamond grid on faces along Godot Z."""
	s = srm.Surface(name); n = s.n
	base = srm.lin(hex_colour)
	mapping = n.node("ShaderNodeMapping")
	n.link(n.coord, mapping.inputs["Vector"])
	cell = n.node("ShaderNodeTexVoronoi")
	n.link(mapping.outputs[0], cell.inputs["Vector"])
	cell.inputs["Scale"].default_value = cells
	cell.inputs["Randomness"].default_value = 0.85
	pebble = n.smooth(cell.outputs["Distance"], 0.3, 0.7)
	tone = n.math("ADD", n.math("MULTIPLY", n.noise(5.0, 3.0), 0.65), n.math("MULTIPLY", n.noise(38.0, 4.0), 0.35))
	tint = n.mixc(tone, tuple(c*0.8 for c in base), tuple(min(1.0, c*1.18) for c in base))
	grained = n.mixc(n.math("MULTIPLY", pebble, crease), tint, tuple(c*0.58 for c in base))
	edge = n.edges(0.008)
	colour = n.mixc(n.math("MULTIPLY", edge, wear), grained, tuple(min(1.0, c*1.5+0.015) for c in base))
	height = n.math("MULTIPLY", n.math("SUBTRACT", 1.0, pebble), 0.0003)
	rough_value = n.math("ADD", rough, n.math("SUBTRACT", n.math("MULTIPLY", pebble, 0.12), n.math("MULTIPLY", edge, 0.12)))
	if tufted:
		front = n.facing("z")
		u, v = n.axis("x"), n.axis("y")
		button = n.math("MULTIPLY", n.holes(u, v, 0.16, 0.011, aa=0.002), front)
		dimple = n.math("MULTIPLY", n.holes(u, v, 0.16, 0.03, aa=0.035), front)
		colour = n.mixc(n.math("ADD", n.math("MULTIPLY", dimple, 0.35), n.math("MULTIPLY", button, 0.5)), colour, tuple(c*0.45 for c in base))
		height = n.math("SUBTRACT", height, n.math("ADD", n.math("MULTIPLY", dimple, 0.004), n.math("MULTIPLY", button, 0.002)))
	s.colour = colour
	s.rough = rough_value
	s.height = height
	return s

def wood(name, hex_colour, along="x", rough=0.4, pores=0.32):
	"""Stained hardwood: long streaks and pores along the grain (Godot axis), worn edges."""
	s = srm.Surface(name); n = s.n
	base = srm.lin(hex_colour)
	# Mapping scale in Blender axes (Godot x = Blender x, Godot y = Blender z, Godot z = Blender y):
	# slow along the grain, fast across it.
	stretch = {"x": (1, 36, 36), "y": (36, 36, 1), "z": (36, 1, 36)}[along]
	streak = n.noise(4.0, 8.0, stretch)
	figure = n.noise(1.6, 3.0, tuple(max(1, v*0.25) for v in stretch))
	fine = n.noise(26.0, 5.0, stretch)
	tone = n.math("ADD", n.math("MULTIPLY", streak, 0.7), n.math("MULTIPLY", figure, 0.3))
	tint = n.mixc(tone, tuple(c*0.7 for c in base), tuple(min(1.0, c*1.28) for c in base))
	pore = n.smooth(fine, 0.6, 0.72)
	grained = n.mixc(n.math("MULTIPLY", pore, pores), tint, tuple(c*0.5 for c in base))
	edge = n.edges(0.004)
	s.colour = n.mixc(n.math("MULTIPLY", edge, 0.2), grained, tuple(min(1.0, c*1.55) for c in base))
	s.rough = n.math("ADD", rough, n.math("SUBTRACT", n.math("MULTIPLY", pore, 0.16), n.math("MULTIPLY", edge, 0.08)))
	s.height = n.math("MULTIPLY", n.math("SUBTRACT", 1.0, pore), 0.00012)
	return s

def linen(name, hex_colour):
	"""Table linen: a fine plain weave with slubs, matt."""
	s = srm.Surface(name); n = s.n
	base = srm.lin(hex_colour)
	pitch, width = 0.005, 0.0012
	weave = n.math("MAXIMUM", n.lines(n.axis("x"), pitch, width), n.lines(n.math("ADD", n.axis("z"), n.axis("y")), pitch, width))
	slub = n.noise(60.0, 2.0, (1, 12, 1))
	tint = n.mixc(n.noise(7.0, 2.0), tuple(c*0.95 for c in base), tuple(min(1.0, c*1.02) for c in base))
	shade = n.math("ADD", n.math("MULTIPLY", weave, 0.06), n.math("MULTIPLY", n.math("SUBTRACT", slub, 0.5), 0.1))
	s.colour = n.mixc(shade, tint, tuple(c*0.8 for c in base))
	s.rough = 0.88
	s.height = n.math("ADD", n.math("MULTIPLY", n.math("SUBTRACT", 1.0, weave), 0.00008), n.math("MULTIPLY", slub, 0.00005))
	return s

def marble(name, hex_colour, vein_hex, rough=0.1):
	"""Polished marble: soft clouds, long main veins and a web of fine ones."""
	s = srm.Surface(name); n = s.n
	base = srm.lin(hex_colour); vein = srm.lin(vein_hex)
	main = n.math("SUBTRACT", 1.0, n.smooth(n.math("ABSOLUTE", n.math("SUBTRACT", n.noise(2.6, 8.0, (1, 1.7, 1)), 0.5)), 0.0, 0.03))
	web = n.math("SUBTRACT", 1.0, n.smooth(n.math("ABSOLUTE", n.math("SUBTRACT", n.noise(8.0, 6.0), 0.5)), 0.0, 0.012))
	tint = n.mixc(n.noise(3.5, 4.0), tuple(c*0.93 for c in base), tuple(min(1.0, c*1.03) for c in base))
	s.colour = n.mixc(n.math("ADD", n.math("MULTIPLY", main, 0.7), n.math("MULTIPLY", web, 0.28), clamp=True), tint, vein)
	s.rough = n.math("ADD", rough, n.math("MULTIPLY", main, 0.06))
	return s

def glass(name, hex_colour, rough=0.06):
	s = srm.Surface(name); n = s.n
	base = srm.lin(hex_colour)
	s.colour = n.mixc(n.noise(10.0, 2.0), tuple(c*0.88 for c in base), tuple(min(1.0, c*1.12) for c in base))
	s.rough = rough
	return s

def label(name, paper_hex, ink_hex):
	"""Bottle label: paper with lines of print."""
	s = srm.Surface(name); n = s.n
	paper = srm.lin(paper_hex); ink = srm.lin(ink_hex)
	text = n.math("MULTIPLY", n.lines(n.axis("y"), 0.008, 0.0012), n.smooth(n.noise(120.0, 2.0, (1, 8, 1)), 0.42, 0.5))
	band = n.lines(n.axis("y"), 0.05, 0.004)
	s.colour = n.mixc(n.math("ADD", n.math("MULTIPLY", text, 0.75), n.math("MULTIPLY", band, 0.9), clamp=True), paper, ink)
	s.rough = 0.7
	return s

# ---------------------------------------------------------------- parts

def cone(name, centre, r_bottom, r_top, depth, material, segments=16, bevel=0.0):
	"""Tapered round part standing along Godot Y."""
	bm = bmesh.new()
	bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=r_bottom, radius2=r_top, depth=depth)
	for v in bm.verts: v.co = v.co+G(*centre)
	return srm.finish(srm.obj_from_bmesh(name, bm, material), bevel, 2)

def lathe(name, base, profile, material, segments=20):
	"""Surface of revolution about Godot Y: profile [(radius, height)] from the bottom
	(closed by a flat cap) to the top (closed when its radius is above zero)."""
	bm = bmesh.new()
	rings = []
	for r, h in profile:
		rings.append([bm.verts.new(G(base[0]+math.cos(math.tau*i/segments)*r, base[1]+h, base[2]+math.sin(math.tau*i/segments)*r)) for i in range(segments)])
	for k in range(len(rings)-1):
		for i in range(segments):
			j = (i+1) % segments
			bm.faces.new((rings[k][i], rings[k][j], rings[k+1][j], rings[k+1][i]))
	bottom = bm.verts.new(G(base[0], base[1]+profile[0][1], base[2]))
	for i in range(segments): bm.faces.new((rings[0][(i+1) % segments], rings[0][i], bottom))
	top = bm.verts.new(G(base[0], base[1]+profile[-1][1], base[2]))
	for i in range(segments): bm.faces.new((rings[-1][i], rings[-1][(i+1) % segments], top))
	bm.normal_update()
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	return srm.finish(srm.obj_from_bmesh(name, bm, material))

def tilted_box(name, centre, size, material, tilt, pivot, bevel=0.01, segments=3):
	"""Box turned about the Godot X axis by tilt around pivot (the top towards +Z)."""
	o = box(name, centre, size, material, bevel=bevel, segments=segments)
	turn = G(*pivot)
	o.data.transform(Matrix.Translation(-turn))
	o.data.transform(Matrix.Rotation(tilt, 4, "X"))
	o.data.transform(Matrix.Translation(turn))
	return o

def bent_box(name, centre, size, material, radius, bevel=0.006, segments=3, cuts=10):
	"""Box bent about a vertical axis: the middle at centre, the ends towards -Z (a chair
	back curving round the sitter)."""
	bm = bmesh.new()
	bmesh.ops.create_cube(bm, size=1.0)
	s = srm.GS(*size)
	for v in bm.verts: v.co = Vector((v.co.x*s.x, v.co.y*s.y, v.co.z*s.z))
	for k in range(1, cuts):
		x = -size[0]/2+size[0]*k/cuts
		bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=(x, 0, 0), plane_no=(1, 0, 0))
	for v in bm.verts:
		bend = radius-math.sqrt(max(radius*radius-v.co.x*v.co.x, 0.0))
		v.co = Vector((v.co.x, v.co.y+bend, v.co.z))+G(*centre)
	bm.normal_update()
	return srm.finish(srm.obj_from_bmesh(name, bm, material), bevel, segments)

def ring(name, centre, major, minor, material, segments=32, minor_segments=8):
	"""Horizontal torus (a footrest ring)."""
	bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=segments, minor_segments=minor_segments, location=G(*centre))
	o = bpy.context.active_object
	o.name = name; o["mat"] = material
	return srm.finish(o)

def cloth(name, top_y, width, depth, drop, material, corner=0.04, step=0.025, grid=0.12):
	"""Tablecloth over a rectangular top: flat on top, a rolled edge and a skirt that
	flares slightly and hangs in soft folds, deeper at the corners."""
	hx, hz, rc = width/2, depth/2, corner
	path = []  # (x, z, outward normal x, z, corner weight, arc length)
	def add(x, z, nx, nz, w):
		if path:
			px, pz = path[-1][0], path[-1][1]
			length = path[-1][5]+math.hypot(x-px, z-pz)
		else:
			length = 0.0
		path.append((x, z, nx, nz, w, length))
	def straight(x0, z0, x1, z1, nx, nz):
		count = max(1, int(math.hypot(x1-x0, z1-z0)/step))
		for i in range(count):
			t = i/count
			add(x0+(x1-x0)*t, z0+(z1-z0)*t, nx, nz, 0.0)
	def arc(cx, cz, a0):
		for i in range(8):
			a = a0+math.pi/2*i/8
			add(cx+math.cos(a)*rc, cz+math.sin(a)*rc, math.cos(a), math.sin(a), 1.0)
	straight(hx, -(hz-rc), hx, hz-rc, 1, 0); arc(hx-rc, hz-rc, 0.0)
	straight(hx-rc, hz, -(hx-rc), hz, 0, 1); arc(-(hx-rc), hz-rc, math.pi/2)
	straight(-hx, hz-rc, -hx, -(hz-rc), -1, 0); arc(-(hx-rc), -(hz-rc), math.pi)
	straight(-(hx-rc), -hz, hx-rc, -hz, 0, -1); arc(hx-rc, -(hz-rc), math.pi*1.5)
	total = path[-1][5]+math.hypot(path[0][0]-path[-1][0], path[0][1]-path[-1][1])
	# Corner weight fades over 0.12 m on either side of an arc (folds gather there).
	arcs = [p[5] for p in path if p[4] > 0.5]
	def near_corner(s):
		d = min(min(abs(s-a), total-abs(s-a)) for a in arcs)
		return max(0.0, 1.0-d/0.12)
	# (share of the drop, outward flare): flat top edge, rolled edge, then the skirt.
	levels = [(0.0, 0.0), (0.015, 0.003), (0.05, 0.006), (0.25, 0.012), (0.5, 0.02), (0.75, 0.028), (1.0, 0.034)]
	bm = bmesh.new()
	rings = []
	for k, (f, flare) in enumerate(levels):
		y = top_y-drop*f
		row = []
		for x, z, nx, nz, w, s in path:
			wc = near_corner(s)
			fold = (0.003+0.018*wc)*math.sin(math.tau*s/0.14)*min(1.0, f*1.6) if k >= 3 else 0.0
			out = flare*(1.0+1.6*wc)+fold if k >= 1 else 0.0
			row.append(bm.verts.new(G(x+nx*out, y, z+nz*out)))
		rings.append(row)
	count = len(path)
	for k in range(len(rings)-1):
		for i in range(count):
			j = (i+1) % count
			bm.faces.new((rings[k][i], rings[k][j], rings[k+1][j], rings[k+1][i]))
	centre = bm.verts.new(G(0, top_y, 0))
	for i in range(count): bm.faces.new((rings[0][i], rings[0][(i+1) % count], centre))
	bm.normal_update()
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	top_face = next(f for f in bm.faces if centre in f.verts)
	if top_face.normal.z < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
	o = srm.finish(srm.obj_from_bmesh(name, bm, material), grid=grid)
	# A thickness inwards: the inside of the skirt is seen from a chair (back faces are culled).
	solid = o.modifiers.new("solid", "SOLIDIFY")
	solid.thickness = 0.003; solid.offset = -1.0; solid.use_even_offset = True; solid.use_rim = True
	return o

# ---------------------------------------------------------------- restaurant

def bistro_surfaces():
	return {
		"wood_x": wood("wood_x", BAR_WOOD, "x"), "wood_y": wood("wood_y", BAR_WOOD, "y"), "wood_z": wood("wood_z", BAR_WOOD, "z"),
		"leather": leather("leather", OXBLOOD, cells=260.0),
		"glide": srm.plain("glide", "111315", rough=0.6),
	}

def build_bistro_chair():
	# Front legs, tapered; back legs run on up as the back posts, leaning back.
	for side in (-1, 1):
		cone("leg_front%d" % side, (side*0.18, 0.215, -0.17), 0.016, 0.021, 0.43, "wood_y", segments=14)
		tube("post%d" % side, [(side*0.18, 0.0, 0.18), (side*0.18, 0.43, 0.19), (side*0.175, 0.62, 0.22), (side*0.17, 0.955, 0.262)], 0.019, "wood_y", segments=10)
		for z in (-0.17, 0.18):
			cylinder("glide%d%d" % (side, int(z*100)), (side*0.18, 0.004, z), 0.017, 0.008, "glide", axis="y", segments=12)
		tube("stretcher%d" % side, [(side*0.18, 0.15, -0.17), (side*0.18, 0.15, 0.185)], 0.009, "wood_z", segments=8)
	tube("stretcher_mid", [(-0.18, 0.17, 0.0), (0.18, 0.17, 0.0)], 0.009, "wood_x", segments=8)
	# Seat frame (apron), board and the upholstered seat.
	box("apron_front", (0, 0.4, -0.17), (0.34, 0.05, 0.022), "wood_x", bevel=0.004)
	box("apron_back", (0, 0.4, 0.185), (0.34, 0.05, 0.022), "wood_x", bevel=0.004)
	for side in (-1, 1): box("apron_side%d" % side, (side*0.18, 0.4, 0.005), (0.022, 0.05, 0.33), "wood_z", bevel=0.004)
	box("seat_board", (0, 0.429, 0.005), (0.42, 0.012, 0.41), "wood_x", bevel=0.003)
	box("seat", (0, 0.458, 0.005), (0.44, 0.052, 0.43), "leather", bevel=0.02, segments=4)
	# Curved back rails between the posts (the middle bows back, the ends meet the posts).
	bent_box("rail_top", (0, 0.9, 0.288), (0.38, 0.085, 0.024), "wood_x", 0.55)
	bent_box("rail_mid", (0, 0.7, 0.26), (0.36, 0.05, 0.02), "wood_x", 0.55)

def stool_surfaces():
	return {
		"iron": srm.painted("iron", "1d1f21", rough=0.5, wear=0.12, wear_hex="5a5f63", speckle=0.05),
		"chrome": srm.brushed("chrome", "d4d8dc", rough=0.1, plane="y"),
		"leather": leather("leather", OXBLOOD, cells=260.0),
	}

def build_bar_stool():
	lathe("base", (0, 0, 0), [(0.2, 0.0), (0.2, 0.008), (0.195, 0.018), (0.17, 0.026), (0.06, 0.034), (0.045, 0.04)], "iron", segments=36)
	cylinder("column", (0, 0.38, 0), 0.028, 0.68, "chrome", axis="y", segments=20)
	ring("footrest", (0, 0.3, 0), 0.165, 0.011, "chrome", segments=40, minor_segments=8)
	for i in range(3):
		a = math.tau*i/3
		tube("spoke%d" % i, [(math.cos(a)*0.026, 0.3, math.sin(a)*0.026), (math.cos(a)*0.158, 0.3, math.sin(a)*0.158)], 0.007, "chrome", segments=8)
	cylinder("swivel", (0, 0.73, 0), 0.11, 0.02, "iron", axis="y", segments=28, bevel=0.003)
	lathe("seat", (0, 0.74, 0), [(0.17, 0.0), (0.19, 0.012), (0.195, 0.035), (0.19, 0.058), (0.17, 0.068), (0.1, 0.074), (0.02, 0.075)], "leather", segments=36)
	ring("piping", (0, 0.776, 0), 0.1955, 0.004, "leather", segments=48, minor_segments=6)

def table_surfaces():
	return {
		"iron": srm.painted("iron", "1d1f21", rough=0.5, wear=0.12, wear_hex="5a5f63", speckle=0.05),
		"pad": srm.plain("pad", "111315", rough=0.7),
		"wood_x": wood("wood_x", BAR_WOOD, "x"),
		"linen": linen("linen", LINEN),
	}

def build_table():
	# Cast-iron cross base on pads, turned column, board under the cloth.
	box("foot_x", (0, 0.022, 0), (0.48, 0.034, 0.055), "iron", bevel=0.01, segments=3)
	box("foot_z", (0, 0.022, 0), (0.055, 0.034, 0.48), "iron", bevel=0.01, segments=3)
	for x, z in ((0.22, 0), (-0.22, 0), (0, 0.22), (0, -0.22)):
		cylinder("pad%d%d" % (int(x*100), int(z*100)), (x, 0.004, z), 0.022, 0.008, "pad", axis="y", segments=12)
	lathe("column", (0, 0.038, 0), [(0.06, 0.0), (0.05, 0.03), (0.032, 0.06), (0.028, 0.5), (0.034, 0.56), (0.03, 0.62), (0.05, 0.66), (0.055, 0.68)], "iron", segments=24)
	box("board", (0, 0.738, 0), (0.94, 0.026, 0.74), "wood_x", bevel=0.004)
	cloth("cloth", 0.77, 1.0, 0.8, 0.27, "linen")

BOTTLES = {
	"wine": [(0.034, 0.0), (0.036, 0.004), (0.037, 0.19), (0.033, 0.215), (0.02, 0.24), (0.0145, 0.255), (0.0145, 0.3), (0.016, 0.302), (0.016, 0.31), (0.012, 0.312)],
	"burgundy": [(0.037, 0.0), (0.039, 0.004), (0.039, 0.15), (0.033, 0.19), (0.022, 0.225), (0.015, 0.25), (0.0145, 0.295), (0.016, 0.3), (0.016, 0.308), (0.012, 0.31)],
	"spirit": [(0.04, 0.0), (0.042, 0.005), (0.042, 0.17), (0.038, 0.19), (0.02, 0.205), (0.016, 0.215), (0.016, 0.25), (0.018, 0.252), (0.018, 0.265), (0.012, 0.267)],
	"liqueur": [(0.045, 0.0), (0.047, 0.005), (0.047, 0.12), (0.04, 0.15), (0.018, 0.17), (0.014, 0.18), (0.014, 0.215), (0.016, 0.218), (0.016, 0.226), (0.011, 0.228)],
}
# (shape, glass, label, foil) for the 2 x 9 places, left to right, lower shelf first.
SHELF = [
	("wine", "glass_green", "label_cream", "foil_red"), ("burgundy", "glass_brown", "label_cream", "foil_gold"), ("spirit", "glass_clear", "label_dark", "foil_gold"),
	("wine", "glass_dark", "label_cream", "foil_red"), ("liqueur", "glass_brown", "label_dark", "foil_gold"), ("wine", "glass_green", "label_dark", "foil_red"),
	("spirit", "glass_brown", "label_cream", "foil_red"), ("burgundy", "glass_green", "label_cream", "foil_gold"), ("wine", "glass_dark", "label_dark", "foil_red"),
	("spirit", "glass_clear", "label_cream", "foil_gold"), ("wine", "glass_brown", "label_cream", "foil_red"), ("liqueur", "glass_green", "label_dark", "foil_gold"),
	("burgundy", "glass_dark", "label_cream", "foil_red"), ("spirit", "glass_brown", "label_dark", "foil_gold"), ("wine", "glass_green", "label_cream", "foil_red"),
	("liqueur", "glass_clear", "label_dark", "foil_gold"), ("wine", "glass_dark", "label_cream", "foil_red"), ("spirit", "glass_green", "label_cream", "foil_gold"),
]

def bottle_surfaces():
	return {
		"glass_green": glass("glass_green", "1d4a2c"), "glass_brown": glass("glass_brown", "4b2a10"),
		"glass_dark": glass("glass_dark", "1a2420"), "glass_clear": glass("glass_clear", "a9bcb6", rough=0.04),
		"label_cream": label("label_cream", "efe6cf", "3a2a1c"), "label_dark": label("label_dark", "1f1d1b", "c9a45c"),
		"foil_red": srm.plain("foil_red", "6e1b1f", rough=0.35, metal=0.6), "foil_gold": srm.plain("foil_gold", "b08d3c", rough=0.3, metal=0.8),
	}

def build_bottles():
	for index, (shape, glass_kind, label_kind, foil) in enumerate(SHELF):
		row, place = divmod(index, 9)
		x, y = -1.0+place*0.25, row*0.45
		profile = BOTTLES[shape]
		lathe("bottle%d" % index, (x, y, 0), profile, glass_kind, segments=16)
		body = max(r for r, h in profile)
		shoulder = next(h for r, h in profile if h > 0.05 and r < body-0.002)
		cylinder("label%d" % index, (x, y+shoulder*0.48, 0), body+0.0008, shoulder*0.5, label_kind, axis="y", segments=16)
		neck = profile[-3][0]
		cylinder("foil%d" % index, (x, y+profile[-1][1]-0.019, 0), neck+0.0012, 0.04, foil, axis="y", segments=12)

# ---------------------------------------------------------------- airport

def seats_surfaces():
	return {
		"steel": srm.painted("steel", STEEL, rough=0.45, wear=0.1, wear_hex="9aa4aa", speckle=0.04),
		"alu": srm.brushed("alu", "b8bfc4", rough=0.24, plane="x"),
		"leather": leather("leather", SEAT_BLUE, rough=0.38, cells=240.0, crease=0.25),
		"pad": srm.plain("pad", "15171a", rough=0.75),
	}

def build_seats():
	box("beam", (0, 0.35, 0.06), (2.3, 0.07, 0.09), "steel", bevel=0.008)
	for x in (-0.8, 0.8):
		box("post%d" % int(x*10), (x, 0.17, 0.06), (0.07, 0.31, 0.07), "steel", bevel=0.006)
		box("foot%d" % int(x*10), (x, 0.018, 0.06), (0.08, 0.036, 0.56), "steel", bevel=0.008)
		for z in (-0.19, 0.31):
			cylinder("glide%d%d" % (int(x*10), int(z*100)), (x, 0.004, z), 0.024, 0.008, "pad", axis="y", segments=12)
	for i in range(4):
		x = -0.825+0.55*i
		box("bracket%d" % i, (x, 0.392, 0.06), (0.08, 0.03, 0.3), "steel", bevel=0.004)
		box("pan%d" % i, (x, 0.416, -0.01), (0.5, 0.02, 0.48), "alu", bevel=0.006)
		box("seat%d" % i, (x, 0.452, -0.02), (0.48, 0.055, 0.45), "leather", bevel=0.022, segments=4)
		box("stem%d" % i, (x, 0.47, 0.215), (0.06, 0.13, 0.03), "steel", bevel=0.004)
		tilted_box("back_shell%d" % i, (x, 0.72, 0.245), (0.49, 0.5, 0.018), "alu", 0.12, (x, 0.45, 0.235), bevel=0.006)
		tilted_box("back%d" % i, (x, 0.73, 0.215), (0.46, 0.44, 0.045), "leather", 0.12, (x, 0.45, 0.235), bevel=0.02, segments=4)
	for x in (-1.1, -0.55, 0.0, 0.55, 1.1):
		box("arm_post%d" % int(x*100), (x, 0.52, 0.06), (0.035, 0.3, 0.035), "alu", bevel=0.006)
		box("arm_pad%d" % int(x*100), (x, 0.68, -0.02), (0.05, 0.03, 0.36), "pad", bevel=0.012)

def post_surfaces():
	return {
		"iron": srm.painted("iron", "1d1f21", rough=0.45, wear=0.1, wear_hex="5a5f63", speckle=0.05),
		"chrome": srm.brushed("chrome", "d4d8dc", rough=0.1, plane="y"),
	}

def build_queue_post():
	lathe("base", (0, 0, 0), [(0.16, 0.0), (0.16, 0.01), (0.15, 0.022), (0.05, 0.03), (0.03, 0.035)], "iron", segments=32)
	cylinder("post", (0, 0.475, 0), 0.025, 0.88, "chrome", axis="y", segments=18)
	cylinder("head", (0, 0.95, 0), 0.036, 0.07, "iron", axis="y", segments=20, bevel=0.004)
	lathe("cap", (0, 0.985, 0), [(0.036, 0.0), (0.03, 0.012), (0.015, 0.02), (0.003, 0.022)], "chrome", segments=20)
	box("clip", (0.038, 0.93, 0), (0.012, 0.05, 0.026), "iron", bevel=0.003)

def shell_case_surfaces():
	return {
		"shell": srm.painted("shell", CASE_RED, rough=0.28, wear=0.12, wear_hex="b06a72", speckle=0.03),
		"zip": srm.plain("zip", "1a1c1e", rough=0.6),
		"wheel": srm.plain("wheel", "111315", rough=0.55),
	}

def build_shell_case():
	# Spinner case lying on its side: wheels at +X, the pull handle at -X.
	box("shell", (0, 0, 0), (0.6, 0.44, 0.26), "shell", bevel=0.04, segments=4)
	box("zip", (0, 0, 0), (0.606, 0.446, 0.014), "zip", bevel=0.042, segments=4)
	for k in range(-3, 4):
		for z in (-0.131, 0.131):
			box("rib%d%d" % (k, int(z*1000)), (0, k*0.055, z), (0.48, 0.012, 0.006), "shell", bevel=0.003, segments=2)
	for y in (-0.17, 0.17):
		for z in (-0.09, 0.09):
			box("housing%d%d" % (int(y*100), int(z*100)), (0.315, y, z), (0.04, 0.05, 0.05), "zip", bevel=0.008)
			cylinder("wheel%d%d" % (int(y*100), int(z*100)), (0.345, y, z), 0.022, 0.018, "wheel", axis="z", segments=16, bevel=0.003)
	box("handle_box", (-0.302, 0, 0), (0.016, 0.24, 0.1), "zip", bevel=0.005)
	box("handle", (-0.318, 0, 0), (0.025, 0.2, 0.03), "zip", bevel=0.01)
	box("carry", (0, 0.232, 0), (0.16, 0.02, 0.03), "zip", bevel=0.008)

# ---------------------------------------------------------------- hotel

def sofa_surfaces():
	return {
		"leather": leather("leather", SOFA, rough=0.4, cells=200.0),
		"tufted": leather("tufted", SOFA, rough=0.4, cells=200.0, tufted=True),
		"wood_x": wood("wood_x", WALNUT, "x"), "wood_y": wood("wood_y", WALNUT, "y"),
	}

def build_sofa():
	for x in (-0.95, 0.95):
		for z in (-0.36, 0.36):
			cone("foot%d%d" % (int(x*10), int(z*100)), (x, 0.04, z), 0.018, 0.026, 0.08, "wood_y", segments=12)
	box("plinth", (0, 0.11, 0), (2.06, 0.06, 0.86), "wood_x", bevel=0.006)
	box("base", (0, 0.26, -0.01), (1.8, 0.24, 0.82), "leather", bevel=0.03)
	for x in (-0.45, 0.45):
		box("cushion%d" % int(x*10), (x, 0.445, -0.06), (0.88, 0.13, 0.68), "leather", bevel=0.045, segments=4)
		tilted_box("back_cushion%d" % int(x*10), (x, 0.66, 0.22), (0.88, 0.42, 0.14), "tufted", 0.12, (x, 0.45, 0.22), bevel=0.045, segments=4)
	box("back", (0, 0.58, 0.36), (2.06, 0.6, 0.18), "leather", bevel=0.03)
	for side in (-1, 1):
		box("arm%d" % side, (side*0.97, 0.43, 0.0), (0.16, 0.42, 0.86), "leather", bevel=0.03)
		cylinder("roll%d" % side, (side*0.985, 0.62, -0.01), 0.075, 0.84, "leather", axis="z", segments=24, bevel=0.01)

def coffee_surfaces():
	return {
		"wood_x": wood("wood_x", WALNUT, "x"), "wood_y": wood("wood_y", WALNUT, "y"), "wood_z": wood("wood_z", WALNUT, "z"),
		"marble": marble("marble", MARBLE, "9a948a"),
		"brass": srm.brushed("brass", BRASS, rough=0.3, plane="y"),
	}

def build_coffee_table():
	# 0.6 m (X) x 1.0 m (Z): oriented as the table in the hotel, top surface at 0.47 m.
	for x in (-0.26, 0.26):
		for z in (-0.46, 0.46):
			box("leg%d%d" % (int(x*100), int(z*100)), (x, 0.235, z), (0.045, 0.41, 0.045), "wood_y", bevel=0.004)
			box("ferrule%d%d" % (int(x*100), int(z*100)), (x, 0.015, z), (0.05, 0.03, 0.05), "brass", bevel=0.003)
	for x in (-0.26, 0.26): box("apron_long%d" % int(x*100), (x, 0.415, 0), (0.03, 0.05, 0.88), "wood_z", bevel=0.003)
	for z in (-0.46, 0.46): box("apron_short%d" % int(z*100), (0, 0.415, z), (0.5, 0.05, 0.03), "wood_x", bevel=0.003)
	box("shelf", (0, 0.12, 0), (0.5, 0.02, 0.9), "wood_z", bevel=0.003)
	box("top", (0, 0.455, 0), (0.64, 0.03, 1.04), "marble", bevel=0.006, segments=3)

def leather_case_surfaces():
	return {
		"leather": leather("leather", CASE_BLUE, rough=0.45, cells=260.0),
		"trim": leather("trim", "1f3442", rough=0.5, cells=260.0, wear=0.25),
		"strap": leather("strap", "8a5a32", rough=0.5, cells=300.0, wear=0.25),
		"brass": srm.brushed("brass", BRASS, rough=0.3, plane="x"),
	}

def build_leather_case():
	# 0.55 x 0.46 x 0.24 m, handle on top (+Y), lock and buckles at the front (-Z).
	box("body", (0, 0, 0), (0.55, 0.46, 0.24), "leather", bevel=0.025)
	box("piping", (0, 0, 0), (0.556, 0.466, 0.012), "trim", bevel=0.026)
	for x in (-0.245, 0.245):
		for y in (-0.205, 0.205):
			box("corner%d%d" % (int(x*1000), int(y*1000)), (x, y, 0), (0.07, 0.07, 0.246), "trim", bevel=0.02)
	for x in (-0.15, 0.15):
		box("strap%d" % int(x*100), (x, 0, 0), (0.035, 0.468, 0.246), "strap", bevel=0.01)
		box("buckle%d" % int(x*100), (x, 0.12, -0.125), (0.042, 0.035, 0.006), "brass", bevel=0.002)
	# Handle folded down towards the front (the hotel trolley stacks a second case on it).
	tube("handle", [(-0.07, 0.236, 0.0), (-0.07, 0.248, -0.035), (0.07, 0.248, -0.035), (0.07, 0.236, 0.0)], 0.009, "strap", segments=8)
	for x in (-0.07, 0.07): box("mount%d" % int(x*100), (x, 0.236, 0), (0.03, 0.012, 0.03), "brass", bevel=0.003)
	box("lock", (0, 0.12, -0.123), (0.05, 0.03, 0.006), "brass", bevel=0.002)

# ---------------------------------------------------------------- preview

def preview(o, name, folder):
	"""Render of the whole piece from the front and a little above (srm.preview crops tall pieces)."""
	scene = bpy.context.scene
	cam_data = bpy.data.cameras.new("cam"); cam = bpy.data.objects.new("cam", cam_data)
	scene.collection.objects.link(cam); scene.camera = cam
	corners = [o.matrix_world @ Vector(c) for c in o.bound_box]
	centre = sum(corners, Vector())/8
	radius = max((c-centre).length for c in corners)
	cam_data.lens = 50
	direction = Vector((0.45, -1.0, 0.42)).normalized()
	cam.location = centre+direction*radius*3.0
	cam.rotation_euler = (centre-cam.location).to_track_quat("-Z", "Y").to_euler()
	for label, offset, energy, size in (("key", (2.5, -3.0, 3.5), 260, 2.0), ("fill", (-3.0, -2.0, 1.5), 90, 3.0), ("rim", (0.0, 3.0, 3.0), 160, 2.0)):
		light_data = bpy.data.lights.new(label, "AREA"); light_data.energy = energy; light_data.size = size
		light = bpy.data.objects.new(label, light_data); light.location = centre+Vector(offset)
		light.rotation_euler = (centre-light.location).to_track_quat("-Z", "Y").to_euler()
		scene.collection.objects.link(light)
	scene.world.color = (0.05, 0.055, 0.06)
	scene.render.resolution_x = 960; scene.render.resolution_y = 720
	scene.cycles.samples = 64; scene.cycles.use_denoising = True
	scene.render.filepath = os.path.join(folder, name+".png")
	bpy.ops.render.render(write_still=True)
	bpy.data.objects.remove(cam, do_unlink=True)
	for light in [x for x in bpy.data.objects if x.type == "LIGHT"]: bpy.data.objects.remove(light, do_unlink=True)

# ---------------------------------------------------------------- assets

def weight(materials=None, base=1.0):
	materials = materials or {}
	def fn(normal, material, centre):
		return materials.get(material.split(".")[0], base)
	return fn

ASSETS = {
	"bistro_chair": {"turn": True, "size": 1024, "build": build_bistro_chair, "surfaces": bistro_surfaces, "weight": weight({"glide": 0.25})},
	"bar_stool": {"size": 512, "build": build_bar_stool, "surfaces": stool_surfaces, "weight": weight()},
	"restaurant_table": {"size": 1024, "build": build_table, "surfaces": table_surfaces, "weight": weight({"pad": 0.2, "wood_x": 0.25})},
	"bar_bottles": {"size": 1024, "build": build_bottles, "surfaces": bottle_surfaces, "weight": weight({"foil_red": 0.6, "foil_gold": 0.6})},
	"airport_seats": {"turn": True, "size": 1024, "build": build_seats, "surfaces": seats_surfaces, "weight": weight({"pad": 0.5})},
	"queue_post": {"size": 512, "build": build_queue_post, "surfaces": post_surfaces, "weight": weight()},
	"suitcase_shell": {"size": 512, "build": build_shell_case, "surfaces": shell_case_surfaces, "weight": weight({"wheel": 0.4})},
	"hotel_sofa": {"turn": True, "size": 1024, "build": build_sofa, "surfaces": sofa_surfaces, "weight": weight({"wood_x": 0.4, "wood_y": 0.4})},
	"coffee_table": {"size": 1024, "build": build_coffee_table, "surfaces": coffee_surfaces, "weight": weight({"brass": 0.5})},
	"suitcase_leather": {"size": 512, "build": build_leather_case, "surfaces": leather_case_surfaces, "weight": weight()},
}
GROUPS = {
	"chair": ["bistro_chair"], "stool": ["bar_stool"], "table": ["restaurant_table"], "bottles": ["bar_bottles"],
	"seats": ["airport_seats"], "post": ["queue_post"], "shell": ["suitcase_shell"],
	"sofa": ["hotel_sofa"], "coffee": ["coffee_table"], "case": ["suitcase_leather"],
}
ONLY = (srm.arg("--only") or ",".join(GROUPS)).split(",")

GLTF_IMPORT = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[params]

nodes/root_type=""
nodes/root_name=""
nodes/root_script=null
mesh_library/use_node_names_as_mesh_names=false
array_mesh/deduplicate_surfaces=true
nodes/apply_root_scale=true
nodes/root_scale=1.0
nodes/import_as_skeleton_bones=false
nodes/use_name_suffixes=true
nodes/use_node_type_suffixes=true
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking=2
meshes/lightmap_texel_size=0.2
meshes/force_disable_compression=false
skins/use_named_skins=true
animation/import=true
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
animation/import_rest_as_RESET=false
import_script/path=""
materials/extract=0
materials/extract_format=0
materials/extract_path=""
_subresources={}
gltf/naming_version=2
gltf/embedded_image_handling=1
gltf/texture_map_mode=1
"""

def main():
	report = {}
	os.makedirs(srm.WORK, exist_ok=True)
	for group in ONLY:
		for name in GROUPS[group]:
			spec = ASSETS[name]
			started = time.time()
			srm.reset()
			surfaces = {key: surface.done() for key, surface in spec["surfaces"]().items()}
			spec["build"]()
			materials = list(surfaces.keys())
			o = srm.combine(name, materials)
			for key in materials: o.data.materials.append(surfaces[key].material)
			uv = srm.unwrap(o, spec["size"], spec["weight"])
			print("UV", name, uv)
			if uv["overlap_texels"] > 0 or uv["outside_points"] > 0:
				raise SystemExit("UV islands of %s overlap or leave the 0-1 square: %s" % (name, uv))
			baked = srm.bake_all(o, list(surfaces.values()), spec["size"])
			paths = srm.compose(name, baked, srm.WORK)
			srm.export(o, name, paths)
			# Lightmap UV2 from Godot's importer (the sets of 04 take baked light).
			target = os.path.join(srm.OUT, name+".gltf.import")
			if not os.path.exists(target):
				with open(target, "w", encoding="utf-8", newline="\n") as handle: handle.write(GLTF_IMPORT)
			tris = sum(len(p.vertices)-2 for p in o.data.polygons)
			box_min = [min(v.co[i] for v in o.data.vertices) for i in range(3)]
			box_max = [max(v.co[i] for v in o.data.vertices) for i in range(3)]
			# Godot AABB of the model (Blender x, -z, y).
			report[name] = {"triangles": tris, "uv": uv, "texture": spec["size"], "seconds": round(time.time()-started, 1),
				"aabb_min": [round(box_min[0], 3), round(box_min[2], 3), round(-box_max[1], 3)],
				"aabb_max": [round(box_max[0], 3), round(box_max[2], 3), round(-box_min[1], 3)]}
			print("ASSET", name, report[name])
			if srm.PREVIEW:
				os.makedirs(srm.PREVIEW, exist_ok=True)
				# The preview camera looks at Godot +Z: seats facing -Z are turned to show their front.
				if spec.get("turn"):
					o.rotation_euler.z = math.pi
					bpy.context.view_layer.update()
				preview(o, name, srm.PREVIEW)
	path = os.path.join(srm.OUT, "conversation_models.json")
	known = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
	known.update(report)
	with open(path, "w", encoding="utf-8", newline="\n") as handle: json.dump(known, handle, indent=1, sort_keys=True)
	print("CONVERSATION MODELS", json.dumps({k: v["triangles"] for k, v in report.items()}))

if __name__ == "__main__":
	main()
