class_name BioForgeStartScreen
extends PanelContainer
## The start screen — slice 9, port of web
## StartScreenModal + CloudSavesPanel (the cloud panel
## heads Saved Worlds by Adam's ruling: worlds are
## chosen here, so their traveling papers live here).
##
## The boot gate: the world renders behind, the player
## stands locked until a world is picked, created, or
## brought down from the cloud. This panel renders and
## reports; save law lives in saves/save_system.gd and
## main owns the session. Web words verbatim where the
## surface matches. The live doors (news, feedback,
## credits, donate) seat in the header since the parity
## landing; their panel is hud/live_panel.gd.

signal select_save(save_id: String)
signal create_save(name: String, difficulty: String, seed: String)
signal delete_save(save_id: String)
signal cloud_import(slot: String)
signal options_requested
signal live_requested(section: String)

var _cloud: BioForgeCloudSaves
var _saves: Array = []
var _confirm_delete_id := ""
var _difficulty := "peaceful"
var _name_edit: LineEdit
var _seed_edit: LineEdit
var _difficulty_row: HBoxContainer
var _library_box: VBoxContainer
var _cloud_box: VBoxContainer
var _cloud_note: Label
var _words_edit: LineEdit
var _cloud_entries_box: VBoxContainer
var _show_words := false
var _confirm_cloud_remove := ""
var _news_button: Button


func _ready() -> void:
	anchor_left = 0.08
	anchor_right = 0.92
	anchor_top = 0.04
	anchor_bottom = 0.96
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.06, 0.09, 0.96)
	style.border_color = Color(0.3, 0.7, 0.8, 0.55)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(20.0)
	add_theme_stylebox_override("panel", style)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	add_child(root_box)
	var title_row := HBoxContainer.new()
	root_box.add_child(title_row)
	var title := Label.new()
	title.text = "BioForge"
	title.add_theme_font_size_override("font_size", 40)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	# Live doors (parity landing): NEWS / FEEDBACK /
	# CREDITS / DONATE in the header, web seats. NEWS
	# carries the unread count in plain words.
	title_row.add_theme_constant_override("separation", 8)
	for row: Array in [
			["news", "NEWS", Color(0.35, 0.75, 0.95)],
			["feedback", "FEEDBACK", Color(0.65, 0.50, 0.95)],
			["credits", "CREDITS", Color(0.40, 0.85, 0.80)],
			["donate", "DONATE", Color(0.95, 0.50, 0.60)]]:
		var live_button := Button.new()
		live_button.text = String(row[1])
		live_button.custom_minimum_size = Vector2(118, 48)
		BioForgeHudStyle.dress(live_button, row[2])
		var section := String(row[0])
		live_button.pressed.connect(func() -> void:
			live_requested.emit(section))
		title_row.add_child(live_button)
		if section == "news":
			_news_button = live_button
	var options_button := Button.new()
	options_button.text = "OPTIONS"
	options_button.icon = BioForgeHudIcons.icon(
		"gear", Color(0.80, 0.85, 0.95))
	options_button.expand_icon = true
	options_button.custom_minimum_size = Vector2(130, 48)
	options_button.pressed.connect(func() -> void:
		options_requested.emit())
	title_row.add_child(options_button)
	var tagline := Label.new()
	# Adam's tagline (itch page, 2026-10-20).
	tagline.text = "Explore a living world, befriend its " \
		+ "creatures, and grow — never build — your gear and home."
	tagline.add_theme_font_size_override("font_size", 15)
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(tagline)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)
	_cloud_box = VBoxContainer.new()
	_cloud_box.add_theme_constant_override("separation", 6)
	body.add_child(_cloud_box)
	_library_box = VBoxContainer.new()
	_library_box.add_theme_constant_override("separation", 6)
	body.add_child(_library_box)
	_build_new_game(body)


## Main feeds the library + cloud client; refresh after
## every verb that changes either.
## The NEWS seat's unread count, in plain words.
func set_news_unread(count: int) -> void:
	if _news_button != null:
		_news_button.text = "NEWS" if count <= 0 \
			else "NEWS (" + str(count) + ")"


func refresh(saves: Array, cloud: BioForgeCloudSaves) -> void:
	_saves = saves
	_cloud = cloud
	_rebuild_cloud()
	_rebuild_library()


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override(
		"font_color", Color(0.62, 0.7, 0.76))
	return label


func _note(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override(
		"font_color", Color(0.66, 0.72, 0.76))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _clear(box: BoxContainer) -> void:
	for child: Node in box.get_children():
		child.queue_free()


# --- Cloud saves door (web CloudSavesPanel) ---

func _rebuild_cloud() -> void:
	_clear(_cloud_box)
	_cloud_box.add_child(_heading("CLOUD SAVES"))
	var secret := ""
	if _cloud != null:
		secret = _cloud.stored_passphrase()
	if not secret.is_empty():
		var text := "On — every world you save on this " \
			+ "device also sends a copy up, under your " \
			+ "three words. The save on this device stays " \
			+ "the real one; the cloud is its mirror."
		var last_sync := _cloud.last_sync_ms()
		if last_sync > 0:
			text += " Last copy up: " \
				+ _format_when_ms(last_sync) + "."
		_cloud_box.add_child(_note(text))
		if _show_words:
			var words_label := Label.new()
			words_label.text = secret
			words_label.add_theme_font_size_override(
				"font_size", 22)
			_cloud_box.add_child(words_label)
			_cloud_box.add_child(_note(
				"Write these down somewhere safe. They are "
				+ "the only key — there is no account and "
				+ "no recovery."))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_cloud_box.add_child(row)
		var show_button := Button.new()
		show_button.text = "HIDE MY WORDS" if _show_words \
			else "SHOW MY WORDS"
		show_button.custom_minimum_size = Vector2(180, 44)
		show_button.pressed.connect(func() -> void:
			_show_words = not _show_words
			_rebuild_cloud())
		row.add_child(show_button)
		var see_button := Button.new()
		see_button.text = "SEE MY CLOUD WORLDS"
		see_button.icon = BioForgeHudIcons.icon(
			"cloud", Color(0.55, 0.90, 1.0))
		see_button.expand_icon = true
		see_button.custom_minimum_size = Vector2(220, 44)
		see_button.pressed.connect(func() -> void:
			_load_cloud_list(secret))
		row.add_child(see_button)
		var off_button := Button.new()
		off_button.text = "TURN OFF"
		off_button.custom_minimum_size = Vector2(120, 44)
		off_button.pressed.connect(func() -> void:
			_cloud.store_passphrase("")
			_show_words = false
			_rebuild_cloud())
		row.add_child(off_button)
	if secret.is_empty():
		_cloud_box.add_child(_note(
			"Off — your worlds live only on this device. "
			+ "Turn it on and a copy of each save follows "
			+ "three words the game deals you — yours to "
			+ "keep — so your worlds can meet you on "
			+ "another computer. Already have words from "
			+ "another device? Bring them home below."))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_cloud_box.add_child(row)
		var on_button := Button.new()
		on_button.text = "TURN ON — DEAL ME WORDS"
		on_button.icon = BioForgeHudIcons.icon(
			"cloud", Color(0.55, 1.0, 0.85))
		on_button.expand_icon = true
		BioForgeHudStyle.dress(on_button, Color(0.25, 0.85, 0.60))
		on_button.custom_minimum_size = Vector2(240, 44)
		on_button.pressed.connect(func() -> void:
			_cloud.store_passphrase(
				BioForgeCloudSaves.generate_passphrase())
			_show_words = true
			_rebuild_cloud())
		row.add_child(on_button)
		_words_edit = LineEdit.new()
		_words_edit.placeholder_text = \
			"your three words — like maple otter brook"
		_words_edit.custom_minimum_size = Vector2(300, 44)
		_words_edit.size_flags_horizontal = \
			Control.SIZE_EXPAND_FILL
		row.add_child(_words_edit)
		var find_button := Button.new()
		find_button.text = "FIND MY WORLDS"
		find_button.icon = BioForgeHudIcons.icon(
			"scan", Color(0.55, 0.90, 1.0))
		find_button.expand_icon = true
		find_button.custom_minimum_size = Vector2(180, 44)
		find_button.pressed.connect(func() -> void:
			var typed := BioForgeCloudSaves \
				.canonicalize_passphrase(_words_edit.text)
			if typed.is_empty():
				_set_cloud_note(
					"Those aren't three words the game "
					+ "deals — check the spelling and try "
					+ "again.")
				return
			_load_cloud_list(typed))
		row.add_child(find_button)
	_cloud_note = _note("")
	_cloud_box.add_child(_cloud_note)
	_cloud_entries_box = VBoxContainer.new()
	_cloud_entries_box.add_theme_constant_override(
		"separation", 6)
	_cloud_box.add_child(_cloud_entries_box)


func _set_cloud_note(text: String) -> void:
	if _cloud_note != null:
		_cloud_note.text = text


func _load_cloud_list(secret: String) -> void:
	_set_cloud_note("Asking the box…")
	_cloud.cloud_index(secret, func(entries: Variant) -> void:
		_clear(_cloud_entries_box)
		if entries == null:
			_set_cloud_note(
				"The box couldn't be reached — your local "
				+ "worlds are untouched. Try again when "
				+ "the connection is back.")
			return
		var list: Array = entries
		if list.is_empty():
			_set_cloud_note(
				"No worlds under those words yet.")
			return
		_set_cloud_note("")
		for entry: Dictionary in list:
			_cloud_entries_box.add_child(
				_cloud_entry_row(secret, entry)))


func _cloud_entry_row(
	secret: String, entry: Dictionary
) -> HBoxContainer:
	var slot := String(entry.get("slot", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var name_label := Label.new()
	name_label.text = String(entry.get("name", "Unnamed World"))
	name_label.add_theme_font_size_override("font_size", 16)
	texts.add_child(name_label)
	var detail := "Saved up " + String(entry.get("updatedAt", ""))
	var seed_value := String(entry.get("seed", ""))
	if not seed_value.is_empty():
		detail += " · Seed " + seed_value
	detail += " · " + str(maxi(1,
		roundi(float(entry.get("size", 0)) / 1024.0))) + " KB"
	texts.add_child(_note(detail))
	var bring_button := Button.new()
	bring_button.text = "BRING DOWN"
	bring_button.icon = BioForgeHudIcons.icon(
		"download", Color(0.55, 1.0, 0.85))
	bring_button.expand_icon = true
	bring_button.custom_minimum_size = Vector2(150, 44)
	bring_button.tooltip_text = \
		"Bring this world down to this device (lands as a new save)"
	bring_button.pressed.connect(func() -> void:
		# Adopt the words that found these worlds: the
		# mirror follows them from here (web door law).
		_cloud.store_passphrase(secret)
		cloud_import.emit(slot))
	row.add_child(bring_button)
	var remove_button := Button.new()
	remove_button.text = "CONFIRM?" \
		if _confirm_cloud_remove == slot else "REMOVE"
	remove_button.icon = BioForgeHudIcons.icon(
		"trash", Color(1.0, 0.60, 0.55))
	remove_button.expand_icon = true
	remove_button.custom_minimum_size = Vector2(140, 44)
	remove_button.tooltip_text = \
		"Remove this world from the cloud (the copy on its home device is untouched)"
	remove_button.pressed.connect(func() -> void:
		if _confirm_cloud_remove != slot:
			_confirm_cloud_remove = slot
			_load_cloud_list(secret)
			return
		_confirm_cloud_remove = ""
		_cloud.cloud_delete_save(secret, slot,
			func(_ok: Variant) -> void:
				_load_cloud_list(secret)))
	row.add_child(remove_button)
	return row


# --- Saved worlds library (web StartScreenModal) ---

func _rebuild_library() -> void:
	_clear(_library_box)
	_library_box.add_child(_heading(
		"SAVED WORLDS (" + str(_saves.size()) + ")"))
	if _saves.is_empty():
		_library_box.add_child(_note(
			"No saved worlds on this device yet. Start "
			+ "your first one below — it will autosave "
			+ "as you play and wait for you here next time."))
	for save: Dictionary in _saves:
		_library_box.add_child(_save_row(save))


func _save_row(save: Dictionary) -> HBoxContainer:
	var save_id := String(save.get("id", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var name_label := Label.new()
	name_label.text = String(save.get("name", "Unnamed World"))
	name_label.add_theme_font_size_override("font_size", 17)
	texts.add_child(name_label)
	var detail := BioForgeSaveSystem.difficulty_label(
		String(save.get("difficulty", "peaceful"))) \
		+ " · Last played " \
		+ _format_when_ms(int(save.get("saved_at", 0)))
	var seed_value := String(save.get("world_seed", ""))
	if not seed_value.is_empty():
		detail += " · Seed " + seed_value
	texts.add_child(_note(detail))
	var play_button := Button.new()
	play_button.text = "PLAY"
	play_button.icon = BioForgeHudIcons.icon(
		"play", Color(0.50, 1.0, 0.65))
	play_button.expand_icon = true
	BioForgeHudStyle.dress(play_button, Color(0.25, 0.85, 0.45))
	play_button.custom_minimum_size = Vector2(110, 48)
	play_button.pressed.connect(func() -> void:
		select_save.emit(save_id))
	row.add_child(play_button)
	var delete_button := Button.new()
	delete_button.text = "CONFIRM?" \
		if _confirm_delete_id == save_id else "DELETE"
	delete_button.icon = BioForgeHudIcons.icon(
		"trash", Color(1.0, 0.60, 0.55))
	delete_button.expand_icon = true
	delete_button.custom_minimum_size = Vector2(140, 48)
	delete_button.tooltip_text = "Delete this world"
	delete_button.pressed.connect(func() -> void:
		if _confirm_delete_id != save_id:
			_confirm_delete_id = save_id
			_rebuild_library()
			return
		_confirm_delete_id = ""
		delete_save.emit(save_id))
	row.add_child(delete_button)
	return row


# --- New game ---

func _build_new_game(body: VBoxContainer) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	body.add_child(box)
	box.add_child(_heading("NEW GAME"))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = \
		"Name your world (e.g. Verdant Base)"
	_name_edit.max_length = \
		BioForgeSaveSystem.MAX_SAVE_NAME_LENGTH
	_name_edit.custom_minimum_size = Vector2(0, 48)
	box.add_child(_name_edit)
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 8)
	box.add_child(seed_row)
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = "World seed"
	_seed_edit.max_length = \
		BioForgeSaveSystem.MAX_WORLD_SEED_LENGTH
	_seed_edit.text = BioForgeSaveSystem.generate_world_seed()
	_seed_edit.custom_minimum_size = Vector2(0, 48)
	_seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_row.add_child(_seed_edit)
	var dice_button := Button.new()
	dice_button.text = "ROLL"
	dice_button.icon = BioForgeHudIcons.icon(
		"dice", Color(0.95, 0.85, 0.55))
	dice_button.expand_icon = true
	dice_button.custom_minimum_size = Vector2(100, 48)
	dice_button.tooltip_text = "Roll a new random seed"
	dice_button.pressed.connect(func() -> void:
		_seed_edit.text = \
			BioForgeSaveSystem.generate_world_seed())
	seed_row.add_child(dice_button)
	box.add_child(_note(
		"World seed — saved with your world. Generation "
		+ "will grow the same world from the same seed; "
		+ "type a word, or roll the dice."))
	_difficulty_row = HBoxContainer.new()
	_difficulty_row.add_theme_constant_override("separation", 8)
	box.add_child(_difficulty_row)
	_rebuild_difficulty()
	var start_button := Button.new()
	start_button.text = "START NEW WORLD"
	start_button.icon = BioForgeHudIcons.icon(
		"sprout", Color(0.50, 1.0, 0.65))
	start_button.expand_icon = true
	BioForgeHudStyle.dress(start_button, Color(0.25, 0.85, 0.45))
	start_button.custom_minimum_size = Vector2(0, 56)
	start_button.add_theme_font_size_override("font_size", 18)
	start_button.pressed.connect(func() -> void:
		create_save.emit(
			_name_edit.text, _difficulty, _seed_edit.text))
	box.add_child(start_button)
	box.add_child(_note(
		"The spawn zone is a refuge under every law — "
		+ "and in co-op, the host's world decides the "
		+ "difficulty for everyone in it."))


func _rebuild_difficulty() -> void:
	_clear(_difficulty_row)
	for option: Dictionary in \
			BioForgeSaveSystem.DIFFICULTY_OPTIONS:
		var option_id := String(option["id"])
		var button := Button.new()
		button.text = String(option["label"]) + "\n" \
			+ String(option["blurb"])
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 96)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 13)
		button.modulate = Color(1.25, 1.25, 1.25) \
			if _difficulty == option_id else Color(0.72, 0.72, 0.72)
		if _difficulty == option_id:
			button.add_theme_color_override(
				"font_color", Color(0.55, 0.95, 1.0))
		button.pressed.connect(func() -> void:
			_difficulty = option_id
			_rebuild_difficulty())
		_difficulty_row.add_child(button)


## Compact "last played" stamp (web formatSavedAt).
static func _format_when_ms(ms: int) -> String:
	if ms <= 0:
		return "never"
	var parts := Time.get_datetime_dict_from_unix_time(ms / 1000)
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
		"Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return months[int(parts["month"]) - 1] + " " \
		+ str(int(parts["day"])) + ", " \
		+ "%02d:%02d" % [int(parts["hour"]), int(parts["minute"])]
