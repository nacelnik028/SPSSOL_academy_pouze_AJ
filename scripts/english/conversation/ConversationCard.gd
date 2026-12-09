extends "res://scripts/world/Interactable3D.gd"

# One clickable card of the conversation panel or an anteroom board: a ray
# target for both VR controllers (trigger) and for the PC crosshair (E / click).
# Collision layers 3 (value 4, the VR ray mask 5) and 5 (value 16, the PC
# crosshair mask 17): rays find it, walking and teleport never collide with the
# floating panel, and the PC crosshair does not hit the VR-only grab targets on
# layer 3. Hover is shown by an outline, a ▶ marker and a slightly larger card,
# not by colour alone.

const LAYER := 4 | 16
var label: Label3D
var marker: Label3D
var plate: MeshInstance3D
var action := ""
var size := Vector3.ONE
var base_color := Color("22313f")
var state := ""

func setup(id: String, action_id: String, dimensions: Vector3, color: Color, text_size := 30, pixel := 0.0006, wrap_width := 0.0):
	action = action_id
	size = dimensions
	base_color = color
	configure(id,"Konverzace v angličtině","conversation",dimensions,color)
	console = action_id
	collision_layer = LAYER
	collision_mask = 0
	if is_instance_valid(indicator): indicator.queue_free()
	plate = visual.get_child(0)
	plate.material_override = flat(color)
	label = Geo.text(self,"",Vector3(0,0,dimensions.z*0.5+0.004),text_size,pixel,Color("eef5f7"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = (wrap_width if wrap_width > 0.0 else dimensions.x-0.05)/pixel
	label.outline_size = 4
	label.outline_modulate = Color(0,0,0,0.6)
	marker = Geo.text(self,"▶",Vector3(-dimensions.x*0.5+0.018,0,dimensions.z*0.5+0.005),text_size,pixel,Color("ffd579"))
	marker.visible = false

func set_text(value: String):
	if label.text != value: label.text = value

# "", "hover", "correct", "wrong", "disabled", "selected"
func set_state(value: String):
	if state == value: return
	state = value
	var color := base_color
	match value:
		"correct": color = Color("1f5c45")
		"wrong": color = Color("6b2a2a")
		"disabled": color = base_color.darkened(0.45)
		"selected": color = base_color.lightened(0.2)
	plate.material_override = flat(color)
	label.modulate = Color("8a979e") if value == "disabled" else Color("eef5f7")

# Cards are interface: a constant, unlit colour keeps the text contrast the same
# under any light (the PICO profile lights per vertex and brightened the plate).
static var flats := {}
static func flat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not flats.has(key):
		var result := StandardMaterial3D.new()
		result.albedo_color = color
		result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flats[key] = result
	return flats[key]

func set_focus(enabled: bool):
	super.set_focus(enabled)
	if is_instance_valid(marker): marker.visible = enabled
	scale = Vector3.ONE*(1.04 if enabled else 1.0)

func set_enabled(value: bool):
	visible = value
	collision_layer = LAYER if value else 0
