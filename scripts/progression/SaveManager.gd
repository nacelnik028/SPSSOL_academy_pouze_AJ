extends RefCounted

const Validator = preload("res://scripts/progression/SaveValidator.gd")
const PATH = "user://academy_save.json"
const MAX_SAVE_BYTES=8388608
static var path_override = ""
static var last_message = ""
static var validator
# SHA256 of the last file this process wrote and verified at that path. If the
# file on disk still has exactly these bytes, re-parsing and re-validating it
# before the next write cannot find anything new (any other byte -> full check).
static var verified_path = ""
static var verified_sha256 = ""
# Background writes (2.3.0, PICO): a save on the main thread cost a ~100 ms frame
# on the headset (room transitions, pose after teleport, opening menus). When
# enabled (Android), save_game_background() snapshots the data on the main
# thread and serializes, validates, writes, verifies and renames on a worker
# thread. Only one write runs at a time; the newest waiting state replaces an
# older waiting one. Every synchronous entry point first waits for it, so the
# order of writes and the guarantees of save_game() stay the same.
# --async-saves runs the PC test suites with the PICO behaviour.
static var async_writes = OS.has_feature("android") or "--async-saves" in OS.get_cmdline_user_args()
static var worker_validator
static var task_id = -1
static var task_result = {}
static var in_flight = {}
static var queued = {}

static func rules():
	if validator==null: validator=Validator.new()
	return validator

static func save_path() -> String:
	return path_override if path_override != "" else PATH

static func load_game() -> Dictionary:
	wait_for_background()
	var read: Array=read_save(save_path(),rules())
	last_message=read[1]
	return read[0]

# Pure reader (no static state): [data or {}, message]. Also used by the worker.
static func read_save(path: String, checker) -> Array:
	if not FileAccess.file_exists(path): return [{},""]
	var file=FileAccess.open(path,FileAccess.READ)
	if file==null:
		return [{},"Uložený postup nelze přečíst. Původní soubor zůstává chráněný."]
	if file.get_length()>MAX_SAVE_BYTES:
		file.close(); return [{},"Uložený soubor překračuje limit 8 MiB. Původní soubor zůstává chráněný."]
	var parser=JSON.new()
	var error=parser.parse(file.get_as_text())
	file.close()
	if error!=OK or not checker.valid(parser.data):
		return [{},"Uložený postup má poškozený JSON nebo neplatnou strukturu. Nebyl načten ani přepsán."]
	return [parser.data,""]

static func export_progress(destination: String) -> Error:
	var data=load_game()
	if data.is_empty(): return ERR_INVALID_DATA
	if ProjectSettings.globalize_path(destination)==ProjectSettings.globalize_path(save_path()): return ERR_INVALID_PARAMETER
	var file=FileAccess.open(destination,FileAccess.WRITE)
	if file==null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data,"\t"))
	file.flush()
	var error=file.get_error()
	file.close()
	return error

static func import_progress(source: String) -> Error:
	var input=FileAccess.open(source,FileAccess.READ)
	if input==null: return FileAccess.get_open_error()
	var length=input.get_length(); input.close()
	if length>MAX_SAVE_BYTES: return ERR_INVALID_DATA
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(source))!=OK or not rules().valid(parser.data): return ERR_INVALID_DATA
	if FileAccess.file_exists(save_path()):
		var backup=save_path()+".before-import-"+str(Time.get_unix_time_from_system())+".bak"
		var error=DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path()),ProjectSettings.globalize_path(backup))
		if error!=OK: return error
	return save_game(parser.data)

static func failed(error: Error, message: String) -> Error:
	last_message=message+". Aktuální změny jsou pouze v paměti. Zkontroluj místo na disku a přístup ke složce, potom zkus uložení znovu."
	return error

static func save_game(data: Dictionary, recover_invalid: bool = false) -> Error:
	# A newer complete state follows, so a waiting background write is dropped.
	wait_for_background(true)
	return apply(write_payload(prepare(data),recover_invalid,rules(),save_path(),verified_path,verified_sha256))

static func prepare(data: Dictionary) -> Dictionary:
	var payload = data.duplicate(true)
	payload.schema = 2
	return payload

static func apply(result: Dictionary) -> Error:
	last_message=result.message
	if result.error==OK:
		verified_path=result.verified_path
		verified_sha256=result.verified_sha256
	return result.error

static func failure(error: Error, message: String) -> Dictionary:
	return {"error":error,"message":message+". Aktuální změny jsou pouze v paměti. Zkontroluj místo na disku a přístup ke složce, potom zkus uložení znovu."}

# Pure writer: touches no static state, so it can run on a worker thread with
# its own validator. Same checks and order as before 2.3.0.
static func write_payload(payload: Dictionary, recover_invalid: bool, checker, path: String, known_path: String, known_sha256: String) -> Dictionary:
	var serialized=JSON.stringify(payload,"\t")
	if serialized.to_utf8_buffer().size()>MAX_SAVE_BYTES: return failure(ERR_INVALID_DATA,"Postup překračuje limit 8 MiB")
	if not checker.valid(payload): return failure(ERR_INVALID_DATA,"Postup nelze uložit: neplatná struktura dat")
	var had_valid_save=false
	if FileAccess.file_exists(path) and path==known_path and known_sha256!="" and FileAccess.get_sha256(path)==known_sha256:
		had_valid_save=true
	elif FileAccess.file_exists(path):
		var read: Array=read_save(path,checker)
		var previous: Dictionary=read[0]
		had_valid_save=not previous.is_empty()
		if previous.is_empty() and read[1]!="":
			if not recover_invalid: return failure(ERR_FILE_CORRUPT,"Původní nečitelný nebo vadný soubor je chráněný před přepsáním")
			var archive=path+".invalid-"+str(Time.get_ticks_usec())+".bak"
			var archive_error=DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(archive))
			if archive_error!=OK: return failure(archive_error,"Zálohu vadného souboru se nepodařilo vytvořit")
		if int(previous.get("schema",0))==1 and not FileAccess.file_exists(path+".v1.bak"):
			var backup_error=DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".v1.bak"))
			if backup_error!=OK: return failure(backup_error,"Migrační zálohu se nepodařilo vytvořit")
	var f = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null: return failure(FileAccess.get_open_error(),"Postup se nepodařilo zapsat")
	f.store_string(serialized)
	f.flush()
	var write_error=f.get_error()
	f.close()
	if write_error!=OK: return failure(write_error,"Zápis postupu nebyl dokončen")
	# Verify the temporary file before replacing the last valid save.
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path+".tmp"))!=OK or not checker.valid(parser.data): return failure(ERR_FILE_CORRUPT,"Kontrola zapsaného postupu selhala")
	# Keep a rollback copy too: on platforms that remove the target before
	# renaming, even a failed replacement must not discard the last valid file.
	var rollback=path+".last-good.bak"
	if had_valid_save:
		var backup_error=DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(rollback))
		if backup_error!=OK: return failure(backup_error,"Poslední platný postup se nepodařilo zálohovat")
	var rename_error=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
	if rename_error!=OK:
		if had_valid_save and not FileAccess.file_exists(path):
			var rollback_error=DirAccess.copy_absolute(ProjectSettings.globalize_path(rollback),ProjectSettings.globalize_path(path))
			if rollback_error!=OK: return failure(rename_error,"Nový postup se nepodařilo potvrdit. Poslední platný postup je v "+rollback)
		return failure(rename_error,"Nový postup se nepodařilo potvrdit; poslední soubor zůstal zachován")
	return {"error":OK,"message":"","verified_path":path,"verified_sha256":serialized.sha256_text()}

# Background save: returns at once; done(error) runs on the main thread when the
# write finished (from poll_background() or any waiting entry point). Without
# async_writes it is an ordinary synchronous save.
static func save_game_background(data: Dictionary, done: Callable) -> void:
	if not async_writes:
		var error: Error=save_game(data)
		if done.is_valid(): done.call(error)
		return
	var job={"payload":prepare(data),"path":save_path(),"done":[done]}
	if task_id!=-1:
		# Only the newest waiting state matters; its callback covers older ones.
		if not queued.is_empty(): job.done=queued.done+job.done
		queued=job
		return
	start_background(job)

static func start_background(job: Dictionary) -> void:
	in_flight=job
	task_result={}
	var known_path: String=verified_path
	var known_sha256: String=verified_sha256
	task_id=WorkerThreadPool.add_task(func():
		if worker_validator==null: worker_validator=Validator.new()
		task_result=write_payload(job.payload,false,worker_validator,job.path,known_path,known_sha256),false,"academy save")

static func background_busy() -> bool:
	return task_id!=-1 or not queued.is_empty()

# Called every frame by the game; finishes a completed write without waiting.
static func poll_background() -> void:
	if task_id!=-1 and WorkerThreadPool.is_task_completed(task_id): finish_background()

static func finish_background() -> void:
	if task_id==-1: return
	WorkerThreadPool.wait_for_task_completion(task_id)
	task_id=-1
	var job: Dictionary=in_flight
	in_flight={}
	var result: Dictionary=task_result if not task_result.is_empty() else failure(ERR_BUG,"Zápis na pozadí nevrátil výsledek")
	var error: Error=apply(result)
	if not queued.is_empty():
		var next: Dictionary=queued
		queued={}
		start_background(next)
	for done in job.get("done",[]):
		if done.is_valid(): done.call(error)

# Blocks until every background write is on disk (quit, app pause, load,
# export, synchronous save). drop_queued: a newer full save follows at once.
static func wait_for_background(drop_queued: bool = false) -> void:
	if drop_queued: queued={}
	while task_id!=-1:
		finish_background()
		if drop_queued: queued={}
