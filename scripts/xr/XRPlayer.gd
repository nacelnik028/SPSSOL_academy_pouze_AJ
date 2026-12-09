extends XROrigin3D

signal haptic_requested(hand: XRController3D, kind: String)

const Geo = preload("res://scripts/world/Geometry.gd")
const Locomotion = preload("res://scripts/xr/Locomotion.gd")
const ControllerVisual = preload("res://scripts/xr/ControllerVisual.gd")
const Guidance = preload("res://scripts/xr/VRGuidance.gd")
const INPUT_BUTTONS := [&"trigger_click", &"grip_click", &"primary_click", &"ax_button", &"by_button", &"menu_button"]
# Above the menu panel (VRMonitor.RENDER_PRIORITY): while the panel is open the
# rays keep their priority so aiming stays visible.
const OVERLAY_PRIORITY = 125
const BEAM_LENGTH = 1.2
const HOVER_DWELL := 0.08
const HAPTICS := {"vr_hover":Vector2(0.14,0.012),"vr_key":Vector2(0.22,0.018),"task_done":Vector2(0.42,0.042)}
var shell
var settings = preload("res://scripts/xr/VRSettings.gd").new()
var monitor
var active = false
var snap_ready = true
var teleporting = false
var teleport_valid = false
var teleport_point = Vector3.ZERO
# Hand whose arc is shown: the walking stick's click, or a stick pushed forward.
var teleport_hand: XRController3D
var stick_teleport_hand: XRController3D
# Button events are written to logcat on the headset (diagnosing controller
# bindings such as the thumbstick click on PICO 4 Ultra Enterprise).
var log_input = OS.has_feature("android") or "--xr-input-log" in OS.get_cmdline_user_args()
var turn_cooldown = 0.0
var scroll_cooldown = 0.0
var marker: MeshInstance3D
var wrist
var guidance = Guidance.new()
var beams = {}
var visuals := {}
var blocked := {}
var pending_actions := {}
var profiles := {}
var logged_poses := {}
var platform_model := ""
var benchmark_plain := false
var head_was_tracked := false
var record_hand: XRController3D
var grip_nodes = {}
var focused = true
var signals_connected = false
var previous_physics_ticks = 60
var teleport_line: MeshInstance3D
var pointer_hand: XRController3D
var world_pointer: XRController3D
var interaction_hand: XRController3D
var hover_candidate := 0
var hover_announced := 0
var hover_dwell := 0.0
var vignette
var teleport_mesh: ImmediateMesh
var teleport_materials = {}
var overlay_parts = []
var overlay_on = false
@onready var head: XRCamera3D = $Head
@onready var left: XRController3D = $LeftHand
@onready var right: XRController3D = $RightHand
@onready var hands: Array[XRController3D] = [left, right]

func _ready():
	settings.load_settings()
	monitor = preload("res://scripts/xr/VRMonitor.gd").new()
	shell.world.add_child(monitor)
	monitor.configure(settings)
	monitor.keyboard.key_activated.connect(key_feedback)
	platform_model = OS.get_model_name().strip_edges() if OS.has_feature("android") else ""
	var accent := StandardMaterial3D.new()
	accent.resource_name = "ControlAccent"
	accent.albedo_color = Color("188d81")
	accent.roughness = 0.55
	accent.emission_enabled = true
	accent.emission = Color("5fe4ce")
	accent.emission_energy_multiplier = 0.25
	var pico := preload("res://scripts/xr/PicoPerformance.gd").wanted()
	if pico: accent.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	for hand in hands:
		blocked[hand] = false
		pending_actions[hand] = {}
		var grip = XRController3D.new()
		grip.tracker = hand.tracker
		grip.pose = "grip"
		add_child(grip)
		grip_nodes[hand] = grip
		var visual := ControllerVisual.new()
		visual.name = "ControllerVisual"
		visual.setup(hand == left, pico, monitor, monitor.controller_materials, accent)
		grip.add_child(visual)
		visuals[hand] = visual
		var beam = Geo.box(hand,Vector3(0,0,-BEAM_LENGTH*0.5),Vector3(0.003,0.003,BEAM_LENGTH),Color("5fe4ce"),0,1)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		register_overlay(beam,Color("7ff5e2"))
		beams[hand] = beam
		hand.button_pressed.connect(func(action): pressed(hand,action))
		hand.button_released.connect(func(action): released(hand,action))
		hand.profile_changed.connect(controller_profile_changed.bind(hand == left))
		hand.tracking_changed.connect(controller_tracking_changed.bind(hand == left, false))
		grip.tracking_changed.connect(controller_tracking_changed.bind(hand == left, true))
	marker = Geo.box(shell.world,Vector3.ZERO,Vector3(0.5,0.012,0.5),Color("5fe4ce"),0,1)
	marker.hide()
	teleport_line=MeshInstance3D.new()
	teleport_line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	teleport_line.set_meta("pico_keep",true)
	teleport_mesh=ImmediateMesh.new()
	teleport_line.mesh=teleport_mesh
	for valid in [true,false]:
		var material=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color=Color("5fe4ce") if valid else Color("f5a567")
		teleport_materials[valid]=material
	shell.world.add_child(teleport_line)
	vignette=preload("res://scripts/xr/ComfortVignette.gd").new()
	head.add_child(vignette)
	wrist = preload("res://scripts/xr/VRHintPlate.gd").new()
	wrist.name = "WristHint"
	add_child(wrist)
	wrist.top_level = true
	wrist.build(0, true)
	guidance.rig = self
	calibrate_height()
	get_tree().node_added.connect(_on_node_added)

func activate(render_xr: bool = true):
	active = true
	focused = true
	head_was_tracked = false
	show()
	shell.world.player.camera.current = false
	head.current = true
	get_viewport().use_xr = render_xr
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	previous_physics_ticks=Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 72
	var interface = XRServer.find_interface("OpenXR")
	if interface != null and interface.is_initialized() and not signals_connected:
		signals_connected=true
		interface.session_focussed.connect(func(): focused=true)
		interface.session_visible.connect(lose_focus)
		interface.session_stopping.connect(lose_focus)
		interface.session_loss_pending.connect(lose_focus)
		interface.session_begun.connect(configure_refresh)
		configure_refresh()
	disable_system_keyboard(shell)
	widen_scrollbars(shell.ui_layer)
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): DisplayServer.virtual_keyboard_hide()
	shell.ui_layer.reparent(monitor.viewport)
	# The opaque UI backing covers only the menu area, not the keyboard strip.
	shell.backing.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	shell.backing.size=Vector2(monitor.PIXELS.x,monitor.WORK_HEIGHT)
	shell.ui.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	shell.ui.size=Vector2(monitor.PIXELS.x,monitor.WORK_HEIGHT)
	shell.ui.scale = Vector2.ONE
	mode_changed()

func deactivate():
	active=false
	clear_gestures()
	guidance.clear()
	set_overlay(false)
	vignette.reset()
	hide()
	monitor.hide()
	monitor.extended_content = null
	cancel_ui_press()
	shell.ui_layer.reparent(shell)
	shell.backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.ui.sync_display_layout()
	get_viewport().use_xr=false
	shell.world.player.camera.current=true
	Engine.physics_ticks_per_second=previous_physics_ticks

# The Android/PICO system keyboard opens on focus of any text field. It is a
# system overlay: the OpenXR session drops from FOCUSED to VISIBLE, lose_focus()
# then ignores every trigger and the in-game keyboard cannot be used. In VR all
# typing goes through VirtualKeyboard.gd, so the system keyboard is disabled for
# every existing and future LineEdit/TextEdit (including SpinBox fields).
static func disable_system_keyboard(node: Node):
	if node is LineEdit or node is TextEdit: node.virtual_keyboard_enabled = false
	for child in node.get_children(true): disable_system_keyboard(child)

func _on_node_added(node: Node):
	if not active: return
	if node is LineEdit or node is TextEdit: node.virtual_keyboard_enabled = false
	elif node is VScrollBar: widen_scrollbar(node)

# The theme's 8 px scroll bars are hard to hit with a ray; in VR they are 20 px.
static func widen_scrollbar(bar: VScrollBar):
	if bar.has_meta("vr_wide"): return
	bar.set_meta("vr_wide",true)
	for style_name in ["scroll","scroll_focus","grabber","grabber_highlight","grabber_pressed"]:
		var style = bar.get_theme_stylebox(style_name)
		if not style is StyleBox: continue
		var wide: StyleBox = style.duplicate()
		wide.content_margin_left = 10
		wide.content_margin_right = 10
		bar.add_theme_stylebox_override(style_name,wide)

static func widen_scrollbars(node: Node):
	if node is VScrollBar: widen_scrollbar(node)
	for child in node.get_children(true): widen_scrollbars(child)

# The aiming rays keep their overlay material. The hand meshes use their
# own depth-tested materials when drawn together with the monitor.
func register_overlay(node: MeshInstance3D, color: Color):
	var overlay = StandardMaterial3D.new()
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.albedo_color = color
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.no_depth_test = true
	overlay.render_priority = OVERLAY_PRIORITY
	node.set_meta("pico_keep",true)
	overlay_parts.append([node,node.material_override,overlay])

func set_overlay(enabled: bool):
	if enabled == overlay_on: return
	overlay_on = enabled
	for part in overlay_parts: part[0].material_override = part[2] if enabled else part[1]
	for hand in hands:
		visuals[hand].set_highlight(&"")
		visuals[hand].set_overlay(enabled)
	wrist.hide()
	monitor.set_context_hint("", "")
	if not enabled:
		for hand in beams: set_beam_length(hand,BEAM_LENGTH)

# Rays end exactly at the panel instead of passing through it.
func set_beam_length(hand: XRController3D, length: float):
	var beam: MeshInstance3D = beams[hand]
	var ratio: float = length/BEAM_LENGTH
	if is_equal_approx(beam.scale.z,ratio): return
	beam.scale = Vector3(1,1,ratio)
	beam.position = Vector3(0,0,-length*0.5)

func configure_refresh():
	var interface = XRServer.find_interface("OpenXR")
	if interface == null or not interface.is_initialized(): return
	var chosen=0.0
	for rate in interface.get_available_display_refresh_rates():
		if absf(float(rate)-float(settings.refresh_rate))<0.6: chosen=float(rate)
	if chosen>0.0:
		interface.display_refresh_rate=chosen
		# Physics follows the display so hands and walking stay judder-free.
		Engine.physics_ticks_per_second=roundi(chosen)
	# Fixed foveated rendering: full detail in the centre, cheaper periphery.
	if interface.is_foveation_supported(): interface.foveation_level=2; interface.foveation_dynamic=true

func cancel_ui_press():
	monitor.cancel_press()
	pointer_hand=null
	hover_candidate = 0
	hover_announced = 0
	hover_dwell = 0.0

func has_head_tracking() -> bool:
	var tracker := XRServer.get_tracker("head") as XRPositionalTracker
	return tracker != null and tracker.has_pose("default") and tracker.get_pose("default").has_tracking_data

func accepts_input(hand: XRController3D) -> bool:
	return active and focused and has_head_tracking() and hand.get_has_tracking_data() and not blocked[hand]

func controller_profile_changed(_profile: String, is_left: bool):
	var hand := left if is_left else right
	if is_instance_valid(hand) and is_instance_valid(visuals.get(hand)):
		refresh_profile(hand)

func controller_tracking_changed(tracked: bool, is_left: bool, grip_pose: bool):
	if tracked or not active or not is_instance_valid(monitor): return
	var hand := left if is_left else right
	# XRNode3D can emit tracking_changed while its children are being freed.
	if not is_instance_valid(hand) or not is_instance_valid(visuals.get(hand)) or not is_instance_valid(beams.get(hand)): return
	if grip_pose: cancel_grip(hand)
	else: cancel_hand(hand)

func refresh_profile(hand: XRController3D, force := false):
	if not active: return
	var tracker := XRServer.get_tracker(hand.tracker) as XRControllerTracker
	var profile := tracker.profile if tracker != null else ""
	if not force and profiles.get(hand, null) == profile: return
	profiles[hand] = profile
	var visual = visuals[hand]
	visual.select_profile(profile, platform_model, benchmark_plain)
	if log_input:
		print("XR_CONTROLLER_MODEL hand=%s profile=%s device=%s replica=%s" % [hand.tracker, profile, platform_model, visual.has_replica])

func use_benchmark_controllers(plain: bool):
	benchmark_plain = plain
	for hand in hands: refresh_profile(hand, true)
	if plain:
		wrist.hide()
		monitor.set_context_hint("", "")

func cancel_hand(hand: XRController3D):
	blocked[hand] = true
	pending_actions[hand].clear()
	if hand == pointer_hand: cancel_ui_press()
	if hand == teleport_hand: finish_teleport(false)
	if hand == record_hand:
		shell.world.conversation_room.ai_suspend()
		record_hand = null
	beams[hand].hide()

func cancel_grip(hand: XRController3D):
	cancel_hand(hand)
	visuals[hand].set_tracked(false)
	if hand == left: wrist.hide()

func clear_gestures():
	for hand in hands: cancel_grip(hand)
	wrist.hide()
	monitor.set_context_hint("", "")
	finish_teleport(false)
	vignette.reset()
	cancel_ui_press()

func neutral_input(hand: XRController3D) -> bool:
	if hand.get_vector2("primary").length_squared() >= 0.09: return false
	for action in INPUT_BUTTONS:
		if hand.is_button_pressed(action): return false
	return ControllerVisual.analog(hand, &"trigger", &"trigger_click") < 0.15 and ControllerVisual.analog(hand, &"grip", &"grip_click") < 0.15

func lose_focus():
	if not active or not focused: return
	focused = false
	if is_instance_valid(shell.speech): shell.speech.stop_speech()
	shell.world.conversation_room.ai_suspend()
	clear_gestures()
	if shell.mode == "world": shell.pause_menu()

func calibrate_height():
	# Seated play lifts the eyes to a standing 1.68 m; the height offset then
	# makes the whole player (eyes and hands) taller or shorter in the world.
	position.y = (maxf(0.0,1.68-head.position.y) if settings.seated else 0.0)+settings.height_offset

func mode_changed():
	if not active: return
	shell.world.player.set_enabled(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	monitor.visible = shell.mode != "world"
	monitor.context_card = null
	monitor.extended_content = null
	set_overlay(monitor.visible)
	if monitor.visible:
		if teleporting: finish_teleport(false)
		monitor.place_in_front(head)
		monitor.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		cancel_ui_press()
		monitor.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func ray_hit(hand: Node3D, distance: float = 3.2) -> Dictionary:
	var query = PhysicsRayQueryParameters3D.create(hand.global_position,hand.global_position-hand.global_basis.z*distance,5,[shell.world.player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)

func allowed(object) -> bool:
	if not is_instance_valid(object) or not "kind" in object: return false
	return object.kind=="conversation" and shell.ui.game.game_mode.is_english()

func pressed(hand: XRController3D, action: String):
	if log_input: print("XR_INPUT %s %s down mode=%s focused=%s tracked=%s" % [hand.tracker,action,shell.mode,str(focused),str(hand.get_has_tracking_data())])
	if not accepts_input(hand): return
	if action in ["menu_button","by_button"]:
		var back=InputEventKey.new(); back.keycode=KEY_ESCAPE; back.pressed=true
		shell._unhandled_key_input(back)
		return
	if action == "ax_button":
		if shell.mode == "world": shell.open_current_task()
		else: monitor.place_in_front(head)
		return
	if shell.mode != "world":
		if action == "trigger_click":
			if monitor.pointer_down: return
			var pixel = monitor.pixel_at(hand.global_position,-hand.global_basis.z)
			monitor.point(pixel)
			if pixel.x >= 0:
				pending_actions[hand][&"trigger_click"] = true
				pointer_hand=hand
				click_monitor(hand,true)
		return
	if action == "primary_click" and hand == move_controller():
		pending_actions[hand][&"primary_click"] = true
		teleporting = true
		teleport_hand = hand
		stick_teleport_hand = null
		return
	if action == "trigger_click":
		pending_actions[hand][&"trigger_click"] = true
		world_pointer=hand
		var hit = ray_hit(hand)
		if not hit.is_empty():
			var target = hit.collider
			if allowed(target) and "kind" in target and target.kind=="conversation" and target.console=="ai:record":
				if shell.world.conversation_room.ai_press("xr:"+str(hand.get_instance_id()),int(target.get_meta("token",-1))):
					record_hand = hand
			else:
				interaction_hand = hand
				interact_target(target,false,hand)
				interaction_hand = null

func released(_hand: XRController3D, action: String):
	if log_input: print("XR_INPUT %s %s up" % [_hand.tracker,action])
	if not pending_actions[_hand].erase(StringName(action)) or not accepts_input(_hand): return
	if action == "trigger_click" and record_hand == _hand:
		shell.world.conversation_room.ai_release("xr:"+str(_hand.get_instance_id()))
		record_hand = null
	if action == "trigger_click" and _hand == pointer_hand:
		click_monitor(_hand,false)
		pointer_hand=null
	if action == "primary_click" and _hand == teleport_hand and stick_teleport_hand == null:
		finish_teleport(true)

func interact_target(object, _grip: bool, _hand: XRController3D):
	shell.ui.game.reconcile_room()
	if not allowed(object): return
	shell.interact(object)

func can_teleport(point: Vector3) -> bool:
	# The only walkable floor is room 04 (the anteroom and the stage).
	if point.y < -0.05 or point.y > 0.15 or not shell.world.conversation_room.walkable_point(point): return false
	var shape = CapsuleShape3D.new()
	shape.radius=0.31
	shape.height=1.8
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.transform=Transform3D(Basis(),point+Vector3(0,0.94,0))
	query.collision_mask=1
	query.exclude=[shell.world.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func teleport_to(point: Vector3) -> bool:
	shell.world.conversation_room.ai_suspend()
	if not can_teleport(point): return false
	shell.service_audio.silence_steps()
	shell.world.player.global_position=point+Vector3(0,0.02,0)
	position.x=-head.position.x
	position.z=-head.position.z
	shell.world.player.velocity=Vector3.ZERO
	shell.ui.game.reconcile_room()
	return true

func finish_teleport(apply: bool):
	if apply and teleporting and teleport_valid: teleport_to(teleport_point)
	teleporting = false
	teleport_valid = false
	teleport_hand = null
	stick_teleport_hand = null
	marker.hide()
	teleport_line.hide()

# "Teleport only": the walking stick pushed forward aims, letting go jumps and
# pulling back cancels (walking is off there). The turning stick stays turning
# only, on the user's request; with walking enabled the stick click teleports.
func stick_teleport() -> bool:
	if is_instance_valid(stick_teleport_hand):
		var held: Vector2 = stick_teleport_hand.get_vector2("primary")
		if held.y < -0.6: finish_teleport(false)
		elif held.length() < 0.3: finish_teleport(true)
		return true
	if teleporting: return false
	var hands = [] if settings.locomotion=="smooth" else [move_controller()]
	for hand in hands:
		var stick: Vector2 = hand.get_vector2("primary")
		if stick.y > 0.75 and absf(stick.x) < 0.55 and accepts_input(hand):
			teleporting = true
			teleport_hand = hand
			stick_teleport_hand = hand
			return true
	return false

func update_teleport():
	teleport_valid=false
	var points=PackedVector3Array()
	var hand=teleport_hand if is_instance_valid(teleport_hand) else move_controller()
	var start=hand.global_position
	points.append(start)
	var velocity=-hand.global_basis.z*5.5+Vector3.UP*1.2
	for segment in 30:
		var time=(segment+1)*0.055
		var next=hand.global_position+velocity*time+Vector3.DOWN*4.9*time*time
		var query=PhysicsRayQueryParameters3D.create(start,next,1,[shell.world.player.get_rid()])
		var hit=get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			points.append(hit.position)
			teleport_point=hit.position
			teleport_valid=hit.normal.y>0.9 and can_teleport(teleport_point)
			break
		start=next
		points.append(next)
	marker.visible=teleport_valid
	if teleport_valid: marker.global_position=teleport_point+Vector3.UP*0.02
	# One reused mesh and two shared materials: no allocations per frame.
	teleport_mesh.clear_surfaces()
	teleport_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,teleport_materials[teleport_valid])
	for point in points: teleport_mesh.surface_add_vertex(point)
	teleport_mesh.surface_end()
	teleport_line.show()

func move_controller() -> XRController3D:
	return right if settings.move_hand=="right" else left

func turn_controller() -> XRController3D:
	return left if settings.move_hand=="right" else right

# Rotates the body around the player's head, so turning never slides the view.
func turn_by(radians: float):
	if radians==0.0: return
	var before=head.global_position
	shell.world.player.rotate_y(radians)
	var difference=before-head.global_position
	position+=shell.world.player.global_basis.inverse()*Vector3(difference.x,0,difference.z)

func snap_turn(axis: float):
	if absf(axis)<0.3: snap_ready=true
	if absf(axis)<0.7 or not snap_ready: return
	snap_ready=false
	turn_by(deg_to_rad(-settings.snap_degrees*signf(axis)))

# Returns how strongly the view turned (0..1) for the comfort vignette.
func smooth_turn(axis: float, delta: float) -> float:
	turn_by(Locomotion.smooth_turn_angle(axis,settings.turn_speed,delta))
	return absf(Locomotion.deadzone(Vector2(axis,0)).x)

# Joystick walking relative to the head (default) or the walking controller.
func walk_velocity(stick: Vector2) -> Vector3:
	if settings.locomotion!="smooth" or teleporting: return Vector3.ZERO
	var amount=Locomotion.deadzone(stick)
	if amount==Vector2.ZERO: return Vector3.ZERO
	var hand=move_controller()
	var orientation=hand.global_basis if settings.move_direction=="hand" and hand.get_has_tracking_data() else head.global_basis
	return Locomotion.direction(orientation,amount)*settings.speed

func walk_hint() -> String:
	var walk_side="Levý" if settings.move_hand=="left" else "Pravý"
	return walk_side+(" joystick: chůze · klik: teleport" if settings.locomotion=="smooth" else " joystick dopředu nebo klik: teleport")

func controls_hint() -> String:
	var turn_side="Pravý" if settings.move_hand=="left" else "Levý"
	return walk_hint()+"\n"+turn_side+" joystick: otáčení · B/Y: pauza"

func _process(delta: float):
	if not active or not focused or not head_was_tracked: return
	for hand in hands:
		var visual = visuals[hand]
		if visual.tracked:
			visual.animate(hand)
			visual.place_callout(head)
	if not overlay_on and visuals[left].tracked and not benchmark_plain:
		wrist.follow_wrist(grip_nodes[left], head, delta)
		wrist.show_diagnostic(shell.diagnostics.text if shell.diagnostics.visible else "")

func update_controller_tracking():
	for hand in hands:
		var aim_tracked := hand.get_has_tracking_data()
		var grip: XRController3D = grip_nodes[hand]
		var grip_tracked := grip.get_has_tracking_data()
		beams[hand].visible = aim_tracked and (not teleporting or teleport_hand != hand)
		grip.visible = grip_tracked
		if grip_tracked or aim_tracked: refresh_profile(hand)
		visuals[hand].set_tracked(grip_tracked)
		if log_input and grip_tracked and aim_tracked and logged_poses.get(hand, null) != profiles[hand]:
			logged_poses[hand] = profiles[hand]
			var relative := grip.global_transform.affine_inverse() * hand.global_transform
			print("XR_CONTROLLER_POSE hand=%s aim_in_grip=%s aim_degrees=%s" % [hand.tracker, relative.origin, relative.basis.get_euler() * (180.0 / PI)])
		if aim_tracked and blocked[hand] and neutral_input(hand):
			blocked[hand] = false

func world_feedback(player, delta: float):
	var aim := world_pointer if is_instance_valid(world_pointer) and world_pointer.get_has_tracking_data() else right
	var hit := ray_hit(aim) if aim.get_has_tracking_data() else {}
	var target: Node3D = hit.get("collider")
	var focus_target: Node3D = target if target != null and target.has_method("set_focus") else null
	if focus_target == null or not guidance_target(target):
		var other := left if aim == right else right
		if other.get_has_tracking_data():
			var other_hit := ray_hit(other)
			var other_target: Node3D = other_hit.get("collider")
			if focus_target == null and other_target != null and other_target.has_method("set_focus"): focus_target = other_target
			if not aim.get_has_tracking_data() or guidance_target(other_target):
				aim = other
				hit = other_hit
	player.update_focus(focus_target)
	if not benchmark_plain: guidance.update_world(hit, aim, delta)

func guidance_target(target: Node3D) -> bool:
	if not allowed(target): return false
	return target.console != "noop"

func monitor_feedback(delta: float):
	var hand := pointer_hand if is_instance_valid(pointer_hand) and monitor.pointer_down else right
	var pixel: Vector2 = monitor.pixel_at(hand.global_position, -hand.global_basis.z) if hand.get_has_tracking_data() else Vector2(-1,-1)
	if pixel.x < 0 and not monitor.pointer_down:
		if left.get_has_tracking_data():
			var left_pixel: Vector2 = monitor.pixel_at(left.global_position, -left.global_basis.z)
			if left_pixel.x >= 0 or not right.get_has_tracking_data():
				pixel = left_pixel
				hand = left
	monitor.point(pixel)
	for beam_hand in hands:
		if not beams[beam_hand].visible: continue
		var reach: float = monitor.ray_distance(beam_hand.global_position,-beam_hand.global_basis.z)
		set_beam_length(beam_hand,reach if reach > 0.02 else BEAM_LENGTH)
	# Either stick can scroll. A lost hand's last sample is stale.
	var scroll_axis := right.get_vector2("primary").y if right.get_has_tracking_data() and not blocked[right] else 0.0
	var other_axis := left.get_vector2("primary").y if left.get_has_tracking_data() and not blocked[left] else 0.0
	if absf(other_axis)>absf(scroll_axis): scroll_axis=other_axis
	monitor.scroll_stick(scroll_axis,delta)
	update_hover(hand,delta)
	if not benchmark_plain: guidance.update_monitor(hand)

func _physics_process(delta):
	if not active: return
	if not focused: return
	if not has_head_tracking():
		if head_was_tracked or shell.mode == "world":
			if is_instance_valid(shell.speech): shell.speech.stop_speech()
			shell.world.conversation_room.ai_suspend()
			clear_gestures()
			# The head pose can recover while the OpenXR session stays focused.
			if shell.mode == "world": shell.pause_menu()
		head_was_tracked = false
		return
	head_was_tracked = true
	update_controller_tracking()
	var p=shell.world.player
	var turn := turn_controller()
	var walk := move_controller()
	var stick := turn.get_vector2("primary") if turn.get_has_tracking_data() and not blocked[turn] else Vector2.ZERO
	# Room-scale walking: the body follows the head and stops at the walls.
	var offset=head.global_position-p.global_position
	p.velocity=Vector3(offset.x,0,offset.z)/maxf(delta,0.001)
	var previous=p.global_position
	p.move_and_slide()
	# Only the horizontal body catch-up is undone. Settling onto the floor after
	# a teleport or a small step must move the eyes with the body; compensating
	# it too made the eye height drift ~2 cm per teleport.
	var moved: Vector3 = p.global_position-previous
	moved.y = 0.0
	position-=p.global_basis.inverse()*moved
	shell.ui.game.reconcile_room()
	if shell.mode == "world":
		var turning=0.0
		if teleporting and is_instance_valid(teleport_hand) and teleport_hand != walk: finish_teleport(false)
		stick_teleport()
		if settings.turn_mode=="smooth": turning=smooth_turn(stick.x,delta)
		else: snap_turn(stick.x)
		var walking := walk_velocity(walk.get_vector2("primary")) if walk.get_has_tracking_data() and not blocked[walk] else Vector3.ZERO
		p.velocity=walking
		vignette.preset=settings.vignette
		vignette.update(maxf(p.velocity.length()/maxf(settings.speed,0.1),turning),delta)
		p.velocity.y=-0.5
		var smooth_start: Vector3 = p.global_position
		p.move_and_slide()
		if walking!=Vector3.ZERO: p.report_ground_move(smooth_start,delta)
		if teleporting: update_teleport()
		world_feedback(p, delta)
	else:
		vignette.reset()
		monitor_feedback(delta)
	shell.ui.game.reconcile_room()

func click_monitor(hand: XRController3D, down: bool):
	interaction_hand = hand
	monitor.click(down)
	interaction_hand = null

func request_haptic(hand: XRController3D, kind: String) -> bool:
	if not settings.haptics or not is_instance_valid(hand) or not accepts_input(hand): return false
	var interface := XRServer.primary_interface
	if interface != null and interface.is_initialized():
		var pulse: Vector2 = HAPTICS[kind]
		hand.trigger_haptic_pulse("haptic",0.0,pulse.x,pulse.y,0.0)
	haptic_requested.emit(hand,kind)
	return true

func task_haptic(hand: XRController3D) -> bool:
	if hand == null: hand = right if accepts_input(right) else left
	return request_haptic(hand,"task_done")

func ui_feedback(hand: XRController3D, kind: String):
	if not shell.service_audio.active(): return
	var room = shell.world.conversation_room
	if room.voice_playing() or room.voice_recording(): return
	shell.feedback_audio.enqueue(kind)
	request_haptic(hand,kind)

func key_feedback():
	if is_instance_valid(interaction_hand): ui_feedback(interaction_hand,"vr_key")

func update_hover(hand: XRController3D, delta: float):
	if monitor.pointer_down: return
	var target: Control = monitor.hover_action() if not blocked[hand] else null
	var control_id := target.get_instance_id() if target != null else 0
	if control_id!=hover_candidate:
		hover_candidate = control_id
		hover_dwell = 0.0
	elif control_id!=hover_announced:
		hover_dwell += delta
		if hover_dwell>=HOVER_DWELL:
			hover_announced = control_id
			if control_id!=0: ui_feedback(hand,"vr_hover")
