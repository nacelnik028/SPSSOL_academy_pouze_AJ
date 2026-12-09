extends "res://tests/pico_vr.gd"

# Footsteps of room 04: the floor under the player picks the clip (anteroom
# carpet, empty stage, the floors of the three sets), every walkable point of
# the room has a surface, natural variation without touching the global RNG,
# silence during dialogue, VR joystick steps quieter, teleports reset.

const Surfaces := preload("res://scripts/world/FootstepSurfaces.gd")
var audio

func surface_at(at: Vector3, expected: String, label: String):
	var actual := Surfaces.clip_at(at,shell.world)
	check(actual==expected,"Povrch %s · %s místo %s" % [label,actual,expected])

func surfaces():
	var room = shell.world.conversation_room
	surface_at(Vector3(16,0,13),"step_carpet","04 / předsíň")
	surface_at(Vector3(20.5,0,8),"step_carpet","04 / roh u vstupu")
	surface_at(room.stage_to_world(Vector3(0,0,0)),"step_vinyl","04 / prázdná scéna")
	room.show_environment("hotel")
	surface_at(room.stage_to_world(Vector3(0,0,0)),"step_carpet","hotel / koberec")
	surface_at(room.stage_to_world(Vector3(2,0,0)),"step_wood","hotel / parkety")
	surface_at(room.stage_to_world(Vector3(0,0,4)),"step_vinyl","hotel / mimo dekorovanou plochu")
	room.show_environment("airport")
	surface_at(room.stage_to_world(Vector3(0,0,0)),"step_hard","letiště / dlažba")
	room.show_environment("restaurant")
	surface_at(room.stage_to_world(Vector3(0,0,0)),"step_wood","restaurace / parkety")
	room.show_environment("")
	surface_at(Vector3(-75,0,20),"step","mimo půdorys")
	surface_at(Vector3(23,0,9.5),"step","za východní stěnou")
	surface_at(Vector3(16,2,13),"step","nad podlahou")
	var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.DOWN,1,[shell.world.player.get_rid()])
	var space: PhysicsDirectSpaceState3D = shell.world.get_world_3d().direct_space_state
	var checked := 0
	var unmapped: Array[Vector3] = []
	for x in range(-4,46):
		for z in range(10,42):
			var point := Vector3(x*0.5+0.25,0,z*0.5+0.25)
			ray.from = point+Vector3(0,0.22,0)
			ray.to = point-Vector3(0,0.18,0)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y+0.01)>0.015: continue
			checked += 1
			if Surfaces.clip_at(point,shell.world)=="step": unmapped.append(point)
	check(checked>700 and unmapped.is_empty(),"Síť podlah pokrývá %d bodů, bez typu %d %s" % [checked,unmapped.size(),str(unmapped.slice(0,8))])
	print("FOOTSTEP FLOOR GRID: %d points, %d unmapped" % [checked,unmapped.size()])

func scenario_audio():
	shell.enter_world("Konverzace v angličtině")
	var room = shell.world.conversation_room
	var talk = shell.ui.game.conversation
	talk.progress.intro_seen = true
	talk.progress.settings.autoplay = false
	check(shell.start_conversation(talk.catalog.conversations[0].id,"learn",false),"Scénář se skutečnou hlasovou nahrávkou")
	shell.return_to_world()
	audio.moved(0.81)
	var step: AudioStreamPlayer3D = audio.step_voice
	check(is_instance_valid(step) and step.playing,"Krok hraje před ručním poslechem")
	room.speak()
	check(shell.speech.playing and is_instance_valid(step) and not step.playing,"Replika začne okamžitě a zruší rozběhnutý krok")
	var played: Dictionary = audio.played.duplicate()
	audio.moved(0.96)
	check(audio.played==played and audio.step_distance==0,"Pohyb během poslechu nezní ani nehromadí vzdálenost")
	room.stop_speech()
	audio.moved(0.70)
	room.place_player(room.entrance_position(),room.FACING_WEST)
	audio.moved(0.20)
	check(audio.played==played and is_equal_approx(audio.step_distance,0.20),"Přesun mezi předsíní a scénou ruší rozchozený krok")

func xr_steps():
	shell.enter_world("Konverzace v angličtině")
	rig = load("res://scenes/xr/XRPlayer.tscn").instantiate()
	rig.shell = shell
	shell.xr_rig = rig
	shell.world.player.add_child(rig)
	shell.vr_active = true
	rig.activate(false)
	head_tracker = XRPositionalTracker.new()
	head_tracker.name = "head"
	head_tracker.type = XRServer.TRACKER_HEAD
	XRServer.add_tracker(head_tracker)
	trackers.append(head_tracker)
	look(Basis())
	left_tracker = controller("left_hand")
	right_tracker = controller("right_hand")
	shell.set_mode("world")
	await place(Vector3(16.5,0.02,12.5),0)
	audio.silence_steps()
	var before := int(audio.played.get("step_carpet",0))
	var walked := await hold(left_tracker,Vector2(0,1),36)
	check(walked.length()>0.8 and int(audio.played.get("step_carpet",0))==before+1,"Skutečná chůze VR joystickem má právě jeden krok na koberci předsíně")
	check(is_instance_valid(audio.step_voice) and audio.step_voice.volume_db < -16.5,"Vrstva kroků ve VR je o 5 dB tišší")
	var played: Dictionary = audio.played.duplicate()
	for i in 16:
		look(Basis(),Vector3(0.045 if i%2==0 else -0.045,1.68,0))
		await physics(1)
	check(audio.played==played,"Pohyb hlavy na místě nevyrábí kroky")
	look(Basis())
	await physics(2)
	check(rig.teleport_to(Vector3(17.5,0,13)),"Skutečný VR teleport na podlahu")
	check(not rig.can_teleport(Vector3(23,0,9.5)),"Za stěnou učebny se teleportovat nedá")
	await physics(4)
	check(audio.played==played and audio.step_distance==0 and audio.step_voice==null,"Teleport resetuje počítadlo a zdroj kroku")
	await hold(left_tracker,Vector2(0,1),20)
	check(audio.played==played,"První úsek po teleportu je kratší než krok")
	rig.deactivate()
	shell.vr_active = false
	for tracker in trackers: XRServer.remove_tracker(tracker)
	trackers.clear()

func run():
	shell = load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	shell.enter_world("Konverzace v angličtině")
	audio = shell.service_audio
	check(audio.step_paths.size()==4 and audio.streams.keys()==["step"],"Čtyři varianty jsou dostupné k línému načtení")
	await physics()
	surfaces()
	for kind in audio.step_paths:
		var stream := load(audio.step_paths[kind]) as AudioStreamWAV
		check(stream!=null and stream.get_length()>=0.12 and stream.get_length()<0.2,"Import kroku "+kind)
		var playback = stream.instantiate_playback()
		playback.start()
		var nonzero := false
		for sample in playback.mix_audio(1,1024):
			if absf(sample.x)>0.001: nonzero = true
		playback.stop()
		check(nonzero,"Nenulové PCM kroku "+kind)
	seed(24680)
	var following := randi()
	seed(24680)
	audio.moved(0.81)
	check(randi()==following,"Zvuk kroku neovlivňuje hlavní generátor náhody")
	var first_pitch: float = audio.step_voice.pitch_scale
	check(first_pitch>=0.96 and first_pitch<=1.04 and absf(audio.step_voice.volume_db+12)<0.36,"Výška a hlasitost mají přirozený rozptyl")
	audio.moved(0.81)
	check(not is_equal_approx(first_pitch,audio.step_voice.pitch_scale),"Druhý krok má odlišnou výšku")
	check(audio.streams.keys()==["step","step_carpet"] and audio.effects.size()==4,"Načetla se použitá varianta a zdroj se sdílí")
	scenario_audio()
	await xr_steps()
	shell.queue_free()
	await frames()
	print("FOOTSTEPS: %d kontrol, %d chyb" % [checks,failures])
	quit(1 if failures else 0)
