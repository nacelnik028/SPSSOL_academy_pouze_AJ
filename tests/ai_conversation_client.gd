extends SceneTree

const Manager = preload("res://scripts/english/conversation/ConversationManager.gd")
const Relay = preload("res://scripts/english/conversation/ai/AiConversationClient.gd")
const Fixture = preload("res://tests/AiHttpFixture.gd")
const Source = preload("res://scripts/english/conversation/ConversationSource.gd")
const CID := "CONV-RESTAURANT-B1P-02"

var passes := 0
var fails := 0

class DelayedRelay:
	signal response(value: Dictionary)

	func dialogue(_path, _payload):
		return await response

func _init():
	call_deferred("run")

func check(value: bool, label: String):
	if value: passes += 1
	else:
		fails += 1
		print("FAIL ",label)

# The packaged folder obsah/04-konverzace as the server reads it ([{"path","text"}]).
static func packaged_files() -> Array:
	var files := []
	for item in Source.source_files("res://obsah/04-konverzace"):
		files.append({"path":item[0],"text":Source.read_text(item[1]).text})
	return files

static func texts(files: Array) -> Array:
	return files.map(func(item): return [item.path,item.text])

func content_requests(fake) -> Array:
	return fake.requests.filter(func(item): return item.path=="/v1/content")

# GET /v1/content for the edition AI on PICO (ContentSync writes what this returns).
func content_download(relay, fake, model, url: String):
	var catalog: Dictionary = model.catalog
	var files := packaged_files()
	check(files.size() == 25 and Source.source_hash(texts(files)) == catalog.source_sha256,"Packaged folder = built-in fingerprint")
	var index := -1
	for i in files.size():
		if index < 0 and str(files[i].path).get_file().begins_with("0"): index = i
	var line: String = Array(files[index].text.split("\n")).filter(func(row): return row.begins_with("replika: "))[0]
	files[index].text = files[index].text.replace(line,"replika: Good evening, the teacher changed this line on the server.")
	var changed := Source.source_hash(texts(files))
	fake.content_files = files
	fake.content_sha256 = changed
	relay.token = ""
	check(not await relay.check(catalog,true) and Relay.downloadable(relay.last_health,catalog),"Server with a changed folder: AI hidden, download offered")
	var serial: int = relay.health_serial
	var sessions: int = fake.requests.filter(func(item): return item.path=="/v1/session").size()
	var got: Dictionary = await relay.fetch_content(catalog)
	check(got.ok and got.data.content_sha256 == changed and got.data.files.size() == 25 and got.data.files[index][1] == files[index].text,"Download of the server folder")
	check(got.data.files.all(func(item): return item.size() == 3 and not item[2]),"Readable files are marked readable")
	var asked: Dictionary = content_requests(fake)[-1]
	var session: Array = fake.requests.filter(func(item): return item.path=="/v1/session")
	check(session.size() == sessions+1 and session[-1].body.keys().size() == 3 and session[-1].body.has("device_id") and session[-1].body.has("class_code"),
		"Class token first: only the class code, device_id and game version")
	check(asked.authorization == "Bearer fixture-token" and asked.gzip and asked.method == "GET" and asked.body.is_empty(),"Content asked with the class token, gzip and no body")
	check(relay.health_serial == serial,"A download is not a health check")
	got = await relay.fetch_content(catalog)
	check(got.ok and fake.requests.filter(func(item): return item.path=="/v1/session").size() == sessions+1,"Second download reuses the token")
	# Unreadable file: sent as read, written back byte by byte by ContentSync.
	var unreadable := files.duplicate(true)
	unreadable[index].error = "soubor není v kódování UTF-8"
	fake.content_files = unreadable
	got = await relay.fetch_content(catalog)
	check(got.ok and got.data.files[index][2] and not got.data.files[0][2],"An unreadable file is marked")
	fake.content_files = files
	# Wrong fingerprint, version, empty list.
	fake.content_files_sha256 = "a".repeat(64)
	got = await relay.fetch_content(catalog)
	check(not got.ok and got.error == "content_hash" and "Nic se nezměnilo" in Relay.explanation(got.error),"Wrong fingerprint refused")
	fake.content_files_sha256 = changed.to_upper()
	check((await relay.fetch_content(catalog)).error == "content_invalid","Fingerprint not in lower-case hex refused")
	fake.content_files_sha256 = null
	fake.content_version = int(catalog.content_version)+1
	check((await relay.fetch_content(catalog)).error == "content_version","Other content version refused")
	fake.content_version = null
	fake.content_files = []
	got = await relay.fetch_content(catalog)
	check(got.ok and got.data.files.is_empty() and got.data.content_sha256 == catalog.source_sha256,"Empty list = the server's built-in content")
	fake.content_files = files
	# Paths: only what the reader reads; nothing outside the folder.
	for bad in ["../hotel/x.txt","hotel/../../x.txt","/hotel.txt","hotel/x.exe","hotel","_zalohy/01.txt",".git/x.txt","hotel/_sablona.txt",
			"teorie/jine.txt","hotel/.x.txt","hotel/a:b.txt","hotel\\x.txt","hotel/x.txt ","hotel /x.txt","hotel/\tx.txt","hotel/x.txt/y.txt",""]:
		check(not Relay.content_path(bad),"Path refused: "+bad)
	for good in ["teorie/temata.txt","hotel/_prostredi.txt","hotel/09-nabíječka.txt","letiště 2/01.TXT"]:
		check(Relay.content_path(good),"Path accepted: "+good)
	var evil := files.duplicate(true)
	evil.append({"path":"../../academy_save.json","text":"{}"})
	fake.content_files = evil
	check((await relay.fetch_content(catalog)).error == "content_invalid","Path outside the folder refused")
	evil = files.duplicate(true)
	evil.append({"path":str(files[index].path).to_upper(),"text":"x"})
	fake.content_files = evil
	check((await relay.fetch_content(catalog)).error == "content_invalid","Same path twice (letter case) refused")
	fake.content_files = files
	# Interrupted, slow, broken and too large replies.
	for which in ["drop","partial","json","expired"]:
		fake.content_failure = which
		got = await relay.fetch_content(catalog)
		var expected: String = {"drop":"offline","partial":"offline","json":"invalid_response","expired":"session_expired"}[which]
		check(not got.ok and got.error == expected,"Interrupted download %s → %s (%s)" % [which,expected,got.error])
	check(relay.token.is_empty(),"Expired token dropped")
	fake.content_failure = "timeout"
	relay.content_timeout = 1.0
	got = await relay.fetch_content(catalog)
	check(not got.ok and got.error == "timeout","Download timeout")
	relay.content_timeout = Relay.CONTENT_TIMEOUT
	fake.content_failure = "huge"
	fake.content_gzip = false
	got = await relay.fetch_content(catalog)
	check(not got.ok and got.error == "too_large" and "2 MB" in Relay.explanation(got.error),"Body over 2 MiB (Content-Length) refused")
	fake.content_gzip = true
	var packed := JSON.stringify({"files":[{"path":"teorie/temata.txt","text":"x".repeat(2*1024*1024+64)}]}).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	got = await relay.fetch_content(catalog)
	check(packed.size() < 64*1024 and not got.ok and got.error == "too_large","Godot checks body_size_limit after unpacking gzip (%d B packed refused)" % packed.size())
	fake.content_failure = ""
	# The real folder: 118 kB packed, 406 kB unpacked. With the dialogue limit of
	# 128 KiB the unpacked size is refused, with the content limit it passes.
	await relay.ensure_token()
	var small: Dictionary = await relay.request_at(url,"/v1/content",{},relay.token,8.0,Relay.LIMIT)
	var json_size := JSON.stringify({"files":files}).to_utf8_buffer().size()
	var wire := JSON.stringify({"files":files}).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP).size()
	check(wire < Relay.LIMIT and json_size > Relay.LIMIT and not small.ok and small.error == "too_large","Unpacked size counts: %d B on the wire, %d B unpacked" % [wire,json_size])
	check((await relay.fetch_content(catalog)).ok,"Content limit 2 MiB takes the real folder")
	# One request at a time: a download during a background health check waits for the next check.
	fake.hold_health = true
	var count := content_requests(fake).size()
	relay.check(catalog,true)
	check(is_instance_valid(relay.http),"Health check in flight")
	got = await relay.fetch_content(catalog)
	check(not got.ok and got.error == "busy" and content_requests(fake).size() == count,"Download during health check: busy, nothing sent")
	fake.hold_health = false
	var until := Time.get_ticks_msec()+3000
	while is_instance_valid(relay.http) and Time.get_ticks_msec() < until: await process_frame
	check(not is_instance_valid(relay.http) and relay.health_serial > serial,"Held health check finished")
	# The teacher's test of the server: on PICO another folder is no obstacle.
	var refused: Dictionary = await relay.test_connection(url,"fixture",catalog)
	check(not refused.ok and refused.error == "content_folder","Without download: another folder refused")
	var accepted: Dictionary = await relay.test_connection(url,"fixture",catalog,true)
	check(accepted.ok and accepted.get("content_download",false),"With download: the server folder will be downloaded")
	fake.content_sha256 = ""
	var older: Dictionary = await relay.test_connection(url,"fixture",catalog,true)
	check(older.ok and not older.has("content_download"),"Older server without fingerprint, packaged content: no download")
	fake.content_sha256 = null
	fake.content_files = []

func run():
	var model = Manager.new()
	var fake = Fixture.new()
	root.add_child(fake)
	var url := fake.start(model.catalog)
	var relay = Relay.new()
	relay.allow_loopback = true
	relay.settings.path = "user://academy_test_ai_client_%s.cfg" % OS.get_process_id()
	root.add_child(relay)
	relay.settings.enabled = true
	relay.settings.class_code = "fixture"
	relay.settings.server = url
	check(not relay.usable(),"Hidden before health")
	check(await relay.check(model.catalog,true),"Health + content")
	relay.check(model.catalog,true)
	check(is_instance_valid(relay.http),"Background health check in flight")
	relay.cancel()
	check(relay.usable() and relay.provider == "fake","Cancelled health check retains verified availability")
	await process_frame
	var requests_before: int = relay.request_count
	check(await relay.check(model.catalog) and relay.request_count == requests_before+1,"Cancelled health can be checked again immediately")
	# Content: the server reads the same teacher folder obsah/04-konverzace and
	# reports its fingerprint; AI needs the same version and fingerprint as the game.
	var version = model.catalog.content_version
	var health := {"ok":true,"protocol":1,"content_version":version,"content_sha256":model.catalog.source_sha256}
	var teacher: Dictionary = model.catalog.duplicate()
	teacher.source_sha256 = "f".repeat(64)
	teacher.teacher_content = true
	check(Relay.content_problem(health,model.catalog) == "","Same content version and fingerprint")
	check(Relay.content_problem(health,teacher) == "content_folder","Teacher folder in the game, other content on the server")
	check(Relay.content_problem({"ok":true,"protocol":1,"content_version":version},model.catalog) == "","Older server without fingerprint, packaged content")
	check(Relay.content_problem({"ok":true,"protocol":1,"content_version":version},teacher) == "content_folder","Older server cannot serve a teacher folder")
	check(Relay.content_problem(health.merged({"content_version":int(version)+1},true),model.catalog) == "content_version","Other content version")
	fake.content_sha256 = "0".repeat(64)
	check(not await relay.check(model.catalog,true) and not relay.usable(),"Server with another folder: AI hidden")
	var refused: Dictionary = await relay.test_connection(url,"fixture",model.catalog)
	check(not refused.ok and refused.error == "content_folder" and "stejnou složku" in Relay.explanation(refused.error),"Teacher's server test names the different folder")
	fake.content_sha256 = null
	check(await relay.check(model.catalog,true) and relay.usable(),"Same folder again: AI offered")
	await content_download(relay,fake,model,url)
	check(await relay.check(model.catalog,true) and relay.usable(),"After the download checks: AI offered again")
	check(relay.address("http://not-loopback.test",true)=="" and relay.address(url,false)=="","Only test loopback without TLS")
	check(relay.address("https://school.test/",false)=="https://school.test","HTTPS origin")
	check(relay.address("https://school.test@different.test",true)=="","Unexpected origin syntax rejected")
	var reply: Dictionary = await relay.get_usage(url,"fixture-teacher")
	check(reply.ok and is_equal_approx(float(reply.data.estimated_czk),1.25),"Usage")
	relay.settings.set_pin("637211")
	check(relay.settings.configure(true,url,"fixture")==OK,"Teacher setup writes test config")
	var reloaded = relay.Settings.new()
	reloaded.path = relay.settings.path
	reloaded.read()
	check(reloaded.check_pin("637211") and not reloaded.check_pin("111111"),"Teacher PIN gates settings")
	check(not "637211" in FileAccess.get_file_as_string(reloaded.path),"Plain PIN excluded from disk")
	var terms := ["I'd like the grilled chicken, please.","Could I have a green salad with that?",
		"No dessert for me, thank you.","I'd love a coffee after the meal."]
	for goal in ["main","side","dessert","coffee"]:
		fake.plan.append({"goals_done":[{"id":goal}]})
	check(model.start(CID,"ai",0,8,true),"Start AI")
	check(model.ai_run.next_hint()!="" and model.shows_transcript(),"Learning shows help and the transcript")
	var submitted: int = model.revision
	model.answer_ai_async(terms[0],submitted,relay)
	check(model.session.phase=="ai_wait","Wait state")
	check(not await model.answer_ai_async(terms[0],submitted,relay),"Repeated press is blocked")
	var until := Time.get_ticks_msec()+3000
	while model.session.phase=="ai_wait" and Time.get_ticks_msec()<until: await process_frame
	check(model.ai_run.verified.size()==1 and "✓" in model.ai_checklist(),"Check off confirmed goal")
	for line in terms.slice(1):
		check(await model.answer_ai_async(line,model.revision,relay),"Accepted turn")
	var complete: Dictionary = model.summary()
	check(not complete.is_empty() and complete.outcome=="splněno" and complete.goal_state.size()==5,"Finish with mandatory goals done")
	check(complete.rows.size()==4 and complete.rows[0].chosen==terms[0],"Session transcript")
	check(complete.topics.size()==1 and complete.review.summary_cs!="","Review and known topics")
	check(model.progress.attempts.is_empty() and model.progress.ai_attempts.size()==1,"Separate scoring")
	check(fake.requests.filter(func(item): return item.path=="/v1/turn").size()==4,"No overlapping turns")

	fake.plan = [{"goals_done":[{"id":"main"}],"conversation_done":true}]
	model.start(CID,"ai",0,1,false)
	check(model.ai_run.next_hint()=="" and not model.shows_transcript(),"Examination has no hints or transcript")
	for count in range(12):
		check(await model.answer_ai_async(terms[0] if count==0 else "Anything else I should know?",model.revision,relay),"Turn %d"%count)
	check(model.summary().outcome=="částečně" and model.summary().ai_total==12 and model.summary().turn_limit_reached,"12-turn limit / partial")
	check(not await model.answer_ai_async("One more.",model.revision,relay),"No thirteenth turn")
	check(fake.requests.filter(func(item): return item.path=="/v1/turn").size()==16,"Thirteenth turn never reaches server")
	fake.plan = []
	for i in 12: fake.plan.append({})
	fake.plan[0] = {"goals_done":[{"id":"main"},{"id":"side"},{"id":"dessert"}]}
	fake.plan[11] = {"goals_done":[{"id":"coffee"}]}
	model.start(CID,"ai",0,1,false)
	check(not await model.answer_ai_async("  ",model.revision,relay) and model.ai_run.rows.is_empty(),"Blank text uses no turn")
	for i in 12:
		var text: String = terms[0] if i==0 else terms[3] if i==11 else "Could you repeat that?"
		check(await model.answer_ai_async(text,model.revision,relay),"Final goal path, turn %d" % (i+1))
		if i<11:
			check(model.active() and not "✓" in model.ai_checklist(),"Exam does not reveal live goal scoring")
	check(model.summary().outcome=="splněno" and model.summary().ai_total==12 and not model.summary().turn_limit_reached,"Final required goal on turn 12 succeeds")
	check(model.summary().goal_state.filter(func(g): return g.id=="coffee")[0].turn==12,"Final goal recorded on the last accepted turn")
	var writes: int = model.progress.ai_attempts.size()
	model.finish_ai()
	check(model.progress.ai_attempts.size()==writes,"Completed attempt is recorded once")
	fake.plan = [{"goals_done":[{"id":"main"}]}]
	model.start(CID,"ai",0,1,false)
	await model.finish_ai_async(model.revision,relay)
	check(model.summary().outcome=="nesplněno","Early finish")
	model.start(CID,"ai",0,1,false)
	await model.answer_ai_async(terms[0],model.revision,relay)
	fake.failure = "finish"
	await model.finish_ai_async(model.revision,relay)
	check(model.summary().outcome=="částečně" and model.summary().review.summary_cs=="","Finish even if AI review unavailable")

	for which in ["server_error","limit","json","timeout","drop","private","refused"]:
		fake.failure = ""
		model.start(CID,"ai",0,1,false)
		await model.answer_ai_async(terms[0],model.revision,relay)
		fake.failure = which
		check(not await model.answer_ai_async(terms[1],model.revision,relay),"Failure "+which)
		if which in ["private","refused"]:
			check(model.session.phase=="ai_review" and model.ai_run.transcript==terms[1] and model.ai_run.rows.size()==1,"A rejection is editable without using a turn")
			continue
		check(model.session.phase=="ai_error","Fallback offered for "+which)
		check(model.ai_fallback(model.revision),"Can continue scenario")
		check(model.session.turn==1 and not model.ai_active() and model.choices().size()==3,"Start at next scripted turn")
		check(model.ai_run.verified.size()==1 and model.ai_run.rows.size()==1,"Retain AI progress")
		if which=="drop":
			while model.active():
				if model.session.phase=="feedback": model.continue_turn(model.revision)
				else: model.act(model.correct_option().id,model.revision)
			check(model.summary().outcome=="částečně" and model.summary().fallback,"Show both portions in summary")

	fake.failure = ""
	fake.plan = [{"result":"unclear","feedback_cs":"Zkus to říct jinak.","npc_reply":"This reply is too long. "+"Here are more words ".repeat(11)}]
	model.start(CID,"ai",0,1,false)
	await model.answer_ai_async("Could you help me?",model.revision,relay)
	check(model.ai_run.rows[0].open=="unclear" and not model.ai_run.rows[0].correct,"An accepted but unclear answer gives no point")
	check(model.npc_text().split(" ",false).size()<=25,"Unexpected long reply trimmed for UI")
	model.cancel()
	model.start(CID,"ai",0,1,false)
	var delayed := DelayedRelay.new()
	model.answer_ai_async(terms[0],model.revision,delayed)
	check(model.session.phase=="ai_wait","Reply is pending before departure")
	writes = model.progress.ai_attempts.size()
	model.cancel()
	model.start(CID,"ai",0,1,false)
	delayed.response.emit({"ok":true,"data":fake.turn_result(model.ai_run.payload().merged({"student_text":terms[0]}))})
	check(model.ai_run.rows.is_empty() and model.progress.ai_attempts.size()==writes,"A late reply cannot advance or save a replacement run")
	model.cancel()
	relay.cancel()
	await process_frame
	print("AI CONVERSATION CLIENT: %d checks, %d failures" % [passes+fails,fails])
	quit(1 if fails else 0)
