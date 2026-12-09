extends RefCounted

# Edition AI on PICO (decisions of 8. 12. 2026, PROMPT_OBSAH_PRES_WIFI.md): the
# teacher folder obsah/04-konverzace comes from the school AI server, so every
# headset plays what the server plays and Volný rozhovor s AI stays available.
#
# After a /v1/health with the same content version and another fingerprint
# (AiConversationClient.downloadable) the client downloads GET /v1/content. The
# texts are written into user://obsah/.nove, read back with the game's reader,
# checked against the server's fingerprint and swapped with the folder at once,
# like „Nahrát do brýlí PICO.bat“ (.nove → 04-konverzace, the old one as .stare).
# On any error the previous folder stays. A running conversation keeps its
# turns: the swap and reload wait until it has ended (the next selection).
#
# The marker .zdroj.json in the folder says it came from the server (readers
# ignore files in the folder's root; the cable script does not copy it). With a
# server that plays its built-in content only a downloaded folder is removed; a
# folder uploaded by cable stays. Windows reports the difference only: the
# teacher edits the folder next to the EXE directly (decision 1).
#
# No network here (AiConversationClient.gd is the only network script) and no
# static variables. The save and the results never change.

signal changed

const SOURCE := "res://scripts/english/conversation/ConversationSource.gd"
const ORIGIN := ".zdroj.json"
const FRESH := ".nove"
const OLD := ".stare"

# "" (idle), "downloading", "waiting" (downloaded, a conversation is running),
# "updated", "error" (error = code for AiConversationClient.explanation()).
var state := ""
var error := ""
var pending: Dictionary = {}
# The client's health_serial last acted on: one download per health check.
var serial := -1
var updated_at := ""
# Tests: the writing fails after this many files (-1 = never).
var fail_write_after := -1

# Only the game's own folder in user:// (PICO); not the folder next to the EXE.
static func enabled(manager) -> bool:
	return str(manager.content_dir()).begins_with("user://")

func busy() -> bool:
	return state == "downloading"

func set_state(value: String, code := ""):
	state = value
	error = code
	changed.emit()

# After the client's health check (the selection in 04, saving the teacher's
# settings). True when the catalogue was reloaded from a new folder.
func run(client, manager, room = null) -> bool:
	if busy(): return false
	if not pending.is_empty(): return apply(manager,room)
	if not enabled(manager) or client.health_serial == serial: return false
	serial = client.health_serial
	if not client.downloadable(client.last_health,manager.catalog):
		if state == "error": set_state("")
		return false
	set_state("downloading")
	var result: Dictionary = await client.fetch_content(manager.catalog)
	if not result.ok:
		# One request at a time: a busy client is asked again after the next check.
		if result.error == "busy": serial = -1
		set_state("" if result.error == "busy" else "error",result.error)
		return false
	pending = result.data
	return apply(manager,room)

func apply(manager, room) -> bool:
	if manager.active():
		set_state("waiting")
		return false
	var data := pending
	pending = {}
	var dir: String = manager.content_dir()
	var code := ""
	if data.files.is_empty(): code = remove_downloaded(dir,data.content_sha256,manager.builtin_sha256)
	else: code = write_folder(dir,data.files,data.content_sha256,fail_write_after)
	if code != "":
		set_state("error",code)
		return false
	manager.reload_catalog()
	if room != null: room.content_reloaded()
	updated_at = Time.get_datetime_string_from_system(false,true)
	set_state("updated")
	return true

# Text for the selection page; "" when there is nothing to say.
func status_text() -> String:
	match state:
		"downloading": return "Stahuji obsah učitele ze školního serveru…"
		"waiting": return "Obsah učitele ze školního serveru je stažený. Použije se po skončení rozhovoru."
		"updated": return "Obsah aktualizován ze školního serveru (%s)." % updated_at.substr(11,5)
		"error": return load("res://scripts/english/conversation/ai/AiConversationClient.gd").explanation(error)
	return ""

# --- Folder --------------------------------------------------------------------

# The bytes the reader reads back as text (unreadable = sent as latin-1 with
# an error: the original bytes again, so the game reports the same error).
static func file_bytes(text: String, unreadable: bool) -> PackedByteArray:
	var bytes := PackedByteArray()
	if unreadable:
		bytes.resize(text.length())
		for i in text.length():
			var code := text.unicode_at(i)
			if code > 255: return PackedByteArray([0xFF,0xFE,0xFD])
			bytes[i] = code
	else: bytes = text.to_utf8_buffer()
	# The reader drops one BOM; a text that starts with one keeps it.
	if bytes.size() >= 3 and bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF:
		bytes = PackedByteArray([0xEF,0xBB,0xBF])+bytes
	return bytes

static func remove_tree(path: String) -> bool:
	if not DirAccess.dir_exists_absolute(path): return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK
	var dir := DirAccess.open(path)
	if dir == null: return false
	dir.include_hidden = true
	for file in dir.get_files(): dir.remove(file)
	for sub in dir.get_directories(): remove_tree(path.path_join(sub))
	return DirAccess.remove_absolute(path) == OK

# Writes [[path, text, unreadable]] into .nove next to dir, reads it back like
# the game, and swaps it with dir. "" = done, else the error code; on an error
# dir stays as it was and .nove is removed.
static func write_folder(dir: String, files: Array, fingerprint: String, fail_after := -1) -> String:
	var source = load(SOURCE)
	var parent := dir.get_base_dir()
	var fresh := parent.path_join(FRESH)
	var old := parent.path_join(OLD)
	remove_tree(fresh)
	remove_tree(old)
	if DirAccess.make_dir_recursive_absolute(fresh) != OK: return "content_write"
	var unreadable := {}
	for item in files:
		if fail_after >= 0 and unreadable.size() >= fail_after: return discard(fresh,"content_write")
		var path := fresh.path_join(item[0])
		if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK: return discard(fresh,"content_write")
		var file := FileAccess.open(path,FileAccess.WRITE)
		if file == null: return discard(fresh,"content_write")
		file.store_buffer(file_bytes(item[1],item[2]))
		var failed := file.get_error() != OK
		file.close()
		if failed: return discard(fresh,"content_write")
		unreadable[item[0]] = bool(item[2])
	var marker := FileAccess.open(fresh.path_join(ORIGIN),FileAccess.WRITE)
	if marker == null: return discard(fresh,"content_write")
	marker.store_string(JSON.stringify({"source":"server","content_sha256":fingerprint,
		"downloaded":Time.get_datetime_string_from_system(false,true)},"\t")+"\n")
	marker.close()
	# Read back exactly as load_folder() will: same files, texts, errors and fingerprint.
	var texts := []
	for item in source.source_files(fresh):
		var read: Dictionary = source.read_text(item[1])
		if not unreadable.has(item[0]) or read.has("error") != unreadable[item[0]]: return discard(fresh,"content_hash")
		texts.append([item[0],read.text])
	if texts.size() != files.size() or source.source_hash(texts) != fingerprint: return discard(fresh,"content_hash")
	if DirAccess.dir_exists_absolute(dir) and DirAccess.rename_absolute(dir,old) != OK: return discard(fresh,"content_write")
	if DirAccess.rename_absolute(fresh,dir) != OK:
		if DirAccess.dir_exists_absolute(old): DirAccess.rename_absolute(old,dir)
		return discard(fresh,"content_write")
	remove_tree(old)
	return ""

static func discard(fresh: String, code: String) -> String:
	remove_tree(fresh)
	return code

# The server plays its built-in content (no teacher folder): a folder this game
# downloaded goes, the game plays its built-in content too. A folder uploaded
# by cable stays (decision 5) and AI stays hidden until the server has it.
static func remove_downloaded(dir: String, fingerprint: String, builtin: String) -> String:
	if fingerprint != builtin: return "content_invalid"
	if not DirAccess.dir_exists_absolute(dir): return ""
	if str(load(SOURCE).origin(dir).get("source","")) != "server": return "content_cable"
	var old := dir.get_base_dir().path_join(OLD)
	remove_tree(old)
	if DirAccess.rename_absolute(dir,old) != OK: return "content_write"
	remove_tree(old)
	return ""
