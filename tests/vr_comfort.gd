extends SceneTree

# Komfort VR sliders through the real rig and synthetic controller rays (user
# report 21. 11. 2026: "nastavení Komfort VR zlobí, hlavně slidery").
# Dragging a slider must move its value smoothly; the panel and the player
# must not move during the drag (that pulled the slider away from the ray and
# reset the press); the effect applies when the trigger is released.
const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
var shell
var rig
var checks=0
var failures=0
var trackers=[]
var right_tracker: XRControllerTracker

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_vr_comfort_"+tag+".json"
	Display.path_override="user://academy_test_vr_comfort_"+tag+".cfg"
	Comfort.path_override="user://academy_test_vr_comfort_"+tag+"_vr.cfg"
	Saves.save_game({},true)
	Display.new().save_settings()
	call_deferred("run")

func check(ok: bool, caption: String):
	checks+=1
	if not ok: failures+=1; push_error(caption)

func frames(count: int = 4):
	for i in count: await process_frame

func physics(count: int = 2):
	for i in count: await physics_frame

func controller(name_value: String) -> XRControllerTracker:
	var tracker=XRControllerTracker.new()
	tracker.name=name_value
	tracker.type=XRServer.TRACKER_CONTROLLER
	for input in ["trigger_click","grip_click","by_button","ax_button","primary_click","menu_button"]: tracker.set_input(input,false)
	tracker.set_input("primary",Vector2.ZERO)
	var pose=Transform3D(Basis(Vector3.UP,PI),Vector3(0.25 if name_value=="right_hand" else -0.25,-6.0,6.0))
	tracker.set_pose("aim",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(tracker)
	trackers.append(tracker)
	return tracker

func point_controller(tracker: XRControllerTracker, pixel: Vector2):
	var monitor=rig.monitor
	var at=Vector3((pixel.x/1600.0-0.5)*monitor.dimensions.x,(0.5-pixel.y/1200.0)*monitor.dimensions.y,0)
	var transform=Transform3D(monitor.global_basis,monitor.to_global(at)+monitor.global_basis.z*0.6)
	tracker.set_pose("aim",rig.global_transform.affine_inverse()*transform,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

func slider(maximum: float) -> HSlider:
	for candidate in shell.find_children("*","HSlider",true,false):
		if candidate.is_visible_in_tree() and is_equal_approx(candidate.max_value,maximum): return candidate
	return null

# Real ray drag from 15 % to 85 % of the slider width in 12 steps.
func drag(target: HSlider) -> Dictionary:
	var parent: Node=target.get_parent()
	while parent!=null:
		if parent is ScrollContainer: parent.ensure_control_visible(target)
		parent=parent.get_parent()
	await frames(3)
	var rect: Rect2=target.get_global_rect()
	var monitor_pose: Transform3D=rig.monitor.global_transform
	var rig_height: float=rig.position.y
	var values=[]
	point_controller(right_tracker,Vector2(rect.position.x+rect.size.x*0.15,rect.get_center().y)); await physics(2)
	right_tracker.set_input("trigger_click",true); await physics(2)
	for step in 12:
		point_controller(right_tracker,Vector2(rect.position.x+rect.size.x*(0.15+0.7*(step+1)/12.0),rect.get_center().y))
		await physics(1)
		values.append(target.value)
	var stayed: bool=rig.monitor.global_transform.is_equal_approx(monitor_pose) and is_equal_approx(rig.position.y,rig_height)
	right_tracker.set_input("trigger_click",false); await physics(2)
	await frames(2)
	return {"values":values,"stayed":stayed,"monitor_moved":not rig.monitor.global_transform.is_equal_approx(monitor_pose),"height_moved":not is_equal_approx(rig.position.y,rig_height)}

func distinct(values: Array) -> int:
	var seen={}
	for value in values: seen[snappedf(value,0.001)]=true
	return seen.size()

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
	var head=XRPositionalTracker.new()
	head.name="head"; head.type=XRServer.TRACKER_HEAD
	head.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(head); trackers.append(head)
	controller("left_hand")
	right_tracker=controller("right_hand")
	await physics(4)
	var settings=rig.settings
	shell.show_vr_settings()
	await frames(4)
	check(shell.mode=="pause" and rig.monitor.visible,"Komfort VR je otevřený ve VR panelu")
	var vibration := shell.overlay.find_children("*","CheckButton",true,false).filter(func(control): return control.text=="Vibrace ovladačů").front() as CheckButton
	check(is_instance_valid(vibration) and vibration.button_pressed,"Přepínač vibrací je v panelu Komfort VR a zapnutý")
	if is_instance_valid(vibration):
		var parent := vibration.get_parent()
		while parent!=null:
			if parent is ScrollContainer: parent.ensure_control_visible(vibration)
			parent = parent.get_parent()
		await frames(3)
		point_controller(right_tracker,vibration.get_global_rect().get_center())
		await physics(2)
		right_tracker.set_input("trigger_click",true)
		await physics(2)
		right_tracker.set_input("trigger_click",false)
		await physics(2)
		check(not vibration.button_pressed and not settings.haptics,"Vypnutí vibrací skutečnou spouští změní nastavení")
	var backdrop=shell.overlay.get_child(0)
	check(backdrop.name=="AmbientBackdrop" and backdrop.material is ShaderMaterial and is_equal_approx(backdrop.intensity,0.55),"Komfort VR má stejné animované pozadí jako Nastavení")
	# Panel size: smooth drag, panel stays put, applied on release.
	var scale_slider:=slider(1.4)
	check(scale_slider!=null,"Slider velikosti panelu")
	if scale_slider!=null:
		scale_slider.value=0.8; await frames(2)
		var before_width: float=rig.monitor.dimensions.x
		var result: Dictionary=await drag(scale_slider)
		check(distinct(result.values)>=6,"Tažení velikosti panelu mění hodnotu plynule: "+str(result.values))
		check(result.stayed,"Během tažení se panel nehýbe")
		check(scale_slider.value>1.2 and is_equal_approx(settings.panel_scale,scale_slider.value),"Hodnota zůstala po puštění: %.2f" % scale_slider.value)
		check(rig.monitor.dimensions.x>before_width+0.3,"Po puštění se panel zvětšil (%.2f → %.2f m)" % [before_width,rig.monitor.dimensions.x])
	shell.show_vr_settings(); await frames(4)
	var distance_slider:=slider(2.0)
	check(distance_slider!=null,"Slider vzdálenosti panelu")
	if distance_slider!=null:
		distance_slider.value=0.9; await frames(2)
		var result: Dictionary=await drag(distance_slider)
		check(distinct(result.values)>=6 and result.stayed,"Vzdálenost panelu: plynulé tažení, panel se při tažení nehýbe "+str(result.values))
		check(is_equal_approx(settings.panel_distance,distance_slider.value) and distance_slider.value>1.6,"Vzdálenost uložena po puštění")
	shell.show_vr_settings(); await frames(4)
	var height_slider:=slider(0.5)
	check(height_slider!=null,"Slider výšky postavy")
	if height_slider!=null:
		height_slider.value=-0.3; await frames(2)
		var before_height: float=rig.position.y
		var result: Dictionary=await drag(height_slider)
		check(distinct(result.values)>=6 and result.stayed,"Výška postavy: plynulé tažení, hráč se při tažení nehýbe "+str(result.values))
		check(rig.position.y>before_height+0.3 and is_equal_approx(settings.height_offset,height_slider.value),"Po puštění se výška projeví (%.2f → %.2f)" % [before_height,rig.position.y])
	shell.show_vr_settings(); await frames(4)
	var speed_slider:=slider(2.5)
	check(speed_slider!=null,"Slider rychlosti chůze")
	if speed_slider!=null:
		speed_slider.value=0.8; await frames(2)
		var result: Dictionary=await drag(speed_slider)
		check(distinct(result.values)>=6 and is_equal_approx(settings.speed,speed_slider.value) and speed_slider.value>2.0,"Rychlost chůze se táhne plynule a uloží")
	# Keyboard / track click (no drag) still applies immediately.
	shell.show_vr_settings(); await frames(4)
	scale_slider=slider(1.4)
	if scale_slider!=null:
		scale_slider.value=1.0; await frames(3)
		check(is_equal_approx(rig.monitor.panel_scale,maxf(1.0,0.7*settings.panel_distance)),"Změna bez tažení se projeví hned")
	# The pause card uses the transparent area of the VR monitor.
	shell.return_to_world(); await frames(2)
	shell.pause_menu(); await frames(4)
	var card: Control=rig.monitor.context_card
	check(shell.mode=="pause" and rig.monitor.visible and card!=null and card.is_visible_in_tree(),"Pauza ve VR je kompaktní karta na panelu")
	check(is_equal_approx(shell.overlay.get_child(0).color.a,0.0),"Ve VR je karta bez ztmavení světa")
	shell.return_to_world(); await frames(2)
	rig.deactivate(); shell.vr_active=false
	shell.pause_menu(); await frames(2)
	var pc_shade=shell.overlay.get_child(0)
	check(pc_shade.name!="AmbientBackdrop" and is_equal_approx(pc_shade.color.a,0.88),"Na PC zůstává poloprůhledné ztmavení nad světem")
	for tracker in trackers: XRServer.remove_tracker(tracker)
	shell.queue_free()
	await frames()
	print("VR_COMFORT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
