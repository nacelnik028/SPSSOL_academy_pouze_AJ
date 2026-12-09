extends Resource

# Generated UV2 of the parts built by code (scripts/world/BakedLighting.gd), written with
# the light bake (tools/lightmaps/export_bake_scene.gd → assets/lightmaps/uv2_layouts.res).
# At run time a part only takes its stored charts: unwrapping in GDScript took 1.5 s on
# the PC at every start. A part without stored charts was not baked and stays real time.
@export var keys := {} # part key (BakedLighting.key_of + duplicate suffix) -> layout index
@export var layouts := [] # {surfaces: [PackedVector2Array in de-indexed order], hint: Vector2i}

func add(layout: Dictionary) -> int:
	layouts.append(layout)
	return layouts.size()-1
