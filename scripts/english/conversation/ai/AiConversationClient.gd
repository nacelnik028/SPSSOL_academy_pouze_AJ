extends Node

signal health_checked

const Settings := preload("res://scripts/english/conversation/ai/AiTeacherSettings.gd")
# The reader of obsah/04-konverzace, loaded only for a download.
const SOURCE := "res://scripts/english/conversation/ConversationSource.gd"
const TIMEOUT := 8.0
const LIMIT := 128*1024
# GET /v1/content (edition AI on PICO): the teacher folder of the school server.
# 8. 12. 2026: 25 files, 406 kB of JSON, 118 kB with gzip. The limit counts the
# unpacked body (HTTPRequest decompresses gzip and checks body_size_limit after
# it, tests/ai_conversation_client.gd); the timeout fits the limit on slow Wi-Fi.
const CONTENT_LIMIT := 2*1024*1024
const CONTENT_TIMEOUT := 30.0
const CONTENT_FILES := 400
const PATH_FORBIDDEN := "\\:*?\"<>|"
const FAILED := {"ok":false,"error":"offline"}
const LOCAL := "^http://(?:localhost|127\\.0\\.0\\.1|\\[::1\\])(?::[0-9]{1,5})?$"
const SECURE := "^https://(?:[a-zA-Z0-9-]+\\.)*[a-zA-Z0-9-]+(?::[0-9]{1,5})?$"
const PRIVACY := "Text odpovědí se posílá školnímu serveru a službě Claude. Hlas zůstává v zařízení. Používej jen fiktivní údaje z karty."

var settings = Settings.new()
var allow_loopback := false
var ready_for_ai := false
var provider := ""
var checked_at := -100000
var token := ""
var token_expiry := 0
var http: HTTPRequest
var request_count := 0
var audit_authority: X509Certificate
# The last answered /v1/health and a counter of answered checks (ContentSync
# downloads at most once per check).
var last_health: Dictionary = {}
var health_serial := 0
var content_timeout := CONTENT_TIMEOUT

func _ready():
	allow_loopback = allow_loopback or "--ai-local" in OS.get_cmdline_user_args()
	settings.read()

func usable() -> bool:
	return ready_for_ai and settings.enabled and not settings.class_code.is_empty()

static func address(raw: String, local: bool) -> String:
	var url := raw.strip_edges().trim_suffix("/")
	if RegEx.create_from_string(SECURE).search(url) != null: return url
	if local and RegEx.create_from_string(LOCAL).search(url) != null: return url
	return ""

func cancel():
	if not is_instance_valid(http): return
	var old := http
	http = null
	old.cancel_request()
	old.request_completed.emit(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray())
	old.queue_free()

func reset():
	cancel()
	ready_for_ai = false
	provider = ""
	token = ""
	token_expiry = 0
	checked_at = -100000

func _exit_tree():
	cancel()

# "" when the server has the same content as the game's catalogue, else the
# error code. The server reads the same teacher folder obsah/04-konverzace
# and reports its fingerprint (content_sha256); the game's catalogue carries the
# packaged or the folder fingerprint (source_sha256). A server without the
# fingerprint (2.4.8 and older) matches only the packaged content.
static func content_problem(health: Dictionary, catalog: Dictionary) -> String:
	if not health.get("ok",false) or int(health.get("protocol",0)) != 1: return "content_version"
	if int(health.get("content_version",0)) != int(catalog.get("content_version",-1)): return "content_version"
	var fingerprint := str(health.get("content_sha256",""))
	if fingerprint.is_empty(): return "content_folder" if bool(catalog.get("teacher_content",false)) else ""
	return "" if fingerprint == str(catalog.get("source_sha256","")) else "content_folder"

func check(catalog: Dictionary, force := false) -> bool:
	if not settings.enabled or settings.class_code.is_empty(): return false
	if not force and Time.get_ticks_msec()-checked_at < 20000: return usable()
	if is_instance_valid(http): return usable()
	checked_at = Time.get_ticks_msec()
	var result: Dictionary = await request_at(settings.server,"/v1/health")
	# Starting or leaving a conversation can cancel a background health check.
	# Retain the last verified state and let the next selection probe again.
	if result.error == "cancelled":
		checked_at = -100000
		return usable()
	ready_for_ai = bool(result.ok) and content_problem(result.data,catalog).is_empty()
	provider = str(result.data.get("provider","")) if ready_for_ai else ""
	last_health = result.data if result.ok else {}
	health_serial += 1
	health_checked.emit()
	return ready_for_ai

# can_download: the edition AI on PICO takes the server's folder after saving
# (ContentSync), so another folder on a server with the same content version
# and a fingerprint is no obstacle; the result then has "content_download".
func test_connection(url: String, code: String, catalog: Dictionary, can_download := false) -> Dictionary:
	var health: Dictionary = await request_at(url,"/v1/health")
	if not health.ok: return health
	var problem := content_problem(health.data,catalog)
	var download := can_download and downloadable(health.data,catalog)
	if not problem.is_empty() and not download: return {"ok":false,"error":problem,"data":{}}
	var result: Dictionary = await request_at(url,"/v1/session",session_payload(code))
	if result.ok and not problem.is_empty(): result.content_download = true
	return result

# The server has another teacher folder for the same game content: same
# content version, a fingerprint (servers with GET /v1/content, since 2.4.10).
static func downloadable(health: Dictionary, catalog: Dictionary) -> bool:
	return content_problem(health,catalog) == "content_folder" and str(health.get("content_sha256","")).length() == 64

func get_usage(url: String, teacher_token: String) -> Dictionary:
	return await request_at(url,"/v1/usage",{},teacher_token)

func session_payload(code: String) -> Dictionary:
	return {"class_code":code,"device_id":settings.device_id,
		"game_version":str(ProjectSettings.get_setting("application/config/version","unknown"))}

# The class token from /v1/session (class code and the anonymous device_id only).
func ensure_token() -> Dictionary:
	if not token.is_empty() and token_expiry > Time.get_unix_time_from_system(): return {"ok":true,"error":"","data":{}}
	var auth: Dictionary = await request_at(settings.server,"/v1/session",session_payload(settings.class_code), "",TIMEOUT)
	if not auth.ok: return auth
	var value = auth.data.get("token")
	var expires = auth.data.get("expires_at")
	if not value is String or value.is_empty() or not (expires is int or expires is float):
		return failure("invalid_response")
	token = value
	token_expiry = int(expires)
	return auth

func dialogue(path: String, payload: Dictionary) -> Dictionary:
	var started := Time.get_ticks_msec()
	var auth: Dictionary = await ensure_token()
	if not auth.ok: return auth
	var remaining := TIMEOUT - (Time.get_ticks_msec()-started)/1000.0
	if remaining <= 0.05: return failure("timeout")
	var result: Dictionary = await request_at(settings.server,path,payload,token,remaining)
	if result.error in ["session_expired","unauthorized"]: token = ""
	return result

# Edition AI on PICO (ContentSync): the server's teacher folder with the class
# token. data = {"content_version", "content_sha256", "files": [[path, text,
# unreadable]]}; files [] = the server plays its built-in content. Nothing is
# written here; the fingerprint of the received texts must be the server's.
func fetch_content(catalog: Dictionary) -> Dictionary:
	if not settings.enabled or settings.class_code.is_empty(): return failure("offline")
	var auth: Dictionary = await ensure_token()
	if not auth.ok: return auth
	var result: Dictionary = await request_at(settings.server,"/v1/content",{},token,content_timeout,CONTENT_LIMIT)
	if result.error in ["session_expired","unauthorized"]: token = ""
	if not result.ok: return result
	return checked_content(result.data,catalog)

static func checked_content(data: Dictionary, catalog: Dictionary) -> Dictionary:
	var version = data.get("content_version")
	var fingerprint = data.get("content_sha256")
	var received = data.get("files")
	if not (version is int or version is float) or not fingerprint is String or not received is Array: return {"ok":false,"error":"content_invalid","data":{}}
	if int(version) != int(catalog.get("content_version",-1)): return {"ok":false,"error":"content_version","data":{}}
	if fingerprint.length() != 64 or not fingerprint.is_valid_hex_number(false) or fingerprint != fingerprint.to_lower(): return {"ok":false,"error":"content_invalid","data":{}}
	if received.size() > CONTENT_FILES: return {"ok":false,"error":"too_large","data":{}}
	var files := []
	var seen := {}
	var size := 0
	for item in received:
		if not item is Dictionary or not item.get("path") is String or not item.get("text") is String or not item.get("error","") is String:
			return {"ok":false,"error":"content_invalid","data":{}}
		var path: String = item.path
		if not content_path(path) or seen.has(path.to_lower()): return {"ok":false,"error":"content_invalid","data":{}}
		seen[path.to_lower()] = true
		size += item.text.length()
		if size > CONTENT_LIMIT: return {"ok":false,"error":"too_large","data":{}}
		files.append([path,item.text,not str(item.get("error","")).is_empty()])
	if not files.is_empty() and load(SOURCE).source_hash(files) != fingerprint: return {"ok":false,"error":"content_hash","data":{}}
	return {"ok":true,"error":"","data":{"content_version":int(version),"content_sha256":fingerprint,"files":files}}

# A path the reader reads: teorie/temata.txt or <environment>/<file>.txt (a
# file starting with _ only as _prostredi.txt). Nothing else is ever written.
static func content_path(path: String) -> bool:
	var source = load(SOURCE)
	if path == source.THEORY: return true
	var parts := path.split("/")
	if parts.size() != 2: return false
	var folder: String = parts[0]
	var file: String = parts[1]
	if folder.is_empty() or folder.begins_with("_") or folder.begins_with(".") or folder == "teorie" or folder.length() > 80: return false
	if file.length() < 5 or file.length() > 120 or file.begins_with(".") or file.get_extension().to_lower() != "txt": return false
	if file.begins_with("_") and file != source.ENV_FILE: return false
	for text in [folder,file]:
		if text != text.strip_edges() or text.ends_with("."): return false
		for i in text.length():
			if text.unicode_at(i) < 32 or text.unicode_at(i) == 127 or PATH_FORBIDDEN.contains(text[i]): return false
	return true

func failure(code: String) -> Dictionary:
	return {"ok":false,"error":code,"data":{}}

func request_at(url: String, path: String, payload := {}, authorization := "", seconds := TIMEOUT, limit := LIMIT) -> Dictionary:
	var base := address(url,allow_loopback)
	if base.is_empty(): return failure("server_address")
	if is_instance_valid(http): return failure("busy")
	if not is_inside_tree(): return failure("offline")
	var query := HTTPRequest.new()
	query.timeout = seconds
	query.body_size_limit = limit
	query.max_redirects = 0
	if audit_authority != null: query.set_tls_options(TLSOptions.client(audit_authority))
	add_child(query)
	http = query
	var headers := PackedStringArray(["Accept: application/json"])
	if not authorization.is_empty(): headers.append("Authorization: Bearer "+authorization)
	var method := HTTPClient.METHOD_GET if payload.is_empty() else HTTPClient.METHOD_POST
	if method == HTTPClient.METHOD_POST: headers.append("Content-Type: application/json")
	var fail := query.request(base+path,headers,method,JSON.stringify(payload) if method == HTTPClient.METHOD_POST else "")
	if fail != OK:
		http = null
		query.queue_free()
		return failure("offline")
	request_count += 1
	var response: Array = await query.request_completed
	if http != query: return failure("cancelled")
	http = null
	query.queue_free()
	if int(response[0]) != HTTPRequest.RESULT_SUCCESS:
		match int(response[0]):
			HTTPRequest.RESULT_TIMEOUT: return failure("timeout")
			HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED: return failure("too_large")
		return failure("offline")
	var status: int = response[1]
	var parsed := JSON.new()
	var json_error := parsed.parse(response[3].get_string_from_utf8())
	var data = parsed.data
	if json_error != OK or not data is Dictionary: return failure("server_error" if status >= 500 else "invalid_response")
	if status < 200 or status >= 300:
		var code = data.get("error","server_error")
		var known := ["limit_reached","rate_limit","provider_timeout","provider_rate_limit","invalid_response",
			"invalid_state","invalid_code","session_expired","unauthorized","private_data","provider_unavailable","provider_connection",
			"turn_refused","reply_english","reply_politely","turn_busy","conversation_done"]
		return failure(str(code) if code in known else "server_error")
	return {"ok":true,"data":data,"error":""}

static func explanation(code: String) -> String:
	return {
		"limit_reached":"Třída vyčerpala dnešní limit AI.",
		"rate_limit":"Bylo odesláno příliš mnoho tahů. Zkus to za chvíli.",
		"provider_rate_limit":"Služba AI je právě vytížená.",
		"timeout":"Server se do 8 sekund neozval.",
		"provider_timeout":"Služba AI nestihla včas odpovědět.",
		"invalid_code":"Kód třídy neplatí.",
		"unauthorized":"Token učitele nebo třídy neplatí.",
		"session_expired":"Platnost přihlášení vypršela.",
		"content_version":"Server a hra mají jinou verzi obsahu.",
		"content_folder":"Server a hra mají jinou složku obsahu 04. Dej stejnou složku obsah/04-konverzace do hry i na školní server.",
		"server_address":"Zadej adresu školního serveru s HTTPS.",
		"private_data":"Odstraň kontaktní nebo osobní údaje a zkus to znovu.",
		"turn_refused":"Postava repliku nepřijala. Uprav ji a zkus to znovu.",
		"reply_english":"Odpověz anglicky.",
		"reply_politely":"Zkus odpovědět zdvořile.",
		"turn_busy":"Předchozí odeslání se ještě zpracovává.",
		"conversation_done":"Rozhovor už skončil.",
		"offline":"Spojení se školním serverem se přerušilo.",
		"content_hash":"Stažený obsah učitele nesouhlasí s otiskem serveru. Nic se nezměnilo, hra to zkusí znovu při dalším výběru rozhovoru.",
		"content_invalid":"Školní server poslal obsah učitele v nečekaném tvaru. Nic se nezměnilo. Správce má zkontrolovat verzi serveru.",
		"too_large":"Obsah učitele na školním serveru je větší než 2 MB, hra ho nestáhne. Zkontroluj složku obsah/04-konverzace na serveru.",
		"content_write":"Obsah učitele se nepodařilo uložit do brýlí (třeba je plné úložiště). Zůstal dosavadní obsah.",
		"content_cable":"Brýle mají obsah nahraný kabelem, školní server hraje vestavěný obsah. Volný rozhovor s AI se ukáže, až bude stejná složka i na serveru.",
	}.get(code,"Školní server teď rozhovor nevyřídil.")
