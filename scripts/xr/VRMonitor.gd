extends Node3D

const PIXELS = Vector2i(1600,1200)
const WORK_HEIGHT = 900
const DIMENSIONS = Vector2(1.76,1.32)
# Static walls (1) and interactable furniture/devices (4) must not cut the panel.
const OBSTACLE_MASK = 5
const PANEL_MARGIN = 0.08
const MIN_DISTANCE = 0.45
# The panel is drawn after the whole world and without the depth test, so
# floating signs, device labels, arrows or thin decorations closer than the
# panel can never cover the menu. Hands, rays and the cursor use a higher
# priority (XRPlayer.OVERLAY_PRIORITY) so the player can still aim.
const RENDER_PRIORITY = 120
# The small read-only caption can cover a beam crossing its lettering.
# Active ray targets still sit below the aiming rays.
const HINT_PRIORITY = 126
const HINT_SCALE = 2.35
const HINT_GAP = 8.0
# Scrolling in VR (audit 2.3.0): the stick scrolls continuously and in
# proportion to its deflection; holding the trigger on a list and moving the
# ray drags the content like a phone (the button under the ray is not pressed).
const SCROLL_SPEED = 1600.0
const SCROLL_DEADZONE = 0.15
const DRAG_START = 22.0
# Readability: the panel never covers less than ~63° of view (width/distance
# >= 0.7). A small panel far away (0.8× at 2.0 m) made 16 px text ~0.4° and
# practically unreadable; it is enlarged instead (default 1.0× at 1.25 m: 0.8).
const MIN_WIDTH_PER_DISTANCE = 0.7
var panel_scale = 1.0
var viewport: SubViewport
var screen: MeshInstance3D
var context_hint
var context_card: Control
var extended_content: Control:
	set(content):
		if is_instance_valid(extended_content) and extended_content != content:
			extended_content.offset_bottom = 0
		extended_content = content
var controller_materials := {}
var keyboard
var cursor: ColorRect
var last_pixel = Vector2(-1,-1)
var pointer_down = false
var dimensions = DIMENSIONS
var distance_from_head = 1.25
var press_pixel = Vector2(-1,-1)
var drag_target: Control
var dragging = false
var stick_target: Control
var wheel_time = 0.0

func configure(settings):
	cancel_press()
	panel_scale=effective_scale(settings.panel_scale,settings.panel_distance)
	dimensions=DIMENSIONS*panel_scale
	distance_from_head=settings.panel_distance
	if is_instance_valid(screen): screen.mesh.size=dimensions
	update_controller_depth()

static func effective_scale(scale_value: float, distance: float) -> float:
	return maxf(scale_value,MIN_WIDTH_PER_DISTANCE*distance)

func _ready():
	viewport = SubViewport.new()
	viewport.name = "AdministrationViewport"
	viewport.size = PIXELS
	# Transparent panel background (user report 21. 11.: the pause showed a big
	# black box and menus had an empty grey strip below them). Only real UI is
	# visible: the compact pause card floats, the keyboard strip (900–1200 px)
	# appears only with the keyboard; work screens keep an opaque backing.
	viewport.transparent_bg = true
	viewport.disable_3d = true
	viewport.gui_embed_subwindows = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	screen = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = dimensions
	screen.mesh = quad
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = viewport.get_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Alpha pass (the content is fully opaque) + no depth test + high priority:
	# drawn on top of every world object, including transparent Label3D signs.
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = RENDER_PRIORITY
	screen.material_override = material
	screen.set_meta("pico_keep",true)
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screen)
	var layer=CanvasLayer.new()
	layer.layer=2
	viewport.add_child(layer)
	keyboard = preload("res://scripts/xr/VirtualKeyboard.gd").new()
	keyboard.viewport = viewport
	layer.add_child(keyboard)
	# The menu uses the top 1600×900; the keyboard fills the strip below it, so
	# it never covers the edited field or the work area.
	keyboard.size = keyboard.KEYBOARD_SIZE
	keyboard.position = Vector2((PIXELS.x-keyboard.KEYBOARD_SIZE.x)*0.5,PIXELS.y-keyboard.KEYBOARD_SIZE.y)
	cursor = ColorRect.new()
	cursor.color = Color("ffe18b")
	cursor.size = Vector2(10,10)
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cursor)
	context_hint = preload("res://scripts/xr/VRHintPlate.gd").new()
	add_child(context_hint)
	context_hint.build(HINT_PRIORITY)

func place_in_front(head: Camera3D):
	cancel_press()
	var origin: Vector3 = head.global_position
	var target: Vector3 = origin-head.global_basis.z*distance_from_head
	target.y = maxf(target.y,0.85)
	# Walls, desks or racks closer than the panel would cut through the menu
	# ("a wall texture inside the menu"). Move the panel in front of them and
	# shrink it by the same factor, so it keeps its apparent size.
	var fit: float = clear_fraction(origin,target)
	dimensions = DIMENSIONS*panel_scale*fit
	if is_instance_valid(screen): screen.mesh.size = dimensions
	global_position = origin+(target-origin)*fit
	# A world anchored screen stays still when the player turns their head.
	look_at(origin,Vector3.UP,true)
	update_controller_depth()

func update_controller_depth(material: ShaderMaterial = null):
	if material != null:
		material.set_shader_parameter("world_to_panel", global_transform.affine_inverse())
		material.set_shader_parameter("panel_size", dimensions)
		return
	for shared: ShaderMaterial in controller_materials.values():
		update_controller_depth(shared)

func set_context_hint(title: String, detail: String):
	context_hint.show_hint(title, detail)
	context_hint.visible = title != ""

# Fraction (0..1] of the way to `target` that is free for the whole panel:
# rays from the eye through the centre, corners and edge midpoints.
func clear_fraction(origin: Vector3, target: Vector3) -> float:
	if not is_inside_tree(): return 1.0
	var offset: Vector3 = target-origin
	var length: float = offset.length()
	if length < 0.01: return 1.0
	var facing := Basis.looking_at(offset,Vector3.UP)
	var half: Vector2 = DIMENSIONS*panel_scale*0.5
	var space := get_world_3d().direct_space_state
	var fraction := 1.0
	for x in [-1.0,0.0,1.0]:
		for y in [-1.0,0.0,1.0]:
			var point: Vector3 = target+facing.x*half.x*x+facing.y*half.y*y
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,point,OBSTACLE_MASK))
			if hit.is_empty(): continue
			var along: float = origin.distance_to(hit.position)/origin.distance_to(point)
			fraction = minf(fraction,along-PANEL_MARGIN/length)
	return clampf(fraction,MIN_DISTANCE/length,1.0)

# Distance along the ray to the panel surface, or -1 when the ray misses it.
func ray_distance(ray_origin: Vector3, ray_direction: Vector3) -> float:
	if not visible or pixel_at(ray_origin,ray_direction).x < 0: return -1.0
	var from = to_local(ray_origin)
	var direction = global_basis.inverse()*ray_direction
	return (-from.z/direction.z)*ray_direction.length()

func pixel_at(ray_origin: Vector3, ray_direction: Vector3) -> Vector2:
	var from = to_local(ray_origin)
	var direction = global_basis.inverse()*ray_direction
	if direction.z >= -0.0001: return Vector2(-1,-1)
	var distance = -from.z/direction.z
	if distance < 0.0 or distance > 4.0: return Vector2(-1,-1)
	var hit_position = from+direction*distance
	var uv = Vector2(hit_position.x/dimensions.x+0.5,0.5-hit_position.y/dimensions.y)
	if uv.x < 0 or uv.y < 0 or uv.x > 1 or uv.y > 1: return Vector2(-1,-1)
	return uv*Vector2(PIXELS)

func point(pixel: Vector2):
	cursor.visible = pixel.x >= 0
	if pointer_down and pixel.x >= 0 and is_instance_valid(drag_target) and drag_target.is_visible_in_tree():
		var moved: Vector2 = pixel-press_pixel
		if not dragging and absf(moved.y) > DRAG_START and absf(moved.y) > absf(moved.x)*1.2:
			dragging = true
			release_outside()
		if dragging:
			# The content follows the ray, as when dragging a list on a phone.
			scroll_pixels(drag_target,last_pixel.y-pixel.y)
			cursor.position = pixel-Vector2(5,5)
			last_pixel = pixel
			return
	if pixel.x < 0:
		last_pixel=pixel
		var outside=InputEventMouseMotion.new()
		outside.position=pixel
		outside.global_position=pixel
		outside.button_mask=MOUSE_BUTTON_MASK_LEFT if pointer_down else 0
		viewport.push_input(outside,true)
		return
	cursor.position = pixel-Vector2(5,5)
	var event = InputEventMouseMotion.new()
	event.position = pixel
	event.global_position = pixel
	event.relative = pixel-last_pixel if last_pixel.x >= 0 else Vector2.ZERO
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pointer_down else 0
	last_pixel = pixel
	viewport.push_input(event,true)

func cancel_press():
	# Release outside the UI: releasing over the old target would activate it.
	if is_instance_valid(viewport): point(Vector2(-1,-1))
	click(false)

func click(pressed: bool):
	if pressed and last_pixel.x < 0: return
	if not pressed and not pointer_down: return
	if not pressed and dragging:
		# The press was already released outside the UI when the drag began.
		pointer_down = false
		dragging = false
		drag_target = null
		return
	pointer_down = pressed
	if pressed:
		press_pixel = last_pixel
		dragging = false
		drag_target = drag_candidate()
	else:
		drag_target = null
	var event = InputEventMouseButton.new()
	event.position = last_pixel
	event.global_position = last_pixel
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	viewport.push_input(event,true)

# Cancels the pending press: the button under the ray must not activate when
# the gesture turns into a drag.
func release_outside():
	var outside = InputEventMouseMotion.new()
	outside.position = Vector2(-1,-1)
	outside.global_position = Vector2(-1,-1)
	outside.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(outside,true)
	var release = InputEventMouseButton.new()
	release.position = Vector2(-1,-1)
	release.global_position = Vector2(-1,-1)
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	viewport.push_input(release,true)

static func vertical_bar(control) -> ScrollBar:
	if control is ScrollContainer or control is RichTextLabel or control is ItemList or control is TextEdit:
		if control is ScrollContainer and control.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED: return null
		var bar: ScrollBar = control.get_v_scroll_bar()
		if bar != null and bar.max_value-bar.page > bar.min_value+1.0: return bar
	return null

# Nearest scrollable ancestor of a control (the list under the ray).
static func scroll_owner(control) -> Control:
	var current = control
	while current is Control:
		if vertical_bar(current) != null: return current
		current = current.get_parent()
	return null

func hovered() -> Control:
	return viewport.gui_get_hovered_control() if last_pixel.x >= 0 else null

func hover_action() -> Control:
	var control := hovered()
	while control != null and control.is_visible_in_tree():
		if control is BaseButton: return null if control.disabled else control
		if control is LineEdit or control is TextEdit: return control if control.editable else null
		if control is Slider or control is SpinBox or control is ScrollBar or control is ItemList or control is Tree: return control
		control = control.get_parent() as Control
	return null

# A drag starts on lists, cards and buttons, never on controls that use the
# drag themselves (text selection, sliders, scroll bars) or on the keyboard.
func drag_candidate() -> Control:
	var control = hovered()
	if control == null or keyboard.is_ancestor_of(control) or control == keyboard: return null
	var current = control
	while current is Control:
		if current is LineEdit or current is TextEdit or current is Range or (current is RichTextLabel and current.selection_enabled): return null
		if vertical_bar(current) != null: return current
		current = current.get_parent()
	return null

func scroll_pixels(target: Control, pixels: float):
	if target is TextEdit:
		target.scroll_vertical += pixels/maxf(float(target.get_line_height()),1.0)
		return
	var bar: ScrollBar = vertical_bar(target)
	if bar != null: bar.value = clampf(bar.value+pixels,bar.min_value,bar.max_value-bar.page)

func popup_open() -> bool:
	for window in viewport.get_embedded_subwindows():
		if window.visible and window is Popup: return true
	return false

# Largest scrollable area on the panel: the stick scrolls the page even when
# the ray points at its heading or at an empty part of the panel.
func page_scroller() -> Control:
	var best: Control = null
	var best_area = 0.0
	for container in viewport.find_children("*","ScrollContainer",true,false):
		if not container.is_visible_in_tree() or vertical_bar(container) == null or keyboard.is_ancestor_of(container): continue
		var area: float = container.get_global_rect().get_area()
		if area > best_area: best = container; best_area = area
	return best

# Joystick: smooth scrolling proportional to the deflection. Pushing up shows
# the content above (like the mouse wheel up).
func scroll_stick(axis: float, delta: float):
	var amount: float = absf(axis)
	if amount < SCROLL_DEADZONE:
		stick_target = null
		wheel_time = 0.0
		return
	var strength: float = pow((amount-SCROLL_DEADZONE)/(1.0-SCROLL_DEADZONE),1.6)
	if popup_open() or dragging:
		# Drop-down lists are separate embedded windows: they use wheel steps.
		wheel_time -= delta
		if wheel_time <= 0.0 and not dragging:
			scroll(axis)
			wheel_time = lerpf(0.18,0.05,strength)
		return
	var target: Control = scroll_owner(hovered())
	if target == null:
		if not is_instance_valid(stick_target) or not stick_target.is_visible_in_tree(): stick_target = page_scroller()
		target = stick_target
	if target == null: return
	scroll_pixels(target,-signf(axis)*maxf(strength,0.04)*SCROLL_SPEED*delta)

func scroll(amount: float):
	if last_pixel.x < 0: return
	for pressed in [true,false]:
		var event = InputEventMouseButton.new()
		event.position = last_pixel
		event.button_index = MOUSE_BUTTON_WHEEL_UP if amount > 0 else MOUSE_BUTTON_WHEEL_DOWN
		event.pressed = pressed
		viewport.push_input(event,true)

func _process(_delta):
	if not visible: return
	keyboard.track_focus()
	var work_bottom := WORK_HEIGHT
	if is_instance_valid(extended_content):
		if not keyboard.visible: work_bottom = PIXELS.y
		# Leave the keyboard strip below the panel. Its inner scroll area resizes.
		var extension := work_bottom - WORK_HEIGHT
		if extended_content.offset_bottom != extension: extended_content.offset_bottom = extension
	if context_hint.visible:
		# Dock the entire caption beyond the visible content. Keeping the
		# measured gap outside the lowest control also works with the keyboard.
		var factor: float = dimensions.x / DIMENSIONS.x * HINT_SCALE
		context_hint.scale = Vector3.ONE * factor
		var bottom := float(work_bottom)
		if is_instance_valid(context_card) and context_card.is_visible_in_tree():
			bottom = context_card.get_global_rect().end.y
		if keyboard.visible:
			bottom = maxf(bottom, keyboard.get_global_rect().end.y)
		var half_height: float = context_hint.HEIGHT * HINT_SCALE * PIXELS.y / (DIMENSIONS.y * 2.0)
		var row := bottom + half_height + HINT_GAP
		context_hint.position = Vector3(0, (0.5 - row / PIXELS.y) * dimensions.y, 0.002)

func _input(event):
	# Physical/Bluetooth keyboards use the same control as the virtual keys.
	if not visible or not event is InputEventKey or event.keycode in [KEY_ESCAPE,KEY_F11]: return
	var focus=viewport.gui_get_focus_owner()
	if focus is TextEdit or focus is LineEdit:
		viewport.push_input(event,true)
		get_viewport().set_input_as_handled()
