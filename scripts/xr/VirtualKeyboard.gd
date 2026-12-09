extends PanelContainer

signal key_activated

# In-game keyboard for the VR menu panel (SubViewport 1600×1200).
# Keys are ray targets: at least 48 px high with 10 px gaps (≈2° / 0.4° at the
# default panel), and they act on trigger press, so hand jitter during the
# press cannot cancel a key. The Android/PICO system keyboard is disabled for
# every text field in VR (see XRPlayer.disable_system_keyboard): it is a system
# overlay that takes OpenXR session focus away from the game.

const KEY_HEIGHT = 48
const GAP = 10
const MARGIN = 6
const GRID_UNITS = 18
const KEYBOARD_SIZE = Vector2(1560,KEY_HEIGHT*5+GAP*4+MARGIN*2)
const DIGIT_ROW = "1234567890-=+*/\\"
const CZECH_ROW = "ěščřžýáíéúůóďťň-"
const ROW_TWO = "qwertyuiop()[]{}<>"
const ROW_THREE = "asdfghjkl:;\"'#$"
const ROW_FOUR = "zxcvbnm,._?!@%&|"
const REPEAT_DELAY = 0.45
const REPEAT_INTERVAL = 0.07
const DOUBLE_SHIFT = 0.45
const LOST_FOCUS_FRAMES = 6

var viewport: SubViewport
var target: Control
var shifted = false
var caps = false
var czech = false
var rows: VBoxContainer
var letter_keys = []
var digit_keys = []
var shift_key: Button
var czech_key: Button
var repeat_key: Button
var repeat_time = 0.0
var last_shift_time = -10.0
var lost_frames = 0
var styles = {}

func _ready():
	custom_minimum_size = KEYBOARD_SIZE
	size = KEYBOARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI","Noto Sans","DejaVu Sans"])
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 24
	var back = StyleBoxFlat.new()
	back.bg_color = Color(0.035,0.06,0.08,1.0)  # opaque: the VR panel background is transparent
	back.border_color = Color("5fe4ce")
	back.border_width_top = 2
	back.corner_radius_top_left = 10; back.corner_radius_top_right = 10
	back.content_margin_left = MARGIN; back.content_margin_right = MARGIN
	back.content_margin_top = MARGIN; back.content_margin_bottom = MARGIN
	add_theme_stylebox_override("panel",back)
	for kind in ["char","command","active"]:
		styles[kind] = {}
		for state in ["normal","hover","pressed"]: styles[kind][state] = key_style(kind,state)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation",GAP)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rows)
	draw_keys()
	hide()

func key_style(kind: String, state: String) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(7)
	style.set_border_width_all(1)
	style.bg_color = {"char":Color("1b2b36"),"command":Color("243746"),"active":Color("8a6f3c")}[kind]
	style.border_color = Color("3a5666")
	if state == "hover":
		# The ray hovers a key before the trigger: a clear cyan outline shows
		# exactly which key will be typed.
		style.bg_color = style.bg_color.lightened(0.18)
		style.border_color = Color("5fe4ce")
		style.set_border_width_all(3)
	elif state == "pressed":
		style.bg_color = Color("5fe4ce")
		style.border_color = Color("e8fffb")
	return style

func unit_width(units: float) -> float:
	var unit = (KEYBOARD_SIZE.x-MARGIN*2-GAP*(GRID_UNITS-1))/float(GRID_UNITS)
	return unit*units+GAP*(units-1.0)

func draw_keys():
	for c in rows.get_children(): rows.remove_child(c); c.queue_free()
	letter_keys.clear()
	digit_keys.clear()
	var first = new_row()
	for i in DIGIT_ROW.length(): digit_keys.append(add_char(first,DIGIT_ROW[i]))
	add_key(first,"Smazat",2,"command",func(): send_key(KEY_BACKSPACE)).set_meta("repeat",true)
	var second = new_row()
	for letter in ROW_TWO: add_char(second,letter)
	var third = new_row()
	for letter in ROW_THREE: add_char(third,letter)
	add_key(third,"Enter",3,"command",press_enter)
	var fourth = new_row()
	shift_key = add_key(fourth,"Shift",2,"command",press_shift)
	for letter in ROW_FOUR: add_char(fourth,letter)
	var fifth = new_row()
	czech_key = add_key(fifth,"ěšč",2,"command",toggle_czech)
	add_key(fifth,"Tab",2,"command",press_tab)
	for letter in "~^`": add_char(fifth,letter)
	add_key(fifth,"Mezera",6,"command",func(): type_text(" "))
	add_key(fifth,"←",1.5,"command",func(): move_caret(KEY_LEFT))
	add_key(fifth,"→",1.5,"command",func(): move_caret(KEY_RIGHT))
	add_key(fifth,"Zavřít",2,"command",dismiss)
	refresh_labels()

func new_row() -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation",GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(row)
	return row

func add_char(row, letter: String) -> Button:
	var key = add_key(row,letter,1,"char",Callable())
	key.set_meta("char",letter)
	key.pressed.connect(activate_key.bind(func(): type_text(key.text)))
	if letter.to_upper() != letter: letter_keys.append(key)
	return key

func add_key(row, caption: String, units: float, kind: String, action: Callable) -> Button:
	var key = Button.new()
	key.text = caption
	key.custom_minimum_size = Vector2(unit_width(units),KEY_HEIGHT)
	key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	key.clip_text = true
	# Clicking the keyboard must retain the text field's caret and selection.
	key.focus_mode = Control.FOCUS_NONE
	# Act on trigger press: a small hand movement before release cannot cancel it.
	key.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	key.set_meta("kind",kind)
	apply_style(key,kind)
	if kind == "command": key.add_theme_font_size_override("font_size",21)
	key.add_theme_color_override("font_color",Color("e8f1f4"))
	key.add_theme_color_override("font_hover_color",Color.WHITE)
	key.add_theme_color_override("font_pressed_color",Color("08161b"))
	if action.is_valid(): key.pressed.connect(activate_key.bind(action))
	key.button_down.connect(func(): if key.has_meta("repeat"): repeat_key = key; repeat_time = -REPEAT_DELAY)
	key.button_up.connect(func(): if repeat_key == key: repeat_key = null)
	row.add_child(key)
	return key

func activate_key(action: Callable):
	if not is_visible_in_tree() or not is_instance_valid(target) or not editable_text(target): return
	action.call()
	key_activated.emit()

func apply_style(key: Button, kind: String):
	key.add_theme_stylebox_override("normal",styles[kind].normal)
	key.add_theme_stylebox_override("hover",styles[kind].hover)
	key.add_theme_stylebox_override("pressed",styles[kind].pressed)
	key.add_theme_stylebox_override("hover_pressed",styles[kind].pressed)

func refresh_labels():
	var upper = shifted or caps
	for i in digit_keys.size():
		var key: Button = digit_keys[i]
		var value = (CZECH_ROW if czech else DIGIT_ROW)[i]
		key.text = value.to_upper() if upper else value
	for key in letter_keys: key.text = key.get_meta("char").to_upper() if upper else key.get_meta("char")
	if is_instance_valid(shift_key):
		shift_key.text = "CAPS" if caps else "Shift"
		apply_style(shift_key,"active" if upper else "command")
	if is_instance_valid(czech_key):
		czech_key.text = "123" if czech else "ěšč"
		apply_style(czech_key,"active" if czech else "command")

func press_shift():
	var now = Time.get_ticks_msec()/1000.0
	if caps: caps = false; shifted = false
	elif shifted and now-last_shift_time < DOUBLE_SHIFT: caps = true; shifted = false
	else: shifted = not shifted
	last_shift_time = now
	refresh_labels()

func toggle_czech():
	czech = not czech
	refresh_labels()

# One-shot Shift (as on a phone): it applies to the next key only.
func consume_shift():
	if shifted:
		shifted = false
		refresh_labels()

func dismiss():
	repeat_key = null
	if is_instance_valid(target): target.release_focus()
	target = null
	hide()

static func editable_text(control) -> bool:
	return (control is LineEdit or control is TextEdit) and control.editable and control.is_visible_in_tree()

func track_focus():
	var focus = viewport.gui_get_focus_owner()
	if editable_text(focus):
		target = focus
		lost_frames = 0
		show()
		return
	if focus != null and focus != target:
		# Focus moved to a button, list or another non-text control.
		target = null
		hide()
		return
	if is_instance_valid(target) and target.is_visible_in_tree(): return
	# Search fields and the terminal redraw the page and focus a new field a
	# frame later; a short grace period avoids a visible keyboard blink.
	lost_frames += 1
	if lost_frames > LOST_FOCUS_FRAMES:
		target = null
		hide()

func _process(delta):
	if repeat_key == null or not visible: return
	if not is_instance_valid(repeat_key) or not repeat_key.is_hovered(): repeat_key = null; return
	repeat_time += delta
	while repeat_time >= REPEAT_INTERVAL:
		repeat_time -= REPEAT_INTERVAL
		send_key(KEY_BACKSPACE)

# Godot 4.7 LineEdit leaves editing mode after Enter submits; Backspace, arrows
# and the next Enter are then ignored. Each key re-enters editing first.
func prepare_target() -> bool:
	if not is_instance_valid(target): return false
	if not target.has_focus(): target.grab_focus()
	if target is LineEdit and not target.is_editing(): target.edit()
	return true

func type_text(value: String):
	if not prepare_target(): return
	if target is LineEdit:
		if target.has_selection(): target.delete_text(target.get_selection_from_column(),target.get_selection_to_column())
		target.insert_text_at_caret(value)
		target.text_changed.emit(target.text)
	elif target is TextEdit:
		if target.has_selection(): target.delete_selection()
		target.insert_text_at_caret(value)
	if value.strip_edges() != "": consume_shift()

func send_key(code: Key, shift: bool = false):
	if not prepare_target(): return
	for pressed in [true,false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = pressed
		viewport.push_input(event,true)

func move_caret(code: Key):
	# Shift + arrow extends the selection, like a physical keyboard.
	send_key(code,shifted or caps)
	consume_shift()

func press_enter():
	var field = target
	send_key(KEY_ENTER)
	consume_shift()
	# A one-line field that is still focused after Enter (a form value, a serial
	# number, a SpinBox) is finished: close the keyboard so the form's buttons
	# are free. The terminal and searches redraw and focus a new field, which
	# keeps the keyboard; multi-line editors insert a new line.
	if field is LineEdit and is_instance_valid(field) and field.has_focus(): dismiss()

func press_tab():
	if not prepare_target(): return
	if target is TextEdit:
		send_key(KEY_TAB)
		return
	# A one-line field moves to the next field of the form.
	var next = target.find_next_valid_focus()
	if next != null and next != target: next.grab_focus()
