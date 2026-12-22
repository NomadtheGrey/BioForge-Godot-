class_name BioForgeOptionsPanel
extends PanelContainer
## The Options screen — slice 9, port of web
## HudOptionsPanel: PANELS switches first, then the
## SOUND mix shelf (Adam, 2026-10-17 — group the sound
## controls there). Rows are data (BioForgeSettings
## tables); this panel renders and reports, law lives in
## saves/settings.gd. Every control is a real Button /
## HSlider — touch parity is structural.
##
## The sound shelf exists ahead of the synth core (P6)
## exactly as it did on web: sliders and switches write
## the device store now, the engine reads effective
## gains when it lands.

signal closed
signal panels_changed
signal gauntlet_color_changed
signal display_changed
signal layout_reset_requested
signal show_all_requested

var _settings: BioForgeSettings
var _rows_box: VBoxContainer


func _ready() -> void:
	anchor_left = 0.14
	anchor_right = 0.86
	anchor_top = 0.06
	anchor_bottom = 0.94
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.07, 0.1, 0.96)
	style.border_color = Color(0.35, 0.75, 0.85, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18.0)
	add_theme_stylebox_override("panel", style)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	add_child(root_box)
	var title_row := HBoxContainer.new()
	root_box.add_child(title_row)
	var title := Label.new()
	title.text = "OPTIONS"
	title.add_theme_font_size_override("font_size", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Close (Esc)"
	close_button.text = "Close"
	close_button.icon = BioForgeHudIcons.icon(
		"close", Color(0.95, 0.65, 0.65))
	close_button.expand_icon = true
	close_button.custom_minimum_size = Vector2(96, 44)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	_rows_box = VBoxContainer.new()
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_rows_box)
	visible = false
	# Display shelf applies at boot. It lives here, not
	# main.gd, because main.gd is past the push size cap;
	# the device store is the same file either way.
	# Headless test runs keep their own window shape.
	if DisplayServer.get_name() != "headless":
		BioForgeSettings.new().apply_display(get_window())


func is_open() -> bool:
	return visible


func open(settings: BioForgeSettings) -> void:
	_settings = settings
	_rebuild()
	visible = true


func close() -> void:
	# Idempotent: a stray second close never re-emits
	# `closed` into main's unlock/recapture handlers.
	if not visible:
		return
	visible = false
	closed.emit()


func _section_heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override(
		"font_color", Color(0.65, 0.9, 0.95))
	_rows_box.add_child(label)


func _blurb(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override(
		"font_color", Color(0.62, 0.68, 0.72))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## One shelf of choice buttons (display rows): the chosen
## one reads CHOSEN in words; flow layout so narrow
## windows wrap instead of clipping.
func _choice_row(table: Array, current_id: String,
		key: String) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_rows_box.add_child(flow)
	for row: Dictionary in table:
		var row_id := String(row["id"])
		var chosen := row_id == current_id
		var button := Button.new()
		button.text = String(row["label"]) \
			+ (" — CHOSEN" if chosen else "")
		button.tooltip_text = String(row.get("blurb", ""))
		button.custom_minimum_size = Vector2(150, 48)
		BioForgeHudStyle.dress(button,
			Color(0.25, 0.85, 0.50) if chosen
			else Color(0.45, 0.52, 0.62))
		button.pressed.connect(func() -> void:
			if _settings.set_display_choice(key, row_id):
				_settings.apply_display(get_window())
				display_changed.emit()
				_rebuild())
		flow.add_child(button)


func _rebuild() -> void:
	for child: Node in _rows_box.get_children():
		child.queue_free()
	# PANELS — which HUD furniture shows (web first
	# section). The switch names its state in words.
	_section_heading("PANELS")
	for panel: Dictionary in BioForgeSettings.HUD_PANELS:
		var panel_id := String(panel["id"])
		var shown := not _settings.panel_hidden(panel_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_rows_box.add_child(row)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		var name_label := Label.new()
		name_label.text = String(panel["label"])
		name_label.add_theme_font_size_override("font_size", 16)
		texts.add_child(name_label)
		texts.add_child(_blurb(String(panel["blurb"])))
		var toggle := Button.new()
		toggle.text = "ON" if shown else "OFF"
		toggle.icon = BioForgeHudIcons.icon(
			"check" if shown else "close",
			Color(0.45, 1.0, 0.65) if shown
			else Color(0.60, 0.66, 0.74))
		toggle.expand_icon = true
		BioForgeHudStyle.dress(toggle,
			Color(0.25, 0.85, 0.50) if shown
			else Color(0.45, 0.52, 0.62))
		toggle.custom_minimum_size = Vector2(76, 44)
		toggle.pressed.connect(func() -> void:
			_settings.set_panel_hidden(
				panel_id, not _settings.panel_hidden(panel_id))
			panels_changed.emit()
			_rebuild())
		row.add_child(toggle)
	# Layout undo seats (HUD finish): drag offsets and
	# close badges both come home from here — obvious
	# buttons, touch and mouse the same verb.
	var layout_row := HBoxContainer.new()
	layout_row.add_theme_constant_override("separation", 10)
	_rows_box.add_child(layout_row)
	var reset_button := Button.new()
	reset_button.text = "Reset HUD positions"
	reset_button.tooltip_text = "Every dragged panel goes home"
	reset_button.custom_minimum_size = Vector2(220, 48)
	BioForgeHudStyle.dress(reset_button, Color(0.35, 0.70, 0.95))
	reset_button.pressed.connect(func() -> void:
		layout_reset_requested.emit())
	layout_row.add_child(reset_button)
	var show_all_button := Button.new()
	show_all_button.text = "Show all panels"
	show_all_button.tooltip_text = "Bring back every hidden panel"
	show_all_button.custom_minimum_size = Vector2(200, 48)
	BioForgeHudStyle.dress(show_all_button, Color(0.25, 0.85, 0.50))
	show_all_button.pressed.connect(func() -> void:
		show_all_requested.emit()
		panels_changed.emit()
		_rebuild())
	layout_row.add_child(show_all_button)
	_rows_box.add_child(_blurb(
		"Drag any panel by its ✥ grip; hide it with its ×. "
		+ "Positions are remembered on this device, "
		+ "separately for wide and tall screens."))
	# DISPLAY — window mode, resolution, stretch, aspect
	# (2026-12-21). Applies live through main; remembered
	# on this device. Resolution is the windowed size.
	_section_heading("DISPLAY")
	_rows_box.add_child(_blurb(
		"Window, resolution, and how the picture stretches "
		+ "to fit. Changes apply at once and are remembered "
		+ "on this device. Now: "
		+ _settings.display_summary() + "."))
	_rows_box.add_child(_blurb("Window"))
	_choice_row(BioForgeSettings.DISPLAY_WINDOW_MODES,
		_settings.display_window_mode(), "window_mode")
	_rows_box.add_child(_blurb(
		"Resolution (windowed size)"))
	_choice_row(BioForgeSettings.DISPLAY_RESOLUTIONS,
		_settings.display_resolution(), "resolution")
	_rows_box.add_child(_blurb("Stretch"))
	_choice_row(BioForgeSettings.DISPLAY_STRETCH_MODES,
		_settings.display_stretch_mode(), "stretch_mode")
	_rows_box.add_child(_blurb("Aspect"))
	_choice_row(BioForgeSettings.DISPLAY_ASPECTS,
		_settings.display_aspect(), "aspect")
	# GAUNTLET — player colour scheme presets (Adam
	# 2026-12-20). Buttons name the scheme; the chosen one
	# reads CHOSEN in words, not colour alone.
	_section_heading("GAUNTLET COLOUR")
	_rows_box.add_child(_blurb(
		"Choose the gauntlet's colour scheme. Amber / Rust "
		+ "shows the veins best; the choice is remembered "
		+ "on this device."))
	var scheme_row := HBoxContainer.new()
	scheme_row.add_theme_constant_override("separation", 8)
	_rows_box.add_child(scheme_row)
	for scheme: Dictionary in BioForgeSettings.GAUNTLET_COLOR_SCHEMES:
		var scheme_id := String(scheme["id"])
		var chosen := scheme_id == _settings.gauntlet_color_scheme()
		var button := Button.new()
		button.text = String(scheme["label"]) + (" — CHOSEN" if chosen else "")
		button.tooltip_text = String(scheme["blurb"])
		button.custom_minimum_size = Vector2(150, 48)
		BioForgeHudStyle.dress(button, Color.html(String(scheme["vein"])))
		button.pressed.connect(func() -> void:
			if _settings.set_gauntlet_color_scheme(scheme_id):
				gauntlet_color_changed.emit()
				_rebuild())
		scheme_row.add_child(button)
	# SOUND — the mix shelf. One row per channel: name,
	# blurb, slider, switch. Master folds over all.
	_section_heading("SOUND")
	_rows_box.add_child(_blurb(
		"The mix shelf — each kind of sound with its own "
		+ "switch and slider, all folded through Master. "
		+ "Master off silences everything."))
	for channel: Dictionary in BioForgeSettings.AUDIO_CHANNELS:
		var channel_id := String(channel["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_rows_box.add_child(row)
		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		var name_label := Label.new()
		name_label.text = String(channel["label"])
		name_label.add_theme_font_size_override("font_size", 16)
		texts.add_child(name_label)
		texts.add_child(_blurb(String(channel["blurb"])))
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
		slider.value = _settings.level_of(channel_id)
		slider.custom_minimum_size = Vector2(180, 44)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(func(value: float) -> void:
			_settings.set_level(channel_id, value))
		row.add_child(slider)
		var toggle := Button.new()
		toggle.text = "ON" if _settings.is_on(channel_id) else "OFF"
		toggle.icon = BioForgeHudIcons.icon(
			"volume" if _settings.is_on(channel_id) else "close",
			Color(0.45, 0.95, 1.0) if _settings.is_on(channel_id)
			else Color(0.60, 0.66, 0.74))
		toggle.expand_icon = true
		BioForgeHudStyle.dress(toggle,
			Color(0.25, 0.75, 0.95) if _settings.is_on(channel_id)
			else Color(0.45, 0.52, 0.62))
		toggle.custom_minimum_size = Vector2(76, 44)
		toggle.pressed.connect(func() -> void:
			_settings.set_on(
				channel_id, not _settings.is_on(channel_id))
			_rebuild())
		row.add_child(toggle)
