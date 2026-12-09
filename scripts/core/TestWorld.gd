extends RefCounted

const Saves = preload("res://scripts/progression/SaveManager.gd")
const Display = preload("res://scripts/core/DisplaySettings.gd")
const Comfort = preload("res://scripts/xr/VRSettings.gd")
const DEVICE_FIXTURE := "user://academy_test_world_audit.json"

static func fixture_path() -> String:
	if not OS.is_debug_build(): return ""
	if OS.has_feature("android") and OS.has_feature("academy_ai"):
		# The exported launcher drops ADB command-line extras. Only ADB run-as
		# or the app itself can provision this file in the private app directory.
		return DEVICE_FIXTURE if FileAccess.file_exists(DEVICE_FIXTURE) else ""
	if "--test-world" in OS.get_cmdline_user_args(): return OS.get_environment("ACADEMY_AI_AUDIT_FIXTURE")
	return ""

static func content_audit_path() -> String:
	return load("res://scripts/english/conversation/ContentDeviceAudit.gd").requested_path() if OS.is_debug_build() else ""

static func prepare():
	var fixture := fixture_path()
	var bench := OS.is_debug_build() and OS.has_feature("android") and FileAccess.file_exists("user://pico_bench.cfg")
	var content := content_audit_path() != ""
	if "--test-world" not in OS.get_cmdline_user_args() and fixture == "" and not bench and not content: return
	var tag := "pico_bench" if bench else ("audit_profile" if fixture != "" else ("content_audit" if content else str(OS.get_process_id())))
	var profile := "academy_test_world_" + tag
	var path := "user://" + profile
	if fixture != "" and not OS.has_feature("android"): path = fixture.get_base_dir().path_join(profile)
	if Saves.path_override == "": Saves.path_override = path + ".json"
	if Display.path_override == "": Display.path_override = path + ".cfg"
	if Comfort.path_override == "": Comfort.path_override = path + "_vr.cfg"

# The teacher folder of 04 in the real game (ContentDeviceAudit.gd), isolated profile.
static func start_content_audit(shell):
	var path := content_audit_path()
	if path == "": return
	var audit = load("res://scripts/english/conversation/ContentDeviceAudit.gd").new()
	audit.shell = shell
	audit.fixture_path = path
	shell.add_child(audit)

static func start_ai_audit(shell):
	var fixture := fixture_path()
	if fixture == "" or not OS.has_feature("academy_ai"): return
	var audit = load("res://scripts/english/conversation/ai/AiLocalAudit.gd").new()
	audit.shell = shell
	audit.fixture_path = fixture
	shell.add_child(audit)
