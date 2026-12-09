extends SceneTree

# Characters of 04 / Konverzace v angličtině as skinned models
# (tools/blender/characters.py -> assets/models/characters/, ConversationNpc.gd):
# every character of the catalogue has its model with the animated bones, the
# name badge sits on the chest outside the clothes, hair and eyes are alpha
# clipped, the bones really move (head towards the player, jaw while speaking,
# blinking, nod) and the procedural figure still works without the files.
# Headless; the look is captured by tests/character_captures.gd (GPU).

const Npc = preload("res://scripts/english/conversation/ConversationNpc.gd")
const REQUIRED := ["root","spine01","spine02","spine05","neck01","neck02","head","jaw","eye.L","eye.R",
	"orbicularis03.L","orbicularis03.R","orbicularis04.L","orbicularis04.R","upperarm01.L","upperarm01.R"]
const MAX_TRIANGLES := 24000
var checks := 0
var failures := 0

func _init():
	call_deferred("run")

func check(ok: bool, caption: String):
	checks += 1
	if not ok: failures += 1; push_error(caption)

func angle(npc, bone: String) -> float:
	var index: int = npc.bones[bone]
	var pose: Quaternion = npc.skeleton.get_bone_pose_rotation(index)
	return pose.angle_to(npc.rest[index])

func step(npc, seconds: float, delta := 1.0/60.0) -> Dictionary:
	var peak := {}
	var t := 0.0
	while t < seconds:
		npc._process(delta)
		for bone in ["jaw","orbicularis03.L","head"]: peak[bone] = maxf(peak.get(bone,0.0),angle(npc,bone))
		t += delta
	return peak

func run():
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/english/conversations.json"))
	var characters: Dictionary = catalog.characters
	check(characters.size() >= 8,"Katalog má postavy (%d)" % characters.size())
	var holder := Node3D.new(); root.add_child(holder)
	for id in characters:
		var character: Dictionary = characters[id]
		check(ResourceLoader.exists(Npc.model_path(id)),"Model postavy %s existuje" % id)
		var npc = Npc.new(); holder.add_child(npc); npc.build(character)
		check(npc.model != null and npc.skeleton != null,"%s: postava je model se skeletem" % id)
		if npc.skeleton == null: continue
		var missing := REQUIRED.filter(func(b): return not npc.bones.has(b))
		check(missing.is_empty() and npc.skeleton.get_bone_count() <= 40,"%s: animované kosti (%d, chybí %s)" % [id,npc.skeleton.get_bone_count(),str(missing)])
		check(npc.head_height > 1.25 and npc.head_height < 1.95,"%s: výška hlavy %.2f m" % [id,npc.head_height])
		# Geometry: one skinned mesh, opaque + alpha-clipped two-sided surface, triangle budget.
		var meshes: Array = npc.model.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.has_meta("character_model"))
		check(meshes.size() == 1,"%s: jedna síť (%d)" % [id,meshes.size()])
		if meshes.is_empty(): continue
		var mesh: MeshInstance3D = meshes[0]
		var triangles := 0
		for surface in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			triangles += (arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size())/3
		check(triangles <= MAX_TRIANGLES,"%s: %d trojúhelníků (nejvýš %d)" % [id,triangles,MAX_TRIANGLES])
		check(mesh.skin != null and mesh.skin.get_bind_count() == npc.skeleton.get_bone_count(),"%s: síť je navázaná na všechny kosti" % id)
		check(mesh.mesh.get_surface_count() == 2,"%s: dva materiály (neprůhledný, ořez alfou)" % id)
		if mesh.mesh.get_surface_count() == 2:
			var opaque: BaseMaterial3D = mesh.mesh.surface_get_material(0)
			var cutout: BaseMaterial3D = mesh.mesh.surface_get_material(1)
			check(opaque.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and opaque.cull_mode == BaseMaterial3D.CULL_BACK,"%s: tělo a oblečení neprůhledné, odvrácené strany skryté" % id)
			check(cutout.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and cutout.cull_mode == BaseMaterial3D.CULL_DISABLED,"%s: vlasy, obočí, řasy a oči s ořezem alfou z obou stran" % id)
			check(cutout.alpha_antialiasing_mode == BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE and cutout.alpha_scissor_threshold <= 0.35,"%s: okraj vlasů a řas vyhlazený přes MSAA (práh %.2f)" % [id,cutout.alpha_scissor_threshold])
			check(opaque.albedo_texture != null and opaque.albedo_texture == cutout.albedo_texture,"%s: oba materiály sdílí jeden atlas" % id)
			if opaque.albedo_texture != null: check(opaque.albedo_texture.get_width() == 1024,"%s: atlas 1024 px" % id)
		# Badge on the chest, outside the clothes, carried by the chest bone.
		var anchor: Node = npc.model.find_child("Badge",true,false)
		check(anchor != null and anchor.get_parent() is BoneAttachment3D,"%s: kotva jmenovky na kosti" % id)
		var tag: Label3D = npc.name_tag
		check(tag != null and tag.text.begins_with(str(character.name)) and str(character.role) in tag.text,"%s: jmenovka %s" % [id,tag.text if tag else "-"])
		if tag != null:
			var at: Vector3 = npc.to_local(tag.global_position)
			check(at.y > npc.head_height*0.68 and at.y < npc.head_height*0.92 and at.x > 0.02 and at.z > 0.06,"%s: jmenovka na levé straně hrudi vpředu (%s)" % [id,str(at.snapped(Vector3.ONE*0.01))])
			check(tag.global_basis.z.normalized().dot(npc.global_basis.z) > 0.7,"%s: jmenovka míří dopředu" % id)
			# Nothing of the mesh in front of the badge plate (ray from the front).
			var aabb: AABB = mesh.get_aabb()
			check(at.z <= (mesh.transform*aabb).end.z+0.02,"%s: jmenovka nevisí ve vzduchu" % id)
		# Bones move: head towards a target on the side, jaw while speaking, blink, nod.
		npc.look_at_point(npc.to_global(Vector3(1.2,npc.head_height,1.2)))
		var peak := step(npc,1.0)
		var turned: Quaternion = npc.skeleton.get_bone_global_pose(npc.bones.head).basis.get_rotation_quaternion()
		var forward: Vector3 = (Basis(turned)*Basis(npc.rest_global[npc.bones.head]).inverse())*Vector3.FORWARD*-1.0
		check(forward.x > 0.25,"%s: hlava se otočí k hráči vpravo (%.2f)" % [id,forward.x])
		check(peak.jaw < 0.01,"%s: čelist zavřená, když nemluví" % id)
		npc.say(2.0)
		peak = step(npc,1.0)
		check(peak.jaw > 0.08,"%s: čelist se při řeči hýbe (%.2f rad)" % [id,peak.jaw])
		npc.stop_speaking()
		step(npc,0.5)
		check(angle(npc,"jaw") < 0.01,"%s: po řeči se ústa zavřou" % id)
		peak = step(npc,6.0,1.0/30.0)
		check(peak["orbicularis03.L"] > deg_to_rad(20.0),"%s: mrká (víčko %.0f°)" % [id,rad_to_deg(peak["orbicularis03.L"])])
		var before: float = angle(npc,"head")
		npc.react("correct")
		peak = step(npc,0.4)
		check(peak.head > before+0.02,"%s: kývne po správné odpovědi" % id)
		npc.animate = false
		var frozen := angle(npc,"jaw")
		npc.say(2.0); step(npc,0.5)
		check(is_equal_approx(angle(npc,"jaw"),frozen),"%s: animate=false zastaví animaci" % id)
		npc.queue_free()
	# Procedural figure (no model files / --procedural-characters).
	var fallback = Npc.new(); holder.add_child(fallback)
	fallback.build_procedural(characters.values()[0])
	check(fallback.head != null and fallback.mouth != null and fallback.name_tag != null and fallback.skeleton == null,"Procedurální postava se dál postaví")
	fallback.say(1.0); fallback._process(0.05)
	check(fallback.mouth.scale.y > 1.0,"Procedurální postava hýbe ústy")
	holder.queue_free()
	await process_frame
	await process_frame
	print("CHARACTER MODELS: %d checks, %d failures; %d characters" % [checks,failures,characters.size()])
	quit(1 if failures else 0)
