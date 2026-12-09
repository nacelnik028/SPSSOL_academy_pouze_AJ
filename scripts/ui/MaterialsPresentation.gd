extends RefCounted

# Materiály: the offline English notes from Notion (data/knowledge/english_notion.json),
# opened from the main menu and from the pause card. `ui` is the UIController.
const Search = preload("res://scripts/ui/CatalogSearch.gd")
const Reader = preload("res://scripts/core/ContentReader.gd")
const Guide = preload("res://scripts/ui/NavigationGuide.gd")
const Design=preload("res://scripts/ui/AcademyTheme.gd")
const CYAN = Design.ACCENT
const MUTED = Design.MUTED

static func draw(ui):
	var page = ui.vbox(ui.content_box,12)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ui.page_title(page,"Studijní materiály / angličtina z Notionu")
	var nav = HFlowContainer.new()
	page.add_child(nav)
	var materials = ui.Components.selection(ui,"Studijní materiály",ui.open_materials,true)
	nav.add_child(materials)
	ui.register_target("materials:home",materials)
	ui.register_target("materials:help",Guide.help_button(ui,nav,"materials"))
	var settings = ui.button("Nastavení",ui.open_settings)
	nav.add_child(settings)
	ui.register_target("materials:settings",settings)
	var v=ui.scroll(page)
	# Keep the filters and the reading column at the same width.
	var column = ui.vbox(v,12)
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.custom_minimum_size.x = clampf(ui.size.x-96,0,670*ui.display_settings.text_scale)
	Search.draw(ui,column,"articles")
	var selectors = ui.hbox(column,10)
	draw_english_notes(ui,column,selectors)

static func no_articles(ui, parent: Node):
	parent.add_child(ui.label("Žádný zápis neodpovídá hledání.",15,MUTED))
	parent.add_child(ui.button("Zrušit hledání",func(): ui.search_queries.erase("articles"); ui.draw_ui()))

static func draw_english_notes(ui, parent: VBoxContainer, selectors: HBoxContainer):
	var snapshot = JSON.parse_string(Reader.text("res://data/knowledge/english_notion.json"))
	if not snapshot is Dictionary or snapshot.get("pages",[]).is_empty():
		parent.add_child(ui.label("Zápisy z angličtiny se nepodařilo načíst.",15,MUTED))
		return
	var pages: Array = snapshot.pages
	var matches: Array[Dictionary] = []
	for page in pages:
		var sections: Array = page.sections.filter(func(section):
			return Search.matches(ui,"articles",str(page.title)+" "+str(section.title)+" "+str(section.body)))
		if not sections.is_empty(): matches.append({"page":page,"sections":sections})
	if matches.is_empty():
		no_articles(ui,parent)
		return
	var page_index := clampi(ui.academy_article,0,matches.size()-1)
	var selected: Dictionary = matches[page_index]
	var page_picker := OptionButton.new()
	page_picker.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	page_picker.clip_text = true
	page_picker.tooltip_text = "Stránka z Notionu"
	for entry in matches: page_picker.add_item(entry.page.title)
	page_picker.select(page_index)
	page_picker.item_selected.connect(func(index):
		ui.academy_article=index
		ui.academy_section=0
		ui.draw_ui())
	var source_box = ui.vbox(selectors,4)
	source_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	source_box.add_child(ui.label("Stránka",13,MUTED))
	source_box.add_child(page_picker)
	ui.register_target("materials:page",page_picker)
	var section_index := clampi(ui.academy_section,0,selected.sections.size()-1)
	if selected.sections.size()>1:
		var topic_picker := OptionButton.new()
		topic_picker.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		topic_picker.clip_text = true
		topic_picker.tooltip_text = "Téma na této stránce"
		for section in selected.sections: topic_picker.add_item(section.title)
		topic_picker.select(section_index)
		topic_picker.item_selected.connect(func(index): ui.academy_section=index; ui.draw_ui())
		var topic_box = ui.vbox(parent,4)
		topic_box.add_child(ui.label("Téma",13,MUTED))
		topic_box.add_child(topic_picker)
		ui.register_target("materials:topic",topic_picker)
	var section: Dictionary = selected.sections[section_index]
	var provenance := "Notion · verze %d · %s" % [int(snapshot.source_version),snapshot.source_date]
	var card = ui.card(parent,section.title,provenance)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.add_theme_constant_override("line_separation",4)
	body.add_theme_font_override("bold_font",Design.heading_font())
	body.text = section.body
	body.meta_clicked.connect(func(id):
		# The overview links open the matching bundled page without a browser.
		for index in pages.size():
			if pages[index].id != str(id): continue
			ui.search_queries.erase("articles")
			ui.academy_article=index
			ui.academy_section=0
			ui.draw_ui()
			return)
	card.add_child(body)
	ui.register_target("materials:body",body)
	card.add_child(ui.label(str(selected.page.source),12,MUTED))
