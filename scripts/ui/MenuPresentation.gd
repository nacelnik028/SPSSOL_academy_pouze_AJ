extends RefCounted

# Main menu of SPŠSOL Academy – Angličtina: the first screen after start. One
# classroom, 04 / Konverzace v angličtině: enter it, or go straight to the
# selection of one of its three environments. Footer: Ovládání, Materiály,
# Nastavení, Ukončit hru (and Spustit ve VR on the PC).
const Design = preload("res://scripts/ui/AcademyTheme.gd")
const Icons = preload("res://scripts/ui/VectorIcons.gd")
const TINT := Color("e9a18b")
const ENVIRONMENTS := [["hotel","Hotel","bell","Recepce, pokoj a odjezd."],["airport","Letiště","plane","Check-in, kontrola a přestupy."],["restaurant","Restaurace","plate","Stůl, objednávka a účet."]]

static func icon_button(ui, b: Button, kind: String, color: Color = Design.TEXT, pixels := 20):
	b.icon = Icons.glyph(kind,color,roundi(pixels*ui.display_settings.text_scale))
	b.add_theme_constant_override("h_separation",10)
	return b

static func draw(ui):
	ui.root_box.add_theme_constant_override("margin_bottom",24)
	ui.root_box.add_theme_constant_override("margin_right",24)
	var all=ui.vbox(ui.content_box,12); all.size_flags_vertical=Control.SIZE_EXPAND_FILL
	all.add_child(hero(ui))
	var body=ui.hbox(all,20); body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var talk = ui.game.conversation
	var live: bool = talk.active()
	# Left: one big way in and how a conversation works.
	var left=ui.card(body,"Začni tady","Učebna 04 / Konverzace v angličtině. Rozhovory s postavou v hotelu, na letišti a v restauraci.")
	var spot=PanelContainer.new(); spot.add_theme_stylebox_override("panel",Design.glow(Design.stripe(Color("2a1d1a"),TINT,12,16,4),TINT,0.16,12)); left.add_child(spot)
	var inner=ui.vbox(spot,6)
	inner.add_child(ui.label("ROZPRACOVANÝ ROZHOVOR" if live else "UČEBNA 04",11,TINT))
	inner.add_child(ui.label(str(talk.definition().get("title","Rozhovor")) if live else "Konverzace v angličtině",18))
	inner.add_child(ui.label("Pokračuješ tam, kde rozhovor skončil." if live else "Vstoupíš do předsíně s tabulemi Hotel, Letiště a Restaurace.",14,ui.MUTED))
	var enter=icon_button(ui,ui.button("Pokračovat v rozhovoru" if live else "Vstoupit do učebny",func(): enter_room(ui),true),"play",Design.INK)
	enter.tooltip_text="Otevře 3D učebnu angličtiny."
	left.add_child(enter); ui.register_target("menu:primary",enter)
	var steps=ui.vbox(left,4)
	steps.add_child(ui.label("Jak na to",15,ui.CYAN))
	steps.add_child(ui.label("1. V předsíni vyber tabuli s prostředím.\n2. Zvol rozhovor a režim: Učím se (s nápovědou a překladem) nebo Zkouška.\n3. Odpovídej výběrem karty nebo vlastními slovy. Na konci uvidíš skóre a rozbor.",15))
	# Right: the three environments as direct shortcuts, and the player's results.
	var right=ui.card(body,"Vybrat prostředí","Otevře rovnou výběr rozhovorů v daném prostředí.")
	right.add_theme_constant_override("separation",6)
	for item in ENVIRONMENTS:
		var line=ui.vbox(right,1)
		var entry=ui.button(item[1],func(): enter_room(ui,item[0]))
		entry.alignment=HORIZONTAL_ALIGNMENT_LEFT
		icon_button(ui,entry,item[2],TINT,22)
		entry.tooltip_text=item[3]
		entry.add_theme_stylebox_override("normal",Design.stripe(Color("16212b"),TINT,9,14,4))
		entry.add_theme_stylebox_override("hover",Design.glow(Design.stripe(TINT.darkened(0.8),TINT,9,14,4),TINT,0.28,10))
		entry.add_theme_stylebox_override("pressed",Design.stripe(TINT.darkened(0.7),TINT,9,14,4))
		entry.add_theme_color_override("font_color",TINT)
		entry.add_theme_color_override("font_hover_color",TINT.lightened(0.35))
		entry.add_theme_color_override("font_focus_color",TINT.lightened(0.2))
		line.add_child(entry); ui.register_target("menu:env:"+item[0],entry)
		var note=MarginContainer.new(); note.add_theme_constant_override("margin_left",roundi(44*ui.display_settings.text_scale)); line.add_child(note)
		note.add_child(ui.label(item[3],15,ui.MUTED))
	right.add_child(ui.label("Tvoje výsledky",15,ui.CYAN))
	right.add_child(ui.label(results_text(ui.game),15,ui.MUTED))

	var footer=HFlowContainer.new(); footer.add_theme_constant_override("h_separation",8); footer.add_theme_constant_override("v_separation",6); all.add_child(footer)
	if ui.world_enabled and not OS.has_feature("android"):
		var vr=icon_button(ui,ui.button("Spustit ve VR",func(): ui.play_mode_requested.emit("vr")),"vr",Design.GOLD); footer.add_child(vr); ui.register_target("menu:vr",vr)
	for item in [["Ovládání",ui.open_controls,"controls","help"],["Studijní materiály",ui.open_materials,"study","book"],["Nastavení",ui.open_settings,"settings","gear"],["Ukončit hru",ui.quit_game,"quit","exit"]]:
		var b=icon_button(ui,ui.button(item[0],item[1]),item[3],Design.MUTED); footer.add_child(b); ui.register_target("menu:"+item[2],b)
	var credit=ui.label("Vytvořil Vít Kellner",14,ui.MUTED); credit.name="AuthorCredit"; credit.autowrap_mode=TextServer.AUTOWRAP_OFF; credit.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT; credit.mouse_filter=Control.MOUSE_FILTER_IGNORE; credit.focus_mode=Control.FOCUS_NONE; all.add_child(credit)
	(func(): if is_instance_valid(enter) and enter.is_inside_tree(): enter.grab_focus()).call_deferred()
	# Short, decorative entrance; layout and input are available immediately.
	all.modulate.a=0.0
	var fade=all.create_tween()
	fade.tween_property(all,"modulate:a",1.0,0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

# Into room 04 (a running conversation continues where it was); with env the
# selection of conversations in that environment opens at once.
static func enter_room(ui, env: String = ""):
	if not ui.world_enabled: return
	ui.world_requested.emit("Konverzace v angličtině")
	var shell = ui.shell_ref.get_ref() if ui.shell_ref != null else null
	if env != "" and is_instance_valid(shell): shell.open_conversation("select",env)

static func results_text(game) -> String:
	var progress: Dictionary = game.conversation.progress
	var results: Dictionary = progress.get("results",{})
	var attempts: int = progress.get("attempts",[]).size()
	var ai: int = progress.get("ai_attempts",[]).size()
	if results.is_empty() and ai == 0: return "Zatím žádný dokončený rozhovor. Začni třeba v hotelu."
	var full := 0
	for id in results:
		if int(results[id].get("best",0)) >= int(results[id].get("total",1)): full += 1
	var text := "Dokončené rozhovory: %d (bez chyby %d)\nPosledních pokusů: %d" % [results.size(),full,attempts]
	if ai > 0: text += " · volných AI rozhovorů: %d" % ai
	return text

# Title block with a glowing emblem and the name of the edition.
static func hero(ui) -> Control:
	var header=HBoxContainer.new(); header.add_theme_constant_override("separation",18)
	var badge=PanelContainer.new()
	badge.add_theme_stylebox_override("panel",Design.glow(Design.surface(Color("2a1d1a"),TINT.darkened(0.25),14,9),TINT,0.32,16))
	badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	header.add_child(badge)
	var emblem=TextureRect.new(); emblem.texture=Icons.glyph("chat",TINT,40); emblem.custom_minimum_size=Vector2(40,40); emblem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; emblem.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; badge.add_child(emblem)
	var identity=ui.vbox(header,0); identity.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var title=ui.label("SPŠSOL Academy – Angličtina",34)
	title.add_theme_font_override("font",Design.display_font())
	title.add_theme_color_override("font_shadow_color",Color(TINT.r,TINT.g,TINT.b,0.28))
	title.add_theme_constant_override("shadow_offset_x",0); title.add_theme_constant_override("shadow_offset_y",0)
	title.add_theme_constant_override("shadow_outline_size",10)
	identity.add_child(title)
	identity.add_child(ui.label("KONVERZACE V ANGLIČTINĚ  /  UČ SE VLASTNÍM TEMPEM",12,TINT))
	var status=HBoxContainer.new(); status.add_theme_constant_override("separation",8); identity.add_child(status)
	var dot=ui.label("●",11,Design.SUCCESS); dot.autowrap_mode=TextServer.AUTOWRAP_OFF; dot.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN; status.add_child(dot)
	status.add_child(ui.label("HOTEL  ·  LETIŠTĚ  ·  RESTAURACE  ·  ÚROVEŇ B1+ A B2+",11,ui.MUTED))
	var pulse=dot.create_tween().set_loops()
	pulse.tween_property(dot,"modulate:a",0.25,1.1).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(dot,"modulate:a",1.0,1.1).set_trans(Tween.TRANS_SINE)
	return header
