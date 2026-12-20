class_name BioForgeHud
extends CanvasLayer
## HUD basics for conversion slice 3.
##
## The web pools are 100 health and 100 stamina
## (src/hooks/usePlayerState.ts), with green health and yellow
## stamina named in src/hooks/tutorialSteps.ts. Touch controls are
## deliberately simple DRAFT parity: drag on the open screen to
## look, hold MOVE to walk forward, tap JUMP to hop. Desktop mouse
## capture remains the more precise path, never the only path.
##
## Faces + dress (2026-12-18, Adam: "we lost our gauntlet
## icons in Godot, and the buttons need help"): the web
## tiles' emoji faces and glass dress are restored via
## hud/hud_icons.gd (drawn faces, no emoji-font gamble)
## and hud/hud_style.gd (one Theme for every button in
## the HUD and its panels). Tool rows below carry the
## web HUD.tsx faces, colours, and descriptor words.

signal touch_move_changed(active: bool)
signal touch_look(relative: Vector2)
signal jump_requested
signal interact_requested
signal forge_toggled
signal codex_toggled
signal tutorial_toggled
signal quest_toggled
signal online_toggled
signal pouch_toggled(open: bool)
signal tool_selected(index: int)
signal left_hand_tapped
signal brace_changed(active: bool)
signal stance_tapped
signal blueprint_cycle(direction: int)
signal blueprint_selected(item_id: String)
signal carry_cancelled
signal save_requested
signal options_requested
signal live_requested(section: String)

@onready var _status: Label = $Status
@onready var _zone_label: Label = $ZoneLabel
@onready var _health_bar: ProgressBar = $Vitals/HealthBar
@onready var _stamina_bar: ProgressBar = $Vitals/StaminaBar
@onready var _crosshair: Label = $Crosshair
@onready var _move_button: Button = $TouchMove
@onready var _jump_button: Button = $TouchJump
var _prompt: Label
var _use_button: Button
var _pouch_panel: PanelContainer
var _pouch_lines: VBoxContainer
var _pouch_title: Label
var forge_panel: BioForgeForgePanel
var codex_panel: BioForgeCodexPanel
var tutorial_panel: BioForgeTutorialPanel
var minimap_panel: BioForgeMinimapPanel
var quest_panel: BioForgeQuestPanel
var multiplayer_panel: BioForgeMultiplayerPanel
var base_panel: BioForgeBasePanel
var _blueprint_bar: HBoxContainer
var _blueprint_label: Label
var _carry_banner: HBoxContainer
var _carry_label: Label
var _tool_buttons: Array[Button] = []
var _tool_icons: Array[TextureRect] = []
var _tool_captions: Array[Label] = []

## Gauntlet tile rows, web HUD.tsx verbatim: face name
## (hud_icons.gd), short caption, full name, descriptor
## words, tile colour. Order is the web key order 1-7,
## matching BioForgeTools.SLOTS.
const TOOL_TILES: Array = [
	["sparkles", "GLOVE", "Harvest Glove",
		"Gentle non-lethal botanical extraction", "#2dd4bf"],
	["scan", "SCAN", "Bio-Scanner",
		"Scan lifeforms to discover lore & codex traits",
		"#38bdf8"],
	["sprout", "TROWEL", "Planter Trowel",
		"Plants your planting stock and applies growth "
		+ "fertilizers", "#4ade80"],
	["droplet", "SOLVENT", "Solvent Sprayer",
		"Dissolves structures back into their kit, plants "
		+ "into planting stock", "#f43f5e"],
	["honey", "LURE", "Taming Lure",
		"Offer sweet nectar or bait to domesticate wildlife",
		"#f59e0b"],
	["hammer", "BUILD", "Bio-Builder",
		"Grow interlocking living structures", "#a855f7"],
	["dagger", "STRIKE", "Striker",
		"The Striker slot — grow a Briar Barb or a Spit Pod "
		+ "at the Bio-Forge", "#facc15"],
]
var _tool_readout: Label
var _left_hand_button: Button
var _brace_button: Button
var _stance_button: Button
var _radar_label: Label
var _tool_bar: HBoxContainer
var _session_buttons: Array[Button] = []
var _news_button: Button


func _ready() -> void:
	# One dress for every button (hud_style.gd): scene
	# children now, panels main adds later on entry.
	for child: Node in get_children():
		if child is Control:
			(child as Control).theme = BioForgeHudStyle.theme()
	child_entered_tree.connect(_on_child_entered)
	_move_button.icon = BioForgeHudIcons.icon(
		"move", Color(0.45, 0.95, 0.85))
	_move_button.expand_icon = true
	BioForgeHudStyle.dress(_move_button, Color(0.20, 0.85, 0.75))
	_jump_button.icon = BioForgeHudIcons.icon(
		"jump", Color(0.55, 0.85, 1.0))
	_jump_button.expand_icon = true
	BioForgeHudStyle.dress(_jump_button, Color(0.35, 0.65, 1.0))
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_move_button.button_down.connect(_on_move_button_down)
	_move_button.button_up.connect(_on_move_button_up)
	_jump_button.pressed.connect(_on_jump_button_pressed)
	# Portal prompt (P5 batch 2): the doorway seam until tools
	# land — web steps through on a tool click; here E (or the
	# USE touch button, shown only while a prompt stands)
	# works the nearest doorway. Desktop never the only path.
	_prompt = Label.new()
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -300.0
	_prompt.offset_right = 300.0
	_prompt.offset_top = -186.0
	_prompt.offset_bottom = -154.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 20)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	_prompt.add_theme_stylebox_override(
		"normal", BioForgeHudStyle.glass_box(Color(0.30, 0.90, 0.60)))
	add_child(_prompt)
	_use_button = Button.new()
	_use_button.text = "USE"
	_use_button.icon = BioForgeHudIcons.icon(
		"hand", Color(0.55, 1.0, 0.80))
	_use_button.expand_icon = true
	BioForgeHudStyle.dress(_use_button, Color(0.30, 0.90, 0.60))
	_use_button.anchor_left = 1.0
	_use_button.anchor_right = 1.0
	_use_button.anchor_top = 1.0
	_use_button.anchor_bottom = 1.0
	_use_button.offset_left = -154.0
	_use_button.offset_right = -24.0
	_use_button.offset_top = -196.0
	_use_button.offset_bottom = -132.0
	_use_button.add_theme_font_size_override("font_size", 20)
	_use_button.visible = false
	_use_button.pressed.connect(_on_use_button_pressed)
	add_child(_use_button)
	# Pouch panel (slice 8 batch 1): web opens it with I or
	# the Pouch touch button (HUD.tsx "Pouch [I]"). Contents
	# are fed by main from BioForgeInventory; this panel only
	# renders lines — name in the item's own color, count,
	# category shelf order already applied by the pouch.
	_pouch_panel = PanelContainer.new()
	_pouch_panel.anchor_left = 1.0
	_pouch_panel.anchor_right = 1.0
	_pouch_panel.offset_left = -340.0
	_pouch_panel.offset_right = -24.0
	_pouch_panel.offset_top = 304.0
	_pouch_panel.offset_bottom = 560.0
	_pouch_panel.visible = false
	var pouch_style := StyleBoxFlat.new()
	pouch_style.bg_color = Color(0.05, 0.09, 0.11, 0.88)
	pouch_style.corner_radius_top_left = 8
	pouch_style.corner_radius_top_right = 8
	pouch_style.corner_radius_bottom_left = 8
	pouch_style.corner_radius_bottom_right = 8
	pouch_style.content_margin_left = 14.0
	pouch_style.content_margin_right = 14.0
	pouch_style.content_margin_top = 10.0
	pouch_style.content_margin_bottom = 10.0
	_pouch_panel.add_theme_stylebox_override("panel", pouch_style)
	add_child(_pouch_panel)
	var scroll := ScrollContainer.new()
	_pouch_panel.add_child(scroll)
	_pouch_lines = VBoxContainer.new()
	_pouch_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_pouch_lines)
	_pouch_title = Label.new()
	_pouch_title.add_theme_font_size_override("font_size", 20)
	_pouch_lines.add_child(_pouch_title)
	var pouch_button := Button.new()
	pouch_button.text = "POUCH [I]"
	pouch_button.icon = BioForgeHudIcons.icon(
		"backpack", Color(0.40, 0.95, 0.60))
	pouch_button.expand_icon = true
	pouch_button.tooltip_text = "Your pouch — everything you carry"
	BioForgeHudStyle.dress(pouch_button, Color(0.20, 0.80, 0.45))
	pouch_button.anchor_left = 1.0
	pouch_button.anchor_right = 1.0
	pouch_button.offset_left = -184.0
	pouch_button.offset_right = -24.0
	pouch_button.offset_top = 24.0
	pouch_button.offset_bottom = 72.0
	pouch_button.add_theme_font_size_override("font_size", 18)
	pouch_button.pressed.connect(toggle_pouch)
	add_child(pouch_button)
	# Forge button (slice 8 batch 2): web HUD "Bio-Forge
	# [B]" / touch "Forge" — the screen opens anywhere,
	# the tether gates the craft (items/forge.gd).
	var forge_button := Button.new()
	forge_button.text = "FORGE [B]"
	forge_button.icon = BioForgeHudIcons.icon(
		"hammer", Color(0.40, 0.85, 1.0))
	forge_button.expand_icon = true
	forge_button.tooltip_text = "The Bio-Forge — grow gear and structures"
	BioForgeHudStyle.dress(forge_button, Color(0.20, 0.70, 0.95))
	forge_button.anchor_left = 1.0
	forge_button.anchor_right = 1.0
	forge_button.offset_left = -184.0
	forge_button.offset_right = -24.0
	forge_button.offset_top = 80.0
	forge_button.offset_bottom = 128.0
	forge_button.add_theme_font_size_override("font_size", 18)
	forge_button.pressed.connect(func() -> void:
		forge_toggled.emit())
	add_child(forge_button)
	# Session seats (slice 9): web's session bar carries
	# Save + sound + options top-right; here SAVE and
	# OPTIONS stack under FORGE, same verbs as F5 / O.
	var save_button := Button.new()
	save_button.text = "SAVE [F5]"
	save_button.icon = BioForgeHudIcons.icon(
		"save", Color(0.75, 0.85, 0.95))
	save_button.expand_icon = true
	save_button.tooltip_text = "Save this world now"
	BioForgeHudStyle.dress(save_button, Color(0.50, 0.65, 0.80))
	save_button.anchor_left = 1.0
	save_button.anchor_right = 1.0
	save_button.offset_left = -184.0
	save_button.offset_right = -24.0
	save_button.offset_top = 136.0
	save_button.offset_bottom = 184.0
	save_button.add_theme_font_size_override("font_size", 18)
	save_button.pressed.connect(func() -> void:
		save_requested.emit())
	add_child(save_button)
	_session_buttons.append(save_button)
	var options_button := Button.new()
	options_button.text = "OPTIONS [O]"
	options_button.icon = BioForgeHudIcons.icon(
		"gear", Color(0.80, 0.85, 0.95))
	options_button.expand_icon = true
	options_button.tooltip_text = "Panels, sound, and settings"
	BioForgeHudStyle.dress(options_button, Color(0.55, 0.60, 0.75))
	options_button.anchor_left = 1.0
	options_button.anchor_right = 1.0
	options_button.offset_left = -184.0
	options_button.offset_right = -24.0
	options_button.offset_top = 192.0
	options_button.offset_bottom = 240.0
	options_button.add_theme_font_size_override("font_size", 18)
	options_button.pressed.connect(func() -> void:
		options_requested.emit())
	add_child(options_button)
	_session_buttons.append(options_button)
	# Codex seat (parity audit 2026-12-20): the scanner
	# always promised "Added to Codex [C]"; this button
	# and the C key are that door, touch and desktop.
	var codex_button := Button.new()
	codex_button.text = "CODEX [C]"
	codex_button.icon = BioForgeHudIcons.icon(
		"book", Color(0.45, 0.90, 1.0))
	codex_button.expand_icon = true
	codex_button.tooltip_text = "The Codex — life you have scanned"
	BioForgeHudStyle.dress(codex_button, Color(0.20, 0.65, 0.85))
	codex_button.anchor_left = 1.0
	codex_button.anchor_right = 1.0
	codex_button.offset_left = -184.0
	codex_button.offset_right = -24.0
	codex_button.offset_top = 248.0
	codex_button.offset_bottom = 296.0
	codex_button.add_theme_font_size_override("font_size", 18)
	codex_button.pressed.connect(func() -> void:
		codex_toggled.emit())
	add_child(codex_button)
	_session_buttons.append(codex_button)
	# How-to seat (parity landing 1): tutorial walk +
	# controls + game info, touch and desktop ([?]).
	var how_button := Button.new()
	how_button.text = "HOW [?]"
	how_button.icon = BioForgeHudIcons.icon(
		"book", Color(0.55, 1.0, 0.65))
	how_button.expand_icon = true
	how_button.tooltip_text = "How to Play — tutorial, controls, game info"
	BioForgeHudStyle.dress(how_button, Color(0.20, 0.75, 0.40))
	how_button.anchor_left = 1.0
	how_button.anchor_right = 1.0
	how_button.offset_left = -184.0
	how_button.offset_right = -24.0
	how_button.offset_top = 304.0
	how_button.offset_bottom = 352.0
	how_button.add_theme_font_size_override("font_size", 18)
	how_button.pressed.connect(func() -> void:
		tutorial_toggled.emit())
	add_child(how_button)
	_session_buttons.append(how_button)
	# Quest seat (parity landing 4): Q log + tracker.
	var quest_button := Button.new()
	quest_button.text = "QUESTS [Q]"
	quest_button.icon = BioForgeHudIcons.icon(
		"book", Color(1.0, 0.85, 0.45))
	quest_button.expand_icon = true
	quest_button.tooltip_text = "Quests — the making chain"
	BioForgeHudStyle.dress(quest_button, Color(0.85, 0.60, 0.20))
	quest_button.anchor_left = 1.0
	quest_button.anchor_right = 1.0
	quest_button.offset_left = -184.0
	quest_button.offset_right = -24.0
	quest_button.offset_top = 360.0
	quest_button.offset_bottom = 408.0
	quest_button.add_theme_font_size_override("font_size", 18)
	quest_button.pressed.connect(func() -> void:
		quest_toggled.emit())
	add_child(quest_button)
	_session_buttons.append(quest_button)
	# Online seat (parity landing 5): presence host/join.
	var online_button := Button.new()
	online_button.text = "ONLINE"
	online_button.icon = BioForgeHudIcons.icon(
		"book", Color(0.55, 0.95, 1.0))
	online_button.expand_icon = true
	online_button.tooltip_text = "Online — host or join, presence"
	BioForgeHudStyle.dress(online_button, Color(0.25, 0.55, 0.90))
	online_button.anchor_left = 1.0
	online_button.anchor_right = 1.0
	online_button.offset_left = -184.0
	online_button.offset_right = -24.0
	online_button.offset_top = 416.0
	online_button.offset_bottom = 464.0
	online_button.add_theme_font_size_override("font_size", 18)
	online_button.pressed.connect(func() -> void:
		online_toggled.emit())
	add_child(online_button)
	_session_buttons.append(online_button)
	# Live doors (parity landing): NEWS / FEEDBACK /
	# CREDITS / DONATE down the left stack, plain words,
	# touch-sized. NEWS carries the unread count.
	var live_rows: Array = [
		["news", "NEWS", Color(0.35, 0.75, 0.95),
			"News — word from the grower"],
		["feedback", "FEEDBACK", Color(0.65, 0.50, 0.95),
			"Feedback — tell the grower"],
		["credits", "CREDITS", Color(0.40, 0.85, 0.80),
			"Credits — who grew this"],
		["donate", "DONATE", Color(0.95, 0.50, 0.60),
			"Donate — support BioForge"],
	]
	var live_y := 258.0
	for row: Array in live_rows:
		var live_button := Button.new()
		live_button.text = String(row[1])
		live_button.tooltip_text = String(row[3])
		BioForgeHudStyle.dress(live_button, row[2])
		live_button.offset_left = 24.0
		live_button.offset_right = 184.0
		live_button.offset_top = live_y
		live_button.offset_bottom = live_y + 38.0
		live_button.add_theme_font_size_override(
			"font_size", 16)
		var section := String(row[0])
		live_button.pressed.connect(func() -> void:
			live_requested.emit(section))
		add_child(live_button)
		_session_buttons.append(live_button)
		if section == "news":
			_news_button = live_button
		live_y += 42.0
	forge_panel = BioForgeForgePanel.new()
	add_child(forge_panel)
	base_panel = BioForgeBasePanel.new()
	add_child(base_panel)
	codex_panel = BioForgeCodexPanel.new()
	add_child(codex_panel)
	tutorial_panel = BioForgeTutorialPanel.new()
	add_child(tutorial_panel)
	minimap_panel = BioForgeMinimapPanel.new()
	add_child(minimap_panel)
	quest_panel = BioForgeQuestPanel.new()
	add_child(quest_panel)
	add_child(quest_panel.tracker_card())
	multiplayer_panel = BioForgeMultiplayerPanel.new()
	add_child(multiplayer_panel)
	# Blueprint bar (batch 5): prev/next + selected grown
	# structure, the touch path for wheel/Up/Down cycling.
	# Shown while the builder (or a hand-placeable glove
	# blueprint) is active; validity word rides the label.
	_blueprint_bar = HBoxContainer.new()
	_blueprint_bar.anchor_left = 0.5
	_blueprint_bar.anchor_right = 0.5
	_blueprint_bar.offset_left = -330.0
	_blueprint_bar.offset_right = 330.0
	_blueprint_bar.offset_top = 24.0
	_blueprint_bar.offset_bottom = 76.0
	_blueprint_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_blueprint_bar.add_theme_constant_override("separation", 8)
	add_child(_blueprint_bar)
	var prev_button := Button.new()
	prev_button.icon = BioForgeHudIcons.icon(
		"chevron_left", Color(0.85, 0.95, 1.0))
	prev_button.expand_icon = true
	prev_button.tooltip_text = "Previous blueprint"
	prev_button.custom_minimum_size = Vector2(56, 48)
	prev_button.add_theme_font_size_override("font_size", 20)
	prev_button.pressed.connect(func() -> void:
		blueprint_cycle.emit(-1))
	_blueprint_bar.add_child(prev_button)
	_blueprint_label = Label.new()
	_blueprint_label.custom_minimum_size = Vector2(420, 48)
	_blueprint_label.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	_blueprint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_blueprint_label.add_theme_font_size_override("font_size", 18)
	_blueprint_label.add_theme_stylebox_override(
		"normal", BioForgeHudStyle.glass_box(Color(0.65, 0.45, 0.95)))
	_blueprint_bar.add_child(_blueprint_label)
	var next_button := Button.new()
	next_button.icon = BioForgeHudIcons.icon(
		"chevron_right", Color(0.85, 0.95, 1.0))
	next_button.expand_icon = true
	next_button.tooltip_text = "Next blueprint"
	next_button.custom_minimum_size = Vector2(56, 48)
	next_button.add_theme_font_size_override("font_size", 20)
	next_button.pressed.connect(func() -> void:
		blueprint_cycle.emit(1))
	_blueprint_bar.add_child(next_button)
	_blueprint_bar.visible = false
	# Carry banner (batch 5 movable vaults): what is on
	# your back, and the touch cancel that puts it home.
	_carry_banner = HBoxContainer.new()
	_carry_banner.anchor_left = 0.5
	_carry_banner.anchor_right = 0.5
	_carry_banner.offset_left = -330.0
	_carry_banner.offset_right = 330.0
	_carry_banner.offset_top = 84.0
	_carry_banner.offset_bottom = 136.0
	_carry_banner.alignment = BoxContainer.ALIGNMENT_CENTER
	_carry_banner.add_theme_constant_override("separation", 8)
	add_child(_carry_banner)
	_carry_label = Label.new()
	_carry_label.custom_minimum_size = Vector2(430, 48)
	_carry_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_carry_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_carry_label.add_theme_font_size_override("font_size", 17)
	_carry_label.add_theme_stylebox_override(
		"normal", BioForgeHudStyle.glass_box(Color(0.95, 0.70, 0.30)))
	_carry_banner.add_child(_carry_label)
	var cancel_button := Button.new()
	cancel_button.text = "Put it back"
	cancel_button.custom_minimum_size = Vector2(140, 48)
	cancel_button.pressed.connect(func() -> void:
		carry_cancelled.emit())
	_carry_banner.add_child(cancel_button)
	_carry_banner.visible = false
	# Tool bar (slice 8 batch 3): seven gauntlet slots,
	# web keys 1-7 and touch tiles the same verb. Locked
	# slots stand dimmed; selecting one refuses in main
	# with the web's words. The readout names the active
	# tool's loaded stock (seed / fertilizer on the trowel).
	var bar := HBoxContainer.new()
	_tool_bar = bar
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -340.0
	bar.offset_right = 340.0
	bar.offset_top = -118.0
	bar.offset_bottom = -50.0
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	for index in range(TOOL_TILES.size()):
		var row: Array = TOOL_TILES[index]
		var accent := Color.html(String(row[4]))
		var button := Button.new()
		button.custom_minimum_size = Vector2(88, 68)
		button.tooltip_text = String(row[2]) + " [" \
			+ str(index + 1) + "]\n" + String(row[3])
		BioForgeHudStyle.dress_tile(button, accent, false, true)
		var face := TextureRect.new()
		face.texture = BioForgeHudIcons.icon(
			String(row[0]), accent)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.set_anchors_preset(Control.PRESET_CENTER_TOP)
		face.offset_left = -19.0
		face.offset_right = 19.0
		face.offset_top = 5.0
		face.offset_bottom = 43.0
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(face)
		var caption := Label.new()
		caption.text = str(index + 1) + " " + String(row[1])
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 12)
		caption.add_theme_color_override("font_color",
			Color(0.88, 0.93, 1.0))
		caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		caption.offset_left = -44.0
		caption.offset_right = 44.0
		caption.offset_top = -24.0
		caption.offset_bottom = -4.0
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(caption)
		var slot_index := index
		button.pressed.connect(func() -> void:
			tool_selected.emit(slot_index))
		bar.add_child(button)
		_tool_buttons.append(button)
		_tool_icons.append(face)
		_tool_captions.append(caption)
	_tool_readout = Label.new()
	_tool_readout.anchor_left = 0.5
	_tool_readout.anchor_right = 0.5
	_tool_readout.anchor_top = 1.0
	_tool_readout.anchor_bottom = 1.0
	_tool_readout.offset_left = -350.0
	_tool_readout.offset_right = 350.0
	_tool_readout.offset_top = -152.0
	_tool_readout.offset_bottom = -122.0
	_tool_readout.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	_tool_readout.add_theme_font_size_override("font_size", 16)
	_tool_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_readout.add_theme_stylebox_override(
		"normal", BioForgeHudStyle.glass_box(Color(0.25, 0.75, 0.85)))
	add_child(_tool_readout)
	# Left Hand tile (batch 4): tap cycles owned pieces
	# forward — the touch path for CTRL+wheel. The tile
	# names the held piece and its state word.
	_left_hand_button = Button.new()
	_left_hand_button.text = "LEFT HAND — empty"
	_left_hand_button.icon = BioForgeHudIcons.icon(
		"hand", Color(0.62, 0.70, 0.80))
	_left_hand_button.expand_icon = true
	_left_hand_button.tooltip_text = "Left Hand — click or Ctrl+wheel to cycle the hand"
	BioForgeHudStyle.dress(_left_hand_button,
		Color(0.45, 0.55, 0.68))
	_left_hand_button.anchor_top = 1.0
	_left_hand_button.anchor_bottom = 1.0
	_left_hand_button.offset_left = 24.0
	_left_hand_button.offset_right = 324.0
	_left_hand_button.offset_top = -220.0
	_left_hand_button.offset_bottom = -156.0
	_left_hand_button.add_theme_font_size_override("font_size", 16)
	_left_hand_button.pressed.connect(func() -> void:
		left_hand_tapped.emit())
	add_child(_left_hand_button)
	# BRACE hold (batch 4): touch raise, same state the
	# right mouse drives. Shown while a shield is held.
	_brace_button = Button.new()
	_brace_button.text = "BRACE"
	_brace_button.icon = BioForgeHudIcons.icon(
		"shield", Color(1.0, 0.55, 0.65))
	_brace_button.expand_icon = true
	_brace_button.tooltip_text = "Hold to raise the shield"
	BioForgeHudStyle.dress(_brace_button, Color(0.95, 0.35, 0.45))
	_brace_button.anchor_left = 1.0
	_brace_button.anchor_right = 1.0
	_brace_button.anchor_top = 1.0
	_brace_button.anchor_bottom = 1.0
	_brace_button.offset_left = -154.0
	_brace_button.offset_right = -24.0
	_brace_button.offset_top = -276.0
	_brace_button.offset_bottom = -212.0
	_brace_button.add_theme_font_size_override("font_size", 18)
	_brace_button.visible = false
	_brace_button.button_down.connect(func() -> void:
		brace_changed.emit(true))
	_brace_button.button_up.connect(func() -> void:
		brace_changed.emit(false))
	add_child(_brace_button)
	# Water stance seat (batch 4): present only while the
	# stance matters, naming the OTHER mode (web hint).
	_stance_button = Button.new()
	_stance_button.anchor_left = 0.5
	_stance_button.anchor_right = 0.5
	_stance_button.anchor_top = 1.0
	_stance_button.anchor_bottom = 1.0
	_stance_button.offset_left = -150.0
	_stance_button.offset_right = 150.0
	_stance_button.offset_top = -232.0
	_stance_button.offset_bottom = -196.0
	_stance_button.add_theme_font_size_override("font_size", 16)
	_stance_button.visible = false
	_stance_button.pressed.connect(func() -> void:
		stance_tapped.emit())
	add_child(_stance_button)
	# Radar readout (batch 4): nearest-ping text until the
	# minimap panel lands (named seam).
	_radar_label = Label.new()
	_radar_label.offset_left = 24.0
	_radar_label.offset_top = 228.0
	_radar_label.offset_right = 640.0
	_radar_label.offset_bottom = 254.0
	_radar_label.add_theme_font_size_override("font_size", 15)
	_radar_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar_label.visible = false
	_radar_label.add_theme_stylebox_override(
		"normal", BioForgeHudStyle.glass_box(Color(0.35, 0.85, 0.95)))
	add_child(_radar_label)


## Left Hand tile text + BRACE visibility from main.
## The tile wears the held thing's face, web parity:
## shield rose, lantern cyan, empty hand slate.
func set_left_hand(text: String, shield_held: bool,
		held_kind: String = "") -> void:
	# Caption is the held piece alone — the full
	# "LEFT HAND —" prefix squeezed the face out of
	# the tile; the tooltip carries the full label.
	_left_hand_button.text = text.trim_prefix(
		"LEFT HAND — ") if not text.ends_with("empty") \
		else text
	_left_hand_button.tooltip_text = text \
		+ " — click or Ctrl+wheel to cycle the hand"
	_brace_button.visible = shield_held
	if shield_held:
		_left_hand_button.icon = BioForgeHudIcons.icon(
			"shield", Color(1.0, 0.55, 0.65))
		BioForgeHudStyle.dress(_left_hand_button,
			Color(0.95, 0.35, 0.45))
	elif held_kind == "lantern":
		_left_hand_button.icon = BioForgeHudIcons.icon(
			"lantern", Color(0.40, 0.90, 1.0))
		BioForgeHudStyle.dress(_left_hand_button,
			Color(0.20, 0.75, 0.95))
	else:
		_left_hand_button.icon = BioForgeHudIcons.icon(
			"hand", Color(0.62, 0.70, 0.80))
		BioForgeHudStyle.dress(_left_hand_button,
			Color(0.45, 0.55, 0.68))


## Stance hint/button, "" hides it.
func set_stance_hint(text: String) -> void:
	_stance_button.text = text
	_stance_button.visible = not text.is_empty()
	_stance_button.icon = BioForgeHudIcons.icon(
		"droplet" if text.to_lower().contains("swim")
		else "move", Color(0.45, 0.90, 1.0))
	_stance_button.expand_icon = true
	BioForgeHudStyle.dress(_stance_button, Color(0.25, 0.70, 0.95))


## Minimap snapshot from main (parity landing 2); the
## nearest-ping text rides its footer now.
func set_minimap(snapshot: Dictionary) -> void:
	minimap_panel.set_snapshot(snapshot)


func set_radar(text: String) -> void:
	_radar_label.text = text
	# The glass backing must not stand empty.
	_radar_label.visible = not text.is_empty()


## Blueprint bar text/visibility from main (batch 5).
func set_blueprint(text: String, shown: bool) -> void:
	_blueprint_label.text = text
	_blueprint_bar.visible = shown


## Carry banner text; "" hides it (batch 5).
func set_carry(text: String) -> void:
	_carry_label.text = text
	_carry_banner.visible = not text.is_empty()


func set_status(text: String) -> void:
	_status.text = text


func set_zone_label(text: String) -> void:
	_zone_label.text = text


func set_vitals(health: float, stamina: float) -> void:
	_health_bar.value = health
	_stamina_bar.value = stamina


## Doorway prompt text, or "" to hide prompt + USE button.
func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = not text.is_empty()
	_use_button.visible = not text.is_empty()


## Render the tool bar, web tile parity: the drawn
## weapon's face on slot 7, a lock face on slots whose
## module is not grafted, the active tile lit in its
## tool colour. Readout text from main (loaded stock).
func set_tools(
	active_index: int, unlocked: Array, readout: String,
	striker_ranged: bool = false
) -> void:
	for index in range(_tool_buttons.size()):
		var row: Array = TOOL_TILES[index]
		var accent := Color.html(String(row[4]))
		var locked := not unlocked.has(index)
		var active := index == active_index
		BioForgeHudStyle.dress_tile(
			_tool_buttons[index], accent, active, locked)
		var face_name := String(row[0])
		if index == 6 and striker_ranged:
			face_name = "target"
		if locked:
			_tool_icons[index].texture = BioForgeHudIcons.icon(
				"lock", Color(0.45, 0.52, 0.62))
			_tool_buttons[index].tooltip_text = String(row[2]) \
				+ " [" + str(index + 1) + "] — locked\n" \
				+ "Craft its module at the Bio-Forge to " \
				+ "graft it onto your gauntlet."
		else:
			_tool_icons[index].texture = BioForgeHudIcons.icon(
				face_name, accent)
			_tool_buttons[index].tooltip_text = String(row[2]) \
				+ " [" + str(index + 1) + "]\n" + String(row[3])
		_tool_captions[index].add_theme_color_override(
			"font_color", Color(0.45, 0.52, 0.62) if locked
			else Color.WHITE if active
			else Color(0.88, 0.93, 1.0))
	_tool_readout.text = readout


func toggle_pouch() -> void:
	_pouch_panel.visible = not _pouch_panel.visible
	pouch_toggled.emit(_pouch_panel.visible)


func pouch_open() -> bool:
	return _pouch_panel.visible


## Render pouch contents: title carries tier + stack cap
## (the carrying law), lines are [item_id, count] in shelf
## order from BioForgeInventory.lines().
func set_pouch(title: String, lines: Array) -> void:
	_pouch_title.text = title
	for child: Node in _pouch_lines.get_children():
		if child != _pouch_title:
			_pouch_lines.remove_child(child)
			child.queue_free()
	for line: Array in lines:
		var item_id := String(line[0])
		var def := BioForgeItemData.def_of(item_id)
		var text := String(def.get("name", item_id)) \
			+ "  ×" + str(int(line[1]))
		# WORN state-word (batch 4 gear grammar), when
		# main supplies one as the line's third element.
		if line.size() > 2 and not String(line[2]).is_empty():
			text += "  · " + String(line[2])
		# Structure rows are blueprint selectors (batch 5,
		# web inventory click): tap to load the builder.
		if String(def.get("category", "")) == "structure":
			var button := Button.new()
			button.icon = BioForgeHudIcons.icon("box",
				def.get("color", Color.WHITE))
			button.expand_icon = true
			button.text = text + "  · blueprint"
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.custom_minimum_size = Vector2(0, 40)
			button.add_theme_font_size_override("font_size", 16)
			button.pressed.connect(func() -> void:
				blueprint_selected.emit(item_id))
			_pouch_lines.add_child(button)
			continue
		var row_box := HBoxContainer.new()
		row_box.add_theme_constant_override("separation", 8)
		var face := TextureRect.new()
		face.texture = BioForgeHudIcons.icon("leaf",
			def.get("color", Color.WHITE))
		face.custom_minimum_size = Vector2(22, 22)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row_box.add_child(face)
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override(
			"font_color", def.get("color", Color.WHITE))
		row_box.add_child(label)
		_pouch_lines.add_child(row_box)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		touch_look.emit(drag.relative)


func _on_move_button_down() -> void:
	touch_move_changed.emit(true)


func _on_move_button_up() -> void:
	touch_move_changed.emit(false)


func _on_jump_button_pressed() -> void:
	jump_requested.emit()


func _on_use_button_pressed() -> void:
	interact_requested.emit()


## Options PANELS shelf (slice 9): show/hide one piece
## of HUD furniture by its settings id. Unknown ids are
## ignored — a newer build's panel must not crash an
## older HUD.
func set_panel_visible(panel_id: String, shown: bool) -> void:
	var targets := {
		"vitals": [$Vitals],
		"zone": [_zone_label],
		"notifications": [_status],
		"controls": [$ControlsHint],
		"hotbar": [_tool_bar, _tool_readout, _left_hand_button],
		"reticle": [_crosshair],
	}
	for node: Control in targets.get(panel_id, []):
		node.visible = shown


## Session seats hide behind the start screen (slice 9):
## no SAVE before a world is attached.
func set_session_visible(shown: bool) -> void:
	for button: Button in _session_buttons:
		button.visible = shown


## The NEWS seat's unread dot, as a count in plain words.
func set_news_unread(count: int) -> void:
	if _news_button != null:
		_news_button.text = "NEWS" if count <= 0 \
			else "NEWS (" + str(count) + " new)"


## Panels main adds after _ready (start screen, options)
## wear the same button dress as the rest of the HUD.
func _on_child_entered(node: Node) -> void:
	if node is Control:
		(node as Control).theme = BioForgeHudStyle.theme()
