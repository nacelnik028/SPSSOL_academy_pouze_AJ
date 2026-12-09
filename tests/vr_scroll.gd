extends SceneTree

# VR menu scrolling (audit 2.3.0, report: "skrolování v menu ve VR moc nejde").
# Through the real rig and synthetic controllers on a real long page:
# - the stick scrolls smoothly and in proportion to its deflection, also when
#   the ray is not on the list (the page scrolls);
# - holding the trigger on a list and moving the ray drags the content and
#   does NOT press the button under the ray; a plain click still works;
# - sliders keep their own drag; scroll bars are wide enough for a ray.
# The feel on the PICO 4 is checked with the user on hardware.
const Saves=preload("res://scripts/progression/SaveManager.gd")
const Display=preload("res://scripts/core/DisplaySettings.gd")
const Comfort=preload("res://scripts/xr/VRSettings.gd")
var shell
var rig
var checks=0
var failures=0
var trackers=[]
var head_tracker: XRPositionalTracker
var left_tracker: XRControllerTracker
var right_tracker: XRControllerTracker

func _init():
	var tag=str(OS.get_process_id())
	Saves.path_override="user://academy_test_vr_scroll_"+tag+".json"
	Display.path_override="user://academy_test_vr_scroll_"+tag+".cfg"
	Comfort.path_override="user://academy_test_vr_scroll_"+tag+"_vr.cfg"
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
	away(tracker)
	XRServer.add_tracker(tracker)
	trackers.append(tracker)
	return tracker

func away(tracker: XRControllerTracker):
	var pose=Transform3D(Basis(Vector3.UP,PI),Vector3(0.25 if tracker.name=="right_hand" else -0.25,1.2,0.3))
	tracker.set_pose("aim",pose,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

func point_controller(tracker: XRControllerTracker, pixel: Vector2):
	var monitor=rig.monitor
	var at=Vector3((pixel.x/1600.0-0.5)*monitor.dimensions.x,(0.5-pixel.y/1200.0)*monitor.dimensions.y,0)
	var transform=Transform3D(monitor.global_basis,monitor.to_global(at)+monitor.global_basis.z*0.6)
	tracker.set_pose("aim",rig.global_transform.affine_inverse()*transform,Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)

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
	head_tracker=XRPositionalTracker.new()
	head_tracker.name="head"
	head_tracker.type=XRServer.TRACKER_HEAD
	head_tracker.set_pose("default",Transform3D(Basis(),Vector3(0,1.68,0)),Vector3.ZERO,Vector3.ZERO,XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(head_tracker); trackers.append(head_tracker)
	left_tracker=controller("left_hand")
	right_tracker=controller("right_hand")
	await physics(4)
	shell.enter_world("Konverzace v angličtině")
	await physics(3)
	# The longest page of this edition: the study materials from Notion.
	shell.open_pause_materials()
	await frames(6)
	var monitor=rig.monitor
	var page: ScrollContainer=monitor.page_scroller()
	check(page!=null,"Dlouhá stránka studijních materiálů je posouvatelná")
	if page==null: await finish(); return
	var bar: VScrollBar=page.get_v_scroll_bar()
	check(bar.get_combined_minimum_size().x>=20.0,"Posuvník je ve VR dost široký pro paprsek (%.0f px)" % bar.get_combined_minimum_size().x)
	var rect: Rect2=page.get_global_rect()
	var inside: Vector2=Vector2(rect.position.x+rect.size.x*0.5,rect.position.y+rect.size.y*0.5)
	# 1) Stick on the list, half deflection, then full deflection is faster.
	page.scroll_vertical=0; await frames(2)
	point_controller(right_tracker,inside); await physics(2)
	right_tracker.set_input("primary",Vector2(0,-0.5)); await physics(12)
	var half: float=bar.value
	right_tracker.set_input("primary",Vector2.ZERO); await physics(2)
	check(half>5.0,"Joystick napůl posouvá seznam pod paprskem (%.0f px)" % half)
	page.scroll_vertical=0; await frames(2)
	right_tracker.set_input("primary",Vector2(0,-1.0)); await physics(12)
	var full: float=bar.value
	right_tracker.set_input("primary",Vector2.ZERO); await physics(2)
	check(full>half*1.5,"Plná výchylka posouvá rychleji (%.0f > %.0f px)" % [full,half])
	right_tracker.set_input("primary",Vector2(0,1.0)); await physics(30)
	right_tracker.set_input("primary",Vector2.ZERO); await physics(2)
	check(bar.value<1.0,"Joystick nahoru posune zpět na začátek")
	var smooth_steps=[]
	page.scroll_vertical=0; await frames(2)
	right_tracker.set_input("primary",Vector2(0,-0.7))
	await physics(1)
	for i in 8:
		var before: float=bar.value
		await physics(1)
		smooth_steps.append(bar.value-before)
	right_tracker.set_input("primary",Vector2.ZERO); await physics(2)
	check(smooth_steps.all(func(step): return step>0.0 and step<80.0),"Posun je plynulý, po malých krocích každý snímek: "+str(smooth_steps))
	# 2) Stick with the ray outside the panel still scrolls the page.
	away(right_tracker); await physics(2)
	page.scroll_vertical=0; await frames(2)
	left_tracker.set_input("primary",Vector2(0,-1.0)); await physics(10)
	left_tracker.set_input("primary",Vector2.ZERO); await physics(2)
	check(bar.value>20.0,"Levý joystick posouvá stránku i bez míření na seznam (%.0f px)" % bar.value)
	# 3) Drag with the trigger on a button inside the list.
	page.scroll_vertical=0; await frames(4)
	var button: Button=null
	# The lowest visible button of the list, so the ray can move 240 px up.
	for candidate in page.find_children("*","Button",true,false):
		var button_rect: Rect2=candidate.get_global_rect()
		if candidate.is_visible_in_tree() and rect.encloses(button_rect) and button_rect.get_center().y>280.0 and (button==null or button_rect.get_center().y>button.get_global_rect().get_center().y): button=candidate
	check(button!=null,"V seznamu je tlačítko, ze kterého jde táhnout nahoru")
	if button==null: await finish(); return
	var activated=[0]
	button.pressed.connect(func(): activated[0]+=1)
	var start_pixel: Vector2=button.get_global_rect().get_center()
	point_controller(right_tracker,start_pixel); await physics(2)
	right_tracker.set_input("trigger_click",true); await physics(2)
	for step in 10:
		point_controller(right_tracker,start_pixel-Vector2(0,24.0*(step+1))); await physics(1)
	right_tracker.set_input("trigger_click",false); await physics(2)
	await frames(2)
	check(bar.value>120.0,"Tažení paprskem nahoru posune obsah (%.0f px)" % bar.value)
	check(activated[0]==0 and shell.ui.page=="Materiály","Tažení nestiskne tlačítko pod paprskem (%s %s, %d, %s)" % [button.get_class(),button.text,activated[0],shell.ui.page])
	check(not monitor.pointer_down and not monitor.dragging,"Po puštění triggeru je tažení ukončené")
	# 4) A plain click (no movement) still presses a button.
	var clicked=[0]
	var plain: Button=null
	for candidate in page.find_children("*","Button",true,false):
		if candidate.is_visible_in_tree() and rect.encloses(candidate.get_global_rect()): plain=candidate; break
	if plain!=null:
		plain.pressed.connect(func(): clicked[0]+=1)
		point_controller(right_tracker,plain.get_global_rect().get_center()); await physics(2)
		right_tracker.set_input("trigger_click",true); await physics(2)
		right_tracker.set_input("trigger_click",false); await physics(2)
		check(clicked[0]==1,"Obyčejný klik bez pohybu tlačítko stiskne")
	await frames(4)
	# 5) Sliders keep their own drag.
	shell.open_pause_materials(); await frames(4)
	var slider=HSlider.new(); slider.position=Vector2(1250,650); slider.size=Vector2(220,60); slider.max_value=100
	monitor.keyboard.get_parent().add_child(slider); await frames(2)
	point_controller(right_tracker,Vector2(1270,680)); await physics(2)
	right_tracker.set_input("trigger_click",true); await physics(2)
	point_controller(right_tracker,Vector2(1440,640)); await physics(2)
	right_tracker.set_input("trigger_click",false); await physics(2)
	check(slider.value>60 and not monitor.dragging,"Slider se dál táhne normálně")
	slider.queue_free()
	await finish()

func finish():
	rig.deactivate(); shell.vr_active=false
	for tracker in trackers: XRServer.remove_tracker(tracker)
	trackers.clear()
	shell.queue_free()
	await frames()
	print("VR_SCROLL: %d checks, %d failures; synthetic XR, feel on the headset NOT claimed" % [checks,failures])
	quit(1 if failures else 0)
