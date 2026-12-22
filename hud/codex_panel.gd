class_name BioForgeCodexPanel
extends PanelContainer
## The Codex screen — parity audit fix (2026-12-20).
##
## The scanner has logged discoveries into
## BioForgeTools.codex since slice 8 batch 3 and told the
## player "Added to Codex [C]" — but no C key and no
## codex screen ever landed, so the promise was a dead
## door. Web shape (CodexModal.tsx, C key in
## useGameInput.ts): discovered life listed by name with
## its scan count. This panel renders exactly what the
## scanner recorded — species names/kinds/biomes from
## BioForgeSpeciesData (the dealing tables), counts from
## the codex dict main hands in. Undiscovered species
## stay unnamed: the codex is earned by scanning, never
## a census dump. Field-note lore prose is the quests
## seam and is not faked here.
##
## Touch parity: opened by the CODEX [C] HUD button or
## the C key; every control is a real Button/LineEdit.

signal closed

var _codex: Dictionary = {}
var _search := ""

var _summary_label: Label
var _list_box: VBoxContainer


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
	if not _codex.is_empty():
		_render()


## Main hands the live scanner record in on open and
## after every scan while the screen stands.
func refresh(codex: Dictionary) -> void:
	_codex = codex.duplicate()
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


func is_open() -> bool:
	return visible


func _render() -> void:
	if _list_box == null:
		return # refresh/open before _ready; _ready renders
	for child: Node in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()
	var rows: Array[Dictionary] = []
	var flora_found := 0
	var fauna_found := 0
	for key: String in _codex.keys():
		var count := int(_codex[key])
		if count <= 0:
			continue
		var flora := BioForgeSpeciesData.flora_def(key)
		var fauna := BioForgeSpeciesData.fauna_def(key)
		var row := {"id": key, "count": count}
		if not flora.is_empty():
			flora_found += 1
			row["name"] = String(flora["name"])
			row["kind"] = String(flora["kind"])
			row["detail"] = _biome_words(flora)
			row["face"] = "leaf"
			row["accent"] = Color(0.45, 0.95, 0.55)
		elif not fauna.is_empty():
			fauna_found += 1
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
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["name"]) < String(b["name"]))
	_summary_label.text = "Discovered %d plants & fungi of %d · %d creatures of %d. Scan life with the Bio-Scanner [2] to fill these pages." % [
		flora_found, BioForgeSpeciesData.flora_defs().size(),
		fauna_found, BioForgeSpeciesData.fauna_defs().size()]
	var shown := 0
	for row: Dictionary in rows:
		if not _search.is_empty() and not String(
				row["name"]).to_lower().contains(_search) \
				and not String(row["kind"]).contains(_search):
			continue
		shown += 1
		_list_box.add_child(_row_label(row))
	if shown == 0:
		var empty := Label.new()
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.add_theme_font_size_override("font_size", 17)
		if rows.is_empty():
			empty.text = "Nothing scanned yet. Graft the Scanner Module at the Bio-Forge [B], pick the Bio-Scanner [2], and scan a plant or creature — its page lands here."
		else:
			empty.text = "No discovery matches that search."
		_list_box.add_child(empty)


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
	var scans := int(row["count"])
	# Hand names (Adam 2026-12-21): real name on top,
	# Jonah's first grey name kept small underneath.
	var first_name := String(BioForgeHandNames
		.row_of(String(row["id"])).get("seen", ""))
	label.text = "%s · %s · %s · scanned %d×" % [
		String(row["name"]), String(row["kind"]),
		String(row["detail"]), scans]
	if not first_name.is_empty():
		label.text += "\nfirst called: " + first_name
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
