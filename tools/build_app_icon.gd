extends SceneTree
# Ikona hry „SPŠSOL Academy – Angličtina“: dvě bubliny rozhovoru, vepředu „EN“ (tyrkys hry), vzadu „CZ“
# (korálová barva učebny 04). Jeden zdroj kresby, Godot (ThorVG) z něj vykreslí všechny soubory:
#   assets/icons/anglictina.svg            ikona projektu (config/icon: okno a lišta Windows, náhrada v PICO)
#   assets/icons/launcher/icon_192.png     ikona Androidu/PICO (launcher_icons/main_192x192)
#   assets/icons/launcher/foreground_432.png, background_432.png, monochrome_432.png  adaptivní ikona Androidu
#   assets/icons/launcher/anglictina.ico   ikona souboru EXE (16–256 px, obrázky PNG; malé velikosti zjednodušené)
# Složka launcher/ je vyřazená z herních balíčků (export filtry), exportér si ji čte z projektu.
#   <console exe> --headless --path . --script tools/build_app_icon.gd
const NAVY := "#0d1a2c"
const TEAL := "#4de0cb"
const CORAL := "#e9a18b"
const FRONT := "M25 44 H77 A13 13 0 0 1 90 57 V83 A13 13 0 0 1 77 96 H44 L24 114 L28 96 H25 A13 13 0 0 1 12 83 V57 A13 13 0 0 1 25 44 Z"
const EN := "M44 58 H30 V82 H44 M30 70 H41 M52 82 V58 L71 82 V58"
const BACK := "M65 12 H103 A11 11 0 0 1 114 23 V41 A11 11 0 0 1 103 52 H100 L108 65 L90 52 H65 A11 11 0 0 1 54 41 V23 A11 11 0 0 1 65 12 Z"
const CZ := "M81.5 25.5 A8.5 10 0 1 0 81.5 38.5 M88 22.5 H102 L88 41.5 H102"

func art(mono: bool = false) -> String:
	var ink := "#ffffff" if mono else TEAL
	var parts := ""
	if not mono:
		parts += '<path d="%s" fill="%s"/>' % [BACK,CORAL]
		parts += '<path d="%s" fill="none" stroke="%s" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/>' % [CZ,NAVY]
	parts += '<path d="%s" fill="%s" stroke="%s" stroke-width="5" stroke-linejoin="round"/>' % [FRONT,"none" if mono else NAVY,ink]
	parts += '<path d="%s" fill="none" stroke="%s" stroke-width="6.5" stroke-linecap="round" stroke-linejoin="round"/>' % [EN,ink]
	return parts

# The front bubble alone, enlarged: legible at 16–24 px.
func small_art() -> String:
	return '<g transform="translate(64 62) scale(1.3) translate(-51 -79)">%s</g>' % art()

func svg(body: String, background: String = "") -> String:
	var back := '<rect width="128" height="128" rx="28" fill="%s"/>' % background if background != "" else ""
	return '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">%s%s</svg>' % [back,body]

# Adaptive layers: 108 dp canvas, launchers show the middle 72 dp and keep the middle 66 dp safe.
func adaptive(body: String) -> String:
	return svg('<g transform="translate(64 64) scale(0.7) translate(-63 -63)">%s</g>' % body)

func render(text: String, size: int) -> Image:
	var image := Image.new()
	var error := image.load_svg_from_string(text, size/128.0)
	assert(error == OK and image.get_width() == size, "SVG se nevykreslilo (%d px)" % size)
	image.convert(Image.FORMAT_RGBA8)
	return image

func save(image: Image, path: String):
	var error := image.save_png(path)
	assert(error == OK, "Nelze zapsat "+path)
	print("ICON ", path, " ", image.get_width(), " px")

func _init():
	var root := ProjectSettings.globalize_path("res://assets/icons")
	DirAccess.make_dir_recursive_absolute(root.path_join("launcher"))
	var full := svg('<g transform="translate(63 63) scale(0.88) translate(-63 -63)">%s</g>' % art(),NAVY)
	var file := FileAccess.open(root.path_join("anglictina.svg"),FileAccess.WRITE)
	file.store_string(full+"\n")
	file.close()
	save(render(full,192),root.path_join("launcher/icon_192.png"))
	save(render(adaptive(art()),432),root.path_join("launcher/foreground_432.png"))
	var background := Image.create(432,432,false,Image.FORMAT_RGBA8)
	background.fill(Color(NAVY))
	save(background,root.path_join("launcher/background_432.png"))
	save(render(adaptive(art(true)),432),root.path_join("launcher/monochrome_432.png"))
	# ICO with PNG entries (Windows Vista and newer read them, also as RT_ICON resources).
	var sizes := [16,24,32,48,64,128,256]
	var images := []
	for size in sizes:
		images.append(render(svg(small_art(),NAVY) if size <= 24 else full,size).save_png_to_buffer())
	var ico := StreamPeerBuffer.new()
	ico.put_u16(0); ico.put_u16(1); ico.put_u16(sizes.size())
	var offset := 6+16*sizes.size()
	for i in sizes.size():
		var size: int = sizes[i]
		ico.put_u8(0 if size >= 256 else size); ico.put_u8(0 if size >= 256 else size)
		ico.put_u8(0); ico.put_u8(0); ico.put_u16(1); ico.put_u16(32)
		ico.put_u32(images[i].size()); ico.put_u32(offset)
		offset += images[i].size()
	for data in images: ico.put_data(data)
	file = FileAccess.open(root.path_join("launcher/anglictina.ico"),FileAccess.WRITE)
	file.store_buffer(ico.data_array)
	file.close()
	print("ICON ", root.path_join("launcher/anglictina.ico"), " ", sizes)
	quit()
