extends RefCounted

# The "Speech" audio bus (character voices). It sends to Master, so the shared
# volume and mute of DisplaySettings (Master bus) apply to speech as well.
# Created once, from wherever speech is played first (until 2.3.8 LondonSpeech).
const NAME := "Speech"

static func ensure() -> String:
	if AudioServer.get_bus_index(NAME) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,NAME)
		AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	return NAME

static func audible() -> bool:
	for name_value in [NAME,"Master"]:
		var index := AudioServer.get_bus_index(name_value)
		if index >= 0 and (AudioServer.is_bus_mute(index) or AudioServer.get_bus_volume_db(index) <= -75): return false
	return true
