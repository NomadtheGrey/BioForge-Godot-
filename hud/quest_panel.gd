class_name BioForgeQuestPanel
extends PanelContainer
## Quest log [Q] + tracker card (parity landing 4).
## The log lists the making chain by chapter with
## gather checkmarks and a Track verb; the tracker
## card rides top-right naming the standing quest.
## Ask the World / Departure lines join here when
## their signals land — the seats are honest.

signal track_requested(quest_id: String)
signal dismiss_requested(quest_id: String)
signal show_hud_changed(show: bool)
signal closed

var _list: VBoxContainer
var _tracker: PanelContainer
var _tracker_title: Label
var _tracker_body: Label
var _tracker_id: String = ""
var _show_toggle: CheckBox


static func pretty(item_id: String) -> String:
	var words: Array[String] = []
	for word: String in item_id.split("_"):
		words.append(word.capitalize())
	return " ".join(words)


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -340.0
	offset_right = 340.0
	offset_top = -320.0
	offset_bottom = 320.0
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "QUESTS — the making chain"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_show_toggle = CheckBox.new()
	_show_toggle.text = "Tracker"
	_show_toggle.button_pressed = true
	_show_toggle.toggled.connect(func(on: bool) -> void:
		show_hud_changed.emit(on))
	header.add_child(_show_toggle)
	var close_button := Button.new()
	close_button.text = "Close [Q]"
	close_button.pressed.connect(close)
	header.add_child(close_button)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	var foot := Label.new()
	foot.text = "Ask the World and the Departure wait " \
		+ "on their own landings — this chain is the " \
		+ "gauntlet's making, chapter by chapter."
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(foot)
	# Tracker card, top-right under the session seats.
	_tracker = PanelContainer.new()
	_tracker.anchor_left = 1.0
	_tracker.anchor_right = 1.0
	_tracker.offset_left = -330.0
	_tracker.offset_right = -24.0
	_tracker.offset_top = 420.0
	_tracker.visible = false
	var tcol := VBoxContainer.new()
	_tracker.add_child(tcol)
	var thead := HBoxContainer.new()
	tcol.add_child(thead)
	_tracker_title = Label.new()
	_tracker_title.add_theme_font_size_override("font_size", 17)
	_tracker_title.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	thead.add_child(_tracker_title)
	var dismiss := Button.new()
	dismiss.text = "✕"
	dismiss.tooltip_text = "Rest the tracker (track again from Q)"
	dismiss.pressed.connect(func() -> void:
		if not _tracker_id.is_empty():
			dismiss_requested.emit(_tracker_id))
	thead.add_child(dismiss)
	_tracker_body = Label.new()
	_tracker_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tcol.add_child(_tracker_body)


func tracker_card() -> PanelContainer:
	return _tracker


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func toggle() -> void:
	if visible:
		close()
		return
	open()


static func _gather_lines(entry: Dictionary) -> String:
	var lines: Array[String] = []
	for objective: Dictionary in entry["gather"]:
		var mark := "✓" if bool(objective["done"]) else "·"
		lines.append(mark + " " + pretty(String(objective["item"]))
			+ " " + str(mini(int(objective["have"]),
				int(objective["count"])))
			+ "/" + str(int(objective["count"])))
	var def: Dictionary = entry["def"]
	lines.append(("✓ " if bool(entry["complete"]) else "· ")
		+ "Craft: " + pretty(String(def["complete_item"])))
	return "\n".join(lines)


## Rebuild log + tracker from office views.
func refresh(views: Array, tracked: Dictionary,
		show_hud: bool) -> void:
	_show_toggle.set_pressed_no_signal(show_hud)
	for child: Node in _list.get_children():
		child.queue_free()
	var chapter := 0
	for entry: Dictionary in views:
		var def: Dictionary = entry["def"]
		if int(def["chapter"]) != chapter:
			chapter = int(def["chapter"])
			var head := Label.new()
			head.text = "CHAPTER " + str(chapter)
			head.add_theme_font_size_override("font_size", 18)
			_list.add_child(head)
		var done := bool(entry["complete"])
		var row := VBoxContainer.new()
		var top := HBoxContainer.new()
		row.add_child(top)
		var name := Label.new()
		name.text = ("✓ " if done else "· ") \
			+ String(def["title"])
		name.add_theme_font_size_override("font_size", 17)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if done:
			name.modulate = Color(0.55, 0.95, 0.65)
		top.add_child(name)
		if not done:
			var track_button := Button.new()
			track_button.text = "Track"
			var quest_id := String(def["id"])
			track_button.pressed.connect(func() -> void:
				track_requested.emit(quest_id))
			top.add_child(track_button)
		var blurb := Label.new()
		blurb.text = String(def["blurb"])
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(blurb)
		var gather := Label.new()
		gather.text = _gather_lines(entry)
		row.add_child(gather)
		_list.add_child(row)
	if tracked.is_empty() or not show_hud:
		_tracker.visible = false
		_tracker_id = ""
		return
	var tdef: Dictionary = tracked["def"]
	_tracker_id = String(tdef["id"])
	_tracker_title.text = "◆ " + String(tdef["title"])
	_tracker_body.text = _gather_lines(tracked)
	_tracker.visible = true
