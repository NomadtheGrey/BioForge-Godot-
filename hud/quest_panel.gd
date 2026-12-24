class_name BioForgeQuestPanel
extends PanelContainer
## Quest log [Q] + tracker card (parity landing 4,
## extended by Asks Back + Departure). The log lists
## the making chain by chapter, the world's saga
## offers/active/completed, and the discovery +
## Departure lines (sealed until five fragments);
## the tracker card rides top-right naming whichever
## line the player pinned — saga first, then the
## Departure, then the making chain's front.

signal track_requested(quest_id: String)
signal dismiss_requested(quest_id: String)
signal show_hud_changed(show: bool)
signal closed
signal accept_requested(saga_id: String)
signal saga_track_requested(saga_id: String)
signal choice_requested(saga_id: String, option: String)
signal scar_motive_requested(motive: String)
signal line_track_requested(line_id: String)

var _list: VBoxContainer
var _tracker: PanelContainer
var _tracker_title: Label
var _tracker_body: Label
var _tracker_id: String = ""
var _show_toggle: CheckBox
# Quiet tracker (Adam 2026-12-23): one line at rest,
# full card on hover/tap or briefly when it changes.
var _tracker_body_full := ""
var _tracker_hover := false
var _tracker_tapped := false
var _tracker_flash_left := 0.0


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
	title.text = "QUESTS — the making, the asking, the leaving"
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
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Close (Esc)"
	close_button.text = "Close [Q]"
	close_button.icon = BioForgeHudIcons.icon(
		"close", Color(0.95, 0.65, 0.65))
	close_button.expand_icon = true
	close_button.custom_minimum_size = Vector2(110, 44)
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
	foot.text = "The chain is the gauntlet's making. " \
		+ "The sagas are the world asking back. The " \
		+ "Departure waits on knowing what happened here."
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(foot)
	# Tracker card, top-right under the session seats.
	_tracker = PanelContainer.new()
	_tracker.anchor_left = 1.0
	_tracker.anchor_right = 1.0
	_tracker.offset_left = -330.0
	_tracker.offset_right = -24.0
	_tracker.offset_top = 480.0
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
	_tracker.mouse_entered.connect(func() -> void:
		_tracker_hover = true
		_apply_tracker_text())
	_tracker.mouse_exited.connect(func() -> void:
		_tracker_hover = false
		_apply_tracker_text())
	_tracker.gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventMouseButton \
					and (event as InputEventMouseButton).pressed:
				_tracker_tapped = not _tracker_tapped
				_apply_tracker_text())


func tracker_card() -> PanelContainer:
	return _tracker


## HUD chips/drag read the tracker's want, not its
## visibility (the HUD folds it to a chip on small
## screens; the quest state itself never folds).
func tracker_wanted() -> bool:
	return not _tracker_id.is_empty()


func tracker_title_text() -> String:
	return _tracker_title.text.trim_prefix("◆ ")


func tracker_body_text() -> String:
	return _tracker_body.text


func tracker_expanded() -> bool:
	return _tracker_hover or _tracker_tapped \
		or _tracker_flash_left > 0.0


## Resting tracker is title + next step (first body
## line); expanded shows every line. Height follows
## so the card never clips its own words.
func _apply_tracker_text() -> void:
	if tracker_expanded():
		_tracker_body.text = _tracker_body_full
	else:
		var lines := _tracker_body_full.split("\n")
		_tracker_body.text = lines[0] \
			if not lines.is_empty() else ""
	_tracker.offset_bottom = _tracker.offset_top \
		+ (118.0 if tracker_expanded() else 64.0)


func _set_tracker(id: String, title: String,
		body: String) -> void:
	if title != _tracker_title.text \
			or body != _tracker_body_full:
		_tracker_flash_left = 6.0
	_tracker_id = id
	_tracker_title.text = title
	_tracker_body_full = body
	_tracker.visible = true
	_apply_tracker_text()


func _process(delta: float) -> void:
	if _tracker_flash_left > 0.0:
		_tracker_flash_left -= delta
		if _tracker_flash_left <= 0.0:
			_apply_tracker_text()


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true


func close() -> void:
	# Idempotent: a stray second close never re-emits
	# `closed` into main's unlock/recapture handlers.
	if not visible:
		return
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


func _head(text: String) -> void:
	var head := Label.new()
	head.text = text
	head.add_theme_font_size_override("font_size", 18)
	_list.add_child(head)


func _para(text: String, dim: bool = false) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if dim:
		label.modulate = Color(0.75, 0.78, 0.82)
	_list.add_child(label)


func _row_button(text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(pressed)
	return button


## The world asking back: offers to accept, active
## sagas with their standing step + progress (and the
## branch choice when the saga asks it), completed.
func _asks_section(extra: Dictionary) -> void:
	var offers: Array = extra.get("offers", [])
	var active: Array = extra.get("active", [])
	var completed: Array = extra.get("completed", [])
	if offers.is_empty() and active.is_empty() \
			and completed.is_empty():
		return
	_head("THE WORLD ASKS BACK")
	for offer: Dictionary in offers:
		var top := HBoxContainer.new()
		var title_label := Label.new()
		title_label.text = "✉ " + String(offer["title"]) + " — " \
			+ String(offer["zoneName"])
		title_label.add_theme_font_size_override("font_size", 17)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title_label)
		var saga_id := String(offer["id"])
		var accept := _row_button("Accept", func() -> void:
			accept_requested.emit(saga_id))
		accept.disabled = not bool(offer.get(
			"can_accept", true))
		top.add_child(accept)
		_list.add_child(top)
		_para(String(offer["text"]), true)
	for inst: Dictionary in active:
		var top := HBoxContainer.new()
		var title_label := Label.new()
		title_label.text = "◆ " + String(inst["title"]) + " — " \
			+ String(inst["zoneName"])
		title_label.add_theme_font_size_override("font_size", 17)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title_label)
		var saga_id := String(inst["id"])
		top.add_child(_row_button("Track", func() -> void:
			saga_track_requested.emit(saga_id)))
		_list.add_child(top)
		_para(String(inst["step_title"]) + " — "
			+ String(inst["step_text"]))
		_para(String(inst["progress"]), true)
		for choice: Dictionary in inst.get("choices", []):
			var option := String(choice["value"])
			_list.add_child(_row_button(
				String(choice["label"]), func() -> void:
					choice_requested.emit(saga_id, option)))
	for done: Dictionary in completed:
		_para("✓ " + String(done["title"]) + " — "
			+ String(done["zoneName"]), true)


## Knowing first, answering second: fragment count
## and the sealed line before discovery; the chapter
## and the family's road after. The scar's stance
## buttons ride here when the scar asked (web modal,
## Godot log — the latch is the same).
func _departure_section(extra: Dictionary) -> void:
	var road: Dictionary = extra.get("departure", {})
	if road.is_empty():
		return
	_head("WHAT HAPPENED HERE")
	var fragments := int(road.get("fragments", 0))
	var needed := int(road.get("needed", 5))
	if bool(road.get("sealed", true)):
		_para("Fate Fragments: " + str(fragments) + "/"
			+ str(needed) + " — kept in the hearts of "
			+ "grand ruins. Five houses, one story.")
		_head("THE DEPARTURE")
		_para(String(road.get("general", "")))
		_para(String(road.get("body", "")), true)
	else:
		_para("✓ " + String(road.get("chapter_name", ""))
			+ " — the chapter is read.")
		_para(String(road.get("chapter_body", "")), true)
		_head("THE DEPARTURE — " + String(road["title"]))
		_para(String(road.get("todo", "")))
		_para(String(road.get("body", "")), true)
		_para(String(road.get("progress", "")), true)
	var top := HBoxContainer.new()
	top.add_child(_row_button("Track the Departure",
		func() -> void:
			line_track_requested.emit("departure")))
	_list.add_child(top)
	if bool(extra.get("scar_choice", false)):
		_head("HOW DO YOU STEP THROUGH?")
		_para("The tear leads where they went — the ones "
			+ "who did this. The road is the same either "
			+ "way. What you carry through it is not. "
			+ "Choose once; the scar will remember.")
		_list.add_child(_row_button(
			"Revenge — step through after them as you are",
			func() -> void:
				scar_motive_requested.emit("revenge")))
		_list.add_child(_row_button(
			"Curiosity — read the tear, grow your own way",
			func() -> void:
				scar_motive_requested.emit("curiosity")))
		_para("Not yet? Close the log; the scar waits.",
			true)


## Rebuild log + tracker from office views. `extra`
## carries Asks Back + Departure view data; absent,
## the panel is the making chain alone (old callers).
func refresh(views: Array, tracked: Dictionary,
		show_hud: bool, extra: Dictionary = {}) -> void:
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
		var title_label := Label.new()
		title_label.text = ("✓ " if done else "· ") \
			+ String(def["title"])
		title_label.add_theme_font_size_override("font_size", 17)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if done:
			title_label.modulate = Color(0.55, 0.95, 0.65)
		top.add_child(title_label)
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
	_asks_section(extra)
	_departure_section(extra)
	# A pinned saga / Departure line outranks the
	# chain front on the tracker card.
	var pinned: Dictionary = extra.get("tracker", {})
	if not pinned.is_empty() and show_hud:
		_set_tracker(String(pinned.get("id", "")),
			"◆ " + String(pinned["title"]),
			String(pinned["body"]))
		return
	if tracked.is_empty() or not show_hud:
		_tracker.visible = false
		_tracker_id = ""
		return
	var tdef: Dictionary = tracked["def"]
	_set_tracker(String(tdef["id"]),
		"◆ " + String(tdef["title"]),
		_gather_lines(tracked))
