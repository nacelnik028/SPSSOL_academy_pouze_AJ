extends RefCounted

# Modal dialogs: messages and discard confirmations.
static func show_message(ui, title: String, text: String):
	var d=AcceptDialog.new()
	d.title=title
	d.min_size=Vector2i(560,280)
	var sc=ScrollContainer.new()
	sc.custom_minimum_size=Vector2(550,280)
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus=true
	d.add_child(sc)
	var l=ui.label(text,15)
	l.custom_minimum_size.x=520
	sc.add_child(l)
	ui.add_child(d)
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)
	ui.bind_dialog_escape(d)
	d.ok_button_text="Zavřít nápovědu" if title.begins_with("Ovládání /") else "Zavřít"
	d.content_scale_factor=ui.scale.x
	d.popup_centered(Vector2i(Vector2(720,500)*ui.scale))

static func confirm_discard(ui, summary: String, action: Callable):
	var d=ConfirmationDialog.new()
	d.title="Smazat uloženou práci?"
	d.dialog_text=summary+"\nTuto akci nelze vrátit."
	d.ok_button_text="Smazat tuto práci"
	d.cancel_button_text="Zachovat práci"
	ui.add_child(d)
	d.confirmed.connect(func(): action.call(); d.queue_free())
	d.canceled.connect(d.queue_free)
	ui.bind_dialog_escape(d)
	d.content_scale_factor=ui.scale.x
	d.popup_centered(Vector2i(Vector2(680,260)*ui.scale))
