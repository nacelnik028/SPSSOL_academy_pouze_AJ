extends SceneTree

# Generates the grey surface images of rooms 01-05 into
# assets/textures/rooms/ (used by scripts/world/RoomSurfaces.gd).
# Images of 01/02 come first and must stay byte-identical (seeds are fixed per
# image, so adding new images never changes the old ones).
#   <console exe> --headless --path . --script tools/build_room_textures.gd
# Then import once: <console exe> --headless --path . --import
# Images are seamless 256 px greyscale (L8). Mean ~0.9 keeps the material colour
# close to its hex value; fine detail stays within +-5 % so it does not shimmer
# in VR. Generated offline (decision of stage 1, see PROGRESS.md): even with
# FastNoiseLite's native seamless images the nine images took 188 ms on the PC,
# over the 150 ms budget and several times more on the PICO 4 CPU; loading the
# imported (VRAM compressed, mipmapped) files takes a few milliseconds.
const SIZE := 256
const MASK := SIZE-1
const OUT := "res://assets/textures/rooms/"

func _init():
	DirAccess.make_dir_recursive_absolute(OUT)
	var total := 0.0
	var report := []
	for entry in [["carpet",carpet],["metal_panel",metal_panel],["plaster",plaster],["ceiling_tile",ceiling_tile],["laminate",laminate],["fabric",fabric],["powder",powder],["wood_hpl",wood_hpl],["floor_speckle",floor_speckle],["linoleum",linoleum],["whiteboard",whiteboard],["cork",cork],["paper",paper],["brick",brick],["wood",wood],["wood_slats",wood_slats],["esd_vinyl",esd_vinyl],["plywood",plywood],["lamella",lamella]]:
		var started := Time.get_ticks_usec()
		var values: PackedFloat32Array = entry[1].call()
		var image := to_image(values)
		var ms := float(Time.get_ticks_usec()-started)/1000.0
		total += ms
		var mean := 0.0
		for v in values: mean += v
		mean /= values.size()
		report.append("%s %.1f ms mean %.3f" % [entry[0],ms,mean])
		var error := image.save_png(OUT+entry[0]+".png")
		if error != OK: push_error("Nelze uložit "+entry[0])
		import_settings(OUT+entry[0]+".png")
	# 04: environment surfaces in 512 px (grey, own seeds 310-329).
	for entry in [["parquet",parquet],["marble",marble],["wallpaper",wallpaper],["rug",rug],["leather",leather],["airport_tile",airport_tile],["rubber",rubber],["linen",linen],["slate",slate]]:
		var big_started := Time.get_ticks_usec()
		var big: Image = entry[1].call()
		var big_ms := float(Time.get_ticks_usec()-big_started)/1000.0
		total += big_ms
		report.append("%s %.1f ms %dx%d" % [entry[0],big_ms,big.get_width(),big.get_height()])
		if big.save_png(OUT+entry[0]+".png") != OK: push_error("Nelze uložit "+entry[0])
		import_settings(OUT+entry[0]+".png")
	# 04: colour image of the apron behind the airport windows (own seeds 301-302).
	for entry in [["apron",apron]]:
		var colour_started := Time.get_ticks_usec()
		var colour: Image = entry[1].call()
		var colour_ms := float(Time.get_ticks_usec()-colour_started)/1000.0
		total += colour_ms
		report.append("%s %.1f ms RGB" % [entry[0],colour_ms])
		if colour.save_png(OUT+entry[0]+".png") != OK: push_error("Nelze uložit "+entry[0])
		import_settings(OUT+entry[0]+".png")
	# Hub corridor and hotel pictures: one colour image (RGBA, premultiplied alpha), the evening panorama.
	var started := Time.get_ticks_usec()
	var sky := panorama_image()
	var sky_ms := float(Time.get_ticks_usec()-started)/1000.0
	total += sky_ms
	report.append("panorama %.1f ms %dx%d RGBA" % [sky_ms,sky.get_width(),sky.get_height()])
	if sky.save_png(OUT+"panorama.png") != OK: push_error("Nelze uložit panorama")
	import_settings(OUT+"panorama.png",false)
	for line in report: print("ROOM TEXTURE "+line)
	print("ROOM TEXTURES: %d images, generation %.0f ms total" % [report.size(),total])
	quit()

# A new image gets the same import as the others before its first import
# (VRAM compressed, mipmaps); Godot fills in the uid and paths.
# Premultiplied images must not get their transparent border recoloured.
func import_settings(path: String, fix_alpha_border := true):
	if FileAccess.file_exists(path+".import"): return
	var file := FileAccess.open(path+".import",FileAccess.WRITE)
	var lines := ["[remap]","","importer=\"texture\"","type=\"CompressedTexture2D\"","","[params]","",
		"compress/mode=2","compress/high_quality=false","compress/lossy_quality=0.7","compress/normal_map=0",
		"mipmaps/generate=true","mipmaps/limit=-1","roughness/mode=0","process/fix_alpha_border=true",
		"process/premult_alpha=false","process/size_limit=0","detect_3d/compress_to=1",""]
	if not fix_alpha_border: lines[14] = "process/fix_alpha_border=false"
	file.store_string("\n".join(lines))
	file.close()

func to_image(values: PackedFloat32Array) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(SIZE*SIZE)
	for i in SIZE*SIZE: bytes[i] = clampi(roundi(values[i]*255.0),0,255)
	return Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_L8,bytes)

# Periodic value noise in -1..1. The lattice wraps around the image, so the
# tile repeats exactly and keeps the same contrast everywhere (FastNoiseLite's
# seamless image blends a skirt, which left a visible low-contrast cross).
# frequency ~ cycles per pixel as in FastNoiseLite; each octave doubles it.
func noise(seed_value: int, frequency: float, octaves := 1) -> PackedFloat32Array:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var result := PackedFloat32Array()
	result.resize(SIZE*SIZE)
	var cells := clampi(int(pow(2.0,roundf(log(frequency*SIZE)/log(2.0)))),1,SIZE)
	var amplitude := 1.0
	for octave in octaves:
		var lattice := PackedFloat32Array()
		lattice.resize(cells*cells)
		for i in cells*cells: lattice[i] = random.randf_range(-1.0,1.0)
		var step := float(SIZE)/cells
		for y in SIZE:
			var fy := float(y)/step
			var y0 := int(fy)%cells; var y1 := (y0+1)%cells
			var ty := smooth(fy-floorf(fy))
			for x in SIZE:
				var fx := float(x)/step
				var x0 := int(fx)%cells; var x1 := (x0+1)%cells
				var tx := smooth(fx-floorf(fx))
				var top := lerpf(lattice[y0*cells+x0],lattice[y0*cells+x1],tx)
				var bottom := lerpf(lattice[y1*cells+x0],lattice[y1*cells+x1],tx)
				result[y*SIZE+x] += lerpf(top,bottom,ty)*amplitude
		cells = mini(cells*2,SIZE)
		amplitude *= 0.5
	var peak := 0.0
	for v in result: peak = maxf(peak,absf(v))
	for i in SIZE*SIZE: result[i] /= maxf(peak,0.001)
	return result

# Periodic value noise with different lattice counts along x and y: streaks
# that run along x (marbling of linoleum, wipe marks). -1..1.
func streaks(seed_value: int, cells_x: int, cells_y: int, octaves := 1) -> PackedFloat32Array:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var result := PackedFloat32Array()
	result.resize(SIZE*SIZE)
	var amplitude := 1.0
	for octave in octaves:
		var lattice := PackedFloat32Array()
		lattice.resize(cells_x*cells_y)
		for i in cells_x*cells_y: lattice[i] = random.randf_range(-1.0,1.0)
		for y in SIZE:
			var fy := float(y)*cells_y/SIZE
			var y0 := int(fy)%cells_y; var y1 := (y0+1)%cells_y
			var ty := smooth(fy-floorf(fy))
			for x in SIZE:
				var fx := float(x)*cells_x/SIZE
				var x0 := int(fx)%cells_x; var x1 := (x0+1)%cells_x
				var tx := smooth(fx-floorf(fx))
				var top := lerpf(lattice[y0*cells_x+x0],lattice[y0*cells_x+x1],tx)
				var bottom := lerpf(lattice[y1*cells_x+x0],lattice[y1*cells_x+x1],tx)
				result[y*SIZE+x] += lerpf(top,bottom,ty)*amplitude
		cells_x = mini(cells_x*2,SIZE); cells_y = mini(cells_y*2,SIZE)
		amplitude *= 0.5
	var peak := 0.0
	for v in result: peak = maxf(peak,absf(v))
	for i in SIZE*SIZE: result[i] /= maxf(peak,0.001)
	return result

func smooth(t: float) -> float:
	return t*t*t*(t*(t*6.0-15.0)+10.0)

# Smooth periodic 1-D random profile in -1..1 (streaks, ribs, grain).
func profile(seed_value: int, smoothing: int) -> PackedFloat32Array:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var values := PackedFloat32Array()
	values.resize(SIZE)
	for i in SIZE: values[i] = random.randf_range(-1.0,1.0)
	for pass_index in smoothing:
		var next := PackedFloat32Array()
		next.resize(SIZE)
		for i in SIZE: next[i] = (values[(i-1)&MASK]+values[i]*2.0+values[(i+1)&MASK])*0.25
		values = next
	var peak := 0.0
	for v in values: peak = maxf(peak,absf(v))
	for i in SIZE: values[i] /= maxf(peak,0.001)
	return values

func edge_distance(local: int, cell: int) -> int:
	return mini(local,cell-1-local)

# 1 m: 2 x 2 carpet squares of 0.5 m laid quarter-turned (pile direction
# alternates), so neighbouring squares differ slightly in tone. Fine joint.
func carpet() -> PackedFloat32Array:
	var tuft := noise(31,0.55); var cloud := noise(32,0.025,2)
	var ribs := profile(33,1); var ribs_b := profile(34,1)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var square := (x>>7)+2*(y>>7)
			var across := square==0 or square==3
			var rib: float = ribs[(y+square*41)&MASK] if across else ribs_b[(x+square*29)&MASK]
			var edge := mini(edge_distance(x&127,128),edge_distance(y&127,128))
			var value := 0.9+(0.022 if across else -0.022)+tuft[i]*0.03+rib*0.022+cloud[i]*0.015
			if edge==0: value -= 0.12
			result[i] = value
	return result

# 2 m: powder-coated sheet, very fine structure and faint vertical traces.
func metal_panel() -> PackedFloat32Array:
	var fine := noise(41,0.5); var broad := noise(42,0.012,3); var traces := profile(43,2); var drift := noise(44,0.03,1)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			result[i] = 0.91+fine[i]*0.015+broad[i]*0.02+traces[x]*(0.012+drift[i]*0.006)
	return result

# 2 m: painted plaster, roller stipple and soft mottling.
func plaster() -> PackedFloat32Array:
	var stipple := noise(51,0.42,2); var mottle := noise(52,0.014,3)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for i in SIZE*SIZE: result[i] = 0.91+stipple[i]*0.024+mottle[i]*0.025
	return result

# 1.2 m: 2 x 2 suspended ceiling tiles of 0.6 m, lighter T-bar, shadow line
# at the tile edge and a fine perforation every ~28 mm.
func ceiling_tile() -> PackedFloat32Array:
	var fibre := noise(61,0.5); var cloud := noise(62,0.02,2)
	var tones := [0.008,-0.006,-0.004,0.007]
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var lx := x&127; var ly := y&127
			var edge := mini(edge_distance(lx,128),edge_distance(ly,128))
			var value: float = 0.895+tones[(x>>7)+2*(y>>7)]+fibre[i]*0.018+cloud[i]*0.012
			if lx%6==3 and ly%6==3: value -= 0.06
			if edge<=2: value = 1.0
			elif edge==3: value = 0.8
			result[i] = value
	return result

# 1 m: light grey laminate with a fine lengthwise grain along X.
func laminate() -> PackedFloat32Array:
	var rows := profile(71,2); var rows_b := profile(72,4); var fine := noise(73,0.5); var broad := noise(74,0.02,2)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			result[i] = 0.91+rows[y]*0.025+rows_b[(y+(x>>6))&MASK]*0.012+fine[i]*0.012+broad[i]*0.012
	return result

# 0.25 m: plain-woven upholstery, threads ~2 mm with slight thickness variation.
func fabric() -> PackedFloat32Array:
	var fine := noise(81,0.6); var warp := profile(82,1); var weft := profile(83,1)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var over := (((x>>1)+(y>>1))&1)==0
			var thread: float = warp[x] if over else weft[y]
			result[i] = 0.9+(0.02 if over else -0.02)+thread*0.015+fine[i]*0.015
	return result

# 0.5 m: powder coat with a soft orange-peel structure.
func powder() -> PackedFloat32Array:
	var peel := noise(91,0.11,2); var fine := noise(92,0.6)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for i in SIZE*SIZE: result[i] = 0.9+peel[i]*0.03+fine[i]*0.015
	return result

# 1 m: wood decor in HPL, straight grain along X: soft tone bands, narrow
# darker growth lines with a slow sway, fine pores.
func wood_hpl() -> PackedFloat32Array:
	var warp := noise(101,0.012,2); var fine := noise(102,0.45); var pores := profile(103,1); var bands := profile(104,3)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			# 19 growth lines per image keep the pattern periodic across the edge.
			var line := pow(absf(sin((float(y)+warp[i]*8.0)*TAU*19.0/SIZE)),8.0)
			result[i] = 0.915+bands[y]*0.022-line*0.04+pores[(y*5)&MASK]*0.01+fine[i]*0.01
	return result

# Speckle for server_floor.gdshader, centred on 0.5 (the shader scales it):
# soft cloud plus sparse light and dark flecks of an HPL floor tile.
func floor_speckle() -> PackedFloat32Array:
	var cloud := noise(111,0.06,2); var grain := noise(112,0.45); var flecks := noise(113,0.9)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for i in SIZE*SIZE:
		var value := 0.5+cloud[i]*0.18+grain[i]*0.16
		if flecks[i]>0.9: value = 0.86
		elif flecks[i]<-0.93: value = 0.2
		result[i] = value
	return result

# --- 03 / Programování -------------------------------------------------------

# 2 m: one sheet of linoleum per image. Soft marbling streaks along x, sparse
# light and dark chips, and the welded seam along x at the image edge (the
# sheets run along the room depth). Detail stays within ~4 % (VR shimmer).
func linoleum() -> PackedFloat32Array:
	var marble := streaks(121,4,28,3); var cloud := noise(122,0.012,2); var grain := noise(123,0.5); var chips := noise(124,0.9)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var value := 0.9+marble[i]*0.03+cloud[i]*0.015+grain[i]*0.01
			if chips[i]>0.93: value += 0.05
			elif chips[i]<-0.95: value -= 0.05
			if y==0: value -= 0.07
			elif y==1 or y==SIZE-1: value -= 0.02
			result[i] = value
	return result

# 2 m: lacquered whiteboard, faint grey clouds left by the sponge and a few
# horizontal wipe streaks; almost uniform so it reads as white.
func whiteboard() -> PackedFloat32Array:
	var cloud := noise(131,0.012,3); var wipes := streaks(132,2,24,2); var fine := noise(133,0.5)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for i in SIZE*SIZE:
		var smudge := maxf(cloud[i]-0.2,0.0)*0.06+maxf(wipes[i]-0.35,0.0)*0.05
		result[i] = 0.93-smudge+fine[i]*0.006
	return result

# 0.5 m: pressed cork, coarse granules of different tone and small dark pores.
func cork() -> PackedFloat32Array:
	var granules := noise(141,0.16,2); var fine := noise(142,0.6); var pores := noise(143,0.9); var cloud := noise(144,0.03,2)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for i in SIZE*SIZE:
		var value := 0.9+granules[i]*0.09+fine[i]*0.04+cloud[i]*0.03
		if pores[i]<-0.85: value -= 0.14
		result[i] = value
	return result

# 0.5 m: matte printer paper, very faint fibres.
func paper() -> PackedFloat32Array:
	var fibre := noise(151,0.45); var cloud := noise(152,0.02,2)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for i in SIZE*SIZE: result[i] = 0.93+fibre[i]*0.012+cloud[i]*0.01
	return result

# --- Panorama (hub corridor and 04 hotel pictures), stone, brick and wood (04) ---

# Evening panorama around the pavilion walls (assets/materials/panorama.gdshader).
# The shader draws the dusk gradient by world height; this image only carries
# what lies in front of the sky: three layers of stylised, made-up city
# silhouettes (far: hazy, mid, near: darkest with an embankment band) with lit
# windows, and soft clouds. RGBA with premultiplied alpha, so mipmaps and
# filtering never darken the edges. One image spans half the perimeter
# (43.5 m: two walls) and repeats seamlessly; rows run from the ceiling (top)
# to the floor. No real landmarks, logos or lettering.
const PANORAMA_W := 2048
const PANORAMA_H := 512
const PANORAMA_PERIOD := 43.5
const PANORAMA_HEIGHT := 10.925

func panorama_image() -> Image:
	var w := PANORAMA_W
	var h := PANORAMA_H
	var rgba := PackedFloat32Array()
	rgba.resize(w*h*4)
	# Clouds: long soft streaks between 3.6 and 9.4 m, warm low, cool high.
	var long := periodic_noise(201,w,h,5,36,4)
	var soft := periodic_noise(202,w,h,3,12,2)
	for y in h:
		var metres := PANORAMA_HEIGHT*(1.0-(float(y)+0.5)/h)
		var band := smoothstep(3.6,5.0,metres)*(1.0-smoothstep(7.6,9.4,metres))
		if band <= 0.0: continue
		var tint := Color(0.86,0.6,0.55).lerp(Color(0.5,0.52,0.67),smoothstep(4.5,7.5,metres))
		for x in w:
			var i := y*w+x
			var a := clampf((long[i]*0.7+soft[i]*0.3-0.12)*1.7,0.0,1.0)*band*0.42
			if a <= 0.0: continue
			rgba[i*4] = tint.r*a; rgba[i*4+1] = tint.g*a; rgba[i*4+2] = tint.b*a; rgba[i*4+3] = a
	# [seed, wall colour, top low, top high, width low, width high, window size,
	#  window pitch, lit share, embankment band height]
	var layers := [
		[211,Color("666a90"),2.5,4.4,0.7,2.2,Vector2(0.07,0.1),Vector2(0.22,0.3),0.18,0.0],
		[212,Color("3e4365"),1.9,3.3,0.9,2.6,Vector2(0.1,0.14),Vector2(0.3,0.38),0.3,0.0],
		[213,Color("262a3f"),1.15,2.3,1.2,3.2,Vector2(0.14,0.19),Vector2(0.4,0.5),0.38,0.4],
	]
	for layer in layers: skyline(rgba,layer)
	var bytes := PackedByteArray()
	bytes.resize(w*h*4)
	for i in w*h*4: bytes[i] = clampi(roundi(rgba[i]*255.0),0,255)
	return Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,bytes)

# One silhouette layer: buildings fill the period exactly (seamless), each with
# a roof shape and a window grid anchored to its own left edge.
func skyline(rgba: PackedFloat32Array, layer: Array):
	var w := PANORAMA_W
	var h := PANORAMA_H
	var per_x := w/PANORAMA_PERIOD
	var per_y := h/PANORAMA_HEIGHT
	var random := RandomNumberGenerator.new()
	random.seed = layer[0]
	var widths := []
	var total := 0.0
	while total < PANORAMA_PERIOD:
		var width: float = random.randf_range(layer[4],layer[5])
		widths.append(width)
		total += width
	var fit := PANORAMA_PERIOD/total
	var wall: Color = layer[1]
	var window: Vector2 = layer[6]
	var pitch: Vector2 = layer[7]
	var left := 0.0
	for b in widths.size():
		var width: float = widths[b]*fit
		var top: float = random.randf_range(layer[2],layer[3])
		# 0-4 flat, 5 stepped, 6 tower with a spire, 7 dome, 8 mast, 9 crane
		var shape := random.randi_range(0,9)
		var shade := random.randf_range(-0.04,0.04)
		var body := Color(wall.r+shade,wall.g+shade,wall.b+shade*1.4)
		for x in range(roundi(left*per_x),roundi((left+width)*per_x)):
			var u := (float(x)+0.5)/per_x-left
			var across := absf(u/width*2.0-1.0)
			var roof := top
			match shape:
				5: if across < 0.45: roof = top+0.5
				6: if across < 0.36: roof = top+0.7+(1.0-across/0.36)*minf(width,1.6)
				7: roof = top+sqrt(maxf(0.0,1.0-pow(across/0.7,2.0)))*width*0.32
				8: if absf(u-width*0.5) < 0.03: roof = top+1.3
				9: if absf(u-width*0.3) < 0.04: roof = top+2.2
			var first := maxi(roundi((PANORAMA_HEIGHT-roof)*per_y),0)
			for y in range(first,h):
				var metres := PANORAMA_HEIGHT*(1.0-(float(y)+0.5)/h)
				var colour := body
				if metres < layer[9]: colour = Color(0.11,0.12,0.18)
				else:
					var column := floori(u/pitch.x)
					var row := floori(metres/pitch.y)
					var fx := u-column*pitch.x
					var fy := metres-row*pitch.y
					var inside := fx > (pitch.x-window.x)*0.5 and fx < (pitch.x+window.x)*0.5 and fy > (pitch.y-window.y)*0.5 and fy < (pitch.y+window.y)*0.5
					if inside and metres < top-0.12 and metres > layer[9]+0.15 and u > pitch.x*0.4 and u < width-pitch.x*0.4:
						var roll := hash01(layer[0],b,column,row)
						if roll < layer[8]: colour = Color(1.0,0.8,0.48).lerp(Color(1.0,0.9,0.7),hash01(layer[0]+7,b,column,row))
						else: colour = body.lightened(0.05)
				var i := (y*w+posmod(x,w))*4
				rgba[i] = colour.r; rgba[i+1] = colour.g; rgba[i+2] = colour.b; rgba[i+3] = 1.0
		# Crane jib: a thin horizontal arm at the mast top.
		if shape == 9:
			var jib_y := roundi((PANORAMA_HEIGHT-(top+2.12))*per_y)
			for x in range(roundi((left+width*0.1)*per_x),roundi((left+width*1.4)*per_x)):
				for y in range(jib_y,jib_y+2):
					var i := (y*w+posmod(x,w))*4
					rgba[i] = body.r; rgba[i+1] = body.g; rgba[i+2] = body.b; rgba[i+3] = 1.0
		left += width

func hash01(a: int, b: int, c: int, d: int) -> float:
	var value := (a*73856093) ^ (b*19349663) ^ (c*83492791) ^ (d*2654435761)
	value = (value ^ (value >> 13))*1274126177
	return float((value ^ (value >> 16)) & 0xffff)/65535.0

# Periodic value noise for a w x h image (tiles in both directions), -1..1.
func periodic_noise(seed_value: int, w: int, h: int, cells_x: int, cells_y: int, octaves := 1) -> PackedFloat32Array:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var result := PackedFloat32Array()
	result.resize(w*h)
	var amplitude := 1.0
	for octave in octaves:
		var lattice := PackedFloat32Array()
		lattice.resize(cells_x*cells_y)
		for i in cells_x*cells_y: lattice[i] = random.randf_range(-1.0,1.0)
		for y in h:
			var fy := float(y)*cells_y/h
			var y0 := int(fy)%cells_y; var y1 := (y0+1)%cells_y
			var ty := smooth(fy-floorf(fy))
			for x in w:
				var fx := float(x)*cells_x/w
				var x0 := int(fx)%cells_x; var x1 := (x0+1)%cells_x
				var tx := smooth(fx-floorf(fx))
				var top := lerpf(lattice[y0*cells_x+x0],lattice[y0*cells_x+x1],tx)
				var bottom := lerpf(lattice[y1*cells_x+x0],lattice[y1*cells_x+x1],tx)
				result[y*w+x] += lerpf(top,bottom,ty)*amplitude
		cells_x *= 2; cells_y *= 2
		amplitude *= 0.5
	var peak := 0.0
	for v in result: peak = maxf(peak,absf(v))
	for i in w*h: result[i] /= maxf(peak,0.001)
	return result

# Colour image from three float channels (0..1).
func to_rgb(red: PackedFloat32Array, green: PackedFloat32Array, blue: PackedFloat32Array) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(SIZE*SIZE*3)
	for i in SIZE*SIZE:
		bytes[i*3] = clampi(roundi(red[i]*255.0),0,255)
		bytes[i*3+1] = clampi(roundi(green[i]*255.0),0,255)
		bytes[i*3+2] = clampi(roundi(blue[i]*255.0),0,255)
	return Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_RGB8,bytes)

func hash_tone(a: int, b: int, c: int) -> float:
	var value := (a*73856093) ^ (b*19349663) ^ (c*83492791)
	value = (value ^ (value >> 13))*1274126177
	return float((value ^ (value >> 16)) & 0xffff)/65535.0-0.5

# 0.9 m: London stock brick 225 x 75 mm with mortar joints, stretcher bond.
func brick() -> PackedFloat32Array:
	var grain := noise(261,0.6); var cloud := noise(262,0.04,2)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	var course := SIZE/12.0
	var length := SIZE/4.0
	for y in SIZE:
		var row := int(y/course)
		var ly := float(y)-row*course
		for x in SIZE:
			var shifted := fposmod(float(x)+(length*0.5 if row%2==1 else 0.0),SIZE)
			var column := int(shifted/length)
			var lx := shifted-column*length
			var i := y*SIZE+x
			var value := 0.88+hash_tone(271,column,row)*0.12+grain[i]*0.04+cloud[i]*0.02
			if lx < 2.0 or ly < 2.0: value = 1.0
			result[i] = value
	return result

# 1 m: oiled oak boards 0.125 m wide along x with thin dark joints and grain.
func wood() -> PackedFloat32Array:
	var warp := noise(281,0.012,2); var fine := noise(282,0.45); var bands := profile(283,3)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var board := y/32
			var line := pow(absf(sin((float(y)+warp[i]*10.0+board*7.0)*TAU*11.0/SIZE)),8.0)
			var value := 0.9+hash_tone(291,board,0)*0.08+bands[(y*3)&MASK]*0.015-line*0.05+fine[i]*0.012
			if y%32 == 0: value = 0.6
			result[i] = value
	return result

# 0.5 m: bench slats of 0.1 m with dark 0.025 m gaps between them (gaps run
# along x; on the seat they follow z, on the back y).
func wood_slats() -> PackedFloat32Array:
	var warp := noise(301,0.02,2); var fine := noise(302,0.5)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	var pitch := SIZE/4.0
	for y in SIZE:
		var ly := fposmod(float(y),pitch)
		for x in SIZE:
			var i := y*SIZE+x
			var line := pow(absf(sin((float(y)+warp[i]*6.0)*TAU*9.0/SIZE)),6.0)
			var value := 0.92+hash_tone(311,int(y/pitch),0)*0.06-line*0.04+fine[i]*0.012
			if ly < pitch*0.2: value = 0.35
			elif ly < pitch*0.2+2.0: value -= 0.08
			result[i] = value
	return result

# --- 05 / Počítačové sítě ---------------------------------------------------

# 1.2 m: 2 x 2 static-dissipative (ESD) vinyl tiles of 0.6 m. Thin dark
# conductive fibres run along each tile; neighbouring tiles are laid
# quarter-turned (fibres along x or along y), so the floor reads as tiles even
# where the joint fades out. Fibres stay within 5 %, the 1 px joint is soft.
func esd_vinyl() -> PackedFloat32Array:
	var fibres := streaks(361,3,44,2); var fibres_b := streaks(362,3,44,2); var grain := noise(363,0.5); var cloud := noise(364,0.02,2)
	var tones := [0.012,-0.008,-0.004,0.01]
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var tile := (x>>7)+2*(y>>7)
			var along := tile==0 or tile==3
			var strand: float = fibres[i] if along else fibres_b[x*SIZE+y]
			var fibre := maxf(strand-0.55,0.0)/0.45
			var value: float = 0.915+tones[tile]+grain[i]*0.01+cloud[i]*0.012-fibre*0.05
			var edge := mini(edge_distance(x&127,128),edge_distance(y&127,128))
			if edge==0: value = 0.75
			elif edge==1: value -= 0.02
			result[i] = value
	return result

# 1.2 m: telecom backboard, fire-retardant plywood painted grey. The paint hides
# most of the grain (vertical, 3 %), a fine roller stipple, and the sheet joint
# along y at the image edge (sheets stand 1.2 m wide).
func plywood() -> PackedFloat32Array:
	var warp := noise(371,0.015,2); var stipple := noise(372,0.42,2); var bands := profile(373,3); var cloud := noise(374,0.02,2)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var line := pow(absf(sin((float(x)+warp[i]*9.0)*TAU*13.0/SIZE)),10.0)
			var value := 0.915+bands[x]*0.015-line*0.03+stipple[i]*0.012+cloud[i]*0.012
			if x==0: value = 0.72
			elif x==1 or x==SIZE-1: value -= 0.04
			result[i] = value
	return result

# --- Academy hub -----------------------------------------------------------

# 1 m: solid oak lamella, grain running vertically (along the image columns,
# so it stays upright on walls in world triplanar UVs), soft tone bands and
# fine pores, no gaps (wood_slats has horizontal gaps that would turn the tall
# slats beside the portals into ladders).
func lamella() -> PackedFloat32Array:
	var warp := noise(381,0.012,2); var fine := noise(382,0.45); var bands := profile(383,3)
	var result := PackedFloat32Array(); result.resize(SIZE*SIZE)
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var line := pow(absf(sin((float(x)+warp[i]*8.0)*TAU*15.0/SIZE)),8.0)
			result[i] = 0.91+bands[x]*0.03-line*0.05+fine[i]*0.012
	return result

# 04 airport windows: a sunny apron seen through the glass, colour RGB
# 1024 x 256 (6 m x 2.4 m): sky, distant terminal and hangars, the grass edge,
# taxiway lines and two parked aircraft. Unshaded in the game (no lights).
func apron() -> Image:
	var w := 1024
	var h := 256
	var bytes := PackedByteArray()
	bytes.resize(w*h*3)
	var haze := periodic_noise(301,w,h,6,2,2)
	var random := RandomNumberGenerator.new()
	random.seed = 302
	var buildings := []
	var x := 0
	while x < w:
		var width := random.randi_range(40,140)
		buildings.append([x,mini(x+width,w),random.randi_range(150,182),random.randf_range(0.55,0.75)])
		x += width+random.randi_range(10,60)
	for y in h:
		for px in w:
			var i := y*w+px
			var c: Color
			if y < 150:
				var t2 := float(y)/150.0
				c = Color(0.46,0.66,0.86).lerp(Color(0.8,0.87,0.92),t2*t2)
				c = c.lerp(Color(0.93,0.94,0.95),clampf(haze[i]-0.35,0.0,1.0)*0.35*(1.0-t2))
			elif y < 186:
				c = Color(0.62,0.7,0.62).lerp(Color(0.5,0.58,0.47),float(y-150)/36.0)
			else:
				c = Color(0.46,0.47,0.48).lerp(Color(0.38,0.39,0.4),float(y-186)/70.0)
			for b in buildings:
				if px >= b[0] and px < b[1] and y >= b[2] and y < 186:
					c = Color(0.78,0.8,0.82)*b[3]+Color(0.1,0.11,0.13)
					if (px-b[0])%9 < 5 and (y-b[2])%8 < 3: c = c.lerp(Color(0.32,0.42,0.52),0.6)
			if y >= 196 and y <= 198 and px%48 < 30: c = Color(0.92,0.8,0.25)
			if y >= 232 and y <= 233: c = Color(0.9,0.9,0.85)
			bytes[i*3] = clampi(roundi(c.r*255.0),0,255); bytes[i*3+1] = clampi(roundi(c.g*255.0),0,255); bytes[i*3+2] = clampi(roundi(c.b*255.0),0,255)
	for plane in [[260,214,1.0],[690,206,0.8]]:
		draw_aircraft(bytes,w,h,plane[0],plane[1],plane[2])
	return Image.create_from_data(w,h,false,Image.FORMAT_RGB8,bytes)

# A side view of a parked aircraft without markings: fuselage, wing, tail, windows.
func draw_aircraft(bytes: PackedByteArray, w: int, h: int, cx: int, base: int, s: float):
	var body := Color(0.95,0.96,0.97)
	var shade := Color(0.7,0.73,0.76)
	var length := int(220*s)
	var height := int(26*s)
	for y in range(base-height,base):
		for x in range(cx-length/2,cx+length/2):
			if x < 0 or x >= w or y < 0 or y >= h: continue
			var nose := float(x-(cx+length/2-height))/height
			if nose > 0.0 and (pow(nose,2)+pow(float(base-height/2-y)/(height*0.5),2)) > 1.0: continue
			var c := body if y < base-height/3 else shade
			if y == base-height+int(9*s) and (x-cx)%int(maxf(6*s,3)) < 2 and x < cx+length/2-height: c = Color(0.2,0.26,0.32)
			put(bytes,w,x,y,c)
	for y in range(base-height-int(46*s),base-height):
		var span := int((base-height-y)*0.6)
		for x in range(cx-length/2+span,cx-length/2+span+int(26*s)):
			if x >= 0 and x < w and y >= 0: put(bytes,w,x,y,body.darkened(0.05))
	for y in range(base-int(10*s),base-int(4*s)):
		for x in range(cx-int(40*s),cx+int(50*s)):
			if x >= 0 and x < w: put(bytes,w,x,y,shade.darkened(0.1))
	for gear in [cx-int(60*s),cx+int(70*s)]:
		for y in range(base,mini(base+int(8*s),h)):
			for x in range(gear-2,gear+3):
				if x >= 0 and x < w: put(bytes,w,x,y,Color(0.12,0.12,0.13))

func put(bytes: PackedByteArray, w: int, x: int, y: int, c: Color):
	var i := (y*w+x)*3
	bytes[i] = clampi(roundi(c.r*255.0),0,255); bytes[i+1] = clampi(roundi(c.g*255.0),0,255); bytes[i+2] = clampi(roundi(c.b*255.0),0,255)

# --- 04 / Konverzace v angličtině: environment surfaces (512 px, own seeds 310-339) ---
# Higher resolution than the older 256 px images: they are seen from 1-3 m at
# the student's mark. Grey L8, mean ~0.9 (colour = albedo_color), seamless.
const N04 := 512

func grey(values: PackedFloat32Array, n: int) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(n*n)
	for i in n*n: bytes[i] = clampi(roundi(values[i]*255.0),0,255)
	return Image.create_from_data(n,n,false,Image.FORMAT_L8,bytes)

func hash2(seed_value: int, a: int, b: int) -> float:
	return hash01(seed_value,a,b,7)

# 1.2 m: oak herringbone, planks 0.075 x 0.3 m (32 x 128 px), two repeats.
func parquet() -> Image:
	var along_x := periodic_noise(310,N04,N04,4,96,3)
	var along_y := periodic_noise(311,N04,N04,96,4,3)
	var fine := periodic_noise(312,N04,N04,128,128,1)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	var w := 32
	var n := 4
	for y in N04:
		for x in N04:
			var i := y*N04+x
			var a := x/w; var b := y/w
			var d := posmod(a-b,2*n)
			var horizontal := d < n
			var plank := Vector2i(a-d,b) if horizontal else Vector2i(a,b+(d-n))
			var tone := (hash2(313,posmod(plank.x,64),posmod(plank.y,64))-0.5)*0.12
			var grain: float = along_x[i] if horizontal else along_y[i]
			var value := 0.9+tone+grain*0.035+fine[i]*0.01
			# Seams: the plank's own outline (1 px dark, 1 px soft).
			var lx := x-plank.x*w if horizontal else x-a*w
			var ly := y-b*w if horizontal else y-(plank.y-(n-1))*w
			var length := w*n
			var edge := mini(mini(lx,(length if horizontal else w)-1-lx),mini(ly,(w if horizontal else length)-1-ly))
			if edge == 0: value = 0.58
			elif edge == 1: value -= 0.05
			result[i] = clampf(value,0.0,1.0)
	return grey(result,N04)

# 1.6 m: white marble, soft clouds and two families of thin grey veins.
func marble() -> Image:
	var turbulence := periodic_noise(314,N04,N04,6,6,4)
	var cloud := periodic_noise(315,N04,N04,4,4,3)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	for y in N04:
		for x in N04:
			var i := y*N04+x
			var u := float(x)/N04; var v := float(y)/N04
			var p1 := absf(sin(TAU*(2.0*u+1.0*v)+turbulence[i]*5.0))
			var p2 := absf(sin(TAU*(1.0*u-3.0*v)+turbulence[i]*7.0+1.3))
			var vein := pow(1.0-p1,14.0)*0.28+pow(1.0-p2,22.0)*0.14
			result[i] = clampf(0.94+cloud[i]*0.035-vein,0.0,1.0)
	return grey(result,N04)

# 0.8 m: hotel wallpaper, satin stripes 0.05 m with a small diamond motif.
func wallpaper() -> Image:
	var fine := periodic_noise(316,N04,N04,128,128,1)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	var stripe := N04/16
	for y in N04:
		for x in N04:
			var i := y*N04+x
			var value := 0.92 if (x/stripe)%2 == 0 else 0.875
			var cx := posmod(x,stripe*2)-stripe; var cy := posmod(y,stripe*2)-stripe
			var diamond := absf(cx)+absf(cy)
			if (x/(stripe*2)+y/(stripe*2))%2 == 0 and diamond < 9: value = 0.83 if diamond > 5 else 0.95
			result[i] = clampf(value+fine[i]*0.008,0.0,1.0)
	return grey(result,N04)

# 1.0 m: wool rug, diamond lattice with medallions and a fibre texture.
func rug() -> Image:
	var fibre := periodic_noise(317,N04,N04,256,256,1)
	var mottle := periodic_noise(318,N04,N04,8,8,2)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	var cell := N04/4
	for y in N04:
		for x in N04:
			var i := y*N04+x
			var cx := posmod(x,cell)-cell/2; var cy := posmod(y,cell)-cell/2
			var d := absf(cx)+absf(cy)
			var value := 0.78
			if d < 18: value = 1.0
			elif d < 26: value = 0.62
			elif d < 50: value = 0.86 if (int(d)/6)%2 == 0 else 0.74
			elif d > cell/2-8 and d < cell/2+2: value = 0.95
			result[i] = clampf(value+fibre[i]*0.05+mottle[i]*0.03,0.0,1.0)
	return grey(result,N04)

# 0.5 m: leather of the hotel sofa, fine pebble grain and soft creases.
func leather() -> Image:
	var grain := periodic_noise(319,N04,N04,160,160,2)
	var creases := periodic_noise(320,N04,N04,6,14,3)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	for i in N04*N04:
		var pebble := absf(grain[i])
		result[i] = clampf(0.92-pebble*0.07-pow(maxf(creases[i],0.0),3.0)*0.08,0.0,1.0)
	return grey(result,N04)

# 1.8 m: airport hall, polished 0.6 m tiles (3 x 3), speckle and thin joints.
func airport_tile() -> Image:
	var speckle := periodic_noise(321,N04,N04,200,200,1)
	var cloud := periodic_noise(322,N04,N04,6,6,2)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	var tile := N04/3
	for y in N04:
		for x in N04:
			var i := y*N04+x
			var tx := x/tile; var ty := y/tile
			var value := 0.91+(hash2(323,tx,ty)-0.5)*0.04+cloud[i]*0.02
			if speckle[i] > 0.82: value -= 0.12
			elif speckle[i] < -0.85: value += 0.05
			var jx := mini(x%tile,tile-1-x%tile); var jy := mini(y%tile,tile-1-y%tile)
			if mini(jx,jy) == 0: value = 0.62
			result[i] = clampf(value,0.0,1.0)
	return grey(result,N04)

# 0.5 m: baggage belt, rubber ribs 0.03 m across the belt.
func rubber() -> Image:
	var fine := periodic_noise(324,N04,N04,96,96,2)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	for y in N04:
		for x in N04:
			var rib := 0.5+0.5*cos(TAU*float(x)*16.0/N04)
			result[y*N04+x] = clampf(0.82+rib*0.12+fine[y*N04+x]*0.02,0.0,1.0)
	return grey(result,N04)

# 0.2 m: linen tablecloth, plain weave with slubs.
func linen() -> Image:
	var slubs_x := periodic_noise(325,N04,N04,4,128,2)
	var slubs_y := periodic_noise(326,N04,N04,128,4,2)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	for y in N04:
		for x in N04:
			var i := y*N04+x
			var over := ((x/4)+(y/4))%2 == 0
			var thread: float = slubs_x[i] if over else slubs_y[i]
			var weave := 0.5+0.5*sin(TAU*(float(y) if over else float(x))/4.0)
			result[i] = clampf(0.92+weave*0.025-0.012+thread*0.02,0.0,1.0)
	return grey(result,N04)

# 1.2 m: slate chalkboard, chalk haze wiped in broad strokes.
func slate() -> Image:
	var haze := periodic_noise(327,N04,N04,5,3,3)
	var strokes := periodic_noise(328,N04,N04,3,40,2)
	var fine := periodic_noise(329,N04,N04,160,160,1)
	var result := PackedFloat32Array(); result.resize(N04*N04)
	for i in N04*N04:
		result[i] = clampf(0.88+maxf(haze[i],0.0)*0.07+absf(strokes[i])*0.025+fine[i]*0.012,0.0,1.0)
	return grey(result,N04)
