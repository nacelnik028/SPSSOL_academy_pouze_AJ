extends RefCounted

# Keep the SVG source: DPITexture rasterizes a separate, sharp texture for
# each display scale instead of magnifying the default theme's tiny bitmaps.
static var cache: Dictionary={}

static func icon(kind: String,disabled=false) -> DPITexture:
	var key=kind+str(disabled)
	if cache.has(key): return cache[key]
	var ink="#64748b" if disabled else "#dce8f5"
	var accent="#64748b" if disabled else "#3ddbc6"
	var body=""
	var size=Vector2i(16,16)
	match kind:
		"split":
			size=Vector2i(40,12); body='<path d="M8 4h24M8 8h24"/>'
		"down": body='<path d="m4 6 4 4 4-4"/>'
		"up": body='<path d="m4 10 4-4 4 4"/>'
		"right": body='<path d="m6 4 4 4-4 4"/>'
		"left": body='<path d="m10 4-4 4 4 4"/>'
		"updown":
			size=Vector2i(16,24)
			body='<path d="m4 8 4-4 4 4m-8 8 4 4 4-4"/>'
		"checked","unchecked","indeterminate":
			body='<rect x="1.5" y="1.5" width="13" height="13" rx="3" fill="#102135"/>'
			if kind=="checked": body+='<path d="m4.5 8 2.3 2.5 4.7-5" stroke="%s"/>' % accent
			if kind=="indeterminate": body+='<path d="M4.5 8h7" stroke="%s"/>' % accent
		"radio_checked","radio_unchecked":
			body='<circle cx="8" cy="8" r="6.5" fill="#102135"/>'
			if kind=="radio_checked": body+='<circle cx="8" cy="8" r="3" fill="%s" stroke="none"/>' % accent
		"on","off","on_mirrored","off_mirrored":
			size=Vector2i(36,20)
			var active=kind.begins_with("on")
			var right=active!=kind.ends_with("mirrored")
			body='<rect x="1" y="1" width="34" height="18" rx="9" fill="%s" stroke="%s"/><circle cx="%d" cy="10" r="6" fill="%s" stroke="none"/>' % ["#194d4a" if active else "#0a1727",accent if active else "#52667e",26 if right else 10,accent if active else ink]
		"search": body='<circle cx="6.5" cy="6.5" r="4.5"/><path d="m10 10 4 4"/>'
		"close": body='<path d="m4 4 8 8m0-8-8 8"/>'
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><g fill="none" stroke="%s" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % [size.x,size.y,size.x,size.y,ink,body]
	var texture=DPITexture.create_from_string(svg)
	texture.fix_alpha_border=true
	cache[key]=texture
	return texture

# Larger line glyphs for areas, menu commands and status chips (24 px grid).
const GLYPHS = {
	# 04 / Konverzace v angličtině: hotel desk bell, aeroplane, plate with cutlery.
	"microphone":'<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M6 10v1a6 6 0 0 0 12 0v-1M12 17v4M9 21h6"/>',
	"bell":'<path d="M4 18h16"/><path d="M6 18a6 6 0 0 1 12 0"/><path d="M12 12V9"/><path d="M10 9h4"/>',
	"plane":'<path d="M3 12h7l4-7h2l-2 7h5l2-2v4l-2-2h-5l2 7h-2l-4-7H3z"/>',
	"plate":'<circle cx="12" cy="12" r="5"/><path d="M3 4v6M2 4v3a1 1 0 0 0 2 0V4M3 10v10"/><path d="M21 4c-1.5 1-2 3-2 6h2v10"/>',
	"server":'<rect x="4" y="3.5" width="16" height="7" rx="1.6"/><rect x="4" y="13.5" width="16" height="7" rx="1.6"/><path d="M7.5 7h.01M7.5 17h.01M11 7h5.5M11 17h5.5"/>',
	"training":'<path d="M2.5 9 12 4.5 21.5 9 12 13.5z"/><path d="M6.5 11v4.6c0 1.6 2.6 3.2 5.5 3.2s5.5-1.6 5.5-3.2V11M21.5 9v5.5"/>',
	"code":'<path d="m8 7-5 5 5 5M16 7l5 5-5 5M13.8 4.5l-3.6 15"/>',
	"chat":'<path d="M4 5h16v10.5H10L5 19.5V15.5H4z"/><path d="M8 9h8M8 12.2h5"/>',
	"network":'<circle cx="12" cy="5" r="2.4"/><circle cx="5" cy="19" r="2.4"/><circle cx="19" cy="19" r="2.4"/><path d="M12 7.4V12M12 12l-5.3 5.2M12 12l5.3 5.2"/>',
	"play":'<path d="M7.5 4.8v14.4L19 12z"/>',
	"resume":'<path d="M4.5 12a7.5 7.5 0 1 0 2.2-5.3M4.5 4.5v3.8h3.8"/>',
	"map":'<path d="M12 21s-7-6.1-7-11a7 7 0 0 1 14 0c0 4.9-7 11-7 11z"/><circle cx="12" cy="10" r="2.5"/>',
	"chart":'<path d="M4 20V11M10 20V5M16 20v-6.5M21 20H3"/>',
	"book":'<path d="M3 5.5c3-1.4 6-1.4 9 0V20c-3-1.4-6-1.4-9 0zM12 5.5c3-1.4 6-1.4 9 0V20c-3-1.4-6-1.4-9 0z"/>',
	"gear":'<circle cx="12" cy="12" r="3.3"/><path d="M12 2.8v3M12 18.2v3M2.8 12h3M18.2 12h3M5.5 5.5l2.1 2.1M16.4 16.4l2.1 2.1M5.5 18.5l2.1-2.1M16.4 7.6l2.1-2.1"/>',
	"exit":'<path d="M14 4h5v16h-5M10.5 8 6.5 12l4 4M6.5 12H16"/>',
	"vr":'<rect x="2.5" y="7" width="19" height="10" rx="3"/><circle cx="8" cy="12" r="2"/><circle cx="16" cy="12" r="2"/>',
	"help":'<circle cx="12" cy="12" r="9"/><path d="M9.6 9.4a2.5 2.5 0 1 1 3.4 2.3c-.7.3-1 .8-1 1.5v.6M12 16.8h.01"/>',
	"save":'<path d="M5 4h11l3 3v13H5z"/><path d="M8 4v5h7V4M8 20v-6h8v6"/>',
	"ticket":'<path d="M4 6.5h16V10a2 2 0 0 0 0 4v3.5H4V14a2 2 0 0 0 0-4z"/><path d="M14.5 6.5v11"/>',
	"check":'<path d="m5 12.5 4.5 4.5L19 7.5"/>',
	"lock":'<rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>',
	"pulse":'<path d="M3 12h4l2.2-6 4.6 12 2.2-6h5"/>',
	"wrench":'<path d="M14.6 5.4a4.2 4.2 0 0 0-5.3 5.3L4 16l4 4 5.3-5.3a4.2 4.2 0 0 0 5.3-5.3l-2.6 2.6-2.5-.5-.5-2.5z"/>',
	"scan":'<path d="M4 8.5V5h3.5M20 8.5V5h-3.5M4 15.5V19h3.5M20 15.5V19h-3.5M7 12h10"/>',
	"clipboard":'<rect x="5.5" y="4.5" width="13" height="16" rx="2"/><path d="M9 4.5V3h6v1.5M8.5 10h7M8.5 13.5h7M8.5 17h4"/>',
	"history":'<path d="M4.5 12a7.5 7.5 0 1 0 2.2-5.3M4.5 4.5v3.8h3.8M12 8v4.5l3 2"/>',
	"list":'<path d="M9 6h11M9 12h11M9 18h11M4.5 6h.01M4.5 12h.01M4.5 18h.01"/>',
	"dot":'<circle cx="12" cy="12" r="4" fill="currentColor"/>'
}

static func glyph(kind: String, color: Color, pixels: int = 24) -> DPITexture:
	var key="glyph:"+kind+":"+color.to_html(false)+":"+str(pixels)
	if cache.has(key): return cache[key]
	var ink="#"+color.to_html(false)
	var body=String(GLYPHS.get(kind,GLYPHS.dot)).replace("currentColor",ink)
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 24 24"><g fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % [pixels,pixels,ink,body]
	var texture=DPITexture.create_from_string(svg)
	texture.fix_alpha_border=true
	cache[key]=texture
	return texture

static func apply(theme: Theme):
	theme.set_icon("arrow","OptionButton",icon("down"))
	for state in ["","_hover","_pressed","_disabled"]:
		for direction in ["up","down"]:
			theme.set_icon(direction+state,"SpinBox",icon(direction,state=="_disabled"))
	theme.set_icon("updown","SpinBox",icon("updown"))
	for type in ["CheckBox","Tree","PopupMenu"]:
		for name in ["checked","unchecked","radio_checked","radio_unchecked","indeterminate"]:
			for state in ["","_disabled"]: theme.set_icon(name+state,type,icon(name,state!=""))
	for name in ["checked","unchecked"]:
		for state in ["","_disabled"]:
			for mirror in ["","_mirrored"]:
				theme.set_icon(name+state+mirror,"CheckButton",icon(("on" if name=="checked" else "off")+mirror,state!=""))
	for pair in [["arrow","down"],["arrow_collapsed","right"],["arrow_collapsed_mirrored","left"],["select_arrow","right"],["updown","updown"]]:
		theme.set_icon(pair[0],"Tree",icon(pair[1]))
	theme.set_icon("submenu","PopupMenu",icon("right"))
	theme.set_icon("submenu_mirrored","PopupMenu",icon("left"))
	theme.set_icon("search","PopupMenu",icon("search"))
	theme.set_icon("close","Window",icon("close"))
	theme.set_icon("close_pressed","Window",icon("close"))
