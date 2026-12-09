extends SceneTree

# AA/AAA surface and object textures (tools/build_pbr_textures.py from the CC0 sources of
# tools/fetch_cc0_sources.py): every room surface kind except the unshaded apron has its
# PC set (colour, normal, ORM) and its PICO colour image, the files are imported as VRAM
# textures with mipmaps, they repeat without seams, the materials are assembled for the PC
# and for the PICO, the rooms_plain A/B switch removes and restores them, the PICO profile
# keeps the world mapping of textured surfaces, the export presets ship only the images of
# their platform and the credits name the CC0 licence. Headless (RoomSurfaces.allow_headless);
# the look is captured by tests/quality_rooms_*.gd (tools/run_quality_rooms_0102.ps1).
# The framed pictures of the hub corridor and the hotel show photo_city (CC0 night HDRI).

const RoomSurfaces = preload("res://scripts/world/RoomSurfaces.gd")
const PBR = preload("res://scripts/world/SurfaceTextures.gd")
const Geo = preload("res://scripts/world/Geometry.gd")
const Profile = preload("res://scripts/xr/PicoPerformance.gd")
const MAPS := ["albedo","normal","orm","mobile"]
const FLOOR := ["floor_speckle","floor_speckle_mobile","floor_normal","floor_orm"]
const DETAIL := ["detail_metal_normal","detail_metal_orm","detail_paint_normal","detail_paint_orm"]
const PHOTO := ["photo_city","photo_city_mobile"]
const PC_ONLY := ["*_albedo.jpg","*_normal.jpg","*_orm.jpg","floor_speckle.jpg","photo_city.jpg"]
var checks := 0
var failures := 0

func _init():
	call_deferred("run")

func check(ok: bool, caption: String):
	checks += 1
	if not ok: failures += 1; push_error(caption)

func path_of(image_name: String) -> String:
	return PBR.FOLDER+image_name+".jpg"

func texture_is(texture, image_name: String) -> bool:
	return texture != null and texture.resource_path == path_of(image_name)

func run():
	files()
	seams()
	pc_materials()
	mobile_materials()
	plain_switch()
	legacy_switch()
	floors()
	photos()
	object_detail()
	pico_profile()
	exports_and_credits()
	RoomSurfaces.release()
	RoomSurfaces.allow_headless = false
	RoomSurfaces.quality_override = ""
	Geo.detail_textures.clear()
	print("PBR TEXTURES: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func import_ok(image_name: String, normal: bool) -> bool:
	var import_path := path_of(image_name)+".import"
	if not FileAccess.file_exists(import_path): return false
	var text := FileAccess.get_file_as_string(import_path)
	return text.contains("compress/mode=2") and text.contains("mipmaps/generate=true") \
		and text.contains("compress/normal_map=%d" % (1 if normal else 2)) and text.contains("detect_3d/compress_to=0")

# Sets with their own colour (wood, stone, leather, cork) keep only the brightness of
# the palette colour; the others take the colour times the gain.
func expected_colour(colour: Color, entry: Dictionary) -> Color:
	return RoomSurfaces.neutral(colour,float(entry.gain)) if entry.get("own",false) else RoomSurfaces.gained(colour,float(entry.gain))

func files():
	var kinds: Array = RoomSurfaces.KINDS.keys()
	for kind in kinds:
		if kind == "apron": continue
		check(PBR.SETS.has(kind),"PBR: povrch %s nemá sadu textur" % kind)
		# The former grey image stays as the --legacy-surfaces fallback.
		var legacy: String = RoomSurfaces.LEGACY_IMAGE.get(kind,kind)
		check(FileAccess.file_exists(RoomSurfaces.FOLDER+legacy+".png"),"PBR: chybí původní obrázek %s.png" % legacy)
	check(not PBR.SETS.has("apron"),"PBR: panorama ranveje zůstává neosvětlený obrázek")
	for kind in PBR.SETS:
		var entry: Dictionary = PBR.SETS[kind]
		check(kinds.has(kind),"PBR: sada %s nepatří žádnému povrchu" % kind)
		# Own-colour sets keep only the luminance of albedo_color (RoomSurfaces.neutral clamps it
		# to 1): a saturated set stored darker (brick, mean 0.32) may need a gain up to 2.6.
		var top := 2.6 if entry.get("own",false) else 1.6
		check(float(entry.metres) > 0.0 and float(entry.gain) >= 0.9 and float(entry.gain) <= top,"PBR: %s má nesmyslné měřítko nebo zisk %s" % [kind, entry])
		for map in MAPS:
			var image_name: String = kind+"_"+map
			check(FileAccess.file_exists(path_of(image_name)),"PBR: chybí %s.jpg" % image_name)
			check(import_ok(image_name,map=="normal"),"PBR: %s.jpg nemá import VRAM s mipmapami" % image_name)
		var albedo: Texture2D = load(path_of(kind+"_albedo"))
		var normal: Texture2D = load(path_of(kind+"_normal"))
		var mobile: Texture2D = load(path_of(kind+"_mobile"))
		check(albedo != null and albedo.get_width() >= 1020 and albedo.get_width() == albedo.get_height(),"PBR: %s_albedo není čtverec 1 K" % kind)
		check(normal != null and albedo != null and normal.get_size() == albedo.get_size(),"PBR: normála %s nemá velikost barvy" % kind)
		check(mobile != null and mobile.get_width() == 512 and mobile.get_height() == 512,"PBR: %s_mobile nemá 512 px" % kind)
	for image_name in FLOOR+DETAIL+PHOTO:
		check(FileAccess.file_exists(path_of(image_name)),"PBR: chybí %s.jpg" % image_name)
		check(import_ok(image_name,image_name.ends_with("_normal")),"PBR: %s.jpg nemá import VRAM s mipmapami" % image_name)

# Wrap seam: the step across the image edge is never larger than the largest step between
# neighbouring columns (rows) inside the image, which includes the drawn tile joints.
func seams():
	var names: Array = []
	for kind in PBR.SETS: names += [kind+"_albedo", kind+"_mobile"]
	names += ["floor_speckle","floor_speckle_mobile"]+PHOTO
	for image_name in names:
		var image := Image.new()
		if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path_of(image_name))) != OK:
			check(false,"PBR: %s.jpg nejde přečíst" % image_name)
			continue
		image.convert(Image.FORMAT_L8)
		var size := image.get_width()
		var data := image.get_data()
		# The photo band repeats only around (x); square tiles both ways.
		if image.get_height() != size:
			check(image_name.begins_with("photo_city") and size == image.get_height()*8,"PBR: %s není čtverec ani pás 360 x 45 stupňů" % image_name)
			var rows := image.get_height()
			var steps_x := PackedFloat32Array()
			steps_x.resize(size)
			for line in range(0,rows,8):
				for i in size: steps_x[i] += absi(int(data[line*size+i])-int(data[line*size+(i+1)%size]))
			var inside_x := 0.0
			for i in size-1: inside_x = maxf(inside_x,steps_x[i])
			check(steps_x[size-1] <= inside_x*1.05+2.0*float(rows)/8.0,"PBR: %s má šev na okraji 360 stupňů" % image_name)
			continue
		for axis in 2:
			var steps := PackedFloat32Array()
			steps.resize(size)
			for line in range(0,size,16):
				for i in size:
					var a: int = data[line*size+i] if axis == 0 else data[i*size+line]
					var next := (i+1)%size
					var b: int = data[line*size+next] if axis == 0 else data[next*size+line]
					steps[i] += absi(a-b)
			var wrap := steps[size-1]
			var inside := 0.0
			for i in size-1: inside = maxf(inside,steps[i])
			check(wrap <= inside*1.05+2.0*float(size)/16.0,"PBR: %s má šev na okraji (%s, osa %d): %.0f > %.0f" % [image_name, "x" if axis == 0 else "y", axis, wrap, inside])

func reset(quality: String):
	RoomSurfaces.release()
	RoomSurfaces.allow_headless = true
	RoomSurfaces.quality_override = quality

func pc_materials():
	reset("pc")
	check(RoomSurfaces.enabled() and RoomSurfaces.pbr_enabled() and RoomSurfaces.quality() == "pc","PBR: test nepřepnul povrchy na PC")
	for kind in PBR.SETS:
		var spec: Array = RoomSurfaces.KINDS[kind]
		var entry: Dictionary = PBR.SETS[kind]
		var item := RoomSurfaces.material(kind)
		check(texture_is(item.albedo_texture,kind+"_albedo"),"PBR PC: %s nemá barvu PBR" % kind)
		check(item.normal_enabled and texture_is(item.normal_texture,kind+"_normal") and is_equal_approx(item.normal_scale,1.0),"PBR PC: %s nemá normálovou mapu" % kind)
		check(texture_is(item.roughness_texture,kind+"_orm") and item.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN and is_equal_approx(item.roughness,1.0),"PBR PC: %s nemá drsnost v zeleném kanálu ORM" % kind)
		check(item.ao_enabled and texture_is(item.ao_texture,kind+"_orm") and item.ao_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_RED,"PBR PC: %s nemá okluzi v červeném kanálu ORM" % kind)
		check(item.albedo_color.is_equal_approx(expected_colour(spec[3],entry)),"PBR PC: %s nemá barvu se ziskem" % kind)
		check(item.uv1_world_triplanar and item.uv1_scale.is_equal_approx(Vector3.ONE/float(entry.metres)),"PBR PC: %s nemá světové mapování %.2f m" % [kind, entry.metres])
		check(is_equal_approx(float(item.get_meta("base_roughness")),float(spec[1])) and item.get_meta("base_color") == spec[3],"PBR PC: %s neuchovává výchozí barvu a drsnost" % kind)

func mobile_materials():
	reset("mobile")
	for kind in PBR.SETS:
		var spec: Array = RoomSurfaces.KINDS[kind]
		var item := RoomSurfaces.material(kind)
		check(texture_is(item.albedo_texture,kind+"_mobile"),"PBR PICO: %s nemá barvu s upečeným reliéfem" % kind)
		check(not item.normal_enabled and item.normal_texture == null and item.roughness_texture == null and not item.ao_enabled,"PBR PICO: %s má mapy, které vertex lighting nepoužije" % kind)
		check(is_equal_approx(item.roughness,float(spec[1])),"PBR PICO: %s nemá původní drsnost" % kind)
		check(item.albedo_color.is_equal_approx(expected_colour(spec[3],PBR.SETS[kind])),"PBR PICO: %s nemá barvu se ziskem" % kind)

func plain_switch():
	reset("pc")
	var item := RoomSurfaces.material("plaster")
	var floor_item := RoomSurfaces.server_floor({})
	RoomSurfaces.set_textures_enabled(false)
	check(item.albedo_texture == null and not item.normal_enabled and item.roughness_texture == null and not item.ao_enabled,"PBR: rooms_plain nechal na omítce obrázky")
	check(is_equal_approx(item.roughness,0.92) and item.albedo_color == RoomSurfaces.KINDS.plaster[3],"PBR: rooms_plain nevrátil barvu a drsnost omítky")
	check(floor_item.get_shader_parameter("speckle") == null and float(floor_item.get_shader_parameter("surface")) == 0.0 and float(floor_item.get_shader_parameter("detail")) == 0.0,"PBR: rooms_plain nechal na podlaze textury")
	RoomSurfaces.set_textures_enabled(true)
	check(texture_is(item.albedo_texture,"plaster_albedo") and item.normal_enabled and is_equal_approx(item.roughness,1.0),"PBR: textury omítky se po rooms_plain nevrátily")
	check(texture_is(floor_item.get_shader_parameter("tile_normal"),"floor_normal") and float(floor_item.get_shader_parameter("surface")) == 1.0,"PBR: textury podlahy se po rooms_plain nevrátily")

# PicoBench "rooms_legacy" swaps the CC0 images for the former grey ones at run time and back.
func legacy_switch():
	reset("mobile")
	var item := RoomSurfaces.material("plaster")
	var floor_item := RoomSurfaces.server_floor({})
	var picture := RoomSurfaces.panorama({})
	RoomSurfaces.legacy_override = true
	RoomSurfaces.set_textures_enabled(true)
	check(item.albedo_texture != null and item.albedo_texture.resource_path == RoomSurfaces.FOLDER+"plaster.png" and item.albedo_color == RoomSurfaces.KINDS.plaster[3],"PBR: rooms_legacy nevrátil šedý obrázek omítky")
	check(floor_item.get_shader_parameter("speckle") != null and floor_item.get_shader_parameter("speckle").resource_path == RoomSurfaces.FOLDER+"floor_speckle.png","PBR: rooms_legacy nevrátil staré teraco")
	check(float(picture.get_shader_parameter("photo_on")) == 0.0,"PBR: rooms_legacy nechal fotografii v obrazech")
	RoomSurfaces.legacy_override = false
	RoomSurfaces.set_textures_enabled(true)
	check(texture_is(item.albedo_texture,"plaster_mobile") and texture_is(floor_item.get_shader_parameter("speckle"),"floor_speckle_mobile") and float(picture.get_shader_parameter("photo_on")) == 1.0,"PBR: po rooms_legacy se textury CC0 nevrátily")
	RoomSurfaces.legacy_override = true
	RoomSurfaces.release()
	check(not RoomSurfaces.legacy_override,"PBR: release() nechal rooms_legacy zapnutý")

func floors():
	reset("pc")
	var pc := RoomSurfaces.server_floor({})
	check(texture_is(pc.get_shader_parameter("speckle"),"floor_speckle"),"PBR PC: podlaha nemá teraco PBR")
	check(texture_is(pc.get_shader_parameter("tile_normal"),"floor_normal") and texture_is(pc.get_shader_parameter("tile_orm"),"floor_orm"),"PBR PC: podlaha nemá normálu a ORM dlaždic")
	check(float(pc.get_shader_parameter("surface")) == 1.0 and float(pc.get_shader_parameter("detail")) == 1.0,"PBR PC: podlaha nemá zapnutý povrch")
	reset("mobile")
	var mobile := RoomSurfaces.server_floor({})
	check(texture_is(mobile.get_shader_parameter("speckle"),"floor_speckle_mobile"),"PBR PICO: podlaha nemá teraco s upečeným reliéfem")
	check(mobile.get_shader_parameter("tile_normal") == null and float(mobile.get_shader_parameter("surface")) == 0.0,"PBR PICO: podlaha čte normálu dlaždic")
	# RG normal maps (RGTC): the shader must rebuild z, else the floor is lit from below.
	var code: String = RoomSurfaces.SERVER_FLOOR.code
	check(code.contains("t.z = sqrt(max(0.0,1.0-dot(t.xy,t.xy)))"),"PBR: shader podlahy nedopočítává z normálové mapy RG")

func photos():
	for quality in ["pc","mobile"]:
		reset(quality)
		var item := RoomSurfaces.panorama({"photo_period":12.0})
		var image_name := "photo_city" if quality == "pc" else "photo_city_mobile"
		check(texture_is(item.get_shader_parameter("photo"),image_name) and float(item.get_shader_parameter("photo_on")) == 1.0,"PBR %s: obrazy nemají fotografii %s" % [quality, image_name])
		check(item.get_shader_parameter("panorama") != null,"PBR %s: kreslené panorama zůstává pro --legacy-surfaces" % quality)
		RoomSurfaces.set_textures_enabled(false)
		check(item.get_shader_parameter("photo") == null and float(item.get_shader_parameter("photo_on")) == 0.0,"PBR %s: rooms_plain nechal fotografii" % quality)
		RoomSurfaces.set_textures_enabled(true)
		check(texture_is(item.get_shader_parameter("photo"),image_name),"PBR %s: fotografie se po rooms_plain nevrátila" % quality)
	var code: String = RoomSurfaces.PANORAMA.code
	check(code.contains("uniform float photo_on") and code.contains("s / photo_period + photo_shift") and code.contains("unshaded"),"PBR: shader panoramatu nemá neosvětlený fotografický režim")
	var photo: Texture2D = load(path_of("photo_city"))
	var mobile: Texture2D = load(path_of("photo_city_mobile"))
	check(photo != null and photo.get_width() == 4096 and photo.get_height() == 512 and mobile != null and mobile.get_width() == 2048,"PBR: fotografie nemá 4096 x 512 (PICO 2048 x 256)")

func object_detail():
	check(not Geo.detail_wanted(),"PBR: detail předmětů se nesmí zapnout bez okna (testy, PICO)")
	var metal := StandardMaterial3D.new()
	Geo.add_detail(metal,"metal",0.6)
	check(is_equal_approx(metal.roughness,0.6/Geo.DETAIL_ROUGHNESS) and is_equal_approx(float(metal.get_meta("base_roughness")),0.6),"PBR: detail kovu nepřepočítal drsnost")
	check(metal.normal_enabled and texture_is(metal.normal_texture,"detail_metal_normal") and texture_is(metal.roughness_texture,"detail_metal_orm"),"PBR: kov nemá detailní mapy")
	check(metal.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN and not metal.ao_enabled,"PBR: detail kovu čte drsnost z G a okluzi nevzorkuje")
	check(metal.uv1_world_triplanar and metal.uv1_scale.is_equal_approx(Vector3.ONE/0.5),"PBR: detail kovu nemá světové mapování 0,5 m")
	var paint := StandardMaterial3D.new()
	Geo.add_detail(paint,"paint",0.95)
	check(is_equal_approx(paint.roughness,1.0) and texture_is(paint.normal_texture,"detail_paint_normal") and paint.get_meta("detail") == "paint","PBR: detail laku")

func pico_profile():
	reset("pc")
	var profile := Profile.new()
	var item := RoomSurfaces.material("plaster")
	profile.simplify_material(item)
	check(item.uv1_triplanar and item.uv1_world_triplanar and item.albedo_texture != null,"PBR: profil PICO zrušil mapování textury povrchu")
	check(not item.normal_enabled and item.roughness_texture == null and not item.ao_enabled and is_equal_approx(item.roughness,0.92),"PBR: profil PICO nechal mapy povrchu nebo nevrátil drsnost")
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.4,0.45,0.5)
	Geo.add_detail(metal,"metal",0.36)
	profile.simplify_material(metal)
	check(not metal.normal_enabled and metal.roughness_texture == null and not metal.uv1_triplanar and is_equal_approx(metal.roughness,0.36),"PBR: profil PICO nevrátil kov bez detailu")

func preset_filters() -> Dictionary:
	var result := {}
	var platform := ""
	for line in FileAccess.get_file_as_string("res://export_presets.cfg").split("\n"):
		if line.begins_with("[preset.") : platform = ""
		elif line.begins_with("platform="): platform = line.get_slice("\"",1)
		elif line.begins_with("exclude_filter=") and platform != "":
			result[platform] = result.get(platform,[])+[line.get_slice("\"",1)]
	return result

func exports_and_credits():
	var filters := preset_filters()
	check(filters.get("Windows Desktop",[]).size() >= 2 and filters.get("Android",[]).size() >= 2,"PBR: chybí předvolby exportu")
	for exclude in filters.get("Windows Desktop",[]):
		check(exclude.contains("assets/textures/pbr/*_mobile.jpg"),"PBR: Windows balí obrázky PICO")
		for pattern in PC_ONLY: check(not exclude.contains("assets/textures/pbr/"+pattern),"PBR: Windows vynechává %s" % pattern)
	for exclude in filters.get("Android",[]):
		for pattern in PC_ONLY: check(exclude.contains("assets/textures/pbr/"+pattern),"PBR: APK balí mapu PC %s" % pattern)
		check(not exclude.contains("_mobile.jpg"),"PBR: APK vynechává obrázky PICO")
	var credits := FileAccess.get_file_as_string(PBR.FOLDER+"CREDITS.md")
	check(credits.contains("CC0 1.0"),"PBR: CREDITS.md neuvádí licenci CC0")
	for kind in PBR.SETS: check(credits.contains(kind),"PBR: CREDITS.md neuvádí zdroj povrchu %s" % kind)
	for image_name in ["detail_metal","detail_paint","photo_city","shanghai_bund"]: check(credits.contains(image_name),"PBR: CREDITS.md neuvádí %s" % image_name)
