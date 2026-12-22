class_name BioForgePlaytestPanel
extends PanelContainer
## The PLAYTEST KIT — parity landing, port of web
## PlaytestKitPanel + usePlaytestKit + useDebugKit +
## kitLock (Adam, 2026-10-17/18). Backquote opens it;
## Esc or the Close button shuts it.
##
## Debug arranges situations for testing; it is NOT a
## cheat console — no god mode, no stat editing beyond
## web's heal-full, no quest/save manipulation. Every
## control reaches a REAL seam through main: items
## through the pouch collect path, spawns through the
## world's own fauna path (wild as any natural deal),
## time through the sky clock, travel through the
## player's teleport. The pouch swap never enters a
## save (main writes the stash, web law).
##
## THE LOCK is web's courtesy screen: fingerprint only,
## the code appears nowhere. The System tab's broadcast
## composer posts to the feed Worker's publish door,
## which checks the typed code against its own secret;
## the code is never stored.
##
## Accordion/plain-word/glass, big obvious buttons,
## search over the item + species registries with web's
## ranking (live_surfaces.gd).

signal closed
signal kit_swap_requested
signal give_requested(item_id: String, count: int)
signal spawn_requested(species_id: String)
signal phase_requested(phase: float)
signal shower_requested
signal heal_requested
signal travel_home_requested
signal travel_zone_requested(coords: Vector2i)
signal status_note(text: String)

var _unlocked := false
var _session_code := ""
var _remember_path := BioForgeLiveSurfaces.KIT_REMEMBER_PATH
var _kit_swapped := false
var _lock_box: VBoxContainer
var _main_box: VBoxContainer
var _code_edit: LineEdit
var _remember_check: CheckBox
var _unlock_error: Label
var _swap_button: Button
var _item_rows: Array = []
var _species_rows: Array = []
var _item_list: VBoxContainer
var _species_list: VBoxContainer
var _selected_item := ""
var _give_count := 1
var _count_edit: LineEdit
var _add_button: Button
var _zone_x_edit: LineEdit
var _zone_y_edit: LineEdit
var _draft_title: LineEdit
var _draft_body: TextEdit
var _draft_priority := "panel"
var _priority_buttons: Dictionary = {}
var _publish_code_edit: LineEdit
var _publish_status: Label
var _sending := false
var _bodies: Dictionary = {}


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 1.0
	offset_left = -430.0
	offset_right = -16.0
	offset_top = 16.0
	offset_bottom = -16.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.06, 0.97)
	style.border_color = Color(0.30, 0.85, 0.50, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(14.0)
	add_theme_stylebox_override("panel", style)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	add_child(root_box)
	var title_row := HBoxContainer.new()
	root_box.add_child(title_row)
	var title := Label.new()
	title.text = "PLAYTEST KIT"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Close (Esc)"
	close_button.text = "Close [`]"
	close_button.icon = BioForgeHudIcons.icon(
		"close", Color(0.95, 0.65, 0.65))
	close_button.expand_icon = true
	close_button.custom_minimum_size = Vector2(110, 44)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	_build_lock(root_box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)
	_main_box = VBoxContainer.new()
	_main_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_main_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_main_box)
	_build_kit_sections(_main_box)
	_build_system_section(_main_box)
	_unlocked = BioForgeLiveSurfaces.load_kit_remembered(
		_remember_path)
	_refresh_lock_face()
	visible = false


func open() -> void:
	visible = true
	_refresh_lock_face()


func close() -> void:
	# Idempotent: a stray second close never re-emits
	# `closed` into main's unlock/recapture handlers.
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func is_unlocked() -> bool:
	return _unlocked


## Test seam: remember-flag path injectable.
func set_remember_path(path: String) -> void:
	_remember_path = path
	_unlocked = BioForgeLiveSurfaces.load_kit_remembered(path)
	_refresh_lock_face()


## Main reports the swap state so the button tells truth.
func set_kit_swapped(swapped: bool) -> void:
	_kit_swapped = swapped
	if _swap_button != null:
		_swap_button.text = "Restore real pouch" if swapped \
			else "Swap in full debug kit"


# --- The locked face (web courtesy screen) ---

func _build_lock(root_box: VBoxContainer) -> void:
	_lock_box = VBoxContainer.new()
	_lock_box.add_theme_constant_override("separation", 8)
	root_box.add_child(_lock_box)
	_lock_box.add_child(_label(
		"This kit is locked. Type the dev code to open it."))
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Dev code"
	_code_edit.secret = true
	_code_edit.custom_minimum_size = Vector2(0, 48)
	_code_edit.text_submitted.connect(
		func(_text: String) -> void: try_unlock())
	_lock_box.add_child(_code_edit)
	_unlock_error = _label("That code doesn't open it.")
	_unlock_error.add_theme_color_override(
		"font_color", Color(0.98, 0.60, 0.65))
	_unlock_error.visible = false
	_lock_box.add_child(_unlock_error)
	_remember_check = CheckBox.new()
	_remember_check.text = "Remember this device (skips " \
		+ "the prompt here; the publish code is still " \
		+ "typed per send)"
	_remember_check.autowrap_mode = \
		TextServer.AUTOWRAP_WORD_SMART
	_lock_box.add_child(_remember_check)
	var unlock_button := Button.new()
	unlock_button.text = "Unlock"
	unlock_button.custom_minimum_size = Vector2(0, 52)
	unlock_button.add_theme_font_size_override("font_size", 18)
	BioForgeHudStyle.dress(unlock_button, Color(0.30, 0.85, 0.50))
	unlock_button.pressed.connect(try_unlock)
	_lock_box.add_child(unlock_button)


func try_unlock() -> bool:
	if BioForgeLiveSurfaces.kit_unlocks(_code_edit.text):
		_unlocked = true
		_session_code = _code_edit.text
		_code_edit.text = ""
		_unlock_error.visible = false
		BioForgeLiveSurfaces.save_kit_remembered(
			_remember_check.button_pressed, _remember_path)
		_refresh_lock_face()
		return true
	_unlock_error.visible = true
	return false


func lock_kit() -> void:
	_unlocked = false
	_session_code = ""
	_refresh_lock_face()


func _refresh_lock_face() -> void:
	if _lock_box == null:
		return
	_lock_box.visible = not _unlocked
	_main_box.visible = _unlocked
	if _remember_check != null:
		_remember_check.button_pressed = \
			BioForgeLiveSurfaces.load_kit_remembered(
				_remember_path)


# --- Kit sections (accordion) ---

func _section(
		parent: VBoxContainer, id: String,
		title: String) -> VBoxContainer:
	var header := Button.new()
	header.text = "▸ " + title
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.custom_minimum_size = Vector2(0, 46)
	header.add_theme_font_size_override("font_size", 17)
	BioForgeHudStyle.dress(header, Color(0.30, 0.80, 0.50))
	parent.add_child(header)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body.visible = false
	parent.add_child(body)
	_bodies[id] = {"header": header, "body": body,
		"title": title}
	header.pressed.connect(func() -> void:
		_toggle_section(id))
	return body


func _toggle_section(id: String) -> void:
	for section_id: String in _bodies:
		var entry: Dictionary = _bodies[section_id]
		var show_body: bool = section_id == id \
			and not (entry["body"] as Control).visible
		(entry["body"] as Control).visible = show_body
		(entry["header"] as Button).text = \
			("▾ " if show_body else "▸ ") + String(entry["title"])


## Driven-test door: open one accordion section.
func show_section(id: String) -> void:
	if _bodies.has(id) \
			and not (_bodies[id]["body"] as Control).visible:
		_toggle_section(id)


func section_open(id: String) -> bool:
	return _bodies.has(id) \
		and (_bodies[id]["body"] as Control).visible


func _build_kit_sections(parent: VBoxContainer) -> void:
	# Debug kit swap (web: first, muscle memory).
	var swap_body := _section(parent, "swap", "DEBUG KIT")
	_swap_button = Button.new()
	_swap_button.text = "Swap in full debug kit"
	_swap_button.custom_minimum_size = Vector2(0, 52)
	_swap_button.add_theme_font_size_override("font_size", 18)
	BioForgeHudStyle.dress(_swap_button, Color(0.95, 0.70, 0.25))
	_swap_button.pressed.connect(func() -> void:
		kit_swap_requested.emit())
	swap_body.add_child(_swap_button)
	swap_body.add_child(_label(
		"Saves record the real pouch, never the kit."))
	# Give: search the item registry (web Give section).
	var give_body := _section(parent, "give", "GIVE — items")
	for item_id: String in BioForgeItemData.table():
		_item_rows.append({"id": item_id,
			"name": String(BioForgeItemData.def_of(
				item_id)["name"])})
	var item_search := LineEdit.new()
	item_search.placeholder_text = "Search items — name or id…"
	item_search.custom_minimum_size = Vector2(0, 46)
	item_search.text_changed.connect(func(text: String) -> void:
		_render_rows(_item_list, _item_rows, text, true))
	give_body.add_child(item_search)
	_item_list = VBoxContainer.new()
	give_body.add_child(_item_list)
	var count_row := HBoxContainer.new()
	count_row.add_theme_constant_override("separation", 6)
	give_body.add_child(count_row)
	for n: int in [1, 10, 50]:
		var button := Button.new()
		button.text = "×" + str(n)
		button.custom_minimum_size = Vector2(56, 44)
		var captured := n
		button.pressed.connect(func() -> void:
			_set_give_count(captured))
		count_row.add_child(button)
	_count_edit = LineEdit.new()
	_count_edit.text = "1"
	_count_edit.custom_minimum_size = Vector2(64, 44)
	_count_edit.text_changed.connect(func(text: String) -> void:
		_give_count = clampi(int(text), 1, 999))
	count_row.add_child(_count_edit)
	_add_button = Button.new()
	_add_button.text = "Add to pouch"
	_add_button.disabled = true
	_add_button.custom_minimum_size = Vector2(0, 48)
	_add_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	BioForgeHudStyle.dress(_add_button, Color(0.30, 0.85, 0.50))
	_add_button.pressed.connect(func() -> void:
		if not _selected_item.is_empty():
			give_requested.emit(_selected_item, _give_count))
	count_row.add_child(_add_button)
	_render_rows(_item_list, _item_rows, "", true)
	# Spawn: search species, one tap = one wild individual.
	var spawn_body := _section(parent, "spawn",
		"SPAWN — creatures")
	for def: Dictionary in BioForgeSpeciesData.fauna_defs():
		_species_rows.append({"id": String(def["id"]),
			"name": String(def["name"])})
	var species_search := LineEdit.new()
	species_search.placeholder_text = \
		"Search species — name or id…"
	species_search.custom_minimum_size = Vector2(0, 46)
	species_search.text_changed.connect(
		func(text: String) -> void:
			_render_rows(_species_list, _species_rows,
				text, false))
	spawn_body.add_child(species_search)
	_species_list = VBoxContainer.new()
	spawn_body.add_child(_species_list)
	spawn_body.add_child(_label(
		"One tap: one wild individual, 5 m ahead of you."))
	_render_rows(_species_list, _species_rows, "", false)
	# World: time + shower (web World section).
	var world_body := _section(parent, "world",
		"WORLD — time & sky")
	var phase_row := HBoxContainer.new()
	phase_row.add_theme_constant_override("separation", 6)
	world_body.add_child(phase_row)
	for row: Array in [["Day", 0.5], ["Dawn", 0.25],
			["Dusk", 0.75], ["Night", 0.0]]:
		var button := Button.new()
		button.text = String(row[0])
		button.custom_minimum_size = Vector2(0, 48)
		button.size_flags_horizontal = \
			Control.SIZE_EXPAND_FILL
		var phase := float(row[1])
		button.pressed.connect(func() -> void:
			phase_requested.emit(phase))
		phase_row.add_child(button)
	var shower := Button.new()
	shower.text = "Call shower tonight"
	shower.custom_minimum_size = Vector2(0, 48)
	BioForgeHudStyle.dress(shower, Color(0.55, 0.60, 0.98))
	shower.pressed.connect(func() -> void:
		shower_requested.emit())
	world_body.add_child(shower)
	world_body.add_child(_label(
		"Nightfall for the shower watch — the seeded " \
		+ "shower itself is web sky-calendar law; its " \
		+ "Godot sky visual is a named seam, not faked."))
	# Travel: home + zone coords (safe, bounded).
	var travel_body := _section(parent, "travel",
		"TRAVEL — go and look")
	var home := Button.new()
	home.text = "Go home (refuge meadow)"
	home.custom_minimum_size = Vector2(0, 48)
	BioForgeHudStyle.dress(home, Color(0.35, 0.75, 0.90))
	home.pressed.connect(func() -> void:
		travel_home_requested.emit())
	travel_body.add_child(home)
	var zone_row := HBoxContainer.new()
	zone_row.add_theme_constant_override("separation", 6)
	travel_body.add_child(zone_row)
	_zone_x_edit = LineEdit.new()
	_zone_x_edit.placeholder_text = "Zone X"
	_zone_x_edit.custom_minimum_size = Vector2(80, 46)
	zone_row.add_child(_zone_x_edit)
	_zone_y_edit = LineEdit.new()
	_zone_y_edit.placeholder_text = "Zone Y"
	_zone_y_edit.custom_minimum_size = Vector2(80, 46)
	zone_row.add_child(_zone_y_edit)
	var go := Button.new()
	go.text = "Go to zone"
	go.custom_minimum_size = Vector2(0, 48)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	BioForgeHudStyle.dress(go, Color(0.35, 0.75, 0.90))
	go.pressed.connect(func() -> void:
		travel_zone_requested.emit(Vector2i(
			clampi(int(_zone_x_edit.text), -50, 50),
			clampi(int(_zone_y_edit.text), -50, 50))))
	zone_row.add_child(go)
	travel_body.add_child(_label(
		"Display coords, as the zone label reads them. " \
		+ "Bounded to ±50 — a look, not a leap off the map."))
	# Vitals (web: heal full, nothing else touched).
	var vitals_body := _section(parent, "vitals", "VITALS")
	var heal := Button.new()
	heal.text = "Heal full + stamina full"
	heal.custom_minimum_size = Vector2(0, 52)
	heal.add_theme_font_size_override("font_size", 18)
	BioForgeHudStyle.dress(heal, Color(0.95, 0.45, 0.55))
	heal.pressed.connect(func() -> void:
		heal_requested.emit())
	vitals_body.add_child(heal)
	vitals_body.add_child(_label(
		"Through the normal player-state writers. " \
		+ "Nothing else is touched."))


func _set_give_count(n: int) -> void:
	_give_count = clampi(n, 1, 999)
	_count_edit.text = str(_give_count)


## Search rows (web RowButton list, limit 8). Give rows
## select; spawn rows fire on tap.
func _render_rows(
		list: VBoxContainer, rows: Array,
		query: String, is_give: bool) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var found := BioForgeLiveSurfaces.filter_search_rows(
		rows, query)
	if found.is_empty():
		list.add_child(_label("Nothing by that name."))
	for row: Dictionary in found:
		var button := Button.new()
		button.text = String(row["name"]) \
			+ "   ·   " + String(row["id"])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0, 42)
		button.clip_text = true
		var row_id := String(row["id"])
		if is_give:
			button.toggle_mode = true
			button.button_pressed = row_id == _selected_item
			button.pressed.connect(func() -> void:
				_selected_item = row_id
				_add_button.disabled = false
				_add_button.text = "Add " + row_id)
		else:
			button.pressed.connect(func() -> void:
				spawn_requested.emit(row_id))
		list.add_child(button)


## Driven-test doors into the give flow.
func select_item(item_id: String) -> void:
	_selected_item = item_id
	_add_button.disabled = item_id.is_empty()


func press_add() -> void:
	if not _selected_item.is_empty():
		give_requested.emit(_selected_item, _give_count)


# --- System tab (web broadcast composer + kit access) ---

func _build_system_section(parent: VBoxContainer) -> void:
	var body := _section(parent, "system",
		"SYSTEM — broadcast to players")
	_draft_title = LineEdit.new()
	_draft_title.placeholder_text = "Title"
	_draft_title.max_length = 120
	_draft_title.custom_minimum_size = Vector2(0, 46)
	body.add_child(_draft_title)
	_draft_body = TextEdit.new()
	_draft_body.placeholder_text = \
		"The word itself — player voice, no spoilers."
	_draft_body.custom_minimum_size = Vector2(0, 110)
	_draft_body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	body.add_child(_draft_body)
	for row: Array in [
			["panel", "Panel — waits in the news"],
			["notice", "Notice — also toasts once"]]:
		var button := Button.new()
		button.text = String(row[1])
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(0, 44)
		var captured := String(row[0])
		button.pressed.connect(func() -> void:
			_set_priority(captured))
		body.add_child(button)
		_priority_buttons[captured] = button
	_publish_code_edit = LineEdit.new()
	_publish_code_edit.placeholder_text = "Publish code"
	_publish_code_edit.secret = true
	_publish_code_edit.custom_minimum_size = Vector2(0, 46)
	body.add_child(_publish_code_edit)
	var send := Button.new()
	send.text = "Send to every player"
	send.custom_minimum_size = Vector2(0, 52)
	send.add_theme_font_size_override("font_size", 18)
	BioForgeHudStyle.dress(send, Color(0.35, 0.70, 0.95))
	send.pressed.connect(_send_broadcast)
	body.add_child(send)
	_publish_status = _label("")
	body.add_child(_publish_status)
	body.add_child(_label(
		"The lock is a courtesy screen for shared " \
		+ "machines. The publishing door is the feed's " \
		+ "own — its code lives in the Worker's " \
		+ "settings, never in the game."))
	var lock_button := Button.new()
	lock_button.text = "Lock the kit"
	lock_button.custom_minimum_size = Vector2(0, 48)
	lock_button.pressed.connect(lock_kit)
	body.add_child(lock_button)
	_set_priority("panel")


func _set_priority(priority: String) -> void:
	_draft_priority = priority
	for priority_id: String in _priority_buttons:
		(_priority_buttons[priority_id] as Button).button_pressed = \
			priority_id == priority


## The envelope as it would travel (driven test reads
## this; nothing is sent by constructing it).
func composed_publish_body(code: String) -> Dictionary:
	return BioForgeLiveSurfaces.publish_body(
		code, _draft_title.text, _draft_body.text,
		_draft_priority)


func _send_broadcast() -> void:
	if _sending:
		return
	if _draft_title.text.strip_edges().is_empty() \
			or _draft_body.text.strip_edges().is_empty():
		_publish_status.text = \
			"A broadcast needs a title and a body."
		return
	var code := _publish_code_edit.text.strip_edges()
	if code.is_empty():
		code = _session_code
	if code.is_empty():
		_publish_status.text = "Type the publish code — " \
			+ "the feed checks it on its side."
		return
	_sending = true
	_publish_status.text = "Sending…"
	var http := HTTPRequest.new()
	http.timeout = 6.0
	add_child(http)
	http.request_completed.connect(
		func(result: int, response_code: int,
				_h: PackedStringArray,
				data: PackedByteArray) -> void:
			_sending = false
			var doc: Variant = JSON.parse_string(
				data.get_string_from_utf8())
			if result == HTTPRequest.RESULT_SUCCESS \
					and response_code >= 200 \
					and response_code < 300 \
					and doc is Dictionary \
					and bool(doc.get("ok", false)):
				_publish_status.text = "Sent — the feed " \
					+ "carries it now (" \
					+ String(doc.get("id", "")) \
					+ "). Players meet it within a " \
					+ "minute or two."
				_draft_title.text = ""
				_draft_body.text = ""
			elif doc is Dictionary \
					and not String(doc.get("error", "")) \
						.is_empty():
				_publish_status.text = String(doc["error"])
			elif result != HTTPRequest.RESULT_SUCCESS:
				_publish_status.text = \
					"The feed could not be reached."
			else:
				_publish_status.text = "The feed answered " \
					+ str(response_code) + "."
			http.queue_free())
	http.request(
		BioForgeLiveSurfaces.SYSTEM_FEED_URL + "publish",
		PackedStringArray(["Content-Type: application/json"]),
		HTTPClient.METHOD_POST,
		JSON.stringify(composed_publish_body(code)))


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
