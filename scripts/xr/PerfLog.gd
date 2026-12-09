extends Node

# One performance line every few seconds for `adb logcat -s godot`, so real
# PICO frame rates can be measured without any on-screen overlay. Added only
# on Android (or with `--perf-log`); it never changes the game state.
const INTERVAL = 5.0
var shell
var elapsed := 0.0
var frames := 0
var worst := 0.0
var last_line := ""

func _init():
	name = "PicoPerfLog"
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float):
	elapsed += delta
	frames += 1
	worst = maxf(worst,delta)
	if elapsed < INTERVAL: return
	last_line = summary()
	print(last_line)
	elapsed = 0.0
	frames = 0
	worst = 0.0

func summary() -> String:
	var where := Vector3.ZERO
	var mode := "?"
	if shell != null and is_instance_valid(shell.world) and is_instance_valid(shell.world.player):
		where = shell.world.player.global_position
		mode = shell.mode
	var rate := 0.0
	var interface = XRServer.find_interface("OpenXR")
	if interface != null and interface.is_initialized(): rate = interface.display_refresh_rate
	return "ACADEMY_PERF fps=%.1f worst_ms=%.1f process_ms=%.2f physics_ms=%.2f draw=%d objects=%d primitives=%d video_mib=%.0f static_mib=%.0f hz=%.0f mode=%s pos=%.1f,%.1f" % [
		frames/maxf(elapsed,0.001), worst*1000.0,
		Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,
		rate, mode, where.x, where.z]
