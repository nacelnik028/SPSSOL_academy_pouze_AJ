extends RefCounted

const LEVEL_DB := -19.0
const FIRST_GAP := 9.0
const REPEAT_GAP := 24.0

var paths := {}
var streams := {}
var player: AudioStreamPlayer
var current := ""
var remaining := FIRST_GAP

func prepare(kind: String):
	if not paths.has(kind) or streams.has(kind): return
	var clip := load(paths[kind]) as AudioStreamWAV
	if clip == null: return
	streams[kind] = clip

func update(kind: String, parent: Node, delta: float):
	if kind != current:
		silence()
		if paths.has(kind): current = kind
	if current.is_empty(): return
	remaining -= delta
	if remaining > 0.0: return
	remaining = REPEAT_GAP
	prepare(current)
	if not streams.has(current): return
	if not is_instance_valid(player):
		player = AudioStreamPlayer.new()
		player.name = "StationSound"
		player.bus = "Environment"
		player.volume_db = LEVEL_DB
		parent.add_child(player)
	player.stream = streams[current]
	player.play()

func silence():
	if is_instance_valid(player) and player.stream != null:
		player.stop()
		player.stream = null
	current = ""
	remaining = FIRST_GAP
