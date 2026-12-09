extends Node3D

# A character of the conversation room (04).
# Model: a skinned person per character (tools/blender/characters.py ->
# assets/models/characters/<id>.gltf): MakeHuman CC0 body, clothes and hair
# assembled by MPFB, one baked texture atlas whose UV islands never share
# texels, 34 bones. Loaded when its environment is first built (not at start).
# Animation is code only (no clips), driven on the bones: breathing and a slow
# weight shift, the head and the eyes turning towards the player within limits,
# blinking, the jaw while it speaks, a nod after a correct answer and a slight
# head tilt after a wrong one (neutral in the examination).
# Without the model (or with the user argument --procedural-characters) the
# procedural figure of 2.4.0 is built: boxes and spheres, same animations.

const Geo = preload("res://scripts/world/Geometry.gd")
const FOLDER := "res://assets/models/characters/"
# outfit: [jacket, shirt, accent (tie/scarf), hair, skin, extra]
const OUTFITS := {
	"reception": [Color("1f3a5a"),Color("e8edf0"),Color("b8873a"),Color("5a3a26"),Color("e2b597"),"badge"],
	"manager": [Color("2b2f36"),Color("dfe6ea"),Color("7a2234"),Color("2e241d"),Color("c99a7a"),"badge"],
	"checkin": [Color("1d4e6b"),Color("f1f4f6"),Color("d24a3c"),Color("3b2a20"),Color("e8c0a2"),"scarf"],
	"security": [Color("33393f"),Color("cfd8de"),Color("1f2a33"),Color("1d1a18"),Color("b58466"),"vest"],
	"service": [Color("4c5b2f"),Color("eef0e6"),Color("d6a23a"),Color("6b4630"),Color("dcae8c"),"badge"],
	"waiter": [Color("1b1d22"),Color("f3f3f1"),Color("1b1d22"),Color("3a2a22"),Color("d3a183"),"apron"],
	"restaurant_manager": [Color("4a2f3a"),Color("efe9e4"),Color("c9a24a"),Color("23191a"),Color("e6bea1"),"badge"],
}
const HEAD_Y := 1.62
# Share of the head turn taken by each neck bone and the head (sums to 1).
const TURN := {"neck01": 0.25, "neck02": 0.25, "head": 0.5}
const JAW_OPEN := 0.15 # rad at full syllable
const LID_UPPER := deg_to_rad(30.0)
const LID_LOWER := deg_to_rad(-12.0)
var head: Node3D # procedural figure only
var torso: Node3D # procedural figure only
var mouth: MeshInstance3D # procedural figure only
var name_tag: Label3D
var model: Node3D
var skeleton: Skeleton3D
var bones := {} # name -> bone index
var rest := {} # bone index -> local rest rotation
var rest_global := {} # bone index -> global rest basis (skeleton space)
var head_height := HEAD_Y
var speaking := 0.0
var nod_time := -1.0
var tilt_time := -1.0
var look_target := Vector3.ZERO
var has_target := false
var clock := 0.0
var animate := true
var gaze := Vector2.ZERO # smoothed yaw, pitch
var jaw := 0.0
var blink_at := 2.0
var blink_time := -1.0
var rng := RandomNumberGenerator.new()

static func model_path(id: String) -> String:
	return FOLDER+id+".gltf"

static func models_enabled() -> bool:
	return not "--procedural-characters" in OS.get_cmdline_user_args()

func build(character: Dictionary):
	var id := str(character.get("id","x"))
	name = "Npc_"+id
	rng.seed = hash(id)
	blink_at = rng.randf_range(1.0,3.5)
	if models_enabled() and ResourceLoader.exists(model_path(id)): build_model(id,character)
	else: build_procedural(character)

# --- Model ---------------------------------------------------------------

func build_model(id: String, character: Dictionary):
	model = load(model_path(id)).instantiate()
	model.name = "Model"
	add_child(model)
	skeleton = model.find_children("*","Skeleton3D",true,false)[0]
	for index in skeleton.get_bone_count():
		bones[skeleton.get_bone_name(index)] = index
		rest[index] = skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
		rest_global[index] = skeleton.get_bone_global_rest(index).basis.orthonormalized()
	if bones.has("head"):
		head_height = (skeleton.transform*skeleton.get_bone_global_rest(bones.head).origin).y+0.08
	# Normal map on the PC only (not in the glTF, not in the APK).
	preload("res://scripts/world/ModelNormals.gd").apply(model,model_path(id).get_basename()+"_normal.png")
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.set_meta("character_model",id)
		for surface in mesh.mesh.get_surface_count():
			var material = mesh.mesh.surface_get_material(surface)
			if not material is BaseMaterial3D: continue
			# Hair, eyebrows and eyelashes: the clip edge is smoothed over the MSAA
			# samples (both PC and PICO render with MSAA) instead of stair steps.
			# Threshold and edge 0.3 keep the thin eyelashes whole (0.5 loses them).
			if material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				material.alpha_scissor_threshold = 0.3
				material.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
				material.alpha_antialiasing_edge = 0.3
	# Name badge on the left chest ("Emma / Reception"), on the Badge empty of
	# the model (outside the clothes, follows the chest bone; +Z points out).
	var anchor: Node3D = model.find_child("Badge",true,false)
	if anchor == null: anchor = model
	var badge := Geo.box(anchor,Vector3(0,0,0.002),Vector3(0.085,0.028,0.004),Color("f2f2ee"))
	badge.name = "Badge"
	name_tag = Geo.text(anchor,str(character.get("name",""))+"\n"+str(character.get("role","")),Vector3(0,0,0.0045),32,0.00036,Color("1c2a36"))
	name_tag.name = "NameTag"

# Rotation given in skeleton space (yaw about +Y, pitch about +X, roll about
# +Z, around the bone's own head) applied on top of the rest pose.
func pose_bone(bone: String, rotation_in_model: Basis):
	if not bones.has(bone): return
	var index: int = bones[bone]
	var g: Basis = rest_global[index]
	var local_delta: Quaternion = (g.inverse()*rotation_in_model*g).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(index,rest[index]*local_delta)

func euler(pitch: float, yaw: float, roll: float) -> Basis:
	return Basis.from_euler(Vector3(pitch,yaw,roll),EULER_ORDER_YXZ)

# --- Procedural figure (no model files) -------------------------------------

func build_procedural(character: Dictionary):
	var look: Array = OUTFITS.get(character.get("outfit",""),OUTFITS.reception)
	var jacket: Color = look[0]; var shirt: Color = look[1]; var accent: Color = look[2]; var hair: Color = look[3]; var skin: Color = look[4]
	torso = Node3D.new(); torso.name = "Torso"; add_child(torso)
	# Hips and legs are hidden by the counter but exist (seen from the side).
	Geo.box(self,Vector3(0,0.5,0),Vector3(0.34,1.0,0.22),jacket.darkened(0.35))
	Geo.box(torso,Vector3(0,1.22,0),Vector3(0.44,0.6,0.24),jacket)
	Geo.box(torso,Vector3(0,1.37,0.115),Vector3(0.14,0.28,0.02),shirt)
	match look[5]:
		"scarf": Geo.box(torso,Vector3(0,1.47,0.12),Vector3(0.2,0.06,0.03),accent)
		"vest": Geo.box(torso,Vector3(0,1.2,0.125),Vector3(0.42,0.38,0.012),Color("d9e24a"))
		"apron": Geo.box(torso,Vector3(0,1.02,0.125),Vector3(0.36,0.5,0.012),Color("e9e6dd"))
		_: Geo.box(torso,Vector3(0,1.36,0.127),Vector3(0.035,0.22,0.012),accent)
	for side in [-1,1]:
		Geo.box(torso,Vector3(side*0.27,1.25,0),Vector3(0.11,0.5,0.13),jacket)
		Geo.box(torso,Vector3(side*0.29,0.98,0.06),Vector3(0.09,0.12,0.2),jacket)
		sphere(torso,Vector3(side*0.29,0.96,0.17),0.05,skin)
	if look[5] == "apron":
		# Waiter's notebook in the right hand.
		Geo.box(torso,Vector3(0.3,0.99,0.23),Vector3(0.08,0.11,0.015),Color("f4f0e2"))
	Geo.cylinder(torso,Vector3(0,1.52,0),0.055,0.08,skin)
	head = Node3D.new(); head.name = "Head"; head.position = Vector3(0,HEAD_Y,0); torso.add_child(head)
	sphere(head,Vector3(0,0.06,0),0.115,skin,Vector3(1,1.15,1))
	sphere(head,Vector3(0,0.12,-0.015),0.122,hair,Vector3(1.02,0.85,1.0))
	Geo.box(head,Vector3(0,0.0,-0.07),Vector3(0.21,0.18,0.08),hair)
	for side in [-1,1]:
		sphere(head,Vector3(side*0.04,0.075,0.1),0.016,Color("f4f4f2"))
		sphere(head,Vector3(side*0.04,0.075,0.112),0.009,Color("2b2a33"))
		Geo.box(head,Vector3(side*0.04,0.105,0.105),Vector3(0.035,0.008,0.01),hair.darkened(0.2))
	Geo.box(head,Vector3(0,0.04,0.118),Vector3(0.018,0.035,0.02),skin.darkened(0.06))
	mouth = Geo.box(head,Vector3(0,-0.005,0.108),Vector3(0.045,0.012,0.012),Color("8a3f3f"))
	# Name badge on the chest ("Emma — Reception").
	var badge := Geo.box(torso,Vector3(0.12,1.37,0.124),Vector3(0.11,0.035,0.008),Color("f2f2ee"))
	badge.name = "Badge"
	name_tag = Geo.text(torso,str(character.get("name",""))+"\n"+str(character.get("role","")),Vector3(0.12,1.37,0.13),32,0.00045,Color("1c2a36"))
	name_tag.name = "NameTag"

func sphere(parent: Node3D, at: Vector3, radius: float, color: Color, stretch := Vector3.ONE) -> MeshInstance3D:
	var key := "npc_sphere:"+str(radius)
	if not Geo.meshes.has(key):
		var mesh := SphereMesh.new(); mesh.radius = radius; mesh.height = radius*2; mesh.radial_segments = 12; mesh.rings = 6
		Geo.meshes[key] = mesh
	var node := MeshInstance3D.new()
	node.mesh = Geo.meshes[key]
	node.material_override = Geo.material(color)
	node.position = at
	node.scale = stretch
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# --- Behaviour (same API for both looks) ------------------------------------

func say(seconds: float):
	speaking = maxf(seconds,0.6)

func stop_speaking():
	speaking = 0.0

# correct: nod; wrong: slight tilt; neutral (examination): nothing.
func react(kind: String):
	if kind == "correct": nod_time = 0.0
	elif kind == "wrong": tilt_time = 0.0

func look_at_point(point: Vector3):
	look_target = point
	has_target = true

func _process(delta: float):
	if not animate or not is_visible_in_tree(): return
	if skeleton == null and head == null: return
	clock += delta
	# Where the player is: yaw and pitch of the target seen from the head.
	var yaw := 0.0
	var pitch := 0.0
	if has_target:
		var local := global_transform.affine_inverse()*look_target-Vector3(0,head_height,0)
		yaw = clampf(atan2(local.x,local.z),-0.6,0.6)
		pitch = clampf(-atan2(local.y,Vector2(local.x,local.z).length()),-0.25,0.3)
	var roll := 0.0
	var nod := 0.0
	if nod_time >= 0.0:
		nod_time += delta
		nod = sin(minf(nod_time/0.7,1.0)*TAU)*0.16
		if nod_time > 0.7: nod_time = -1.0
	if tilt_time >= 0.0:
		tilt_time += delta
		roll = sin(minf(tilt_time/1.1,1.0)*PI)*0.18
		if tilt_time > 1.1: tilt_time = -1.0
	var weight := minf(1.0,delta*6.0)
	gaze = gaze.lerp(Vector2(yaw,pitch),weight)
	if skeleton == null:
		torso.scale = Vector3(1,1.0+sin(clock*1.6)*0.006,1)
		head.rotation = head.rotation.lerp(Vector3(gaze.y+nod,gaze.x,roll),weight)
		if speaking > 0.0:
			speaking -= delta
			mouth.scale.y = 1.0+absf(sin(clock*13.0))*2.4
		else: mouth.scale.y = 1.0
		return
	# Breathing and a slow weight shift.
	var breath := sin(clock*1.6)
	pose_bone("spine02",euler(-breath*0.012,0,0))
	pose_bone("spine05",euler(0,sin(clock*0.31)*0.02,sin(clock*0.37)*0.012))
	# Head: the neck takes half of the turn, the head the rest plus nod and tilt.
	for bone in TURN:
		var share: float = TURN[bone]
		pose_bone(bone,euler(gaze.y*share+(nod if bone == "head" else 0.0),gaze.x*share,roll*share*2.0 if bone == "head" else 0.0))
	# Eyes follow the target beyond the head's limit (and lead the head slightly).
	var eye_target := Vector2(clampf(yaw*1.15-gaze.x,-0.35,0.35)+gaze.x*0.15,clampf(pitch*1.1-gaze.y,-0.2,0.2))
	for side in ["L","R"]: pose_bone("eye."+side,euler(eye_target.y,eye_target.x,0))
	# Blink every 2-5.5 s (0.16 s).
	if blink_time >= 0.0:
		blink_time += delta
		if blink_time > 0.16: blink_time = -1.0; blink_at = clock+rng.randf_range(2.0,5.5)
	elif clock >= blink_at: blink_time = 0.0
	var closed := sin(clampf(blink_time/0.16,0.0,1.0)*PI) if blink_time >= 0.0 else 0.0
	# The upper lids follow the eyes a little when they look down.
	var lid := closed+maxf(0.0,eye_target.y)*0.6
	for side in ["L","R"]:
		pose_bone("orbicularis03."+side,euler(LID_UPPER*minf(lid,1.0),0,0))
		pose_bone("orbicularis04."+side,euler(LID_LOWER*closed,0,0))
	# Jaw: two syllable rhythms while speaking, closed otherwise.
	var open := 0.0
	if speaking > 0.0:
		speaking -= delta
		open = (absf(sin(clock*9.0))*0.7+absf(sin(clock*14.3+1.3))*0.3)*JAW_OPEN
	jaw = lerpf(jaw,open,minf(1.0,delta*18.0))
	pose_bone("jaw",euler(jaw,0,0))
