extends Node

var listener := TCPServer.new()
var connections: Array = []
var plan: Array = []
var catalogue: Dictionary
var failure := ""
var requests: Array = []
var hold_health := false
var health_available := true
# null = the catalogue's fingerprint; "" = an older server without it.
var content_sha256 = null
# GET /v1/content: the teacher folder [{"path","text"(,"error")}] and its fingerprint
# (content_files_sha256, null = computed from the files; content_version null = the catalogue's).
# content_failure: "drop" (closed without a reply), "partial" (half of the body), "timeout",
# "huge" (a body over 2 MiB unpacked: with gzip a few kB on the wire, without it only the
# Content-Length and 64 kB), "json", "expired" (401 session_expired), "hold" (no reply until
# content_hold is false). content_gzip: answer gzip when the client accepts it.
var content_files: Array = []
var content_files_sha256 = null
var content_version = null
var content_failure := ""
var content_hold := false
var content_gzip := true

func start(content: Dictionary) -> String:
	catalogue = content
	assert(listener.listen(0,"127.0.0.1") == OK)
	return "http://127.0.0.1:%d" % listener.get_local_port()

func _exit_tree():
	for c in connections: c.peer.disconnect_from_host()
	listener.stop()

func _process(_delta):
	while listener.is_connection_available():
		connections.append({"peer":listener.take_connection(),"buffer":PackedByteArray(),"handled":false})
	for i in range(connections.size()-1,-1,-1):
		var connection: Dictionary = connections[i]
		var peer: StreamPeerTCP = connection.peer
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			connections.remove_at(i)
			continue
		# The reply leaves in parts: the client reads in the same thread, a blocking
		# put_data of a large body could wait for it forever.
		if connection.has("out"):
			var out: PackedByteArray = connection.out
			if connection.sent < out.size():
				var sent: Array = peer.put_partial_data(out.slice(connection.sent,mini(out.size(),connection.sent+16384)))
				if sent[0] == OK: connection.sent += int(sent[1])
			if connection.sent >= out.size():
				peer.disconnect_from_host()
				connections.remove_at(i)
			continue
		if connection.get("health_pending",false):
			if not hold_health: send(connection,health_result())
			continue
		if connection.get("content_pending",false):
			if not content_hold: send(connection,content_result(connection.gzip))
			continue
		var size := peer.get_available_bytes()
		if connection.handled or size<=0: continue
		connection.buffer.append_array(peer.get_data(size)[1])
		var raw: String = connection.buffer.get_string_from_utf8()
		var split := raw.find("\r\n\r\n")
		if split<0: continue
		var head := raw.left(split)
		var length := RegEx.create_from_string("(?i)content-length: (\\d+)").search(head)
		if length != null and raw.substr(split+4).to_utf8_buffer().size()<int(length.get_string(1)): continue
		connection.handled = true
		var path: String = raw.get_slice(" ",1)
		var body = JSON.parse_string(raw.substr(split+4)) if length != null else {}
		if path=="/v1/health" and hold_health:
			requests.append({"path":path,"body":body})
			connection.health_pending = true
			continue
		if path=="/v1/content":
			var gzip: bool = content_gzip and RegEx.create_from_string("(?im)^accept-encoding:.*gzip").search(head) != null
			var authorization := RegEx.create_from_string("(?im)^authorization: *(.*)$").search(head)
			requests.append({"path":path,"body":body,"authorization":authorization.get_string(1).strip_edges() if authorization != null else "",
				"gzip":gzip,"method":raw.get_slice(" ",0)})
			if content_failure == "hold" and content_hold:
				connection.content_pending = true
				connection.gzip = gzip
				continue
			var result: Array = content_result(gzip)
			if result[0] >= 0: send(connection,result)
			continue
		var response: Array = reply(path,body)
		if response[0]>=0: send(connection,response)

# response: [status (0 = close without a reply), body (Dictionary, String or raw
# PackedByteArray), extra header lines, bytes of the body to send (-1 = all)].
# _process sends the reply and closes the connection.
func send(connection: Dictionary, response: Array):
	var out := PackedByteArray()
	if response[0]>0:
		var data: PackedByteArray
		if response[1] is PackedByteArray: data = response[1]
		else: data = (str(response[1]) if response[1] is String else JSON.stringify(response[1])).to_utf8_buffer()
		var extra: String = response[2] if response.size() > 2 else ""
		out = ("HTTP/1.1 %d %s\r\nContent-Type: application/json\r\nContent-Length: %d\r\n%sConnection: close\r\n\r\n" % [response[0],"OK" if response[0]==200 else "Error",data.size(),extra]).to_utf8_buffer()
		var count: int = response[3] if response.size() > 3 else -1
		out.append_array(data if count < 0 else data.slice(0,count))
	connection.out = out
	connection.sent = 0

func content_result(gzip: bool) -> Array:
	match content_failure:
		"drop": return [0,{}]
		"timeout": return [-1,{}]
		"json": return [200,"not-json"]
		"expired": return [401,{"error":"session_expired"}]
	var files := content_files.duplicate(true)
	if content_failure == "huge":
		files = [{"path":"teorie/temata.txt","text":"x".repeat(2*1024*1024+64)}]
	var texts := files.map(func(item): return [item.path,item.text])
	var fingerprint = content_files_sha256
	if fingerprint == null: fingerprint = catalogue.get("source_sha256","") if files.is_empty() else preload("res://scripts/english/conversation/ConversationSource.gd").source_hash(texts)
	var body := JSON.stringify({"content_version":catalogue.content_version if content_version == null else content_version,
		"content_sha256":fingerprint,"files":files}).to_utf8_buffer()
	if gzip: body = body.compress(FileAccess.COMPRESSION_GZIP)
	var count := -1
	if content_failure == "partial": count = body.size()/2
	elif content_failure == "huge" and not gzip: count = 65536
	return [200,body,"Content-Encoding: gzip\r\n" if gzip else "",count]

func health_result() -> Array:
	if not health_available: return [503,{"error":"provider_unavailable"}]
	var health := {"ok":true,"protocol":1,"content_version":catalogue.content_version,"provider":"fake"}
	var fingerprint = catalogue.get("source_sha256","") if content_sha256 == null else content_sha256
	if fingerprint != "": health.content_sha256 = fingerprint
	return [200,health]

func reply(path: String, payload: Dictionary) -> Array:
	requests.append({"path":path,"body":payload})
	match path:
		"/v1/health": return health_result()
		"/v1/session": return [200,{"token":"fixture-token","expires_at":int(Time.get_unix_time_from_system())+3600}]
		"/v1/usage": return [200,{"class":"Fixture","estimated_czk":1.25,"daily_limit_czk":300,"turns":4}]
		"/v1/turn":
			match failure:
				"timeout": return [-1,{}]
				"drop": return [0,{}]
				"server_error": return [503,{"error":"provider_unavailable"}]
				"limit": return [429,{"error":"limit_reached"}]
				"json": return [200,"not-json"]
				"private": return [400,{"error":"private_data"}]
				"refused": return [422,{"error":"turn_refused"}]
			return [200,turn_result(payload)]
		"/v1/finish":
			if failure=="finish": return [500,{"error":"provider_unavailable"}]
			var complete: Array = payload.goals_done.map(func(goal): return goal.id)
			var def: Dictionary = catalogue.conversations.filter(func(item): return item.id == payload.conversation_id)[0]
			var cleared: bool = def.goals.all(func(g): return not g.required or g.id in complete)
			var outcome := "splněno" if cleared else "částečně" if not complete.is_empty() else "nesplněno"
			return [200,{"outcome":outcome,"summary_cs":"Hlavní jídlo i přílohu jsi objednal/a zdvořile. Procvič odmítnutí dezertu.",
				"topics":["FN-GREETING","unknown"],"suggestions":{
				"side":{"advice_cs":"Zeptej se na přílohu.","example_en":"Could I have a green salad?"},
				"dessert":{"advice_cs":"Odmítni dezert s poděkováním.","example_en":"No dessert for me, thank you."},
				"coffee":{"advice_cs":"Upřesni, kdy chceš kávu.","example_en":"Could I have a coffee after my meal?"}}}]
	return [404,{"error":"not_found"}]

func turn_result(payload: Dictionary) -> Dictionary:
	var number: int = floori(payload.history.size()*0.5)+1
	var default := {"npc_reply":"Certainly. What else would you like?","npc_reply_cs":"Jistě. Co dalšího si dáte?",
		"feedback_cs":"Zdvořilá objednávka.","result":"correct","conversation_done":false,
		"topics":["FN-REQUEST","FN-GREETING","missing"],"goals_done":[],"turn":number,"goal_state":[],"state_proof":"fixture-proof-%d" % number}
	if plan.size()>=number:
		default.merge(plan[number-1],true)
		for g in default.goals_done:
			g.turn = number
			g.evidence = payload.student_text
	var item: Dictionary = catalogue.conversations.filter(func(row): return row.id==payload.conversation_id)[0]
	var known: Array = (payload.goals_done+default.goals_done).map(func(goal): return goal.id)
	default.conversation_done = default.conversation_done or number>=12 or item.goals.all(func(goal): return not goal.required or goal.id in known)
	return default
