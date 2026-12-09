extends "res://tests/pause_repair.gd"

# Look and atmosphere of SPŠSOL Academy – Angličtina: shared animated
# backdrop, menu ambience asset, button glow, the warm light of room 04 and
# the shared environment. Isolated save and both configs come from
# pause_repair._init.
const Design = preload("res://scripts/ui/AcademyTheme.gd")

func run():
	shell=load("res://scenes/world/Game.tscn").instantiate(); root.add_child(shell); await frames(20)
	var ui=shell.ui
	var graphics: bool=DisplayServer.get_name()!="headless"
	# Backdrop: behind everything, decorative, never focusable or clickable.
	var backdrop=ui.get_child(0)
	check(backdrop.name=="AmbientBackdrop" and backdrop.material is ShaderMaterial,"Sdílené animované pozadí je první vrstva UI")
	check(backdrop.mouse_filter==Control.MOUSE_FILTER_IGNORE and backdrop.focus_mode==Control.FOCUS_NONE,"Pozadí nepřebírá myš ani fokus")
	ui.page="menu"; ui.draw_ui(); await frames()
	check(is_equal_approx(backdrop.intensity,1.0),"Menu má plnou intenzitu pozadí")
	check(ui.find_child("MenuAmbience",true,false)==null,"Izolovaný testovací profil zůstává bez hudby")
	var primary: StyleBoxFlat=ui.theme.get_stylebox("normal","PrimaryButton")
	check(primary.shadow_size>0 and primary.shadow_color.a>0.0,"Hlavní akce má jemnou záři")
	ui.navigate("Materiály"); await frames()
	check(backdrop.intensity<1.0,"Studijní materiály mají tlumené pozadí")
	ui.navigate("Ovládání"); await frames()
	check(backdrop.intensity<1.0 and ui.page=="Ovládání","Stránka Ovládání má tlumené pozadí")
	# Menu ambience: original seamless loop described by its own manifest.
	var manifest: Dictionary=JSON.parse_string(preload("res://scripts/core/ContentReader.gd").text("res://data/ambient_audio.json"))
	var clip: Dictionary=manifest.clips[0]
	check(int(clip.frames)==ui.AMBIENCE_FRAMES and int(manifest.sample_rate)==22050 and clip.loop,"Smyčka hudby odpovídá manifestu")
	var stream=load(clip.path)
	check(stream is AudioStreamWAV and absf(stream.get_length()-32.0)<0.01,"Hudba menu je 32 s smyčka")
	if FileAccess.file_exists(clip.path): check(FileAccess.get_sha256(clip.path)==clip.sha256,"Hash hudby odpovídá generátoru")
	# Room 04: three warm ceiling lights, no noise loops in the anteroom.
	var room=shell.world.conversation_room
	var warm: Array=room.get_children().filter(func(n): return n is OmniLight3D and n.light_color.is_equal_approx(Color("fff1e0")))
	check(warm.size()==3,"Učebna 04 má tři teplá stropní světla / "+str(warm.size()))
	check(not FileAccess.file_exists("res://assets/audio/service/room_hub.wav"),"Předsíň ani bývalý rozcestník nemají šumovou smyčku")
	var environment: Environment=shell.world.find_children("*","WorldEnvironment",true,false)[0].environment
	check(environment.fog_enabled and environment.fog_density<0.01 and environment.glow_enabled,"Jemný opar a záře jsou zapnuté")
	print("ATMOSPHERE: %d checks, %d failures" % [checks,failures])
	shell.queue_free(); await frames(); quit(1 if failures else 0)
