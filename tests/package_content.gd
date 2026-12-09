extends SceneTree

const Saves=preload("res://scripts/progression/SaveManager.gd")
const Settings=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
var checks=0
var failures=0
var inventory=[]

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_pack_content_"+tag+".json"
	Settings.path_override="user://academy_test_pack_content_"+tag+".cfg"
	Comfort.path_override="user://academy_test_pack_content_"+tag+"_vr.cfg"
	call_deferred("run")

func check(ok: bool, message: String):
	checks+=1
	if not ok: failures+=1; push_error(message)

func files(path: String):
	var directory=DirAccess.open(path)
	if directory==null: return
	directory.include_hidden=true
	for name in directory.get_files(): inventory.append(path.path_join(name))
	for name in directory.get_directories(): files(path.path_join(name))

func run():
	var reference=""
	var output=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--reference="): reference=arg.trim_prefix("--reference=")
		if arg.begins_with("--inventory-out="): output=arg.trim_prefix("--inventory-out=")
	check(reference!="","Explicitní referenční zdroje pro kontrolu obsahu")
	files("res://")
	for path in inventory:
		for banned in ["res://build/","res://builds/","res://tests/","res://tools/","res://test-output/","res://docs/"]:
			check(not path.begins_with(banned),"Export neobsahuje "+banned)
		if path.begins_with("res://data/") and path.ends_with(".json"):
			var actual=JSON.parse_string(preload("res://scripts/core/ContentReader.gd").text(path))
			var expected=JSON.parse_string(FileAccess.get_file_as_string(reference+"/"+path.trim_prefix("res://")))
			check(actual==expected,"Skutečný zabalený JSON zachoval každé ID a hodnotu: "+path)
	var game=preload("res://scripts/core/GameManager.gd").new()
	# SPŠSOL Academy – Angličtina: only room 04 and its data are packaged.
	for removed_dir in ["res://data/network_lab","res://data/programming","res://data/education","res://scripts/network_lab","res://scripts/programming","res://assets/models/server_room","res://assets/models/office","res://assets/models/devices"]:
		check(not DirAccess.dir_exists_absolute(removed_dir),"Balíček neobsahuje odstraněné učebny: "+removed_dir)
	for removed in ["res://data/missions.json","res://data/tutorials.json","res://scripts/world/HubDressing.gd","res://scripts/world/PortalCase.gd"]:
		check(not FileAccess.file_exists(removed) and not ResourceLoader.exists(removed),"Balíček neobsahuje odstraněnou část hry: "+removed)
	check(FileAccess.file_exists("res://data/knowledge/english_notion.json"),"Studijní materiály z Notionu jsou v balíčku")
	check(game.conversation.catalog.content_version>=1 and game.conversation.catalog.conversations.size()>=21,"Konverzace v angličtině uvnitř balíčku (alespoň 21 rozhovorů)")
	for removed in ["res://data/english/london_quiz.json","res://data/english/scenarios.json","res://data/english/listening.json","res://scenes/english_london/EnglishLondon.tscn","res://scripts/english/EnglishManager.gd"]:
		check(not FileAccess.file_exists(removed) and not ResourceLoader.exists(removed),"Balíček neobsahuje Londýn: "+removed)
	check(not FileAccess.file_exists("res://data/service_missions.json"),"Balíček neobsahuje data odstraněných servisních misí")
	# Spatial service effects and feedback (16 kHz), menu ambience (22.05 kHz).
	var missing_feedback: Array = preload("res://scripts/world/FeedbackAudio.gd").PRIORITY.keys()
	var missing_footsteps := ["step_hard","step_vinyl","step_carpet","step_wood"]
	var missing_station_sounds := ["station_bell","station_tray","station_crockery"]
	for manifest_path in ["res://data/service_audio.json","res://data/ambient_audio.json"]:
		var audio: Dictionary = JSON.parse_string(preload("res://scripts/core/ContentReader.gd").text(manifest_path))
		for clip in audio.clips:
			if clip.get("feedback",false): missing_feedback.erase(clip.id)
			if clip.get("footstep",false): missing_footsteps.erase(clip.id)
			check(not clip.get("lab",false),"Balíček nemá zvuky učebny 05: "+str(clip.id))
			if clip.get("station_sound",false): missing_station_sounds.erase(clip.id)
			var stream = load(clip.path)
			var source_path: String = reference+"/"+str(clip.path).trim_prefix("res://")
			# Godot's authored .import uses native QOA compression. Compare the
			# actual imported payload, not compressed bytes with raw WAV PCM.
			var settings := ConfigFile.new()
			check(settings.load(source_path+".import")==OK,"Importní nastavení zvuku "+clip.id)
			var options := {}
			for key in settings.get_section_keys("params"): options[key] = settings.get_value("params",key)
			# Reimport directly from authored WAV/options: no source .godot cache
			# or previously imported resource can mask a packaging error.
			var expected = AudioStreamWAV.load_from_file(source_path,options)
			check(stream is AudioStreamWAV and stream.mix_rate==int(audio.sample_rate) and expected is AudioStreamWAV and stream.format==expected.format,"Skutečný importovaný zvuk v exportu "+clip.id)
			check(FileAccess.get_sha256(source_path)==clip.sha256 and stream.data==expected.data and stream.stereo==expected.stereo,"Přesná importovaná zvuková data a hash autorského WAV "+clip.id)
			if stream is AudioStreamWAV:
				var playback: AudioStreamPlayback = stream.instantiate_playback()
				playback.start()
				var audible := false
				for sample in playback.mix_audio(1.0,8192):
					if absf(sample.x)>0.0001 or absf(sample.y)>0.0001:
						audible = true
						break
				playback.stop()
				check(audible,"Nenulové PCM dekódované z balíčku "+clip.id)
	check(missing_feedback.is_empty(),"Manifest zabalených zvuků zahrnuje všechny klíče zpětné vazby")
	check(missing_footsteps.is_empty(),"Manifest zabalených zvuků zahrnuje všechny povrchy pro kroky")
	for former in ["room_hotel","room_airport","room_restaurant","room_hub"]:
		check(not ResourceLoader.exists("res://assets/audio/service/"+former+".wav"),"Balíček vynechává bývalou smyčku "+former)
	check(missing_station_sounds.is_empty(),"Manifest obsahuje jednorázové zvuky stanovišť")
	var world=load("res://scenes/world/Datacenter3D.tscn").instantiate(); root.add_child(world)
	# Let generated textures and SubViewports finish their first uploads before
	# destroying the audited world; quitting during a queued GL upload leaks RIDs.
	for frame in 10: await process_frame
	await create_timer(0.2).timeout
	check(world.conversation_room!=null and world.conversation_room.walkable_point(world.conversation_room.entrance_position()),"Učebna 04 je celý svět balíčku")
	check(not world.conversation_room.walkable_point(Vector3(4,0,-11)) and not world.conversation_room.walkable_point(Vector3(0,0,0)),"Bývalý rozcestník a serverovna nejsou průchozí")
	var labels=world.find_children("*","Label3D",true,false)
	check(labels.all(func(l): return not l.double_sided),"Opravené jednostranné cedule uvnitř balíčku")
	check(labels.any(func(l): return l.text.begins_with("04 / KONVERZACE V ANGLIČTINĚ")),"Učebna 04 / Konverzace v zabalené scéně")
	check(not labels.any(func(l): return l.text.contains("LONDON") or l.text.contains("LONDÝN")),"Zabalená scéna nemá londýnské cedule")
	var materials={}
	for mesh in world.find_children("*","GeometryInstance3D",true,false):
		if not (mesh is MeshInstance3D or mesh is MultiMeshInstance3D): continue
		# Baked models (since 2.4.6) carry their materials on the mesh surfaces.
		var own=[]
		if mesh.material_override==null and mesh is MeshInstance3D and mesh.mesh!=null:
			for surface in mesh.mesh.get_surface_count():
				var material=mesh.get_active_material(surface)
				if material!=null: own.append(material)
			if own.size()!=mesh.mesh.get_surface_count() or own.is_empty(): own=[]
		elif mesh.material_override!=null: own=[mesh.material_override]
		check(not own.is_empty(),"Zabalený mesh má materiál: "+str(mesh.get_path()))
		for material in own: materials[str(material.get_instance_id())]=material
	var shaders=[]
	for material in materials.values():
		if material is ShaderMaterial:
			check(material.shader!=null,"Zabalený shaderový materiál má platný shader")
			if material.shader!=null:
				var path=material.shader.resource_path
				var expected=FileAccess.get_file_as_string(reference+"/"+path.trim_prefix("res://"))
				check(material.shader.code.replace("\r\n","\n")==expected.replace("\r\n","\n"),"Skutečný shader v balíčku odpovídá zdrojům: "+path)
				if not shaders.has(path): shaders.append(path)
		elif material is StandardMaterial3D and material.normal_enabled:
			check(material.normal_texture!=null and material.normal_texture.get_image()!=null,"Vygenerovaná normálová textura je dostupná")
	if output!="":
		var file=FileAccess.open(output,FileAccess.WRITE); file.store_string(JSON.stringify(inventory,"\t")); file.close()
		file=FileAccess.open(output.trim_suffix(".json")+"-materials.json",FileAccess.WRITE)
		file.store_string(JSON.stringify({"material_instances":materials.size(),"shaders":shaders,"renderer":RenderingServer.get_current_rendering_method()},"\t")); file.close()
	world.queue_free(); game=null
	for frame in 6: await process_frame
	await create_timer(0.1).timeout
	print("PACK CONTENT: %d checks, %d failures; %d packaged files; %d materials" % [checks,failures,inventory.size(),materials.size()]); quit(1 if failures else 0)
