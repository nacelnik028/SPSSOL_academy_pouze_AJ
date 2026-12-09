extends Control

# Thin controller of the 2D screens of 04 (selection, PC conversation dock,
# own answer, summary, VR "Více…", results). Pages are drawn by the static
# ConversationPresentation (AGENTS.md: Struktura UI). On the PC the
# conversation runs in a docked panel over the lower part of the screen (the
# character and the bubble stay visible above it); in VR the same pages show
# on the VR panel (VRMonitor) only on request.

const Presentation = preload("res://scripts/english/conversation/ConversationPresentation.gd")
var shell
var page := "select"
var env := "hotel"
var conversation_id := ""
var mode := "learn"
var open_answers := false
var buttons: Array = []
var selection_scroll: ScrollContainer
var selection_controls: Dictionary = {}
var selection_offset := 0
var selection_focus := ""
var ai_offer_visible := false
var answer_field: LineEdit
var last_dispatch := -1000
var ai_selected := false
var ai_meter: ProgressBar
var teacher_access := false
var teacher_busy := false
var teacher_next_pin := 0
var content_notice := ""
const AI_PAGES := "res://scripts/english/conversation/ai/AiConversationPresentation.gd"

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = shell.ui.theme
	if page=="select" and conversation_id.is_empty():
		var saved: Dictionary = shell.conversation_selections.get(env,{})
		conversation_id = saved.get("id","")
		mode = saved.get("mode","learn")
		open_answers = saved.get("open",open_answers)
		ai_selected = saved.get("ai",false)
		selection_offset = saved.get("offset",0)
		selection_focus = saved.get("focus","")
	draw()

func manager():
	return shell.ui.game.conversation

func room():
	return shell.world.conversation_room

func draw():
	if page=="select" and is_instance_valid(selection_scroll):
		Presentation.update_selection(self)
		return
	selection_scroll = null
	selection_controls.clear()
	for child in get_children(): remove_child(child); child.queue_free()
	buttons.clear()
	answer_field = null
	ai_meter = null
	match page:
		"dock":
			if manager().ai_active(): load(AI_PAGES).talk(self,Presentation,true)
			else: Presentation.dock(self)
		"ai_full": load(AI_PAGES).talk(self,Presentation,false)
		"ai_write": load(AI_PAGES).write(self,Presentation)
		"ai_notice": load(AI_PAGES).notice(self,Presentation)
		"ai_teacher": load(AI_PAGES).teacher(self,Presentation)
		"write": Presentation.write(self)
		"summary": Presentation.summary(self)
		"more": Presentation.more(self)
		"results": Presentation.results(self)
		"content": Presentation.content(self)
		_: Presentation.select(self)
	link_focus()
	if is_instance_valid(selection_scroll):
		restore_selection(selection_scroll)
		probe_ai()
	elif get_child_count()>0: call_deferred("focus_first",get_child(0).get_instance_id())

func link_focus():
	var available := buttons.filter(func(control): return control.visible and not (control is BaseButton and control.disabled))
	for i in available.size():
		var button: Control = available[i]
		button.focus_neighbor_top = button.get_path_to(available[(i-1+available.size())%available.size()])
		button.focus_neighbor_bottom = button.get_path_to(available[(i+1)%available.size()])

func remember_selection():
	if page!="select" or not is_instance_valid(selection_scroll): return
	selection_offset = selection_scroll.scroll_vertical
	var focused := get_viewport().gui_get_focus_owner()
	selection_focus = str(focused.get_meta("selection_key","")) if is_instance_valid(focused) and is_ancestor_of(focused) else ""
	shell.conversation_selections[env] = {"id":conversation_id,"mode":mode,"open":open_answers,"ai":ai_selected,
		"offset":selection_offset,"focus":selection_focus}

func restore_selection(area: ScrollContainer):
	# The new layout queues sorting in its nested containers. Restore after
	# their sizes and the scrollbar range are available.
	await get_tree().process_frame
	if is_inside_tree(): await get_tree().process_frame
	if not is_instance_valid(area) or area != selection_scroll or not is_visible_in_tree(): return
	var bar := area.get_v_scroll_bar()
	area.scroll_vertical = clampi(selection_offset,0,maxi(0,int(bar.max_value-bar.page)))
	if get_viewport().gui_get_focus_owner() == null:
		var key := selection_focus
		if key == "reply:ai" and not ai_offer_visible: key = "reply:choices"
		var focused: Control
		if not key.is_empty():
			for b in buttons:
				if b.visible and b.get_meta("selection_key","") == key and not (b is BaseButton and b.disabled):
					focused = b
					break
		if focused != null: focused.grab_focus()
		elif area.scroll_vertical == 0: focus_first()
		else:
			var body: Control = area.get_child(0)
			var top := area.scroll_vertical
			for b in buttons:
				if not b.visible or not area.is_ancestor_of(b) or b is BaseButton and b.disabled: continue
				var y: float = b.get_global_rect().position.y - body.get_global_rect().position.y
				if y >= top and y < top + area.size.y:
					b.grab_focus()
					break
	# Focus restoration leaves the scroll alone. Later keyboard navigation
	# uses the ordinary ScrollContainer behavior again.
	area.follow_focus = true

func focus_first(expected_root := 0):
	if not is_inside_tree() or not is_visible_in_tree(): return
	if expected_root!=0 and (get_child_count()==0 or get_child(0).get_instance_id()!=expected_root): return
	if is_instance_valid(answer_field): answer_field.grab_focus(); return
	for b in buttons:
		if is_instance_valid(b) and b.is_inside_tree() and b.has_meta("first"): b.grab_focus(); return
	if not buttons.is_empty() and is_instance_valid(buttons[0]) and buttons[0].is_inside_tree(): buttons[0].grab_focus()

# wrap: long full-width buttons (answers, conversation list); buttons in a
# flowing row keep their natural width (wrapping there shrinks them to one letter).
func add_button(parent: Node, text: String, callback: Callable, primary := false, first := false, wrap := false, click := true) -> Button:
	var b: Button = shell.ui.button(text,callback,primary,click)
	b.custom_minimum_size.y = 46
	if wrap:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if first: b.set_meta("first",true)
	parent.add_child(b)
	buttons.append(b)
	return b

func label(parent: Node, text: String, size_value := 18, color := Color("e4edf1")) -> Label:
	var l: Label = shell.ui.label(text,size_value,color)
	parent.add_child(l)
	return l

# One dispatch per 220 ms on top of the revision token (key repeat, double click).
func act(action: String, drawn_token := -1):
	if Time.get_ticks_msec()-last_dispatch < 220: return
	last_dispatch = Time.get_ticks_msec()
	room().interact(action,drawn_token)
	if page in ["dock","write"] and is_inside_tree(): draw()

func start_selected():
	if conversation_id == "" or room().transition_active: return
	remember_selection()
	if ai_selected:
		var service = room().ai_service()
		if service == null or not service.available() or not room().ai_native_available(): return
		if not service.client.settings.agreed:
			page = "ai_notice"
			draw()
			return
		shell.start_conversation(conversation_id,"ai",mode == "learn")
	else: shell.start_conversation(conversation_id,mode,open_answers)

func _unhandled_key_input(event):
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return
	if page != "dock" or is_instance_valid(answer_field) and answer_field.has_focus(): return
	var index := int(event.keycode)-KEY_1
	if index >= 0 and index < 3 and room().choose_index(index):
		get_viewport().set_input_as_handled()
		if is_inside_tree(): draw()

func probe_ai():
	if not room().ai_native_available(): return
	var service = room().ai_service()
	if service == null: return
	if not service.client.health_checked.is_connected(refresh_ai_offer):
		service.client.health_checked.connect(refresh_ai_offer)
	if not service.content_sync.changed.is_connected(refresh_ai_offer):
		service.content_sync.changed.connect(refresh_ai_offer)
	if not service.client.settings.enabled: return
	await service.client.check(manager().catalog)
	# Edition AI on PICO: the teacher folder of the school server (ContentSync).
	if await service.sync_content():
		content_synced()
		return
	refresh_ai_offer()

# The catalogue was reloaded from the server's folder: rebuild the selection
# (status line, conversations) and check the server again with the new content.
func content_synced():
	if not is_inside_tree() or page != "select" or shell.conversation_screen != self: return
	remember_selection()
	selection_scroll = null
	draw()

func refresh_ai_offer():
	if not is_inside_tree() or not is_visible_in_tree() or page!="select" or shell.conversation_screen!=self: return
	if room().transition_active or not is_instance_valid(selection_scroll): return
	Presentation.update_reply_choices(self)

func confirm_ai_notice():
	var settings = room().ai_room.client.settings
	settings.agreed = true
	if settings.write() != OK:
		settings.agreed = false
		label(self,"Potvrzení se nepodařilo uložit. Zkus to znovu.",16,Color("f3d598"))
		return
	start_selected()

func teacher_request(action, active, url_field, code_field, teacher_field, pin_field, status):
	if teacher_busy: return
	var relay = room().ai_room.client
	var config = relay.settings
	var enabled: bool = active.button_pressed
	var address: String = relay.address(url_field.text,relay.allow_loopback)
	var code: String = code_field.text.strip_edges()
	var teacher: String = teacher_field.text.strip_edges()
	var first: bool = config.pin_hash.is_empty()
	if action=="save" and not first and not enabled:
		var err: Error = config.configure(false,config.server,config.class_code)
		relay.reset()
		status.text = "Režim AI vypnut." if err==OK else "Nastavení se nepodařilo uložit."
		return
	if address.is_empty():
		status.text = relay.explanation("server_address")
		return
	if action!="usage" and code.is_empty():
		status.text = "Zadej kód třídy."
		return
	if (action=="usage" or action=="save" and first) and teacher.is_empty():
		status.text = "Zadej token učitele."
		return
	var pin := str(pin_field.text) if first else ""
	if action=="save" and first and not config.valid_pin(pin):
		status.text = "PIN musí mít 6–12 číslic."
		return
	teacher_busy = true
	status.text = "Ověřuji…"
	var result: Dictionary
	var service = room().ai_service()
	if action=="usage":
		result = await relay.get_usage(address,teacher)
	else:
		result = await relay.test_connection(address,code,manager().catalog,service.can_download())
		if result.ok and action=="save" and first:
			result = await relay.get_usage(address,teacher)
	teacher_busy = false
	if not is_instance_valid(status) or not status.is_inside_tree(): return
	if not result.ok:
		status.text = relay.explanation(result.error)
		return
	if action=="usage":
		status.text = "%d tahů · odhad %.2f Kč z %.2f Kč" % [result.data.get("turns",0),result.data.get("estimated_czk",0),result.data.get("daily_limit_czk",0)]
	elif action=="save":
		if first: config.set_pin(pin)
		var err: Error = config.configure(enabled,address,code)
		if err!=OK and first:
			config.pin_hash = ""
			config.salt = ""
		relay.reset()
		var synced := false
		if err==OK and enabled:
			await relay.check(manager().catalog,true)
			# Edition AI on PICO: the server's teacher folder right after saving.
			synced = await service.sync_content()
			if synced: await relay.check(manager().catalog,true)
		if is_instance_valid(status):
			var note: String = service.content_sync.status_text() if synced or service.content_sync.state in ["error","waiting"] else ""
			status.text = "Nastavení se nepodařilo uložit." if err!=OK else ("Uloženo. "+note).strip_edges()
	else:
		status.text = "Server i kód třídy odpovídají."
		if result.get("content_download",false): status.text += " Obsah učitele se po uložení stáhne ze školního serveru."
