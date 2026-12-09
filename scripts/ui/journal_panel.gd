extends Control
## The journal, as an open leather-bound book. Four ribbon bookmarks pick a
## section; the left leaf lists its entries and the right leaf shows the one
## chosen. The Suspects section gives each villager a sketch, the player's
## own verdict, and every entry that mentions them. Nothing here ranks
## suspects automatically; that's the player's job.

const Manuscript := preload("res://scripts/ui/manuscript.gd")
const InkSketch := preload("res://scripts/ui/ink_sketch.gd")

const BOOK := Vector2(1060, 610)
const COVER_TOP := 36.0
const LEFT_PAGE := Rect2(26, 56, 496, 534)
const RIGHT_PAGE := Rect2(538, 56, 496, 534)
const SUSPECTS_SECTION := 3

const SECTION_NAMES: Array[String] = ["Evidence", "Testimony", "Books & Records", "Suspects"]
const RIBBONS: Array[Color] = [Color(0.5, 0.1, 0.08), Color(0.13, 0.22, 0.45), Color(0.2, 0.35, 0.2), Color(0.45, 0.3, 0.08)]
const EMPTY_TEXT: Array[String] = [
	"I have found nothing I can hold up as proof. I should search the buildings, and look at things, not only at people.",
	"No one has told me anything of use. I should talk to the villagers, and ask them about one another.",
	"I have read nothing yet. The library lies east of the market square.",
]

const INK := Color(0.19, 0.11, 0.06)
const FADED := Color(0.43, 0.3, 0.18)
const RUBRIC := Color(0.55, 0.1, 0.07)

var _book: Control
var _tabs: Array[Button] = []
var _heading: Label
var _status: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _page_scroll: ScrollContainer
var _page: VBoxContainer
var _section: int = 0
## Chosen entry per section: a clue id, or a suspect id under Suspects.
var _chosen: Dictionary = {}
var _hand: Font
var _spots: Array = []
var _flip: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hand := SystemFont.new()
	hand.font_names = PackedStringArray(["Lucida Calligraphy", "Segoe Script", "Apple Chancery", "Palatino Linotype", "serif"])
	_hand = hand

	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.01, 0.72)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_book = Control.new()
	_book.size = BOOK
	_book.pivot_offset = BOOK * 0.5
	_book.draw.connect(_draw_book)
	add_child(_book)

	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 60:
		var page := LEFT_PAGE if i % 2 == 0 else RIGHT_PAGE
		_spots.append([page.position + Vector2(rng.randf_range(24, page.size.x - 24), rng.randf_range(24, page.size.y - 24)),
			rng.randf_range(2.0, 20.0), rng.randf_range(0.015, 0.055)])

	for i in SECTION_NAMES.size():
		var tab := Button.new()
		tab.position = Vector2(64 + i * 120 if i < 3 else 880, 0)
		tab.size = Vector2(112 if i < 3 else 120, 60)
		if i == 2:
			tab.size.x = 170
		tab.add_theme_font_override("font", Manuscript.serif())
		tab.add_theme_font_size_override("font_size", 15)
		tab.focus_mode = Control.FOCUS_NONE
		tab.pressed.connect(show_section.bind(i))
		_book.add_child(tab)
		_tabs.append(tab)

	_heading = _text("", 34, RUBRIC, Manuscript.blackletter())
	_place(_heading, Rect2(LEFT_PAGE.position + Vector2(34, 18), Vector2(430, 46)))
	_status = _text("", 13, FADED, Manuscript.serif())
	_place(_status, Rect2(LEFT_PAGE.position + Vector2(36, 66), Vector2(430, 20)))

	_scroll = _make_scroll(Rect2(LEFT_PAGE.position + Vector2(30, 96), Vector2(440, 396)))
	_list = _scroll.get_child(0)
	_page_scroll = _make_scroll(Rect2(RIGHT_PAGE.position + Vector2(34, 30), Vector2(434, 462)))
	_page = _page_scroll.get_child(0)
	_page.add_theme_constant_override("separation", 10)

	var hint := _text("J or Esc to close  -  the sun does not wait while you read", 12, FADED, Manuscript.serif())
	_place(hint, Rect2(LEFT_PAGE.position + Vector2(36, 502), Vector2(430, 18)))


func _process(_delta: float) -> void:
	if not visible:
		return
	_book.position = ((size - BOOK) * 0.5).floor()
	var fit := minf(1.0, minf(size.x / (BOOK.x + 20.0), size.y / (BOOK.y + 16.0)))
	_book.scale = Vector2(fit, fit)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_right"):
		show_section((_section + 1) % SECTION_NAMES.size())
	elif event.is_action_pressed("ui_left"):
		show_section((_section + SECTION_NAMES.size() - 1) % SECTION_NAMES.size())


## Redraws the open section. Called each time the journal is opened.
func refresh() -> void:
	AudioManager.play("page", 1.0, -6.0)
	_rebuild()


func show_section(section: int) -> void:
	if section == _section:
		return
	_section = section
	AudioManager.play("page", randf_range(0.92, 1.1), -6.0)
	_scroll.scroll_vertical = 0
	_rebuild()
	_turn_leaf()


func choose(entry_id: String) -> void:
	_chosen[_section] = entry_id
	AudioManager.play("page", 1.35, -14.0)
	_rebuild()
	_turn_leaf()


func _turn_leaf() -> void:
	if _flip:
		_flip.kill()
	_page_scroll.modulate.a = 0.0
	_flip = create_tween()
	_flip.tween_property(_page_scroll, "modulate:a", 1.0, 0.28)


func _entries() -> Array:
	if _section == SUSPECTS_SECTION:
		# Different level variants place different villagers; only list a
		# suspect when their NPC actually exists in the loaded level. If no
		# "npc" group is present at all (e.g. an isolated test), fall back to
		# the full roster so nothing regresses.
		var present := {}
		for npc in get_tree().get_nodes_in_group("npc"):
			present[str(npc.get("npc_id"))] = true
		var ids: Array = []
		for id in JournalManager.SUSPECTS.keys():
			if present.is_empty() or present.has(id):
				ids.append(id)
		return ids
	var ids: Array = JournalManager.get_discovered_of_kind(_section)
	ids.reverse()  # newest first
	return ids


func _rebuild() -> void:
	_status.text = "Day %d, %s   -   %d of %d clues set down" % [
		mini(GameManager.get_current_day(), GameManager.TOTAL_DAYS), GameManager.get_clock_string(),
		JournalManager.get_discovered_clue_ids().size(), JournalManager.get_total_clue_count()]
	_heading.text = SECTION_NAMES[_section]

	var entries := _entries()
	var chosen: String = _chosen.get(_section, "")
	if not entries.has(chosen):
		chosen = entries[0] if not entries.is_empty() else ""
		_chosen[_section] = chosen
	if chosen != "" and _section != SUSPECTS_SECTION:
		JournalManager.mark_read(chosen)

	_clear(_list)
	for id in entries:
		var label: String
		var color := INK
		if _section == SUSPECTS_SECTION:
			var mark := JournalManager.get_mark(id)
			label = JournalManager.SUSPECTS[id]["name"]
			if mark > 0:
				label += "  -  " + JournalManager.MARK_LABELS[mark].to_lower()
			color = [INK, Color(0.55, 0.32, 0.05), RUBRIC, Color(0.5, 0.42, 0.32)][mark]
		else:
			label = JournalManager.get_clue_data(id).get("title", id)
			if JournalManager.is_unread(id):
				label = "* " + label
				color = RUBRIC
		_list.add_child(_entry_button(label, id == chosen, color, choose.bind(id)))

	_clear(_page)
	_page_scroll.scroll_vertical = 0
	if chosen == "":
		_page.add_child(_sketch(["evidence", "testimony", "book"][_section]))
		_page.add_child(_text(EMPTY_TEXT[_section], 15, FADED, _hand))
	elif _section == SUSPECTS_SECTION:
		_write_suspect(chosen)
	else:
		_write_clue(chosen)

	for i in _tabs.size():
		_style_tab(i)
	_book.queue_redraw()


func _write_clue(id: String) -> void:
	var data := JournalManager.get_clue_data(id)
	_page.add_child(_sketch(["evidence", "testimony", "book"][int(data.get("kind", 0))]))
	_page.add_child(_text(data.get("title", id), 20, RUBRIC, _hand, true))
	_page.add_child(_text("Set down " + JournalManager.get_found_time_string(id), 13, FADED, Manuscript.serif(), true))
	_page.add_child(_text(data.get("text", ""), 15, INK, _hand))
	var names: PackedStringArray = []
	for suspect_id in data.get("about", []):
		names.append(JournalManager.SUSPECTS.get(suspect_id, {}).get("name", suspect_id))
	if not names.is_empty():
		_page.add_child(_text("In the margin: " + ", ".join(names), 13, FADED, _hand))


func _write_suspect(id: String) -> void:
	var info: Dictionary = JournalManager.SUSPECTS[id]
	_page.add_child(_sketch(id))
	_page.add_child(_text(info["name"], 22, RUBRIC, _hand, true))
	_page.add_child(_text(info["role"], 14, FADED, Manuscript.serif(), true))

	_page.add_child(_text("My judgement:", 14, INK, _hand))
	var verdicts := HFlowContainer.new()
	verdicts.add_theme_constant_override("h_separation", 6)
	for i in JournalManager.MARK_LABELS.size():
		var on := JournalManager.get_mark(id) == i
		verdicts.add_child(_entry_button(JournalManager.MARK_LABELS[i], on, RUBRIC if on else INK, _set_mark.bind(id, i), true))
	_page.add_child(verdicts)

	var fails := JournalManager.get_failed_accusations(id)
	if fails > 0:
		_page.add_child(_text("I have accused them %d time(s). They were not convinced." % fails, 13, RUBRIC, _hand))

	_page.add_child(_text("What touches upon them:", 14, INK, _hand))
	var about := JournalManager.get_discovered_about(id)
	if about.is_empty():
		_page.add_child(_text("Nothing in these pages mentions them yet.", 13, FADED, _hand))
	for clue_id in about:
		_page.add_child(_entry_button("- " + JournalManager.get_clue_data(clue_id).get("title", clue_id), false, INK, _open_clue.bind(clue_id)))
	_page.add_child(_text("To accuse someone, speak with them. They will demand proof of their learning, of their healing, and of the mask. A wrong accusation costs %d hours." % int(GameManager.WRONG_ACCUSATION_PENALTY_HOURS), 12, FADED, Manuscript.serif()))


func _set_mark(suspect_id: String, mark: int) -> void:
	JournalManager.set_mark(suspect_id, mark)
	AudioManager.play("quill", 1.1, -10.0)
	# Deferred: this rebuild frees the very button that was pressed.
	_rebuild.call_deferred()


## Follows a cross-reference to the entry's own section.
func _open_clue(clue_id: String) -> void:
	var kind := int(JournalManager.get_clue_data(clue_id).get("kind", 0))
	_chosen[kind] = clue_id
	show_section.call_deferred(kind)


# ------------------------------------------------------------------ pieces

func _text(content: String, font_size: int, color: Color, font: Font, centered: bool = false) -> Label:
	var label := Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _place(node: Control, rect: Rect2) -> void:
	_book.add_child(node)
	node.position = rect.position
	node.size = rect.size


func _make_scroll(rect: Rect2) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	scroll.add_child(box)
	_place(scroll, rect)
	return scroll


func _sketch(subject: String) -> Control:
	var sketch := InkSketch.new()
	sketch.subject = subject
	sketch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return sketch


## An entry written in ink; the chosen one is washed with ochre and ruled.
func _entry_button(text: String, selected: bool, color: Color, action: Callable, compact: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not compact:
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", _hand)
	button.add_theme_font_size_override("font_size", 13 if compact else 14)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, color)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		var alpha := 0.24 if selected else (0.12 if state != "normal" else 0.0)
		style.bg_color = Color(0.55, 0.33, 0.08, alpha)
		style.border_color = Color(color, 0.8 if selected else 0.2)
		style.border_width_bottom = 2 if selected else 1
		style.set_content_margin_all(5)
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(action)
	return button


## Ribbon bookmarks; the open section's hangs a little lower and brighter.
func _style_tab(i: int) -> void:
	var tab := _tabs[i]
	var open := i == _section
	var unread := 0
	if i != SUSPECTS_SECTION:
		for id in JournalManager.get_discovered_of_kind(i):
			if JournalManager.is_unread(id):
				unread += 1
	tab.text = SECTION_NAMES[i] + ("  (%d)" % unread if unread > 0 else "")
	tab.position.y = 4.0 if open else 12.0
	tab.size.y = 54.0 if open else 46.0
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		tab.add_theme_color_override(key, Color(1.0, 0.9, 0.66) if open else Color(0.9, 0.82, 0.68))
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = RIBBONS[i].lightened(0.14 if open or state == "hover" else 0.0)
		style.border_color = Manuscript.GOLD
		style.set_border_width_all(2 if open else 0)
		style.corner_radius_top_left = 5
		style.corner_radius_top_right = 5
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 4
		tab.add_theme_stylebox_override(state, style)


func _draw_book() -> void:
	# Leather cover with stitching and brass corners.
	var cover := Rect2(0, COVER_TOP, BOOK.x, BOOK.y - COVER_TOP)
	_book.draw_rect(Rect2(cover.position + Vector2(8, 12), cover.size), Color(0, 0, 0, 0.45))
	_book.draw_rect(cover, Color(0.27, 0.13, 0.07))
	_book.draw_rect(cover.grow(-4), Color(0.4, 0.21, 0.1), false, 3.0)
	var inner := cover.grow(-11)
	for corner in [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]:
		_book.draw_circle(corner, 11, Manuscript.GOLD.darkened(0.2))
		_book.draw_circle(corner, 4, Manuscript.GOLD.lightened(0.2))
	var x := inner.position.x + 22.0
	while x < inner.end.x - 22.0:
		_book.draw_line(Vector2(x, inner.position.y), Vector2(x + 7, inner.position.y), Color(0.75, 0.6, 0.38), 1.5)
		_book.draw_line(Vector2(x, inner.end.y), Vector2(x + 7, inner.end.y), Color(0.75, 0.6, 0.38), 1.5)
		x += 15.0

	for page in [LEFT_PAGE, RIGHT_PAGE]:
		# The edges of the pages beneath.
		for i in range(4, 0, -1):
			_book.draw_rect(Rect2(page.position + Vector2(0, i * 2.0), page.size), Color(0.72, 0.62, 0.44).darkened(i * 0.04))
		_book.draw_rect(page, Manuscript.PARCHMENT)
	for s in _spots:
		_book.draw_circle(s[0], s[1], Color(0.45, 0.28, 0.1, s[2]))
	# Shadow falling into the gutter.
	var middle := BOOK.x * 0.5
	for i in 28:
		var a := 0.3 * pow(1.0 - i / 28.0, 2.0)
		_book.draw_rect(Rect2(middle - 8 - i, LEFT_PAGE.position.y, 1, LEFT_PAGE.size.y), Color(0.25, 0.13, 0.04, a))
		_book.draw_rect(Rect2(middle + 8 + i, LEFT_PAGE.position.y, 1, LEFT_PAGE.size.y), Color(0.25, 0.13, 0.04, a))
	_book.draw_rect(Rect2(middle - 8, LEFT_PAGE.position.y, 16, LEFT_PAGE.size.y), Color(0.2, 0.1, 0.04))
	# Ruled margins.
	var rule := Color(0.55, 0.15, 0.1, 0.35)
	_book.draw_line(LEFT_PAGE.position + Vector2(22, 12), LEFT_PAGE.position + Vector2(22, LEFT_PAGE.size.y - 12), rule, 1.0)
	_book.draw_line(LEFT_PAGE.position + Vector2(34, 90), LEFT_PAGE.position + Vector2(LEFT_PAGE.size.x - 34, 90), rule, 1.5)
	_book.draw_line(RIGHT_PAGE.position + Vector2(RIGHT_PAGE.size.x - 20, 12), RIGHT_PAGE.position + Vector2(RIGHT_PAGE.size.x - 20, RIGHT_PAGE.size.y - 12), rule, 1.0)


func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
