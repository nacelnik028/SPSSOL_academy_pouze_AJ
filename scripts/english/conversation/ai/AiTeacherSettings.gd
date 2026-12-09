extends RefCounted

const PATH := "user://conversation_ai.cfg"
const ROUNDS := 15000

var path := PATH
var enabled := false
var server := ""
var class_code := ""
var device_id := ""
var agreed := false
var salt := ""
var pin_hash := ""

func read():
	var file := ConfigFile.new()
	if file.load(path) == OK:
		enabled = file.get_value("teacher","enabled",false) == true
		server = str(file.get_value("teacher","server",""))
		class_code = str(file.get_value("teacher","code",""))
		device_id = str(file.get_value("teacher","device",""))
		salt = str(file.get_value("teacher","salt",""))
		pin_hash = str(file.get_value("teacher","pin_hash",""))
		agreed = file.get_value("student","notice_accepted",false) == true
	if not is_device_id(device_id): device_id = Crypto.new().generate_random_bytes(16).hex_encode()

static func is_device_id(value: String) -> bool:
	return value.length() == 32 and value.is_valid_hex_number(false)

func write() -> Error:
	var file := ConfigFile.new()
	file.set_value("teacher","enabled",enabled)
	file.set_value("teacher","server",server)
	file.set_value("teacher","code",class_code)
	file.set_value("teacher","device",device_id)
	file.set_value("teacher","salt",salt)
	file.set_value("teacher","pin_hash",pin_hash)
	file.set_value("student","notice_accepted",agreed)
	return file.save(path)

static func valid_pin(pin: String) -> bool:
	return RegEx.create_from_string("^[0-9]{6,12}$").search(pin) != null

static func digest(pin: String, pin_salt: String) -> String:
	var value := (pin_salt+":"+pin).to_utf8_buffer()
	for _i in ROUNDS:
		var context := HashingContext.new()
		context.start(HashingContext.HASH_SHA256)
		context.update(value)
		value = context.finish()
	return value.hex_encode()

func check_pin(pin: String) -> bool:
	return not pin_hash.is_empty() and valid_pin(pin) and digest(pin,salt) == pin_hash

func set_pin(pin: String):
	salt = Crypto.new().generate_random_bytes(16).hex_encode()
	pin_hash = digest(pin,salt)

func configure(active: bool, address: String, code: String) -> Error:
	var previous := [enabled,server,class_code,agreed]
	if server != address or class_code != code: agreed = false
	enabled = active
	server = address
	class_code = code
	var err := write()
	if err != OK:
		enabled = previous[0]
		server = previous[1]
		class_code = previous[2]
		agreed = previous[3]
	return err
