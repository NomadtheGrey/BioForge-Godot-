class_name BioForgeCodexPanel
extends PanelContainer
## The Codex screen — parity audit fix (2026-12-20),
## knowing states added after the immersion landing
## (2026-12-22).
##
## Entries carry the hand-name knowing state Jonah has
## actually earned, never more:
##   scanned — the scanner named it: real name on top,
##     the scanned identity line under it, Jonah's first
##     grey name kept small underneath ("first called:
##     …"), and a little amber-framed portrait beside
##     the entry — a kept memory of the thing scanned
##     (Adam, 2026-12-22). No scan count: scanning once
##     earns the name.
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
## knows, the first name, and the earned line. The
## census denominators (x of 199 / 194) live on the
## back page only (Adam, 2026-12-22): the front of
## the book shows what Jonah has earned, never how
## much homework remains.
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
const STATE_BACK := "back"

var _codex: Dictionary = {}
var _used: Dictionary = {}
var _search := ""
var _state_filter := STATE_ALL

## Species portraits (id -> Texture2D): a little
## screenshot of the thing scanned, seated beside its
## entry (Adam, 2026-12-22). Rendered on demand from
## the species' real body parts (flora/fauna builders)
## and cached for the session — no save change, works
## for old saves, always matches current dress. Scanned
## rows only — by-hand entries keep the grey icon, the
## portrait is part of what the scanner earns. Missing
## portrait (structure, render failure) falls back to
## the icon, never a hole.
var portraits: Dictionary = {}
var _portrait_queue: Array[String] = []
var _portrait_failed: Dictionary = {}
var _portrait_busy := false

const PORTRAIT_SIZE := 256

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
			[STATE_USED, "By hand"],
			[STATE_BACK, "Back page"]]:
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
## scanned set (presence only) plus the used-by-hand
## set. Both ride optional save fields; no format bump.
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
			STATE_USED, STATE_BACK]:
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
## face, accent}. Scan counts stay in the save data
## as presence only; the page never shows a count —
## scanning once earns the name (Adam, 2026-12-22).
## A used row's name is the grey
## first name — the real name is not in the row at all,
## so no render path can leak it early.
func entries() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for key: String in _codex.keys():
		var count := int(_codex[key])
		if count <= 0:
			continue
		rows.append(_scanned_row(key))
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


func _scanned_row(key: String) -> Dictionary:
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
		"first_name": first_name,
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
		"id": key, "state": STATE_USED,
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
	# Front of the book: earned counts only, no
	# denominators — how much remains is back-page
	# knowledge, not a homework meter (Adam,
	# 2026-12-22).
	_summary_label.text = "Scanned %d plants & fungi · %d creatures · %d known by hand, not yet scanned. Handle life to learn it by hand; scan it with the Bio-Scanner [2] to learn its name." % [
		flora_found, fauna_found, by_hand]
	if _state_filter == STATE_BACK:
		var back := Label.new()
		back.name = "CodexBackPage"
		back.autowrap_mode = \
			TextServer.AUTOWRAP_WORD_SMART
		back.add_theme_font_size_override("font_size", 17)
		back.text = "Back page — the census, for when Jonah wants it:\n\nScanned %d plants & fungi of %d.\nScanned %d creatures of %d.\n%d known by hand, not yet scanned.\n\nThe rest of the country is still unnamed. That is not a debt; it is just country Jonah has not met yet." % [
			flora_found,
			BioForgeSpeciesData.flora_defs().size(),
			fauna_found,
			BioForgeSpeciesData.fauna_defs().size(),
			by_hand]
		_list_box.add_child(back)
		return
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
		_queue_portrait(row)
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
	var portrait: Texture2D = portraits.get(
		String(row["id"]), null) as Texture2D
	if String(row["state"]) == STATE_SCANNED \
			and portrait != null:
		# Amber-kept frame: the portrait is a memory
		# the scanner earned, not decoration.
		var frame := PanelContainer.new()
		var frame_style := StyleBoxFlat.new()
		frame_style.bg_color = Color(0.10, 0.08, 0.04)
		frame_style.border_color = \
			Color(0.85, 0.62, 0.25, 0.9)
		frame_style.set_border_width_all(2)
		frame_style.set_corner_radius_all(6)
		frame_style.set_content_margin_all(2.0)
		frame.add_theme_stylebox_override(
			"panel", frame_style)
		var shot := TextureRect.new()
		shot.name = "CodexPortrait"
		shot.texture = portrait
		shot.custom_minimum_size = Vector2(84, 84)
		shot.expand_mode = \
			TextureRect.EXPAND_IGNORE_SIZE
		shot.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_COVERED
		shot.clip_contents = true
		# Encased, not just framed (Adam 2026-12-22):
		# the portrait sits UNDER polished amber — flow
		# bands, honey rim, tiny floaters, specular
		# crescent — baked once like Photoshop trickery
		# from the shelved loupe slider recipe ("Kept
		# memory" preset, numbers DRAFT). Amber
		# remembers: the scanner's memory, preserved.
		var stack := Control.new()
		stack.custom_minimum_size = Vector2(84, 84)
		shot.set_anchors_preset(Control.PRESET_FULL_RECT)
		stack.add_child(shot)
		var amber := TextureRect.new()
		amber.name = "CodexAmber"
		amber.texture = _amber_overlay()
		amber.set_anchors_preset(Control.PRESET_FULL_RECT)
		amber.expand_mode = \
			TextureRect.EXPAND_IGNORE_SIZE
		amber.stretch_mode = \
			TextureRect.STRETCH_SCALE
		amber.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(amber)
		frame.add_child(stack)
		box.add_child(frame)
	else:
		var face := TextureRect.new()
		face.texture = BioForgeHudIcons.icon(
			String(row["face"]), row["accent"])
		face.custom_minimum_size = Vector2(26, 26)
		face.expand_mode = \
			TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(face)
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if String(row["state"]) == STATE_SCANNED:
		label.text = "%s · %s · %s · scanned" % [
			String(row["name"]), String(row["kind"]),
			String(row["detail"])]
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


## Baked amber overlay, generated once and cached:
## clear centre, honey-deep rim, flow bands curving
## through the material, tiny floaters (specks, not
## literal bugs), specular crescent. Deterministic —
## the same amber every page, like one kept lens.
var _amber_texture: Texture2D = null


func _amber_overlay() -> Texture2D:
	if _amber_texture != null:
		return _amber_texture
	var side := 168
	var image := Image.create(side, side, false,
		Image.FORMAT_RGBA8)
	for y: int in range(side):
		for x: int in range(side):
			var uv := Vector2(float(x), float(y)) \
				/ float(side) * 2.0 - Vector2.ONE
			var dist := uv.length()
			# Depth 55 / edge 58: clear centre, honey rim.
			var alpha := clampf(
				(dist - 0.55) * 0.55, 0.0, 0.42)
			var color := Color(0.88, 0.55, 0.14, alpha)
			# Flow bands 46: resin currents.
			var flow := sin(uv.y * 6.0
				+ sin(uv.x * 3.0) * 1.6)
			if flow > 0.82:
				color = Color(0.98, 0.72, 0.25,
					alpha + 0.10)
			elif flow < -0.86:
				color = Color(0.66, 0.40, 0.08,
					alpha + 0.08)
			# Polish 68: specular crescent, upper left.
			var spec := clampf(1.0 - Vector2(
				uv.x + 0.45, uv.y + 0.55).length()
				* 1.8, 0.0, 1.0)
			color = color.lerp(
				Color(1.0, 0.96, 0.85, 0.30), spec * 0.5)
			image.set_pixel(x, y, color)
	# Tiny floaters 56: deterministic specks/fibres.
	for i: int in range(42):
		var fx := int(fmod(float(i) * 0.61803, 1.0)
			* float(side - 8)) + 4
		var fy := int(fmod(float(i) * 0.75488, 1.0)
			* float(side - 8)) + 4
		var near := i % 3 == 0
		var speck := Color(0.45, 0.28, 0.06,
			0.55 if near else 0.32)
		image.set_pixel(fx, fy, speck)
		if near:
			image.set_pixel(fx + 1, fy, speck)
			image.set_pixel(fx + 2, fy + 1, speck)
	_amber_texture = ImageTexture.create_from_image(image)
	return _amber_texture


## Queue a portrait render for a shown scanned row that
## has none yet. Only shown rows queue, so search/filter
## never renders the whole census; the drain is
## sequential and the page re-renders once it empties.
func _queue_portrait(row: Dictionary) -> void:
	if String(row["state"]) != STATE_SCANNED:
		return
	var species_id := String(row["id"])
	if portraits.has(species_id) \
			or _portrait_failed.has(species_id) \
			or species_id in _portrait_queue:
		return
	_portrait_queue.append(species_id)
	if not _portrait_busy:
		_portrait_busy = true
		_drain_portraits.call_deferred()


func _drain_portraits() -> void:
	while not _portrait_queue.is_empty():
		var species_id: String = _portrait_queue.pop_front()
		var portrait: Texture2D = \
			await _render_portrait(species_id)
		if portrait != null:
			portraits[species_id] = portrait
		else:
			_portrait_failed[species_id] = true
	_portrait_busy = false
	if visible and is_inside_tree():
		_render()


## Render one species from its real body parts in a
## small viewport of its own — the kept screenshot.
## Flora and fauna share the part-row format; a species
## with no body (structures) returns null and the row
## keeps its icon.
func _render_portrait(species_id: String) -> Texture2D:
	var body: Dictionary = \
		BioForgeFloraBuilder.body_for(species_id)
	if body.is_empty():
		body = BioForgeBodyBuilder.body_for(species_id)
	var parts: Array = body.get("parts", [])
	if parts.is_empty() or not is_inside_tree():
		return null
	var bounds := _parts_bounds(parts)
	var centre: Vector3 = bounds.get_center()
	var radius: float = maxf(bounds.size.length() * 0.5, 0.25)
	var view := SubViewport.new()
	view.size = Vector2i(PORTRAIT_SIZE, PORTRAIT_SIZE)
	view.own_world_3d = true
	view.render_target_update_mode = \
		SubViewport.UPDATE_ALWAYS
	add_child(view)
	var world := Node3D.new()
	view.add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.07, 0.13, 0.10)
	environment.ambient_light_source = \
		Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.85, 0.78)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	var ground_radius: float = maxf(
		maxf(bounds.size.x, bounds.size.z) * 0.75, 0.4)
	disc.top_radius = ground_radius
	disc.bottom_radius = ground_radius
	disc.height = 0.06
	disc.radial_segments = 28
	ground.mesh = disc
	ground.position = Vector3(
		centre.x, bounds.position.y - 0.03, centre.z)
	ground.material_override = _portrait_material(
		Color.html("2c4a34"), Color.BLACK, 0.0, 1.0)
	world.add_child(ground)
	for part: Dictionary in parts:
		var instance := MeshInstance3D.new()
		instance.mesh = _portrait_mesh(String(part["shape"]))
		instance.transform = BioForgeBodyBuilder \
			.part_transform(part, Vector3.ZERO,
				Basis.IDENTITY, 0.0)
		instance.material_override = _portrait_material(
			part["color"], part["emissive"],
			float(part["emissive_intensity"]),
			float(part["alpha"]),
			String(part["shape"]) == "plane")
		world.add_child(instance)
	var camera := Camera3D.new()
	camera.fov = 50.0
	var distance: float = radius / tan(deg_to_rad(25.0)) * 1.25
	camera.position = centre + Vector3(0.55, 0.38, 1.0) \
		.normalized() * distance
	camera.far = distance + radius * 4.0 + 10.0
	world.add_child(camera)
	camera.look_at(centre, Vector3.UP)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	view.queue_free()
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


func _parts_bounds(parts: Array) -> AABB:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for part: Dictionary in parts:
		var half: Vector3 = (part["extents"] as Vector3) * 0.5
		var basis: Basis = part["basis"]
		var reach := Vector3(
			absf(basis.x.x) * half.x + absf(basis.y.x) * half.y
				+ absf(basis.z.x) * half.z,
			absf(basis.x.y) * half.x + absf(basis.y.y) * half.y
				+ absf(basis.z.y) * half.z,
			absf(basis.x.z) * half.x + absf(basis.y.z) * half.y
				+ absf(basis.z.z) * half.z)
		var pos: Vector3 = part["pos"]
		lo = lo.min(pos - reach)
		hi = hi.max(pos + reach)
	return AABB(lo, hi - lo)


## Unit meshes matching world_view's shape buckets, so
## the portrait wears the same dress as the world.
func _portrait_mesh(shape: String) -> Mesh:
	if shape == "sphere":
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 24
		sphere.rings = 12
		return sphere
	if shape == "cone":
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.5
		cone.height = 1.0
		cone.radial_segments = 16
		return cone
	if shape == "box":
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		return box
	if shape == "torus":
		var torus := TorusMesh.new()
		torus.inner_radius = 0.36
		torus.outer_radius = 0.5
		return torus
	if shape == "plane":
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		return quad
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 16
	return cylinder


func _portrait_material(albedo: Color, emissive: Color,
		energy: float, alpha: float,
		double_sided: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	var colour := albedo
	colour.a = alpha
	material.albedo_color = colour
	material.roughness = 0.85
	if alpha < 0.999:
		material.transparency = \
			BaseMaterial3D.TRANSPARENCY_ALPHA
	if double_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if energy > 0.0:
		material.emission_enabled = true
		material.emission = emissive
		material.emission_energy_multiplier = energy
	return material


func _biome_words(def: Dictionary) -> String:
	var biomes: Array = def.get("biomes", [])
	if biomes.is_empty() or biomes.has("*"):
		return "grows anywhere"
	var words: Array[String] = []
	for biome: Variant in biomes:
		words.append(String(biome))
	return ", ".join(words)
