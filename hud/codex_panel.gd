class_name BioForgeCodexPanel
extends PanelContainer
## The Codex screen — parity audit fix (2026-12-20),
## knowing states added after the immersion landing
## (2026-12-22).
##
## Entries carry the hand-name knowing state Jonah has
## actually earned, never more:
##   scanned — the scanner named it: real name on top,
##     the scanned identity line under it, and Jonah's
##     first grey name kept small underneath ("first
##     called: …").
##   used — known by hand, not yet scanned: the grey
##     first name is the entry title and the used line
##     (what it does in the hand) is all the page knows.
##     No real name, no category, no biome census leaks
##     in before the scanner earns them.
## Seen-only life has no page yet — an impression is
## not a record. Undiscovered species stay unnamed: the
## codex is earned by handling and scanning, never a
## census dump. Field-note lore prose is not faked here.
##
## State filter toggles (All / Scanned / By hand) sit
## under the summary; search matches the name Jonah
## knows, the first name, and the earned line.
##
## Touch parity: opened by the CODEX [C] HUD button or
## the C key, toggled shut by the same button/key, and
## closed by the top-right Close [C] X or Esc (dialog
## close law, main.gd). Every control is a real
## Button/LineEdit with a thumb-sized target.

signal closed

const STATE_ALL := "all"
const STATE_SCANNED := "scanned"
const STATE_USED := "used"

var _codex: Dictionary = {}
var _used: Dictionary = {}
var _search := ""
var _state_filter := STATE_ALL

var _summary_label: Label
var _list_box: VBoxContainer
var _filter_buttons: Dictionary = {}


func _ready() -> void:
	anchor_left = 0.14
	anchor_right = 0.86
	anchor_top = 0.08
	anchor_bottom = 0.92
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.11, 0.94)
	style.border_color = Color(0.20, 0.75, 0.85, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16.0)
	add_theme_stylebox_override("panel", style)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	add_child(root_box)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	root_box.add_child(title_row)
	var title := Label.new()
	title.text = "Codex"
	title.add_theme_font_size_override("font_size", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Close (Esc)"
	close_button.text = "Close [C]"
	close_button.icon = BioForgeHudIcons.icon(
		"close", Color(0.90, 0.60, 0.60))
	close_button.expand_icon = true
	close_button.custom_minimum_size = Vector2(130, 44)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	_summary_label = Label.new()
	_summary_label.add_theme_font_size_override(
		"font_size", 16)
	_summary_label.autowrap_mode = \
		TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_summary_label)
	# Knowing-state filter toggles: one press shows only
	# that state of knowing; All is the whole book.
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	root_box.add_child(filter_row)
	var group := ButtonGroup.new()
	for spec: Array in [
			[STATE_ALL, "All"],
			[STATE_SCANNED, "Scanned"],
			[STATE_USED, "By hand"]]:
		var state_id := String(spec[0])
		var button := Button.new()
		button.name = "CodexFilter_" + state_id
		button.text = String(spec[1])
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = state_id == _state_filter
		button.custom_minimum_size = Vector2(110, 44)
		button.tooltip_text = \
			"Show entries in this knowing state"
		button.pressed.connect(
			func() -> void: set_state_filter(state_id))
		filter_row.add_child(button)
		_filter_buttons[state_id] = button
	var search_edit := LineEdit.new()
	search_edit.placeholder_text = "Search discoveries…"
	search_edit.custom_minimum_size = Vector2(0, 44)
	search_edit.text_changed.connect(
		func(text: String) -> void:
			_search = text.strip_edges().to_lower()
			_render())
	root_box.add_child(search_edit)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_list_box)
	visible = false
	if not _codex.is_empty() or not _used.is_empty():
		_render()


## Main hands the live records in on open, after every
## scan, and after a harvest teaches the hand — codex
## scan counts plus the used-by-hand set. Both ride
## optional save fields; no format bump.
func refresh(codex: Dictionary,
		used: Dictionary = {}) -> void:
	_codex = codex.duplicate()
	_used = used.duplicate()
	if visible:
		_render()


func open() -> void:
	visible = true
	_render()


func close() -> void:
	# Idempotent: a stray second close never re-emits
	# `closed` into main's unlock/recapture handlers.
	if not visible:
		return
	visible = false
	closed.emit()


## Same door both ways: the C key / CODEX button that
## opened the book toggles it shut (dialog law).
func toggle() -> void:
	if visible:
		close()
	else:
		open()


func is_open() -> bool:
	return visible


## Knowing-state filter; unknown states fall back to
## the whole book rather than an empty page.
func set_state_filter(state_id: String) -> void:
	if state_id not in [STATE_ALL, STATE_SCANNED,
			STATE_USED]:
		state_id = STATE_ALL
	_state_filter = state_id
	for key: String in _filter_buttons.keys():
		var button: Button = _filter_buttons[key]
		button.button_pressed = key == state_id
	_render()


func state_filter() -> String:
	return _state_filter


## Every entry Jonah has earned a page for, scanned
## pages first, alphabetical inside each state. Row:
## {id, state, name, kind, detail, line, first_name,
## count, face, accent}. A used row's name is the grey
## first name — the real name is not in the row at all,
## so no render path can leak it early.
func entries() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for key: String in _codex.keys():
		var count := int(_codex[key])
		if count <= 0:
			continue
		rows.append(_scanned_row(key, count))
	for key: String in _used.keys():
		if not bool(_used[key]):
			continue
		if int(_codex.get(key, 0)) > 0:
			continue # scanned page already carries it
		var row := _used_row(key)
		if not row.is_empty():
			rows.append(row)
	rows.sort_custom(func(a: Dictionary,
			b: Dictionary) -> bool:
		var rank_a := 0 if String(a["state"]) \
			== STATE_SCANNED else 1
		var rank_b := 0 if String(b["state"]) \
			== STATE_SCANNED else 1
		if rank_a != rank_b:
			return rank_a < rank_b
		return String(a["name"]).to_lower() \
			< String(b["name"]).to_lower())
	return rows


func _scanned_row(key: String, count: int) -> Dictionary:
	var hand := BioForgeHandNames.row_of(key)
	var first_name := ""
	var line := ""
	if not hand.is_empty():
		first_name = String(hand["seen"]) + " " \
			+ String(hand["place"])
		line = String(hand["scanned"])
	var flora := BioForgeSpeciesData.flora_def(key)
	var fauna := BioForgeSpeciesData.fauna_def(key)
	var row := {
		"id": key, "state": STATE_SCANNED,
		"count": count, "first_name": first_name,
		"line": line,
	}
	if not flora.is_empty():
		row["name"] = String(flora["name"])
		row["kind"] = String(flora["kind"])
		row["detail"] = _biome_words(flora)
		row["face"] = "leaf"
		row["accent"] = Color(0.45, 0.95, 0.55)
	elif not fauna.is_empty():
		row["name"] = String(fauna["name"])
		row["kind"] = "creature"
		row["detail"] = _biome_words(fauna)
		row["face"] = "scan"
		row["accent"] = Color(0.40, 0.85, 1.0)
	else:
		# Structures scan too (web logs the type key);
		# name them plainly rather than dropping them.
		row["name"] = key.replace("_", " ").capitalize()
		row["kind"] = "structure"
		row["detail"] = "grown or standing work"
		row["face"] = "box"
		row["accent"] = Color(0.85, 0.75, 0.45)
	return row


func _used_row(key: String) -> Dictionary:
	var hand := BioForgeHandNames.row_of(key)
	if hand.is_empty():
		return {} # no hand name, no page to keep yet
	var flora := BioForgeSpeciesData.flora_def(key)
	return {
		"id": key, "state": STATE_USED, "count": 0,
		"name": String(hand["seen"]) + " "
			+ String(hand["place"]),
		"kind": "known by hand",
		"detail": "",
		"line": String(hand["used"]),
		"first_name": "",
		"face": "leaf" if not flora.is_empty() else "scan",
		"accent": Color(0.72, 0.74, 0.72),
	}


func _render() -> void:
	if _list_box == null:
		return # refresh/open before _ready; _ready renders
	for child: Node in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()
	var rows := entries()
	var flora_found := 0
	var fauna_found := 0
	var by_hand := 0
	for row: Dictionary in rows:
		if String(row["state"]) == STATE_USED:
			by_hand += 1
		elif not BioForgeSpeciesData.flora_def(
				String(row["id"])).is_empty():
			flora_found += 1
		elif not BioForgeSpeciesData.fauna_def(
				String(row["id"])).is_empty():
			fauna_found += 1
	_summary_label.text = "Scanned %d plants & fungi of %d · %d creatures of %d · %d known by hand, not yet scanned. Handle life to learn it by hand; scan it with the Bio-Scanner [2] to learn its name." % [
		flora_found, BioForgeSpeciesData.flora_defs().size(),
		fauna_found, BioForgeSpeciesData.fauna_defs().size(),
		by_hand]
	var shown := 0
	for row: Dictionary in rows:
		if _state_filter != STATE_ALL \
				and String(row["state"]) != _state_filter:
			continue
		if not _search.is_empty() \
				and not _row_matches(row, _search):
			continue
		shown += 1
		_list_box.add_child(_row_label(row))
	if shown == 0:
		var empty := Label.new()
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 17)
		if rows.is_empty():
			empty.text = "Nothing known yet. Harvest a plant and the hand learns it here under Jonah's first name for it; graft the Scanner Module at the Bio-Forge [B] and scan life with the Bio-Scanner [2] to learn its real name."
		elif not _search.is_empty():
			empty.text = "No entry matches that search."
		elif _state_filter == STATE_USED:
			empty.text = "Nothing known by hand yet — harvest something and its grey first name lands here."
		else:
			empty.text = "Nothing scanned yet — the Bio-Scanner [2] names what the hand already knows."
		_list_box.add_child(empty)


func _row_matches(row: Dictionary, needle: String) -> bool:
	var haystack := " ".join([
		String(row["name"]), String(row["kind"]),
		String(row["detail"]), String(row["line"]),
		String(row["first_name"]),
		"scanned" if String(row["state"]) == STATE_SCANNED
			else "by hand used",
	]).to_lower()
	return haystack.contains(needle)


func _row_label(row: Dictionary) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var face := TextureRect.new()
	face.texture = BioForgeHudIcons.icon(
		String(row["face"]), row["accent"])
	face.custom_minimum_size = Vector2(26, 26)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(face)
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if String(row["state"]) == STATE_SCANNED:
		label.text = "%s · %s · %s · scanned %d×" % [
			String(row["name"]), String(row["kind"]),
			String(row["detail"]), int(row["count"])]
		if not String(row["line"]).is_empty():
			label.text += "\n" + String(row["line"])
		if not String(row["first_name"]).is_empty():
			label.text += "\nfirst called: " \
				+ String(row["first_name"])
	else:
		# By hand: grey first name is the title, the
		# used line is the whole page. Nothing else
		# has been earned yet.
		label.text = String(row["name"]) \
			+ " · known by hand"
		if not String(row["line"]).is_empty():
			label.text += "\n" + String(row["line"])
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override(
		"font_color", row["accent"])
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(label)
	return box


func _biome_words(def: Dictionary) -> String:
	var biomes: Array = def.get("biomes", [])
	if biomes.is_empty() or biomes.has("*"):
		return "grows anywhere"
	var words: Array[String] = []
	for biome: Variant in biomes:
		words.append(String(biome))
	return ", ".join(words)
