extends RefCounted

# PC look of the rooms (Forward+ and Compatibility on the PC; the PICO keeps its own
# light-weight environment in PicoPerformance.gd):
# - AgX tone mapping: bright light fixtures and screens roll off to white instead of
#   clipping to flat colour, colours stay natural at every exposure.
# - A small 3D colour table (built here, 17^3): a gentle S curve, slightly cool shadows
#   and warm highlights, a touch more saturation in the mid tones. Neutral greys stay
#   grey, so the palette and the contrast of the signs stay as designed.
# - Box-projected reflection probes, one per room (found from the floors and ceilings),
#   captured once: glossy floors, desks, screens and metal show the real room instead of
#   the generic interior sky. Forward+ only (DisplaySettings switches them with SSR).
# --legacy-grade brings back Filmic without the table and without probes (A/B).
const PicoPerformance = preload("res://scripts/xr/PicoPerformance.gd")
const Grime = preload("res://scripts/world/Grime.gd")
const LUT_SIZE := 17
const EXPOSURE := 1.32
const MIN_ROOM_AREA := 24.0
const EYE := 1.6
static var lut: ImageTexture3D = null

static func enabled() -> bool:
	return not "--legacy-grade" in OS.get_cmdline_user_args() and not PicoPerformance.wanted()

static func apply(environment: Environment):
	if not enabled(): return
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = EXPOSURE
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.0
	environment.adjustment_saturation = 1.0
	environment.adjustment_color_correction = table()

static func smooth(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x-edge0)/(edge1-edge0),0.0,1.0)
	return t*t*(3.0-2.0*t)

# The grade of one display colour (sRGB, 0..1).
static func grade(colour: Color) -> Color:
	var c := Vector3(colour.r,colour.g,colour.b)
	var luma := c.dot(Vector3(0.2126,0.7152,0.0722))
	# Cool shadows, warm highlights, both faint.
	var shadow := 1.0-smooth(0.0,0.45,luma)
	var light := smooth(0.55,1.0,luma)
	c += shadow*Vector3(-0.008,0.002,0.014)+light*Vector3(0.016,0.006,-0.012)
	# More colour in the mid tones only.
	var mid := 1.0-absf(luma*2.0-1.0)
	c = Vector3(luma,luma,luma).lerp(c,1.0+0.1*mid)
	# Gentle S curve around the middle.
	for i in 3: c[i] = lerpf(c[i],smooth(0.0,1.0,c[i]),0.14)
	return Color(clampf(c.x,0.0,1.0),clampf(c.y,0.0,1.0),clampf(c.z,0.0,1.0))

static func table() -> ImageTexture3D:
	if lut != null: return lut
	var slices: Array[Image] = []
	for b in LUT_SIZE:
		var image := Image.create_empty(LUT_SIZE,LUT_SIZE,false,Image.FORMAT_RGB8)
		for g in LUT_SIZE:
			for r in LUT_SIZE:
				var step := 1.0/float(LUT_SIZE-1)
				image.set_pixel(r,g,grade(Color(r*step,g*step,b*step)))
		slices.append(image)
	lut = ImageTexture3D.new()
	lut.create(Image.FORMAT_RGB8,LUT_SIZE,LUT_SIZE,LUT_SIZE,false,slices)
	return lut

# One box-projected probe per larger floor, up to the ceiling above it.
static func probes(scope: Node3D) -> Array:
	var made := []
	if not enabled() or RenderingServer.get_current_rendering_method() != "forward_plus" or DisplayServer.get_name() == "headless": return made
	var ceilings := Grime.slabs(scope,true)
	for slab in Grime.slabs(scope,false):
		var rect: Rect2 = slab.rect
		if rect.get_area() < MIN_ROOM_AREA: continue
		var centre := rect.get_center()
		var top := Grime.surface_at(ceilings,centre,true)
		if top == INF: top = slab.y+4.0
		var height: float = top-slab.y
		var probe := ReflectionProbe.new()
		probe.name = "RoomReflection"
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.box_projection = true
		probe.interior = true
		probe.enable_shadows = false
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.size = Vector3(rect.size.x,height,rect.size.y)
		probe.max_distance = maxf(rect.size.x,rect.size.y)*1.5
		probe.blend_distance = 0.6
		scope.add_child(probe)
		probe.global_position = Vector3(centre.x,slab.y+height*0.5,centre.y)
		probe.origin_offset = Vector3(0.0,EYE-height*0.5,0.0)
		made.append(probe)
	return made

static func release():
	lut = null
