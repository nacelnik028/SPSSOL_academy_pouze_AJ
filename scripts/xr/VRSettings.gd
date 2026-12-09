extends RefCounted

# VR comfort profile stored in user://vr_settings.cfg.
# Version 2 defaults to joystick walking. Version 3 stores controller vibrations.
const VERSION = 3
const LOCOMOTION = ["smooth","teleport"]
const TURN_MODES = ["snap","smooth"]
const SNAP_DEGREES = [15,30,45]
const TURN_SPEEDS = [60,90,120,180]
const DIRECTIONS = ["head","hand"]
const VIGNETTES = ["off","mild","strong"]
const HANDS = ["left","right"]
const REFRESH_RATES = [72,90]
static var path_override = ""
var locomotion = "smooth"
var turn_mode = "snap"
var snap_degrees = 30
var turn_speed = 90
var move_direction = "head"
var vignette = "mild"
var move_hand = "left"
var refresh_rate = 72
var speed = 1.8
var seated = false
var haptics := true
# Extra virtual height (m) added to the tracked eye height; 2.2.0 default +10 cm.
var height_offset = 0.1
var panel_scale = 1.0
var panel_distance = 1.25

func path() -> String:
	return path_override if path_override != "" else "user://vr_settings.cfg"

func choice(cfg: ConfigFile, key: String, allowed: Array):
	var value = cfg.get_value("comfort",key,get(key))
	if value in allowed: set(key,value)

func load_settings():
	var cfg = ConfigFile.new()
	if cfg.load(path()) != OK: return
	var version = cfg.get_value("comfort","version",1)
	choice(cfg,"locomotion",LOCOMOTION)
	# Version 1 always stored its default "teleport"; it could not express a
	# deliberate choice, so joystick walking becomes active once after update.
	if not version is int or version < 2: locomotion = "smooth"
	choice(cfg,"turn_mode",TURN_MODES)
	choice(cfg,"snap_degrees",SNAP_DEGREES)
	choice(cfg,"turn_speed",TURN_SPEEDS)
	choice(cfg,"move_direction",DIRECTIONS)
	choice(cfg,"vignette",VIGNETTES)
	choice(cfg,"move_hand",HANDS)
	choice(cfg,"refresh_rate",REFRESH_RATES)
	var walk = cfg.get_value("comfort","speed",1.8)
	if typeof(walk) in [TYPE_INT,TYPE_FLOAT] and is_finite(walk): speed = clampf(walk,0.8,2.5)
	seated = cfg.get_value("comfort","seated",false) == true
	var vibration = cfg.get_value("comfort","haptics",true)
	haptics = vibration if version is int and version>=3 and vibration is bool else true
	for item in [["panel_scale",0.8,1.4],["panel_distance",0.9,2.0],["height_offset",-0.3,0.5]]:
		var value=cfg.get_value("comfort",item[0],get(item[0]))
		if typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value): set(item[0],clampf(value,item[1],item[2]))

func save_settings() -> Error:
	var cfg = ConfigFile.new()
	cfg.set_value("comfort","version",VERSION)
	for key in ["locomotion","turn_mode","snap_degrees","turn_speed","move_direction","vignette","move_hand","refresh_rate","speed","seated","haptics","height_offset","panel_scale","panel_distance"]: cfg.set_value("comfort",key,get(key))
	return cfg.save(path())

func reset_comfort():
	locomotion = "smooth"; turn_mode = "snap"; snap_degrees = 30; turn_speed = 90
	move_direction = "head"; vignette = "mild"; move_hand = "left"; speed = 1.8
