extends Control
## The journal: four tabs -- Evidence, Testimony, Books & Records, and
## Suspects. The Suspects page cross-references every discovered clue that
## mentions each villager and lets the player record their own verdict.
## Nothing here ranks suspects automatically; that's the player's job.

@onready var tabs: TabContainer = $Center/Panel/Margin/VBox/Tabs
@onready var status_label: Label = $Center/Panel/Margin/VBox/Header/StatusLabel

var EMPTY_TEXT: Dictionary = {
	JournalManager.Kind.EVIDENCE: "No physical evidence yet. Search the buildings -- look at things, not just people.",
	JournalManager.Kind.TESTIMONY: "Nobody has told you anything useful yet. Talk to the villagers -- and ask them about each other.",
	JournalManager.Kind.BOOK: "You haven't read anything yet. The library is east of the market square.",
}

var _lists: Dictionary = {}
var _suspect_list: VBoxContainer


func _ready() -> void:
	for kind in [JournalManager.Kind.EVIDENCE, JournalManager.Kind.TESTIMONY, JournalManager.Kind.BOOK]:
		_lists[kind] = _make_tab(JournalManager.KIND_NAMES[kind])
	_suspect_list = _make_tab("Suspects")


func _make_tab(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title.replace(" ", "").replace("&", "")
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	tabs.set_tab_title(tabs.get_tab_count() - 1, title)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	scroll.add_child(box)
	return box


func refresh() -> void:
	var found := JournalManager.get_discovered_clue_ids().size()
	status_label.text = "Day %d · %s     Clues: %d / %d" % [
		mini(GameManager.get_current_day(), GameManager.TOTAL_DAYS), GameManager.get_clock_string(),
		found, JournalManager.get_total_clue_count()]

	for kind in _lists.keys():
		var box: VBoxContainer = _lists[kind]
		_clear(box)
		var ids := JournalManager.get_discovered_of_kind(kind)
		var tab_index: int = box.get_parent().get_index()
		tabs.set_tab_title(tab_index, "%s (%d)" % [JournalManager.KIND_NAMES[kind], ids.size()])
		if ids.is_empty():
			box.add_child(_wrapped_label(EMPTY_TEXT[kind], Color(0.7, 0.7, 0.7)))
			continue
		for id in ids:
			var data := JournalManager.get_clue_data(id)
			var title := _wrapped_label("%s   —   %s" % [data.get("title", id), JournalManager.get_found_time_string(id)], Color(0.95, 0.82, 0.55))
			box.add_child(title)
			box.add_child(_wrapped_label(data.get("text", ""), Color(0.92, 0.9, 0.86)))

	_build_suspects()


func _build_suspects() -> void:
	_clear(_suspect_list)
	_suspect_list.add_child(_wrapped_label(
		"Mark your own verdict on each villager. To accuse someone, talk to them and choose to accuse -- " +
		"you'll have to present three pieces of proof: their learning, that they've healed the sick, and that they wear the mask. " +
		"A wrong accusation costs you %d hours." % int(GameManager.WRONG_ACCUSATION_PENALTY_HOURS), Color(0.75, 0.75, 0.75)))

	for suspect_id in JournalManager.SUSPECTS.keys():
		var info: Dictionary = JournalManager.SUSPECTS[suspect_id]
		var row := HBoxContainer.new()
		var name_label := Label.new()
		name_label.text = "%s, %s" % [info["name"], info["role"]]
		name_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)

		var mark := OptionButton.new()
		for label in JournalManager.MARK_LABELS:
			mark.add_item(label)
		mark.select(JournalManager.get_mark(suspect_id))
		mark.custom_minimum_size = Vector2(150, 0)
		mark.item_selected.connect(func(idx: int): JournalManager.set_mark(suspect_id, idx))
		row.add_child(mark)
		_suspect_list.add_child(row)

		var lines: Array[String] = []
		for id in JournalManager.get_discovered_about(suspect_id):
			lines.append("  - " + JournalManager.get_clue_data(id).get("title", id))
		var fails := JournalManager.get_failed_accusations(suspect_id)
		if fails > 0:
			lines.append("  x You accused them %d time(s). They were not convinced." % fails)
		if lines.is_empty():
			lines.append("  (nothing in your journal mentions them yet)")
		_suspect_list.add_child(_wrapped_label("\n".join(lines), Color(0.85, 0.85, 0.82)))


func _wrapped_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", color)
	return label


func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
