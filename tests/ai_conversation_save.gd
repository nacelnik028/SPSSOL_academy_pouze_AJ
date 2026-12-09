extends SceneTree

const Saves = preload("res://scripts/progression/SaveManager.gd")
const Manager = preload("res://scripts/english/conversation/ConversationManager.gd")
const Display = preload("res://scripts/core/DisplaySettings.gd")
const XR = preload("res://scripts/xr/VRSettings.gd")
const CID := "CONV-RESTAURANT-B1P-02"
const PERSONAL_TEST_LINE := "Private synthetic test sentence"

var checks := 0
var failures := 0

func _init():
	call_deferred("run")

func check(value: bool, note: String):
	checks += 1
	if not value: failures += 1; print("FAIL ",note)

func run():
	var tag := "user://academy_test_ai_save_%s" % OS.get_process_id()
	Saves.path_override = tag+".json"
	Display.path_override = tag+".cfg"
	XR.path_override = tag+"_vr.cfg"
	var game = load("res://scripts/core/GameManager.gd").new()
	var model = game.conversation
	model.available = Callable()
	var baseline := {"format":1,"content_version":2,"results":{},"attempts":[],"settings":{"autoplay":true},"intro_seen":true}
	check(Saves.rules().conversation(baseline),"Old conversation save loads")
	model.load_progress(baseline.merged({"future_branch":{"unknown":true}}))
	check(not model.progress.has("future_branch") and model.progress.ai_attempts.is_empty(),"Ignore forward fields")
	check(Saves.rules().conversation(baseline.merged({"future_branch":{"unknown":true}})),"Forward key accepted by validation")
	check(model.start(CID,"ai",0,1,false),"AI starts")
	model.ai_run.rows = [{"chosen":PERSONAL_TEST_LINE,"correct":true,"topics":[{"id":"FN-GREETING"}]}]
	model.ai_run.verified = [{"id":"main","evidence":PERSONAL_TEST_LINE,"turn":1}]
	for index in 53:
		model.finish_ai()
		if index<52: model.session.completed = false
	var saved := Saves.load_game()
	check(not saved.is_empty(),"Load through save manager")
	var attempts: Array = saved.get("conversation",{}).get("ai_attempts",[])
	check(attempts.size()==50,"Keep last 50 attempts")
	check(not PERSONAL_TEST_LINE in FileAccess.get_file_as_string(Saves.save_path()),"No transcript on disk")
	check(model.result(CID).is_empty() and model.ai_best(CID)=="částečně","Best results separated")
	check(model.progress.ai_attempts.size()==50 and model.progress.results.get(CID,{}).is_empty(),"AI attempts kept apart from scenario and exam results")
	var summary: String = preload("res://scripts/ui/MenuPresentation.gd").results_text(game)
	check(not summary.is_empty() and not PERSONAL_TEST_LINE in summary,"Main menu results without any transcript")
	var corrupted: Dictionary = saved.conversation.duplicate(true)
	corrupted.ai_attempts[0]["student_text"] = PERSONAL_TEST_LINE
	check(not Saves.rules().conversation(corrupted),"Save validation rejects text fields in AI attempt")
	var without_extension: Dictionary = saved.duplicate(true)
	without_extension.erase("conversation")
	check(Saves.rules().valid(without_extension),"A save without the conversation section stays valid")
	print("AI CONVERSATION SAVE: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
