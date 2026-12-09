extends RefCounted

# Short VR hints on the wrist plate and the game monitor for the English
# classroom: teleport, recording for the AI conversation, the conversation
# cards and boards, and the 2D panel.
const CONVERSATION_TITLES := {
	"continue": "Pokračovat v rozhovoru", "retry": "Zkusit znovu",
	"listen": "Poslechnout repliku", "slow": "Poslechnout pomaleji",
	"translate": "Ukázat překlad", "open": "Změnit způsob odpovědi",
	"more": "Otevřít další možnosti", "write": "Napsat odpověď",
	"anteroom": "Zpět do předsíně", "intro": "Začít rozhovor",
	"ai:review": "Zkontrolovat přepis", "ai:again": "Nahrát znovu",
}
var rig
var result_title := ""
var result_text := ""
var result_time := 0.0
var last_target: Node3D
var target_title := ""
var last_monitor_control: Control
var monitor_title := ""

func report(title: String, detail: String):
	if detail.strip_edges().is_empty(): return
	result_title = title
	result_text = detail
	result_time = 5.0

func clear():
	last_target = null
	last_monitor_control = null
	result_time = 0.0

func update_world(hit: Dictionary, aim: XRController3D, delta: float):
	result_time = maxf(result_time - delta, 0.0)
	var shell = rig.shell
	if rig.teleporting:
		if rig.teleport_valid:
			var release := "Uvolni stisk joysticku" if rig.stick_teleport_hand == null else "Vrať joystick do středu"
			show_hint("Teleport · připraveno", release, &"stick", rig.teleport_hand)
		else:
			show_hint("Teleport · neprůchodné", "Zamiř na volnou podlahu v učebně", &"stick", rig.teleport_hand)
		return
	if rig.record_hand != null and shell.ui.game.conversation.session.get("phase","") == "ai_record":
		show_hint("Nahrávání", "Domluv a uvolni spoušť", &"trigger", rig.record_hand)
		return
	var target: Node3D = hit.get("collider")
	if result_time > 0.0:
		show_hint(result_title, result_text)
		return
	if rig.allowed(target):
		if show_target(target, aim): return
	if shell.ui.game.conversation.active():
		show_hint("Rozhovor", "X / A panel rozhovoru   ·   Y / B pauza")
	else:
		show_hint("Předsíň učebny 04", "Zamiř na tabuli s prostředím   ·   Y / B pauza")

func show_target(target: Node3D, aim: XRController3D) -> bool:
	if not "kind" in target or target.kind != "conversation": return false
	var action: String = str(target.console)
	if action == "noop": return false
	if action == "ai:record":
		show_hint("Mluvit", "Drž spoušť při mluvení", &"trigger", aim)
	else:
		if target != last_target:
			last_target = target
			target_title = CONVERSATION_TITLES.get(action, "Vybrat odpověď" if action.begins_with("opt:") else target.caption)
		show_hint(target_title, "Stiskni spoušť", &"trigger", aim)
	return true

func update_monitor(hand: XRController3D):
	var monitor = rig.monitor
	var hovered: Control = monitor.hovered()
	if monitor.dragging:
		show_hint("Posouvání obsahu", "Táhni se stisknutou spouští", &"trigger", hand)
	elif monitor.keyboard.visible:
		show_hint("Klávesnice", "Zamiř na klávesu a stiskni spoušť", &"trigger", hand)
	elif hovered is BaseButton and not hovered.disabled:
		if hovered != last_monitor_control:
			last_monitor_control = hovered
			monitor_title = hovered.text if hovered is Button and hovered.text != "" else "Vybrat možnost"
		show_hint(monitor_title, "Potvrď spouští", &"trigger", hand)
	elif monitor.scroll_owner(hovered) != null:
		show_hint("Posouvání obsahu", "Vychyl joystick nahoru či dolů", &"stick", hand)
	else:
		show_hint("Herní monitor", "Spoušť vybírá   ·   X / A přemístí panel")

func show_hint(title: String, detail: String, control: StringName = &"", hand: XRController3D = null):
	if rig.overlay_on:
		rig.monitor.set_context_hint(title, detail)
	else:
		rig.wrist.show_hint(title, detail)
	for side: XRController3D in rig.hands:
		rig.visuals[side].set_highlight(control if side == hand else &"")
