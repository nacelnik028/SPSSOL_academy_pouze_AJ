extends RefCounted

# SPŠSOL Academy – Angličtina: the game state of the single classroom
# 04 / Konverzace v angličtině. The save holds only the branch "conversation"
# (ConversationManager); an unfinished conversation is never stored.

signal persistence_changed
signal feedback_event(kind: String)
signal room_changed(entered: bool)

const Saves = preload("res://scripts/progression/SaveManager.gd")
const Modes = preload("res://scripts/core/GameModeManager.gd")
var game_mode = Modes.new()
# True while the player stands inside room 04 (set by GameShell).
var english_probe = Callable()
var conversation = preload("res://scripts/english/conversation/ConversationManager.gd").new()
var reconciling_room = false
# A room transition may ask for several writes in a row; inside a batch they
# collapse into one final save of the resulting state.
var save_batch_depth = 0
var save_batch_pending = false
var session_revision = 0
var last_save_error: Error = OK
var save_message = ""
var load_warning = ""
var unsaved = false
var pending_work_at = -1
var last_saved_at = 0.0

func _init():
	var owner_ref = weakref(self)
	conversation.available = func():
		var owner_game = owner_ref.get_ref()
		return owner_game != null and owner_game.game_mode.is_english() and (not owner_game.english_probe.is_valid() or owner_game.english_probe.call())
	conversation.persist = func(): return owner_ref.get_ref().save() if owner_ref.get_ref() != null else ERR_UNAVAILABLE
	var saved = Saves.load_game()
	load_warning = Saves.last_message
	if not saved.is_empty():
		last_saved_at = float(saved.get("saved_at",0))
		conversation.load_progress(saved.get("conversation",{}))

func persistence_caption() -> String:
	if unsaved: return "Neuloženo / "+save_message
	if pending_work_at >= 0: return "Ukládám…"
	return "Uloženo / "+Time.get_time_string_from_unix_time(int(last_saved_at)) if last_saved_at > 0 else "Dosud neuloženo"

func flush_work():
	if pending_work_at >= 0 and Time.get_ticks_msec()-pending_work_at >= 1000: save()

# Follows where the player stands: inside 04 the conversations are available,
# outside it (only before the first entry from the main menu) they are not.
func reconcile_room():
	if reconciling_room: return
	reconciling_room = true
	begin_save_batch()
	if english_probe.is_valid() and english_probe.call(): enter_english()
	elif english_probe.is_valid(): leave_english()
	reconciling_room = false
	end_save_batch(true)

func begin_save_batch():
	save_batch_depth += 1

func end_save_batch(background: bool = false) -> Error:
	save_batch_depth = maxi(save_batch_depth-1,0)
	if save_batch_depth > 0 or not save_batch_pending: return last_save_error
	save_batch_pending = false
	return save(false,background)

func enter_english() -> bool:
	if english_probe.is_valid() and not english_probe.call(): return false
	if game_mode.is_english(): return true
	game_mode.switch_to(Modes.Mode.ENGLISH)
	conversation.cancel()
	session_revision += 1
	save(); room_changed.emit(true)
	return true

func leave_english() -> bool:
	if not game_mode.is_english(): return false
	conversation.cancel()
	game_mode.switch_to(Modes.Mode.MAIN)
	session_revision += 1
	save(); room_changed.emit(false)
	return true

# background: automatic saves (room transition) write on a worker thread when
# SaveManager.async_writes is on (Android/PICO); the result arrives in
# background_saved(). Explicit saves stay synchronous and wait for it first.
func save(recover_invalid: bool = false, background: bool = false) -> Error:
	if save_batch_depth > 0 and not recover_invalid:
		save_batch_pending = true
		return OK
	var conversation_save: Dictionary = conversation.progress.duplicate()
	if conversation_save.get("ai_attempts",[]).is_empty(): conversation_save.erase("ai_attempts")
	var data = {"edition":"anglictina","conversation":conversation_save,"saved_at":Time.get_unix_time_from_system()}
	if background and Saves.async_writes and not recover_invalid:
		pending_work_at = -1
		Saves.save_game_background(data,background_saved)
		return last_save_error
	last_save_error = Saves.save_game(data,recover_invalid)
	pending_work_at = -1
	unsaved = last_save_error != OK
	if not unsaved: last_saved_at = Time.get_unix_time_from_system()
	save_message = Saves.last_message
	if not unsaved: load_warning = ""
	persistence_changed.emit()
	return last_save_error

func background_saved(error: Error):
	last_save_error = error
	unsaved = last_save_error != OK
	if not unsaved: last_saved_at = Time.get_unix_time_from_system()
	save_message = Saves.last_message
	if not unsaved: load_warning = ""
	persistence_changed.emit()
