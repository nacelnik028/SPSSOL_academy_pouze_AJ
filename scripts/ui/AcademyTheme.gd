extends RefCounted

# One palette and one state system for the application, dialogs and 3D HUD.
# "Night operations" look: deep ink surfaces, soft depth shadows, one teal
# accent for the main path and warm gold for guidance.
const BACKGROUND = Color("0a1016")
const PANEL = Color("131c25")
const RAISED = Color("1c2833")
const BORDER = Color("2f3f4d")
const TEXT = Color("eef4f6")
const MUTED = Color("a9bac7")
const ACCENT = Color("4de0cb")
const GOLD = Color("efc47d")
const ERROR = Color("ff9ca8")
const SUCCESS = Color("8ce2b3")
const FOCUS = Color("9bbfff")
const INK = Color("061a18")
const SHADOW = Color(0,0,0,0.38)
static var semibold: SystemFont
static var display: SystemFont

static func heading_font() -> SystemFont:
	if semibold == null:
		semibold = SystemFont.new()
		semibold.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "DejaVu Sans"])
		semibold.font_weight = 600
	return semibold

# Heavier face for large titles and hero numbers.
static func display_font() -> SystemFont:
	if display == null:
		display = SystemFont.new()
		display.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "DejaVu Sans"])
		display.font_weight = 700
	return display

static func surface(bg: Color = PANEL, border: Color = BORDER, radius: int = 8, padding: int = 16) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.corner_detail = 6
	style.anti_aliasing = true
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

# Raised surface with a soft drop shadow; used for cards and floating panels.
static func elevated(bg: Color = PANEL, border: Color = BORDER, radius: int = 12, padding: int = 16) -> StyleBoxFlat:
	var style = surface(bg, border, radius, padding)
	style.shadow_color = SHADOW
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	return style

# Coloured status edge on the left: tickets, notices and area tiles.
static func stripe(bg: Color, edge: Color, radius: int = 10, padding: int = 18, width: int = 4) -> StyleBoxFlat:
	var style = elevated(bg, Color(edge.r, edge.g, edge.b, 0.35), radius, padding)
	style.border_width_left = width
	style.border_color = edge
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	return style

static func glow(style: StyleBoxFlat, color: Color, strength: float = 0.32, size: int = 10) -> StyleBoxFlat:
	style.shadow_color = Color(color.r, color.g, color.b, strength)
	style.shadow_size = size
	style.shadow_offset = Vector2.ZERO
	return style

static func build(text_scale: float) -> Theme:
	var t = Theme.new()
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "DejaVu Sans"])
	t.default_font = font
	t.default_font_size = roundi(16 * text_scale)
	for type in ["Label", "Button", "OptionButton", "CheckButton", "CheckBox", "LineEdit", "Tree", "PopupMenu"]:
		t.set_color("font_color", type, TEXT)
		t.set_color("font_disabled_color", type, Color("7d8d9a"))
		t.set_color("font_hover_color", type, TEXT)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_pressed_color", type, TEXT)
	for type in ["Button", "OptionButton"]:
		t.set_font("font", type, heading_font())
		t.set_stylebox("normal", type, surface(RAISED, BORDER, 9))
		t.set_stylebox("hover", type, glow(surface(Color("243645"), ACCENT, 9), ACCENT, 0.18, 8))
		t.set_stylebox("pressed", type, surface(Color("1b4844"), ACCENT, 9))
		t.set_stylebox("disabled", type, surface(Color("151d25"), Color("26323d"), 9))
		t.set_stylebox("focus", type, focus_ring(FOCUS))
		t.set_color("font_hover_color", type, Color("ffffff"))
	t.set_type_variation("PrimaryButton", "Button")
	t.set_type_variation("ReplyButton", "Button")
	for state in ["normal","hover","pressed"]:
		t.set_stylebox(state,"ReplyButton",surface(RAISED if state=="normal" else Color("2a3a56"),BORDER if state=="normal" else FOCUS,9))
	t.set_stylebox("focus","ReplyButton",focus_ring(FOCUS))
	# The single main action glows softly so a newcomer always sees where to go.
	for state in ["normal", "hover", "pressed"]:
		var fill = {"normal": ACCENT,"hover": Color("8bf2e2"),"pressed": Color("34b9a7")}[state]
		t.set_stylebox(state, "PrimaryButton", glow(surface(fill, fill.lightened(0.25), 9), ACCENT, 0.42 if state=="hover" else 0.28, 14 if state=="hover" else 10))
		t.set_color("font_" + ("color" if state=="normal" else state+"_color"), "PrimaryButton", INK)
	t.set_color("font_focus_color", "PrimaryButton", INK)
	t.set_type_variation("DangerButton", "Button")
	t.set_stylebox("normal","DangerButton",surface(Color("1d171c"),ERROR.darkened(0.45),9))
	t.set_stylebox("hover","DangerButton",glow(surface(Color("2c1b22"),ERROR,9),ERROR,0.2,8))
	t.set_color("font_color","DangerButton",ERROR)
	t.set_color("font_hover_color","DangerButton",Color("ffc4cb"))
	t.set_type_variation("NavButton", "Button")
	t.set_type_variation("ActiveNavButton", "Button")
	t.set_stylebox("normal", "NavButton", surface(Color("141d25"), Color("25323d"), 8, 14))
	t.set_stylebox("hover", "NavButton", surface(Color("1f2d38"), Color("3f6a6c"), 8, 14))
	var selected = surface(Color("173a3c"), Color("2f6b66"), 8, 14)
	selected.border_width_bottom = 3
	selected.border_color = ACCENT
	glow(selected, ACCENT, 0.16, 6)
	t.set_stylebox("normal", "ActiveNavButton", selected)
	t.set_stylebox("pressed", "ActiveNavButton", selected)
	t.set_stylebox("hover", "ActiveNavButton", selected)
	t.set_color("font_color", "ActiveNavButton", ACCENT)
	t.set_color("font_pressed_color", "ActiveNavButton", ACCENT)
	t.set_color("font_hover_color", "ActiveNavButton", Color("8bf2e2"))
	t.set_type_variation("InstructorButton", "Button")
	t.set_stylebox("normal", "InstructorButton", surface(Color("33291c"), Color("8a7047"), 9))
	t.set_stylebox("hover", "InstructorButton", glow(surface(Color("3f3220"), GOLD, 9), GOLD, 0.2, 8))
	t.set_color("font_color", "InstructorButton", GOLD)
	t.set_stylebox("focus", "InstructorButton", focus_ring(FOCUS))
	t.set_stylebox("normal", "LineEdit", surface(Color("0c141a"), Color("3c4f5e"), 8, 12))
	t.set_stylebox("focus", "LineEdit", focus_ring(FOCUS))
	t.set_stylebox("read_only", "LineEdit", surface(Color("151d24"), Color("2b3843"), 8, 12))
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("selection_color", "LineEdit", Color("2b635e"))
	for type in ["TextEdit","CodeEdit"]:
		t.set_stylebox("normal",type,surface(Color("0c141a"),BORDER,8,12))
		t.set_stylebox("read_only",type,surface(Color("10181f"),BORDER,8,12))
		t.set_stylebox("focus",type,focus_ring(FOCUS))
		t.set_color("font_color",type,TEXT)
		t.set_color("font_readonly_color",type,TEXT)
		t.set_color("font_placeholder_color",type,MUTED)
		t.set_color("caret_color",type,ACCENT)
		t.set_color("selection_color",type,Color("2b635e"))
		t.set_color("line_number_color",type,MUTED)
		t.set_color("current_line_color",type,Color("162a35"))
	t.set_color("default_color","RichTextLabel",TEXT)
	t.set_stylebox("panel", "Tree", surface(Color("0f171e"), Color("2a3843"), 8, 8))
	for state in ["selected", "selected_focus"]: t.set_stylebox(state, "Tree", surface(Color("1f4f4b"), ACCENT, 6, 4))
	t.set_stylebox("hovered", "Tree", surface(Color("1f303b"), Color("3b5260"), 6, 4))
	t.set_color("font_selected_color", "Tree", TEXT)
	t.set_color("guide_color", "Tree", BORDER)
	t.set_constant("v_separation", "Tree", 9)
	t.set_constant("h_separation", "Tree", 6)
	t.set_stylebox("panel", "PopupMenu", surface(RAISED, BORDER, 8))
	t.set_stylebox("hover", "PopupMenu", surface(Color("21504c"), ACCENT, 6))
	t.set_stylebox("panel", "AcceptDialog", surface(PANEL, Color("3a4e5d"), 12))
	for type in ["HScrollBar", "VScrollBar"]:
		t.set_stylebox("scroll", type, surface(Color("0e161c"), Color("0e161c"), 6, 4))
		t.set_stylebox("grabber", type, surface(Color("435766"), Color("435766"), 6, 4))
		t.set_stylebox("grabber_highlight", type, surface(MUTED, MUTED, 6, 4))
		t.set_stylebox("grabber_pressed", type, surface(ACCENT, ACCENT, 6, 4))
	t.set_stylebox("background", "ProgressBar", surface(Color("0c141a"), Color("1f2b35"), 6))
	t.set_stylebox("fill", "ProgressBar", glow(surface(ACCENT, Color.TRANSPARENT, 6), ACCENT, 0.35, 5))
	t.set_stylebox("panel","TabContainer",surface(PANEL,BORDER,8,8))
	t.set_stylebox("tab_selected","TabContainer",surface(Color("173a3c"),ACCENT,6,10))
	t.set_stylebox("tab_unselected","TabContainer",surface(RAISED,BORDER,6,10))
	t.set_stylebox("tab_hovered","TabContainer",surface(Color("243645"),ACCENT,6,10))
	t.set_stylebox("tab_focus","TabContainer",focus_ring(ACCENT))
	t.set_color("font_selected_color","TabContainer",ACCENT)
	t.set_color("font_unselected_color","TabContainer",MUTED)
	t.set_stylebox("panel","TooltipPanel",surface(Color("101820"),ACCENT.darkened(0.35),8,10))
	t.set_color("font_color","TooltipLabel",TEXT)
	preload("res://scripts/ui/VectorIcons.gd").apply(t)
	return t

static func focus_ring(color: Color) -> StyleBoxFlat:
	var style = surface(Color.TRANSPARENT, color, 9, 12)
	style.set_border_width_all(2)
	style.expand_margin_left = 2
	style.expand_margin_right = 2
	style.expand_margin_top = 2
	style.expand_margin_bottom = 2
	return style
