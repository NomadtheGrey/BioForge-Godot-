extends Node
## Driven proof for the dialog close law (2026-12-21):
## every dialog carries a top-right close X (named
## CloseButton, tooltip "Close (Esc)"), and one Esc
## press closes exactly the topmost dialog — including
## co-op / quest / forge / options / pouch, which Esc
## used to miss, and including while a text field
## inside the dialog holds focus. Run:
##   Godot --headless --path . \
##     res://tests/dialog_close_test.tscn

var _failures: Array[String] = []
var _checks := 0


func _check(name: String, ok: bool,
		detail: String = "") -> void:
	_checks += 1
	if ok:
		print("ok - ", name)
	else:
		_failures.append(name + " " + detail)
		print("FAIL - ", name, " ", detail)


func _find_button(root: Node, button_name: String) -> Button:
	for child: Node in root.get_children():
		if child is Button and child.name == button_name:
			return child as Button
		var found := _find_button(child, button_name)
		if found != null:
			return found
	return null


func _press_escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _ready() -> void:
	var main_scene := load("res://main.tscn") as PackedScene
	var main: Node = main_scene.instantiate()
	add_child(main)
	for i in range(6):
		await get_tree().process_frame
	var hud: BioForgeHud = main.get_node("HUD")

	# Every dialog, with the opener main itself uses.
	# Base shows a minimal office view; options takes
	# main's settings, as _open_options passes them.
	var dialogs: Array = [
		["base", hud.base_panel, func() -> void:
			hud.base_panel.show_view({
				"title": "Storage Pod", "subtitle": "",
				"sections": [], "actions": [],
				"footer": ""})],
		["codex", hud.codex_panel, func() -> void:
			hud.codex_panel.open()],
		["forge", hud.forge_panel, func() -> void:
			hud.forge_panel.open()],
		["tutorial", hud.tutorial_panel, func() -> void:
			hud.tutorial_panel.open_help()],
		["quest", hud.quest_panel, func() -> void:
			hud.quest_panel.open()],
		["co-op", hud.multiplayer_panel, func() -> void:
			hud.multiplayer_panel.open()],
		["options", main._options_panel, func() -> void:
			main._options_panel.open(main._settings)],
		["live", main._live_panel, func() -> void:
			main._live_panel.open()],
		["playtest", main._playtest_panel, func() -> void:
			main._playtest_panel.open()],
	]

	# --- Close X: present, labelled, and it closes ---
	for row: Array in dialogs:
		var label := String(row[0])
		var panel: Control = row[1]
		var opener: Callable = row[2]
		opener.call()
		await get_tree().process_frame
		_check(label + " opens", panel.visible)
		var button := _find_button(panel, "CloseButton")
		_check(label + " has a close X", button != null)
		if button != null:
			_check(label + " X says Close (Esc)",
				button.tooltip_text == "Close (Esc)",
				button.tooltip_text)
			_check(label + " X is thumb-sized",
				button.custom_minimum_size.x >= 44.0
					and button.custom_minimum_size.y >= 44.0,
				str(button.custom_minimum_size))
			button.pressed.emit()
			await get_tree().process_frame
		_check(label + " X closes it", not panel.visible)

	# Pouch: its X lives in the HUD, outside the scroll.
	hud.toggle_pouch()
	await get_tree().process_frame
	_check("pouch opens", hud.pouch_open())
	var pouch_close := _find_button(hud, "PouchCloseButton")
	_check("pouch has a close X", pouch_close != null)
	if pouch_close != null:
		pouch_close.pressed.emit()
		await get_tree().process_frame
	_check("pouch X closes it", not hud.pouch_open())

	# --- Esc: every dialog, one at a time ---
	for row: Array in dialogs:
		var label := String(row[0])
		var panel: Control = row[1]
		var opener: Callable = row[2]
		opener.call()
		await get_tree().process_frame
		await _press_escape()
		_check("Esc closes " + label, not panel.visible)
	hud.toggle_pouch()
	await get_tree().process_frame
	await _press_escape()
	_check("Esc closes pouch", not hud.pouch_open())

	# --- Esc while typing: co-op chat focus must not
	# swallow the close (the original co-op trap). ---
	hud.multiplayer_panel.open()
	await get_tree().process_frame
	hud.multiplayer_panel._chat_field.grab_focus()
	await get_tree().process_frame
	await _press_escape()
	_check("Esc closes co-op while chat field focused",
		not hud.multiplayer_panel.visible)

	# --- Stacked dialogs: one Esc, one dialog, topmost
	# first (options over quest), then the next. ---
	hud.quest_panel.open()
	main._options_panel.open(main._settings)
	await get_tree().process_frame
	await _press_escape()
	_check("Esc closes topmost (options) first",
		not main._options_panel.visible
			and hud.quest_panel.visible)
	await _press_escape()
	_check("second Esc closes quest",
		not hud.quest_panel.visible)

	# Esc with nothing open is harmless (mouse release
	# and carry-cancel keep their own doors).
	await _press_escape()
	_check("Esc with no dialog open does nothing",
		not main._any_dialog_open())

	print("dialog_close_test: ", _checks - _failures.size(),
		"/", _checks, " checks passed")
	if _failures.is_empty():
		print("DIALOG CLOSE ALL PASS")
		get_tree().quit(0)
		return
	for failure: String in _failures:
		printerr("FAIL - ", failure)
	get_tree().quit(1)
