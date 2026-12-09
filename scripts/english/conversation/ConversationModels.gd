extends RefCounted

# Baked furniture of 04 (tools/blender/conversation_models.py -> assets/models/conversation/):
# hotel sofa, coffee table and leather suitcases, airport beam seating, queue posts and
# the hard-shell suitcase on the belt, restaurant bistro chairs, bar stools, the pedestal
# table under its cloth and the bottles behind the bar. Mid-poly meshes with one baked
# texture set each, in the final colours of ConversationSets.gd (nothing is tinted).
# ConversationSets keeps every collider of the procedural set, hides the mesh of a solid
# a model covers and skips the decorative boxes. The glTF scenes load only when a set is
# built (start of the game stays as short). Without the files, or with
# --procedural-furniture (A/B comparisons, same switch as OfficeModels.gd), the boxes return.
const FOLDER := "res://assets/models/conversation/"

static func procedural() -> bool:
	var args := OS.get_cmdline_user_args()
	return "--procedural-furniture" in args or "--procedural-office" in args

static func available(model: String) -> bool:
	return not procedural() and ResourceLoader.exists(FOLDER+model+".gltf")

# The model with its origin at at (floor below the piece, see the Blender script), turned
# by yaw about Y; scale fits one model to boxes of other sizes (suitcases).
static func place(parent: Node3D, model: String, at: Vector3, yaw := 0.0, scale := Vector3.ONE) -> Node3D:
	var node: Node3D = load(FOLDER+model+".gltf").instantiate()
	node.name = "Model_"+model
	# Godot renames clashing siblings (@Node3D@n): tests find the models by meta.
	node.set_meta("conversation_model",model)
	parent.add_child(node)
	node.position = at
	node.rotation.y = yaw
	node.scale = scale
	# Normal map on the PC only (not in the glTF, not in the APK).
	preload("res://scripts/world/ModelNormals.gd").apply(node,FOLDER+model+"_normal.png")
	return node

# Hides the box of a solid surface (ConversationSets.surface(..., true)) and keeps its collider.
static func cover(mesh: MeshInstance3D) -> MeshInstance3D:
	mesh.visible = false
	mesh.set_meta("covered_by_model",true)
	return mesh
