extends ColorRect

# Shared animated backdrop behind menus and full-screen work panels.
# Purely decorative: it ignores input and never takes focus.
const SHADER = preload("res://assets/materials/ui_backdrop.gdshader")

var intensity := 1.0:
	set(value):
		intensity = value
		if material is ShaderMaterial: material.set_shader_parameter("intensity",value)

func _init(strength := 1.0):
	name = "AmbientBackdrop"
	color = preload("res://scripts/ui/AcademyTheme.gd").BACKGROUND
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	var shading := ShaderMaterial.new()
	shading.shader = SHADER
	material = shading
	intensity = strength

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_sync_size)
	_sync_size()

func _sync_size():
	if material is ShaderMaterial: material.set_shader_parameter("rect_size",size if size.x>0 else Vector2(1920,1080))
