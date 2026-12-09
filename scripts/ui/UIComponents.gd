extends RefCounted

const Design = preload("res://scripts/ui/AcademyTheme.gd")

static func selection(ui, caption: String, action: Callable, selected: bool) -> Button:
	var b = ui.button(caption, action)
	b.theme_type_variation = "ActiveNavButton" if selected else "NavButton"
	b.toggle_mode = true
	b.button_pressed = selected
	b.tooltip_text = ("Vybráno · " if selected else "Otevřít · ") + caption
	return b

static func badge(ui, parent: Node, caption: String, color: Color = Design.MUTED):
	var text = ui.label(caption, 12, color)
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	text.add_theme_stylebox_override("normal", Design.surface(Color(color.r, color.g, color.b, 0.10), color.darkened(0.35), 8, 10))
	text.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(text)
	return text

# Compact pill for metadata (category, difficulty, host); tinted outline.
static func chip(ui, parent: Node, caption: String, color: Color = Design.MUTED):
	var text = ui.label(caption, 12, color)
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	var style = Design.surface(Color(color.r, color.g, color.b, 0.10), Color(color.r, color.g, color.b, 0.45), 11, 10)
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	text.add_theme_stylebox_override("normal", style)
	text.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(text)
	return text

static func difficulty_color(level: String) -> Color:
	var value = level.to_lower()
	if value.begins_with("zač") or value.begins_with("lehk"): return Design.SUCCESS
	if value.begins_with("střed"): return Color("8acfe9")
	if value.begins_with("pokr"): return Design.GOLD
	if value.begins_with("exp") or value.begins_with("spec") or value.begins_with("těž"): return Design.ERROR
	return Design.MUTED

static func section(ui, parent: Node, caption: String):
	var row = ui.hbox(parent, 10)
	row.add_child(ui.label(caption.to_upper(), 12, Design.MUTED))
	return row
