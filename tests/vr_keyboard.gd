extends SceneTree

# P0-1 (audit 2.3.0): the in-game VR keyboard through the real XR rig.
# Synthetic controller rays aim at the actual key rectangles of the 1600×1200
# panel and press the trigger, alternating both hands, for every kind of text
# field used in VR: the own answer of a conversation (LineEdit), a SpinBox and
# the search of the study materials (redraws on every key). It also checks
# that no Android/PICO system
# keyboard can open (it is an overlay that takes OpenXR focus). Hardware ray
# accuracy and readability on the PICO 4 are NOT claimed here.
const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
var shell
var rig
var keyboard
var checks=0
var failures=0
var trackers=[]
var head_tracker: XRPositionalTracker
var left_tracker: XRControllerTracker
var right_tracker: XRControllerTracker
var presses=0
var graphics: bool=DisplayServer.get_name()!="headless"
var shots_dir="res://docs/ui-review/vr-klavesnice/"

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_vr_keyboard_"+tag+".json"
	Display.path_override="user://academy_test_vr_keyboard_"+tag+".cfg"
	Comfort.path_override="user://academy_test_vr_keyboard_"+tag+"_vr.cfg"
	Saves.save_game({},true)
	Display.new().save_settings()
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count: int = 6):
	for i in count: await process_frame

func physics(count: int = 2):
	for i in count: await physics_frame

func controller(name_value: String) -> XRControllerTracker:
	var tracker=XRControllerTracker.new()
	tracker.name=name_value
	tracker.type=XRServer.TRACKER_CONTROLLER
	for input in ["trigger_click","grip_click","by_button","ax_button","primary_click","menu_button"]: tracker.set_input(input,false)
	tracker.set_input("primary",Vector2.ZERO)
	away(tracker)
	XRServer.add_tracker(tracker)
	trackers.append(tracker)
	return tracker

# Points a hand behind the player, so it neither hovers nor clicks the panel.
func away(tracker: XRControllerTracker):
	var pose=Transform3D(Basis(Vector3.UP,PI),Vector3(0.25 if tracker.name=="right_hand" else -0.25,1.2,0.3))
	tracker.set_pose("aim",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	tracker.set_pose("grip",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

# Aims along the panel normal at a panel pixel, using the actual (possibly
# moved and shrunk) monitor dimensions.
func point_controller(tracker: XRControllerTracker, pixel: Vector2):
	var monitor=rig.monitor
	var at=Vector3((pixel.x/1600.0-0.5)*monitor.dimensions.x,(0.5-pixel.y/1200.0)*monitor.dimensions.y,0)
	var transform=Transform3D(monitor.global_basis,monitor.to_global(at)+monitor.global_basis.z*0.6)
	tracker.set_pose("aim",rig.global_transform.affine_inverse()*transform,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

func ray_press(pixel: Vector2, hold_ticks: int = 1):
	var tracker=left_tracker if presses%2==0 else right_tracker
	away(right_tracker if tracker==left_tracker else left_tracker)
	presses+=1
	point_controller(tracker,pixel)
	await physics(1)
	tracker.set_input("trigger_click",true)
	await physics(hold_ticks)
	tracker.set_input("trigger_click",false)
	await physics(1)
	await frames(2)

func key_button(caption: String) -> Button:
	for key in keyboard.find_children("*","Button",true,false):
		if key.text==caption and key.is_visible_in_tree(): return key
	return null

func press_caption(caption: String, hold_ticks: int = 1):
	var key=key_button(caption)
	check(key!=null,"Klávesa je vidět: "+caption)
	if key==null: return
	await ray_press(key.get_global_rect().get_center(),hold_ticks)

# Types text only through ray presses: Czech row toggle and one-shot Shift
# exactly as a player would use them.
func type_by_ray(text: String, context: String):
	for character in text:
		if character==" ":
			await press_caption("Mezera")
			continue
		if key_button(character)==null:
			var lower=character.to_lower()
			var czech: bool=lower in keyboard.CZECH_ROW and lower!="-"
			if czech!=keyboard.czech: await press_caption("123" if keyboard.czech else "ěšč")
			if key_button(character)==null and character!=lower: await press_caption("Shift")
		await press_caption(character)
		check(keyboard.visible and rig.focused and shell.mode!="pause","Klávesnice zůstala otevřená a hra běží ("+context+" / "+character+")")
	if keyboard.czech: await press_caption("123")

func click_field(field: Control, context: String):
	var rect: Rect2=field.get_global_rect()
	check(Rect2(Vector2.ZERO,Vector2(1600,900)).encloses(rect),"Pole je celé v ploše menu nad klávesnicí: "+context)
	await ray_press(rect.get_center())
	await frames(2)
	var focus=rig.monitor.viewport.gui_get_focus_owner()
	check(focus==field or (field is SpinBox and focus==field.get_line_edit()),"Paprsek dal fokus poli: "+context)
	check(keyboard.visible,"Fokus pole otevřel herní klávesnici: "+context)
	check(not keyboard.get_global_rect().intersects(rect),"Klávesnice nepřekrývá upravované pole: "+context)
	check(not system_keyboard(focus),"Systémová klávesnice je pro pole vypnutá: "+context)

func system_keyboard(control) -> bool:
	return control!=null and "virtual_keyboard_enabled" in control and control.virtual_keyboard_enabled

func capture(name_value: String):
	if not graphics or not "--screenshots" in OS.get_cmdline_user_args(): return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots_dir))
	await RenderingServer.frame_post_draw
	rig.monitor.viewport.get_texture().get_image().save_png(shots_dir+name_value+".png")

func run():
	shell=load("res://scenes/world/Game.tscn").instantiate()
	root.add_child(shell)
	await frames()
	shell.ui.ui_targets["menu:primary"].pressed.emit()
	await frames()
	rig=load("res://scenes/xr/XRPlayer.tscn").instantiate()
	rig.shell=shell
	shell.xr_rig=rig
	shell.world.player.add_child(rig)
	shell.vr_active=true
	rig.activate(false)
	keyboard=rig.monitor.keyboard
	head_tracker=XRPositionalTracker.new()
	head_tracker.name="head"
	head_tracker.type=XRServer.TRACKER_HEAD
	head_tracker.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(head_tracker); trackers.append(head_tracker)
	left_tracker=controller("left_hand")
	right_tracker=controller("right_hand")
	await physics(4)
	await layout_checks()
	await system_keyboard_checks()
	shell.enter_world("Konverzace v angličtině")
	await physics(4)
	await form_field()
	await spin_field()
	await search_field()
	rig.deactivate(); shell.vr_active=false
	for tracker in trackers: XRServer.remove_tracker(tracker)
	trackers.clear()
	shell.queue_free()
	await frames()
	print("VR_KEYBOARD: %d checks, %d failures, %d synthetic ray presses; no headset claim" % [checks,failures,presses])
	quit(1 if failures else 0)

func layout_checks():
	var rect: Rect2=keyboard.get_global_rect()
	check(rect.position.y>=900.0 and rect.end.y<=1200.0 and rect.position.x>=0.0 and rect.end.x<=1600.0,"Klávesnice leží v pásu pod menu 1600×900")
	var keys=keyboard.find_children("*","Button",true,false)
	check(keys.size()>=75,"Úplná klávesnice: písmena, číslice, symboly a příkazy (%d kláves)" % keys.size())
	keyboard.show(); await frames(2)
	var rects=[]
	for key in keys:
		var key_rect: Rect2=key.get_global_rect()
		check(key_rect.size.y>=46.0 and key_rect.size.x>=46.0,"Klávesa je dost velká pro paprsek (≥46 px): "+key.text)
		check(key.focus_mode==Control.FOCUS_NONE and key.action_mode==BaseButton.ACTION_MODE_BUTTON_PRESS,"Klávesa nebere fokus a reaguje na stisk triggeru: "+key.text)
		rects.append(key_rect)
	var crowded=0
	for i in rects.size():
		for j in range(i+1,rects.size()):
			if rects[i].grow(4.9).intersects(rects[j].grow(4.9)): crowded+=1
	check(crowded==0,"Mezi klávesami je aspoň 10 px (%d dvojic blíž)" % crowded)
	var captions=[]
	for key in keys: captions.append(key.text)
	for character in "{}[]():;\"'=+-*/<>#.,_?!@%&|$~^`\\":
		check(character in captions,"Symbol je na klávesnici: "+character)
	for command in ["Shift","Smazat","Enter","Tab","Mezera","←","→","Zavřít","ěšč"]:
		check(command in captions,"Příkazová klávesa: "+command)
	keyboard.toggle_czech()
	for character in "ěščřžýáíéúůóďťň":
		check(key_button(character)!=null,"Česká diakritika po přepnutí: "+character)
	keyboard.toggle_czech()
	keyboard.hide()

func system_keyboard_checks():
	var late=LineEdit.new()
	var late_text=TextEdit.new()
	var spin=SpinBox.new()
	keyboard.get_parent().add_child(late)
	keyboard.get_parent().add_child(late_text)
	keyboard.get_parent().add_child(spin)
	await frames(1)
	check(not system_keyboard(late) and not system_keyboard(late_text) and not system_keyboard(spin.get_line_edit()),"Pole vytvořená během VR nemají systémovou klávesnici (LineEdit, TextEdit, SpinBox)")
	var all_fields=[]
	collect_fields(shell,all_fields)
	var enabled=all_fields.filter(func(field): return system_keyboard(field))
	check(not all_fields.is_empty() and enabled.is_empty(),"Žádné textové pole ve hře nemá ve VR systémovou klávesnici (%d polí)" % all_fields.size())
	late.queue_free(); late_text.queue_free(); spin.queue_free()
	await frames(1)

func collect_fields(node: Node, found: Array):
	if node is LineEdit or node is TextEdit: found.append(node)
	for child in node.get_children(true): collect_fields(child,found)

func feedback_checks(field: LineEdit):
	var audio = shell.feedback_audio
	var pulses := []
	var on_pulse := func(hand, kind): pulses.append([hand,kind])
	rig.haptic_requested.connect(on_pulse)
	away(left_tracker)
	away(right_tracker)
	await physics(12)
	var hover_count := int(audio.played.get("vr_hover",0))
	var at := field.get_global_rect().get_center()
	for iteration in 4:
		point_controller(left_tracker,at)
		await physics(2)
		away(left_tracker)
		await physics(2)
	check(pulses.is_empty() and int(audio.played.get("vr_hover",0))==hover_count,"Krátké chvění přes hranu prvku je bez odezvy")
	point_controller(left_tracker,at)
	await physics(15)
	await frames(4)
	check(pulses==[[rig.left,"vr_hover"]] and int(audio.played.get("vr_hover",0))==hover_count+1,"Stabilní najetí vydá jediný tik a puls do mířící levé ruky")
	await physics(12)
	check(pulses.size()==1 and int(audio.played.get("vr_hover",0))==hover_count+1,"Stálý paprsek na stejném cíli mlčí")
	var key_count := int(audio.played.get("vr_key",0))
	var hand: XRController3D = rig.left if presses%2==0 else rig.right
	await press_caption("z",12)
	check(field.text=="z" and int(audio.played.get("vr_key",0))==key_count+1,"Jeden skutečně zapsaný znak má jedno cvaknutí i při držení spouště")
	check(pulses.filter(func(pulse): return pulse[1]=="vr_key")==[[hand,"vr_key"]],"Cvaknutí klávesy má puls právě v ruce, která ji stiskla")
	rig.settings.haptics = false
	await physics(8)
	await press_caption("a")
	check(field.text=="za" and int(audio.played.get("vr_key",0))==key_count+2,"Vypnuté vibrace zachovají zvuk i psaní")
	check(pulses.filter(func(pulse): return pulse[1]=="vr_key").size()==1,"Vypnuté vibrace nepřidají puls klávesy")
	rig.settings.haptics = true
	rig.haptic_requested.disconnect(on_pulse)
	field.text = ""

func form_field():
	var talk = shell.ui.game.conversation
	talk.progress.intro_seen = true
	talk.progress.settings.autoplay = false
	check(shell.start_conversation(talk.catalog.conversations[0].id,"learn",true),"Rozhovor s vlastními odpověďmi")
	await frames()
	shell.world.conversation_room.interact("write")
	await frames()
	check(shell.ui.get_viewport()==rig.monitor.viewport and shell.conversation_screen.page=="write","Psaní odpovědi je ve VR panelu")
	var field: LineEdit=shell.conversation_screen.answer_field
	field.text=""
	var submitted=[0]
	field.text_submitted.connect(func(_value): submitted[0]+=1)
	await click_field(field,"formulář")
	await feedback_checks(field)
	await type_by_ray("Pc-Žák1x","formulář")
	check(field.text=="Pc-Žák1x","Paprsek a trigger napsaly text s diakritikou a velkými písmeny: "+field.text)
	await press_caption("Smazat")
	check(field.text=="Pc-Žák1","Smazat odebere jeden znak: "+field.text)
	# One-shot Shift and CAPS.
	await press_caption("Shift")
	await press_caption("A")
	await press_caption("b")
	check(field.text.ends_with("Ab") and not keyboard.shifted,"Shift platí jen pro jedno písmeno")
	await press_caption("Shift"); await press_caption("Shift")
	check(keyboard.caps,"Dvojí Shift zapne CAPS")
	await press_caption("C"); await press_caption("D")
	check(field.text.ends_with("CD"),"CAPS píše velká písmena")
	await press_caption("CAPS")
	check(not keyboard.caps and key_button("e")!=null,"CAPS jde vypnout")
	# Caret and selection keys.
	await press_caption("←"); await press_caption("←")
	await press_caption("x")
	check(field.text.ends_with("AbxCD"),"Šipka posune kurzor a text se vloží na místo kurzoru: "+field.text)
	await press_caption("Shift"); await press_caption("←")
	check(field.has_selection() and field.get_selected_text()=="x","Shift + šipka vybere znak")
	await press_caption("Smazat")
	check(field.text.ends_with("AbCD") and not field.has_selection(),"Smazat odstraní výběr")
	await capture("form-keyboard")
	# Holding Smazat repeats it.
	var before=field.text.length()
	await press_caption("Smazat",60)
	check(field.text.length()<=before-3,"Podržené Smazat maže opakovaně (%d → %d)" % [before,field.text.length()])
	await press_caption("Zavřít")
	await frames(2)
	check(not keyboard.visible and rig.monitor.viewport.gui_get_focus_owner()==null,"Zavřít skryje klávesnici a uvolní fokus")
	await frames(4)
	check(not keyboard.visible,"Zavřená klávesnice se sama neotevře")
	await click_field(field,"odpověď znovu")
	await press_caption("Enter")
	await frames(2)
	check(submitted[0]==1,"Enter odešle vlastní odpověď")
	# A new answer field after an unclear answer takes the focus again (retype).
	var next_field = shell.conversation_screen.answer_field
	check(not keyboard.visible or (is_instance_valid(next_field) and rig.monitor.viewport.gui_get_focus_owner()==next_field),"Po Enteru je klávesnice zavřená, nebo u nového pole odpovědi")
	check(rig.focused and shell.mode!="pause","Po Enteru hra není v pauze ani bez fokusu")
	talk.cancel(); shell.world.conversation_room.cancel()
	shell.return_to_world()
	await frames()

func spin_field():
	shell.open_app("Ovládání")
	await frames()
	var spin := SpinBox.new()
	spin.max_value = 20
	spin.value = 3
	spin.position = Vector2(560,420)
	spin.size = Vector2(240,60)
	keyboard.get_parent().add_child(spin)
	await frames(2)
	var line: LineEdit=spin.get_line_edit()
	await click_field(spin,"číselné pole")
	await press_caption("Smazat",40)
	check(line.text=="","Podržené Smazat vymaže číselné pole: "+line.text)
	await type_by_ray("6","číselné pole")
	check(line.text=="6","Číslo napsané paprskem: "+line.text)
	await press_caption("Enter")
	await frames(2)
	check(is_equal_approx(spin.value,6.0) or spin.value==spin.max_value or spin.value==spin.min_value,"Enter převzal hodnotu SpinBox: "+str(spin.value))
	check(not keyboard.visible,"Enter v číselném poli zavře klávesnici")
	spin.queue_free()
	shell.return_to_world()
	await frames()

func search_field():
	var key=""
	shell.open_pause_materials()
	await frames()
	for candidate in shell.ui.ui_targets:
		if str(candidate).begins_with("search:") and shell.ui.ui_targets[candidate].is_visible_in_tree(): key=candidate
	check(key!="","Studijní materiály mají hledání")
	if key=="": return
	var query=key.trim_prefix("search:")
	var search: LineEdit=shell.ui.ui_targets[key]
	search.text=""; shell.ui.search_queries[query]=""
	await click_field(search,"hledání "+key)
	await type_by_ray("čas","hledání")
	await frames(3)
	check(shell.ui.search_queries[query]=="čas","Hledání po překreslení po každém znaku: "+str(shell.ui.search_queries[query]))
	check(keyboard.visible and rig.monitor.viewport.gui_get_focus_owner()==shell.ui.ui_targets[key],"Klávesnice zůstává u nového pole hledání")
	await press_caption("Smazat")
	await frames(3)
	check(shell.ui.search_queries[query]=="ča","Smazat v hledání")
	await press_caption("Zavřít")
	shell.ui.search_queries[query]=""; shell.ui.draw_ui()
	await frames()
