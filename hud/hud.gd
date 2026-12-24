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
## HUD finish (parity landing, 2026-12-20): consumable
## badges, the descriptor readout (hover / focus / tap
## + selection flash, web HUD.tsx), draggable furniture
## with device-local layout persistence + reset (web
## useHudLayout + HudPanel grips, hud/hud_layout.gd),
## small-screen chips (web useChipExpansion accordion),
## and the zone label capped clear of the session
## column. Desktop may exceed the phone; it never lags
## it — every verb here is a real Button, touch and
## mouse the same path.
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
## A panel's close badge: hide it (restorable from
## Options). Main persists the choice in settings.
signal panel_hide_requested(panel_id: String)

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
var _quicknav_buttons: Array[Button] = []
# MENU fold (Adam 2026-12-23, option B out of the
# pocket): play doors stand in the rail, session
# doors fold behind one MENU seat on desktop.
var _menu_button: Button
var _menu_open := false
var _news_unread := 0
var _tool_badges: Array[Label] = []
var _tool_dots: Array[Label] = []
var _left_hand_badge: Label
var _graft_dot: Label
var _lodestone_dot: Label
# Descriptor readout state (web hovered/flash pairs).
var _descriptor: PanelContainer
var _descriptor_icon: TextureRect
var _descriptor_title: Label
var _descriptor_body: Label
var _descriptor_extra: Label
var _hovered_tool := -1
var _flash_tool := -1
var _flash_tool_left := 0.0
var _hovered_hand := false
var _flash_hand := false
var _flash_hand_left := 0.0
var _active_tool_index := -1
var _descriptor_extras: Dictionary = {}
var _descriptor_tiers: Dictionary = {}
var _striker_label := ""
var _striker_desc := ""
var _hand_descriptor := ""
var _hand_seen := false
var _hand_last_text := ""
# Draggable furniture + layout persistence.
var _layout := BioForgeHudLayout.new()
var _drag_groups: Dictionary = {}
var _applied_offsets: Dictionary = {}
var _panel_shown: Dictionary = {}
var _session_shown := true
var _viewport_size := Vector2(1152, 648)
var _resize_tick := 0
var _healed_at_tick: Dictionary = {}
var _drag_id := ""
var _drag_start := Vector2.ZERO
var _drag_base := Vector2.ZERO
var _drag_moved := false
# Small-screen chips (accordion: one card open).
var _expanded_chip := ""
var _chips: Dictionary = {}
var _collapse_button: Button
var _health_now := 100.0
var _stamina_now := 100.0
# Adam 2026-12-23 HUD-in-the-way pass: notifications
# pop up then quietly retire; touch seats belong to
# touch/small screens, not the desktop picture.
var _status_left := 0.0
# Quiet furniture (Adam 2026-12-23, option A; B MENU
# fold landed the same evening): grips/close badges are
# edit-mode only, the controls hint retires itself,
# vitals are slim wordless bars, the zone line is
# place + day/time, the tracker rests at one line.
const CONTROLS_HINT_SECONDS := 60.0
var _controls_left := CONTROLS_HINT_SECONDS
var _touch_seen := false
var _prompt_text := ""
var _shield_held := false


func _ready() -> void:
	# Title lives on the start screen, not in play.
	($Title as Label).visible = false
	# Vitals: colour carries it — slim bars, no words
	# standing over them (tooltips keep the names).
	($Vitals/HealthLabel as Label).visible = false
	($Vitals/StaminaLabel as Label).visible = false
	_health_bar.tooltip_text = "Health"
	_stamina_bar.tooltip_text = "Stamina"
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
	_prompt.clip_text = true
	_prompt.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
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
	# Title row stands outside the scroll so the close X
	# is always reachable, however long the pouch list is.
	var pouch_box := VBoxContainer.new()
	pouch_box.add_theme_constant_override("separation", 6)
	_pouch_panel.add_child(pouch_box)
	var pouch_title_row := HBoxContainer.new()
	pouch_title_row.add_theme_constant_override("separation", 8)
	pouch_box.add_child(pouch_title_row)
	_pouch_title = Label.new()
	_pouch_title.add_theme_font_size_override("font_size", 20)
	_pouch_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pouch_title_row.add_child(_pouch_title)
	var pouch_close := Button.new()
	pouch_close.name = "PouchCloseButton"
	pouch_close.text = "✕"
	pouch_close.tooltip_text = "Close (Esc)"
	pouch_close.custom_minimum_size = Vector2(44, 44)
	pouch_close.add_theme_font_size_override("font_size", 20)
	pouch_close.pressed.connect(close_pouch)
	pouch_title_row.add_child(pouch_close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pouch_box.add_child(scroll)
	_pouch_lines = VBoxContainer.new()
	_pouch_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_pouch_lines)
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
	_quicknav_buttons.append(pouch_button)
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
	_quicknav_buttons.append(forge_button)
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
	codex_button.tooltip_text = "The Codex — life you know, by hand and by scanner"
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
	# Play door (MENU fold): stands in the rail.
	_quicknav_buttons.append(codex_button)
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
	# Play door (MENU fold): stands in the rail.
	_quicknav_buttons.append(quest_button)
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
		# Right-rail anchors like every other door:
		# without them the rail sizing's negative
		# offsets parked these four off-screen left
		# (found in the MENU-open proof frame).
		live_button.anchor_left = 1.0
		live_button.anchor_right = 1.0
		live_button.offset_left = -184.0
		live_button.offset_right = -24.0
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
	# MENU seat (Adam 2026-12-23: "The pouch - online
	# bits, those could all fit nicely onto one HUD
	# element"): desktop rail rests at five seats —
	# Pouch, Forge, Codex, Quests, MENU — and the
	# eight session doors (Save, Options, How,
	# Online, News, Feedback, Credits, Donate) open
	# under MENU. Small screens keep their MENU chip
	# shape; this seat stands down there so there is
	# never a MENU inside the MENU.
	_menu_button = Button.new()
	_menu_button.text = "MENU ▸"
	_menu_button.tooltip_text = \
		"Menu — save, options, how, online, news"
	BioForgeHudStyle.dress(_menu_button,
		Color(0.55, 0.65, 0.95))
	_menu_button.anchor_left = 1.0
	_menu_button.anchor_right = 1.0
	_menu_button.offset_left = -184.0
	_menu_button.offset_right = -24.0
	_menu_button.offset_top = 472.0
	_menu_button.offset_bottom = 520.0
	_menu_button.add_theme_font_size_override(
		"font_size", 18)
	_menu_button.pressed.connect(toggle_menu)
	add_child(_menu_button)
	# Choosing a session door folds the menu back —
	# the door's own handler runs first (connected
	# above), the fold second.
	for button: Button in _session_buttons:
		button.pressed.connect(_fold_menu)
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
		# No native tooltip: the descriptor readout is
		# the game's own panel (web law), raised by
		# hover, keyboard focus, and tap alike.
		button.tooltip_text = ""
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
		# Consumable badge (web tileBadgeCount): how many
		# of the thing this tile SPENDS are left, bottom-
		# right; red at 0, amber at 1 (your last one).
		var badge := Label.new()
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 12)
		badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_left = -34.0
		badge.offset_right = -3.0
		badge.offset_top = -22.0
		badge.offset_bottom = -3.0
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.visible = false
		button.add_child(badge)
		_tool_badges.append(badge)
		# Active glow dot (web), top-right in tool colour.
		var dot := Label.new()
		dot.text = "●"
		dot.add_theme_font_size_override("font_size", 13)
		dot.add_theme_color_override("font_color", accent)
		dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		dot.offset_left = -18.0
		dot.offset_right = -2.0
		dot.offset_top = -4.0
		dot.offset_bottom = 14.0
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.visible = false
		button.add_child(dot)
		_tool_dots.append(dot)
		var slot_index := index
		button.mouse_entered.connect(func() -> void:
			_hovered_tool = slot_index
			_refresh_descriptor())
		button.mouse_exited.connect(func() -> void:
			if _hovered_tool == slot_index:
				_hovered_tool = -1
			_refresh_descriptor())
		button.focus_entered.connect(func() -> void:
			_hovered_tool = slot_index
			_refresh_descriptor())
		button.focus_exited.connect(func() -> void:
			if _hovered_tool == slot_index:
				_hovered_tool = -1
			_refresh_descriptor())
		button.pressed.connect(func() -> void:
			# Tap speaks even when re-tapping the active
			# tile — touch has no hover (web flash).
			_flash_descriptor_tool(slot_index)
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
	# names the held piece and its state word. It sits
	# BESIDE the toolbar as one more tile in the row
	# (Adam 2026-12-23), not alone bottom-left; exact
	# seat is _size_furniture's, with the bar.
	_left_hand_button = Button.new()
	_left_hand_button.text = "LEFT HAND"
	_left_hand_button.icon = BioForgeHudIcons.icon(
		"hand", Color(0.62, 0.70, 0.80))
	_left_hand_button.expand_icon = true
	# Same face-over-caption grammar as the tool tiles:
	# the hand is one tile among equals (Adam
	# 2026-12-23), not a wide labelled slab.
	_left_hand_button.icon_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	_left_hand_button.vertical_icon_alignment = \
		VERTICAL_ALIGNMENT_TOP
	_left_hand_button.alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	_left_hand_button.tooltip_text = ""
	_left_hand_button.clip_text = true
	_left_hand_button.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
	BioForgeHudStyle.dress(_left_hand_button,
		Color(0.45, 0.55, 0.68))
	_left_hand_button.anchor_left = 0.5
	_left_hand_button.anchor_right = 0.5
	_left_hand_button.anchor_top = 1.0
	_left_hand_button.anchor_bottom = 1.0
	_left_hand_button.offset_left = -436.0
	_left_hand_button.offset_right = -348.0
	_left_hand_button.offset_top = -118.0
	_left_hand_button.offset_bottom = -50.0
	_left_hand_button.add_theme_font_size_override("font_size", 12)
	_left_hand_button.add_theme_constant_override(
		"icon_max_width", 38)
	_left_hand_badge = Label.new()
	_left_hand_badge.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_CENTER
	_left_hand_badge.add_theme_font_size_override("font_size", 12)
	# Top-left, clear of the caption: bottom-right sat
	# on the caption's last letter at tile width.
	_left_hand_badge.set_anchors_preset(
		Control.PRESET_TOP_LEFT)
	_left_hand_badge.offset_left = 4.0
	_left_hand_badge.offset_right = 36.0
	_left_hand_badge.offset_top = 4.0
	_left_hand_badge.offset_bottom = 24.0
	_left_hand_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_hand_badge.visible = false
	_left_hand_button.add_child(_left_hand_badge)
	# Graft dot (rose, top-right) + lodestone dot (cyan,
	# bottom-left) — web's held-shield marks.
	_graft_dot = Label.new()
	_graft_dot.text = "●"
	_graft_dot.add_theme_font_size_override("font_size", 14)
	_graft_dot.add_theme_color_override("font_color",
		Color(0.98, 0.45, 0.55))
	_graft_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_graft_dot.offset_left = -20.0
	_graft_dot.offset_right = -4.0
	_graft_dot.offset_top = -4.0
	_graft_dot.offset_bottom = 16.0
	_graft_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graft_dot.visible = false
	_left_hand_button.add_child(_graft_dot)
	_lodestone_dot = Label.new()
	_lodestone_dot.text = "●"
	_lodestone_dot.add_theme_font_size_override("font_size", 14)
	_lodestone_dot.add_theme_color_override("font_color",
		Color(0.40, 0.90, 1.0))
	_lodestone_dot.set_anchors_preset(
		Control.PRESET_BOTTOM_LEFT)
	_lodestone_dot.offset_left = 4.0
	_lodestone_dot.offset_right = 20.0
	_lodestone_dot.offset_top = -20.0
	_lodestone_dot.offset_bottom = -2.0
	_lodestone_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lodestone_dot.visible = false
	_left_hand_button.add_child(_lodestone_dot)
	_left_hand_button.mouse_entered.connect(func() -> void:
		_hovered_hand = true
		_refresh_descriptor())
	_left_hand_button.mouse_exited.connect(func() -> void:
		_hovered_hand = false
		_refresh_descriptor())
	_left_hand_button.focus_entered.connect(func() -> void:
		_hovered_hand = true
		_refresh_descriptor())
	_left_hand_button.focus_exited.connect(func() -> void:
		_hovered_hand = false
		_refresh_descriptor())
	_left_hand_button.pressed.connect(func() -> void:
		_flash_descriptor_hand()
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
	_build_descriptor()
	_build_chips()
	_register_furniture()
	# Zone/status words ride glass and wrap inside a
	# capped width — the label can never run under the
	# session column again (audit fidelity gap).
	_zone_label.add_theme_stylebox_override(
		"normal", BioForgeHudStyle.glass_box(Color(0.25, 0.75, 0.85)))
	_zone_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_zone_label.clip_text = true
	_zone_label.max_lines_visible = 1
	_zone_label.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
	_zone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.add_theme_stylebox_override(
		"normal", BioForgeHudStyle.glass_box(Color(0.45, 0.60, 0.75)))
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	_status.clip_text = true
	_status.max_lines_visible = 1
	_status.text_overrun_behavior = \
		TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	get_tree().root.size_changed.connect(_on_root_resized)
	apply_responsive(get_viewport().get_visible_rect().size)


## Left Hand tile text + BRACE visibility from main.
## The tile wears the held thing's face, web parity:
## shield rose, lantern cyan, empty hand slate.
func set_left_hand(text: String, shield_held: bool,
		held_kind: String = "", badge_count: int = -1,
		descriptor: String = "", grafted: bool = false,
		lodestone: bool = false) -> void:
	# Caption is one tile word, like the tools' GLOVE /
	# TROWEL: the tile is exactly a tool tile's size
	# now (Adam 2026-12-23), so the held piece's full
	# name lives in the descriptor, not squeezed here.
	if text.ends_with("empty"):
		_left_hand_button.text = "LEFT HAND"
	elif shield_held:
		_left_hand_button.text = "SHIELD"
	elif held_kind == "lantern":
		_left_hand_button.text = "LAMP"
	else:
		_left_hand_button.text = text.trim_prefix(
			"LEFT HAND — ").to_upper()
	_left_hand_button.tooltip_text = ""
	_hand_descriptor = descriptor
	# Cycling the hand flashes its descriptor (web) —
	# on CHANGE only; the first render must not shout
	# "Left Hand: empty" over the spawn.
	if _hand_seen and text != _hand_last_text:
		_flash_descriptor_hand()
	_hand_seen = true
	_hand_last_text = text
	_shield_held = shield_held
	_refresh_touch_seats()
	_set_badge(_left_hand_badge, badge_count)
	_graft_dot.visible = grafted
	_lodestone_dot.visible = lodestone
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
	_refresh_descriptor()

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
	# Options radar switch gates the panel; main
	# re-feeds the snapshot every refresh, so showing
	# it again needs no stored copy here.
	minimap_panel.set_snapshot(
		snapshot if _panel_is_shown("radar") else {})


func set_radar(text: String) -> void:
	_radar_label.text = text
	# The glass backing must not stand empty.
	_radar_label.visible = not text.is_empty()


## Blueprint bar text/visibility from main (batch 5).
func set_blueprint(text: String, shown: bool) -> void:
	_blueprint_label.text = text
	_blueprint_bar.visible = shown
	_cap_top_labels()


## Carry banner text; "" hides it (batch 5).
func set_carry(text: String) -> void:
	_carry_label.text = text
	_carry_banner.visible = not text.is_empty()


## Hand-sensation toast (Adam 2026-12-21): top of the
## screen, quiet, self-retiring — the hand noticing,
## never a quest card. Main decides when; this only
## shows and fades.
var _toast_label: Label
var _toast_left := 0.0


func show_toast(text: String) -> void:
	if _toast_label == null:
		_toast_label = Label.new()
		_toast_label.anchor_left = 0.5
		_toast_label.anchor_right = 0.5
		_toast_label.offset_left = -360.0
		_toast_label.offset_right = 360.0
		_toast_label.offset_top = 54.0
		_toast_label.offset_bottom = 110.0
		_toast_label.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
		_toast_label.autowrap_mode = \
			TextServer.AUTOWRAP_WORD_SMART
		_toast_label.add_theme_font_size_override(
			"font_size", 18)
		_toast_label.add_theme_color_override(
			"font_color", Color(0.82, 0.86, 0.80))
		_toast_label.mouse_filter = \
			Control.MOUSE_FILTER_IGNORE
		add_child(_toast_label)
	_toast_label.text = text
	_toast_label.modulate.a = 1.0
	_toast_label.visible = true
	_toast_left = 6.0



func set_status(text: String) -> void:
	_status.text = text
	# Pop up, then quietly go away (Adam 2026-12-23,
	# harvest line): a notification is news, not
	# furniture. Empty text retires it at once.
	_status_left = 5.5 if not text.is_empty() else 0.0
	_status.modulate.a = 1.0
	_status.visible = _panel_is_shown("notifications") \
		and _status_left > 0.0
	_cap_top_labels()


## Zone line at rest: place + coords + day/time (and
## a called/warded mark). The identifier sentence
## teaches once in How, not standing in play.
static func quiet_zone_text(text: String) -> String:
	var keep: Array[String] = []
	var parts := text.split(" · ")
	for i in range(parts.size()):
		var part := String(parts[i]).strip_edges()
		if i == 0 or (part.begins_with("Zone ") \
				and part.length() > 5 \
				and (part.substr(5, 1).is_valid_int() \
					or part.substr(5, 1) == "-")) \
				or part.begins_with("Day ") \
				or part.begins_with("Depth ") \
				or part.contains("country here is") \
				or (part.contains(":") \
					and part.length() <= 5):
			keep.append(part)
	return " · ".join(keep)


func set_zone_label(text: String) -> void:
	_zone_label.text = quiet_zone_text(text)
	_cap_top_labels()
	_refresh_chip_texts()


func set_vitals(health: float, stamina: float) -> void:
	_health_bar.value = health
	_stamina_bar.value = stamina
	_health_now = health
	_stamina_now = stamina
	_refresh_chip_texts()


## Doorway prompt text, or "" to hide prompt + USE button.
func set_prompt(text: String) -> void:
	_prompt_text = text
	_prompt.text = text
	_prompt.visible = not text.is_empty()
	_size_prompt_and_readout()
	_refresh_touch_seats()


## Render the tool bar, web tile parity: the drawn
## weapon's face on slot 7, a lock face on slots whose
## module is not grafted, the active tile lit in its
## tool colour. Readout text from main (loaded stock).
func set_tools(
	active_index: int, unlocked: Array, readout: String,
	striker_ranged: bool = false, info: Dictionary = {}
) -> void:
	# info (main, from live pouch counts): badges
	# {index: count}, extras {index: descriptor line},
	# tiers {index: module line}, striker_label/desc.
	var badges: Dictionary = info.get("badges", {})
	_descriptor_extras = info.get("extras", {})
	_descriptor_tiers = info.get("tiers", {})
	_striker_label = String(info.get("striker_label", ""))
	_striker_desc = String(info.get("striker_desc", ""))
	# Immersion (Adam 2026-12-21): locked bits are not
	# visible yet — hidden, not padlocked; visible tiles
	# reorder to wake order and captions carry the
	# need-key main computed (Striker keeps 7).
	var visible_order: Array = info.get(
		"visible_order", unlocked)
	var keys: Dictionary = info.get("keys", {})
	for position in range(visible_order.size()):
		_tool_bar.move_child(
			_tool_buttons[int(visible_order[position])],
			position)
	for index in range(_tool_buttons.size()):
		var row: Array = TOOL_TILES[index]
		var accent := Color.html(String(row[4]))
		var locked := not unlocked.has(index)
		_tool_buttons[index].visible = not locked
		if keys.has(index):
			_tool_captions[index].text = str(
				int(keys[index])) + " " + String(row[1])
		var active := index == active_index
		BioForgeHudStyle.dress_tile(
			_tool_buttons[index], accent, active, locked)
		var face_name := String(row[0])
		if index == 6 and striker_ranged:
			face_name = "target"
		if locked:
			_tool_icons[index].texture = BioForgeHudIcons.icon(
				"lock", Color(0.45, 0.52, 0.62))
		else:
			_tool_icons[index].texture = BioForgeHudIcons.icon(
				face_name, accent)
		_tool_buttons[index].tooltip_text = ""
		_tool_captions[index].add_theme_color_override(
			"font_color", Color(0.45, 0.52, 0.62) if locked
			else Color.WHITE if active
			else Color(0.88, 0.93, 1.0))
		_set_badge(_tool_badges[index],
			int(badges.get(index, -1)))
		_tool_dots[index].visible = active
	_tool_readout.text = readout
	if _tool_bar != null and _left_hand_button != null:
		_size_hotbar_row()
	_size_prompt_and_readout()
	# Selection flash (web): a NEW active tool speaks
	# for ~3 s. The first render stays quiet.
	if _active_tool_index >= 0 \
			and active_index != _active_tool_index:
		_flash_descriptor_tool(active_index)
	_active_tool_index = active_index
	_refresh_descriptor()

func toggle_pouch() -> void:
	_pouch_panel.visible = not _pouch_panel.visible
	pouch_toggled.emit(_pouch_panel.visible)


## The pouch X and Esc door: closing is idempotent, so
## a stray second press never reopens it by toggle.
func close_pouch() -> void:
	if not _pouch_panel.visible:
		return
	_pouch_panel.visible = false
	pouch_toggled.emit(false)


func pouch_open() -> bool:
	return _pouch_panel.visible


## Render pouch contents: title carries tier + stack cap
## (the carrying law), lines are [item_id, count] in shelf
## order from BioForgeInventory.lines().
func set_pouch(title: String, lines: Array) -> void:
	_pouch_title.text = title
	for child: Node in _pouch_lines.get_children():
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
		# Name in the item's colour; the count rides its
		# own badge in the consumable colour law (amber
		# at 1 — your last one), same as the hotbar.
		label.text = String(def.get("name", item_id))
		if line.size() > 2 and not String(line[2]).is_empty():
			label.text += "  · " + String(line[2])
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override(
			"font_color", def.get("color", Color.WHITE))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_box.add_child(label)
		var count_badge := Label.new()
		count_badge.custom_minimum_size = Vector2(44, 24)
		count_badge.horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
		count_badge.add_theme_font_size_override("font_size", 14)
		_set_badge(count_badge, int(line[1]))
		row_box.add_child(count_badge)
		_pouch_lines.add_child(row_box)



func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not _touch_seen:
		_touch_seen = true
		_refresh_touch_seats()
	# A grip drag owns its pointer: the same finger
	# must not also swing the camera (touch parity).
	if not _drag_id.is_empty():
		if event is InputEventMouseMotion:
			_drag_to((event as InputEventMouseMotion).position)
			return
		if event is InputEventScreenDrag:
			_drag_to((event as InputEventScreenDrag).position)
			return
		if event is InputEventMouseButton \
				and not (event as InputEventMouseButton).pressed:
			_end_drag()
			return
		if event is InputEventScreenTouch \
				and not (event as InputEventScreenTouch).pressed:
			_end_drag()
			return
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
	_panel_shown[panel_id] = shown
	if panel_id == "controls" and shown:
		# Re-asking for the hint earns it a fresh minute.
		_controls_left = CONTROLS_HINT_SECONDS
		($ControlsHint as Label).modulate.a = 1.0
	_refresh_furniture_visibility()

## Session seats hide behind the start screen (slice 9):
## no SAVE before a world is attached.
func set_session_visible(shown: bool) -> void:
	_session_shown = shown
	if not shown:
		# No open menu waiting behind the start screen.
		_menu_open = false
		_refresh_menu_label()
	_refresh_furniture_visibility()

## The NEWS seat's unread dot, as a count in plain
## words. The count also rides the folded MENU seat,
## so folding never hides unread news.
func set_news_unread(count: int) -> void:
	_news_unread = maxi(count, 0)
	if _news_button != null:
		_news_button.text = "NEWS" if count <= 0 \
			else "NEWS (" + str(count) + " new)"
	_refresh_menu_label()


## MENU seat words: ▸ folded, ▾ open, unread count
## while folded ("MENU ▸ (2 new)").
func _refresh_menu_label() -> void:
	if _menu_button == null:
		return
	var label := "MENU ▾" if _menu_open else "MENU ▸"
	if not _menu_open and _news_unread > 0:
		label += " (" + str(_news_unread) + " new)"
	_menu_button.text = label
	_menu_button.set_meta("rail_label", label)
	_menu_button.tooltip_text = \
		"Menu — fold the session doors back" \
		if _menu_open else \
		"Menu — save, options, how, online, news"


func menu_is_open() -> bool:
	return _menu_open


## Desktop MENU seat: open the session doors under
## it, or fold them away. Small screens never show
## this seat (their MENU chip does this job).
func toggle_menu() -> void:
	_menu_open = not _menu_open
	_refresh_menu_label()
	_size_furniture()
	_refresh_furniture_visibility()


func _fold_menu() -> void:
	if not _menu_open:
		return
	_menu_open = false
	_refresh_menu_label()
	_size_furniture()
	_refresh_furniture_visibility()


## Panels main adds after _ready (start screen, options)
## wear the same button dress as the rest of the HUD.
func _on_child_entered(node: Node) -> void:
	if node is Control:
		(node as Control).theme = BioForgeHudStyle.theme()


## --- HUD finish: badges, descriptor, drag, chips ---

## Consumable colour law (web countTextClass): 0 red
## (none left), 1 amber (your last one), else plain.
static func badge_color(count: int) -> Color:
	if count <= 0:
		return Color(0.97, 0.45, 0.45)
	if count == 1:
		return Color(0.98, 0.80, 0.35)
	return Color(0.89, 0.92, 0.95)


func _set_badge(badge: Label, count: int) -> void:
	if count < 0:
		badge.visible = false
		return
	badge.text = "×" + str(count)
	var color := badge_color(count)
	badge.add_theme_color_override("font_color", color)
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.02, 0.04, 0.07, 0.88)
	pill.border_color = Color(color.r, color.g, color.b, 0.65)
	pill.set_border_width_all(1)
	pill.set_corner_radius_all(6)
	badge.add_theme_stylebox_override("normal", pill)
	badge.visible = true


## Driven-test / parent readbacks (plain, no peeking
## at privates from outside the HUD's own door).
func tool_badge_text(index: int) -> String:
	if index < 0 or index >= _tool_badges.size():
		return ""
	return _tool_badges[index].text \
		if _tool_badges[index].visible else ""


func left_hand_badge_text() -> String:
	return _left_hand_badge.text \
		if _left_hand_badge.visible else ""


func descriptor_text() -> String:
	if _descriptor == null or not _descriptor.visible:
		return ""
	var parts: Array[String] = [_descriptor_title.text,
		_descriptor_body.text]
	if _descriptor_extra.visible:
		parts.append(_descriptor_extra.text)
	return "\n".join(parts)


func expanded_chip_id() -> String:
	return _expanded_chip


func hud_layout_offset(panel_id: String) -> Vector2:
	return _layout.offset_of(panel_id,
		BioForgeHudLayout.orientation_of(_viewport_size))


## Inject a layout store path (driven tests; a future
## per-world layout rides this same door).
func set_layout_store(path: String) -> void:
	_layout = BioForgeHudLayout.new(path)
	_apply_layout_offsets()
	_refresh_furniture_visibility()


## Options reset: every panel home, chips rested.
func reset_layout() -> void:
	_layout.reset_positions()
	_expanded_chip = ""
	_menu_open = false
	_refresh_menu_label()
	_healed_at_tick.clear()
	_apply_layout_offsets()
	_refresh_furniture_visibility()


## Small-screen shape: phone widths, short landscape
## phones whose height is the squeeze, and ANY
## portrait shape. Portrait must key off aspect, not
## pixel width: stretch=expand keeps the 1152-wide
## canvas in portrait and grows the height, so a
## phone/tablet held tall never trips a width check
## and used to wear the full desktop rail (Adam
## 2026-12-23: worse on phone/tablet).
static func is_small_screen(viewport_size: Vector2) -> bool:
	return viewport_size.y > viewport_size.x \
		or viewport_size.x < 820.0 \
		or viewport_size.y < 520.0


## Right-rail metrics, CSS-clamp style (Adam
## 2026-12-23: "this sure feels like a CSS job"):
## width/seat are viewport fractions with floors and
## caps, never one fixed 160x48 slab. Desktop rail
## tightens to ~144 wide, 38 seats; portrait rests
## as the MENU chip and its expanded stack is capped
## at 36% of the width with thumb-height seats.
## Numbers DRAFT for Adam's eye.
static func rail_metrics(viewport_size: Vector2) -> Dictionary:
	var portrait := viewport_size.y > viewport_size.x
	if is_small_screen(viewport_size):
		return {
			"width": clampf(viewport_size.x
				* (0.36 if portrait else 0.20),
				132.0, 176.0),
			"seat": 44.0,
			"gap": 4.0,
			"margin": 12.0,
			"top": 64.0,
			"font": 14,
		}
	return {
		"width": clampf(viewport_size.x * 0.125,
			136.0, 152.0),
		"seat": clampf(viewport_size.y * 0.056,
			36.0, 42.0),
		"gap": 6.0,
		"margin": 16.0,
		"top": 16.0,
		"font": 14,
	}


## The zone label's right bound: clear of the session
## column (rail width + margin + gap) on desktop; on
## small screens the session rests as a chip ABOVE the
## zone line, so the label may use the full width.
static func zone_label_max_right(viewport_size: Vector2) -> float:
	if is_small_screen(viewport_size):
		return viewport_size.x - 24.0
	var rail := rail_metrics(viewport_size)
	return viewport_size.x - float(rail["width"]) \
		- float(rail["margin"]) - 12.0


func _build_descriptor() -> void:
	_descriptor = PanelContainer.new()
	_descriptor.anchor_left = 0.5
	_descriptor.anchor_right = 0.5
	_descriptor.anchor_top = 1.0
	_descriptor.anchor_bottom = 1.0
	_descriptor.offset_left = -300.0
	_descriptor.offset_right = 300.0
	_descriptor.offset_top = -318.0
	_descriptor.offset_bottom = -238.0
	_descriptor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_descriptor.add_theme_stylebox_override("panel",
		BioForgeHudStyle.glass_box(Color(0.20, 0.75, 0.90)))
	add_child(_descriptor)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_descriptor.add_child(row)
	_descriptor_icon = TextureRect.new()
	_descriptor_icon.custom_minimum_size = Vector2(44, 44)
	_descriptor_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_descriptor_icon.stretch_mode = \
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_descriptor_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_descriptor_icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	_descriptor_title = Label.new()
	_descriptor_title.add_theme_font_size_override("font_size", 17)
	_descriptor_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(_descriptor_title)
	_descriptor_body = Label.new()
	_descriptor_body.add_theme_font_size_override("font_size", 14)
	_descriptor_body.add_theme_color_override("font_color",
		Color(0.82, 0.88, 0.94))
	_descriptor_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_descriptor_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(_descriptor_body)
	_descriptor_extra = Label.new()
	_descriptor_extra.add_theme_font_size_override("font_size", 13)
	_descriptor_extra.add_theme_color_override("font_color",
		Color(0.55, 0.90, 0.98))
	_descriptor_extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_descriptor_extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(_descriptor_extra)
	_descriptor.visible = false


func _flash_descriptor_tool(index: int) -> void:
	_flash_tool = index
	_flash_tool_left = 3.0
	_refresh_descriptor()


func _flash_descriptor_hand() -> void:
	_flash_hand = true
	_flash_hand_left = 3.0
	_refresh_descriptor()


## Precedence (web intent): the pointer is the
## player's attention, so a HOVER speaks first —
## hand or tool — and a flash speaks only when
## nothing is hovered. (The web render lets a tool
## flash shout over a hand hover; the comment above
## that code says the opposite, and the comment is
## right.)
func _refresh_descriptor() -> void:
	if _descriptor == null:
		return
	var tool_index := -1
	if not _hovered_hand:
		tool_index = _hovered_tool if _hovered_tool >= 0 \
			else _flash_tool
	if tool_index >= 0 and tool_index < TOOL_TILES.size():
		var row: Array = TOOL_TILES[tool_index]
		var accent := Color.html(String(row[4]))
		var label := String(row[2])
		var desc := String(row[3])
		if tool_index == 6 and not _striker_label.is_empty():
			label = _striker_label
			desc = _striker_desc
		var title := label + "  [" + str(tool_index + 1) + "]"
		if _hovered_tool < 0 and tool_index == _active_tool_index:
			title += "  · EQUIPPED"
		_descriptor_title.text = title
		_descriptor_body.text = desc
		_descriptor_icon.texture = BioForgeHudIcons.icon(
			String(row[0]), accent)
		var extra_lines: Array[String] = []
		var tier := String(_descriptor_tiers.get(tool_index, ""))
		if not tier.is_empty():
			extra_lines.append(tier)
		var extra := String(_descriptor_extras.get(tool_index, ""))
		if not extra.is_empty():
			extra_lines.append(extra)
		_descriptor_extra.text = "\n".join(extra_lines)
		_descriptor_extra.visible = not extra_lines.is_empty()
		_descriptor.visible = true
		_tool_readout.visible = false
		return
	if _hovered_hand or _flash_hand:
		_descriptor_title.text = _hand_last_text \
			if not _hand_last_text.is_empty() \
			else "LEFT HAND — empty"
		if not _hovered_hand:
			_descriptor_title.text += "  · IN HAND"
		_descriptor_body.text = _hand_descriptor \
			if not _hand_descriptor.is_empty() else \
			"Click or Ctrl+wheel to cycle the hand"
		_descriptor_icon.texture = _left_hand_button.icon
		_descriptor_extra.text = ""
		_descriptor_extra.visible = false
		_descriptor.visible = true
		_tool_readout.visible = false
		return
	_descriptor.visible = false
	_tool_readout.visible = _panel_is_shown("hotbar")


func _build_chips() -> void:
	var defs := {
		"vitals": ["HP 100 · ST 100", Color(0.25, 0.85, 0.45),
			"Expand the vitals card"],
		"zone": ["Zone", Color(0.25, 0.75, 0.90),
			"Expand the zone panel"],
		"session": ["MENU ▸", Color(0.55, 0.65, 0.95),
			"Expand the session and quick-nav buttons"],
		"tracker": ["Quest", Color(0.90, 0.65, 0.25),
			"Expand the quest tracker"],
	}
	for chip_id: String in defs:
		var row: Array = defs[chip_id]
		var chip := Button.new()
		chip.text = String(row[0])
		chip.tooltip_text = String(row[2])
		chip.custom_minimum_size = Vector2(0, 44)
		chip.add_theme_font_size_override("font_size", 15)
		BioForgeHudStyle.dress(chip, row[1])
		chip.visible = false
		var id := chip_id
		chip.pressed.connect(func() -> void:
			toggle_chip(id))
		add_child(chip)
		_chips[chip_id] = chip
	_collapse_button = Button.new()
	_collapse_button.text = "–"
	_collapse_button.tooltip_text = "Fold back to a chip"
	_collapse_button.custom_minimum_size = Vector2(36, 36)
	_collapse_button.add_theme_font_size_override("font_size", 18)
	BioForgeHudStyle.dress(_collapse_button,
		Color(0.45, 0.60, 0.75))
	_collapse_button.visible = false
	_collapse_button.pressed.connect(func() -> void:
		_expanded_chip = ""
		_refresh_furniture_visibility())
	add_child(_collapse_button)


## The accordion (web chipReducer): toggling the open
## panel folds it; toggling a rested one opens it and
## folds whatever was open. At most one card open.
func toggle_chip(chip_id: String) -> void:
	_expanded_chip = "" if _expanded_chip == chip_id else chip_id
	_refresh_furniture_visibility()


func _refresh_chip_texts() -> void:
	if _chips.is_empty():
		return
	(_chips["vitals"] as Button).text = "HP " \
		+ str(int(round(_health_now))) + " · ST " \
		+ str(int(round(_stamina_now))) + "  ▸"
	var zone_text := _zone_label.text
	var parts := zone_text.split(" · ")
	var chip_text := parts[0] if parts.size() > 0 else "Zone"
	for part: String in parts:
		if part.begins_with("Zone "):
			chip_text += " · " + part
			break
	if chip_text.length() > 34:
		chip_text = chip_text.substr(0, 33) + "…"
	(_chips["zone"] as Button).text = chip_text + "  ▸"
	if quest_panel != null and quest_panel.tracker_wanted():
		var title := quest_panel.tracker_title_text()
		if title.length() > 30:
			title = title.substr(0, 29) + "…"
		(_chips["tracker"] as Button).text = title + "  ▸"


func _register_furniture() -> void:
	_register_group("vitals", "Bio-Suit Vitals",
		[$Vitals], true)
	_register_group("zone", "Zone Name & Sol-Cycle",
		[_zone_label], true)
	_register_group("notifications", "Notifications",
		[_status], true)
	_register_group("controls", "Controls Card",
		[$ControlsHint], true)
	_register_group("hotbar", "Tool Hotbar & Left Hand",
		[_tool_bar, _tool_readout, _left_hand_button], true)
	var session_members: Array = [_menu_button]
	for button: Button in _session_buttons:
		session_members.append(button)
	_register_group("session", "Session Bar",
		session_members, true)
	var quicknav_members: Array = []
	for button: Button in _quicknav_buttons:
		quicknav_members.append(button)
	_register_group("quicknav", "Quick Nav",
		quicknav_members, true)
	_register_group("tracker", "Mini-Quest Tracker",
		[quest_panel.tracker_card()], false)
	_register_group("radar", "Radar / Minimap",
		[minimap_panel], false)
	_register_group("pouch", "Pouch", [_pouch_panel], false)


func _register_group(panel_id: String, label: String,
		members: Array, closable: bool) -> void:
	var grip := Button.new()
	grip.text = "✥"
	grip.tooltip_text = "Drag to move the " + label
	grip.custom_minimum_size = Vector2(28, 28)
	grip.size = Vector2(28, 28)
	grip.add_theme_font_size_override("font_size", 14)
	BioForgeHudStyle.dress(grip, Color(0.40, 0.65, 0.80))
	grip.modulate.a = 0.62
	grip.mouse_entered.connect(func() -> void:
		grip.modulate.a = 1.0)
	grip.mouse_exited.connect(func() -> void:
		grip.modulate.a = 0.62)
	grip.visible = false
	var id := panel_id
	grip.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var click := event as InputEventMouseButton
			if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				_begin_drag(id, click.global_position)
		elif event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed:
				_begin_drag(id, touch.position))
	add_child(grip)
	var close_button: Button = null
	if closable:
		close_button = Button.new()
		close_button.text = "×"
		close_button.tooltip_text = "Hide the " + label \
			+ " (bring it back from Options)"
		close_button.custom_minimum_size = Vector2(28, 28)
		close_button.size = Vector2(28, 28)
		close_button.add_theme_font_size_override("font_size", 15)
		BioForgeHudStyle.dress(close_button,
			Color(0.85, 0.50, 0.50))
		close_button.modulate.a = 0.62
		close_button.mouse_entered.connect(func() -> void:
			close_button.modulate.a = 1.0)
		close_button.mouse_exited.connect(func() -> void:
			close_button.modulate.a = 0.62)
		close_button.visible = false
		close_button.pressed.connect(func() -> void:
			set_panel_visible(id, false)
			panel_hide_requested.emit(id))
		add_child(close_button)
	_drag_groups[panel_id] = {
		"label": label, "members": members,
		"grip": grip, "close": close_button,
	}
	_applied_offsets[panel_id] = Vector2.ZERO


func _begin_drag(panel_id: String, at: Vector2) -> void:
	_drag_id = panel_id
	_drag_start = at
	_drag_base = hud_layout_offset(panel_id)
	_drag_moved = false


func _drag_to(at: Vector2) -> void:
	# A press counts as a drag only once the pointer
	# has actually travelled (web threshold).
	if not _drag_moved \
			and at.distance_to(_drag_start) < 4.0:
		return
	_drag_moved = true
	var orientation := BioForgeHudLayout.orientation_of(
		_viewport_size)
	if _layout.set_offset(_drag_id,
			_drag_base + (at - _drag_start), orientation):
		_apply_layout_offsets()
		_refresh_furniture_visibility()


func _end_drag() -> void:
	_drag_id = ""
	_drag_moved = false


## Shift every group by the delta between its stored
## offset (this screen shape) and what is applied —
## responsive sizing already on the members survives.
func _apply_layout_offsets() -> void:
	var orientation := BioForgeHudLayout.orientation_of(
		_viewport_size)
	for panel_id: String in _drag_groups:
		var want := _layout.offset_of(panel_id, orientation)
		var applied: Vector2 = _applied_offsets.get(
			panel_id, Vector2.ZERO)
		var delta := want - applied
		if delta != Vector2.ZERO:
			for member: Control in \
					_drag_groups[panel_id]["members"]:
				member.offset_left += delta.x
				member.offset_right += delta.x
				member.offset_top += delta.y
				member.offset_bottom += delta.y
			_applied_offsets[panel_id] = want


func _panel_is_shown(panel_id: String) -> bool:
	return bool(_panel_shown.get(panel_id, true))


func _refresh_furniture_visibility() -> void:
	if _drag_groups.is_empty():
		return
	var small := is_small_screen(_viewport_size)
	var orientation := BioForgeHudLayout.orientation_of(
		_viewport_size)
	# Cards vs chips (accordion).
	$Vitals.visible = _panel_is_shown("vitals") \
		and not (small and _expanded_chip != "vitals")
	_zone_label.visible = _panel_is_shown("zone") \
		and not (small and _expanded_chip != "zone")
	_status.visible = _panel_is_shown("notifications") \
		and _status_left > 0.0
	_refresh_touch_seats()
	$ControlsHint.visible = _panel_is_shown("controls") \
		and not small and _controls_left > 0.0
	$Crosshair.visible = _panel_is_shown("reticle")
	var hotbar_shown := _panel_is_shown("hotbar")
	_tool_bar.visible = hotbar_shown
	_tool_readout.visible = hotbar_shown
	_left_hand_button.visible = hotbar_shown
	var stack_open := not small or _expanded_chip == "session"
	# MENU fold: desktop session doors show only
	# while the menu stands open; small screens keep
	# the chip accordion (whole stack, no MENU seat).
	for button: Button in _session_buttons:
		button.visible = _panel_is_shown("session") \
			and _session_shown \
			and (stack_open if small else _menu_open)
	for button: Button in _quicknav_buttons:
		button.visible = _panel_is_shown("quicknav") \
			and stack_open
	if _menu_button != null:
		_menu_button.visible = not small \
			and _panel_is_shown("session") \
			and _session_shown
	# An open menu is a dropdown: it stands over the
	# tracker card its lower doors reach, then steps
	# back down when folded.
	var menu_z := 1 if (not small and _menu_open) else 0
	if _menu_button != null:
		_menu_button.z_index = menu_z
	for button: Button in _session_buttons:
		button.z_index = menu_z
	if not _panel_is_shown("radar"):
		minimap_panel.visible = false
	_refresh_tracker_visibility()
	# Chip seats follow their group's drag offset.
	var vitals_off := _layout.offset_of("vitals", orientation)
	var zone_off := _layout.offset_of("zone", orientation)
	var session_off := _layout.offset_of("session", orientation)
	var tracker_off := _layout.offset_of("tracker", orientation)
	var vitals_chip := _chips["vitals"] as Button
	vitals_chip.position = Vector2(24, 96) + vitals_off
	vitals_chip.size = Vector2(196, 44)
	vitals_chip.visible = small and _panel_is_shown("vitals") \
		and _expanded_chip != "vitals"
	var zone_chip := _chips["zone"] as Button
	zone_chip.position = Vector2(24, 16) + zone_off
	zone_chip.size = Vector2(
		minf(320.0, _viewport_size.x - 170.0), 44)
	zone_chip.visible = small and _panel_is_shown("zone") \
		and _expanded_chip != "zone"
	var session_chip := _chips["session"] as Button
	session_chip.anchor_left = 1.0
	session_chip.anchor_right = 1.0
	# Chip widths are viewport fractions with caps
	# (CSS clamp), so a tall tablet and a narrow phone
	# each get a chip in proportion, not one fixed slab.
	var session_chip_w := clampf(
		_viewport_size.x * 0.28, 104.0, 132.0)
	session_chip.offset_left = -12.0 - session_chip_w \
		+ session_off.x
	session_chip.offset_right = -12.0 + session_off.x
	session_chip.offset_top = 12.0 + session_off.y
	session_chip.offset_bottom = 56.0 + session_off.y
	session_chip.visible = small and stack_open == false \
		and (_panel_is_shown("session") \
			or _panel_is_shown("quicknav"))
	var tracker_chip := _chips["tracker"] as Button
	tracker_chip.anchor_left = 1.0
	tracker_chip.anchor_right = 1.0
	var tracker_chip_w := clampf(
		_viewport_size.x * 0.52, 190.0, 230.0)
	tracker_chip.offset_left = -12.0 - tracker_chip_w \
		+ tracker_off.x
	tracker_chip.offset_right = -12.0 + tracker_off.x
	tracker_chip.offset_top = 116.0 + tracker_off.y
	tracker_chip.offset_bottom = 160.0 + tracker_off.y
	_refresh_chip_texts()
	_refresh_descriptor()


## Touch seats (MOVE / JUMP / USE / BRACE) show on
## small screens, mobile builds, or once a real touch
## lands — never as desktop furniture (Adam
## 2026-12-23: "Move and Use don't need to be there
## at all"; phone keeps its own controls).
func touch_controls_wanted() -> bool:
	return _touch_seen or is_small_screen(_viewport_size) \
		or OS.has_feature("mobile") \
		or OS.has_feature("web_android") \
		or OS.has_feature("web_ios")


func _refresh_touch_seats() -> void:
	if _move_button == null or _use_button == null:
		return
	var wanted := touch_controls_wanted()
	_move_button.visible = wanted
	_jump_button.visible = wanted
	_use_button.visible = wanted \
		and not _prompt_text.is_empty()
	if _brace_button != null:
		_brace_button.visible = wanted and _shield_held


## Prompt + tool readout hug their words (Adam
## 2026-12-23: neither bar needs to be that wide).
## Caps keep long lines honest with ellipsis.
func _size_prompt_and_readout() -> void:
	if _prompt == null or _tool_readout == null:
		return
	var small := is_small_screen(_viewport_size)
	var w := _viewport_size.x
	var hotbar_off: Vector2 = _applied_offsets.get(
		"hotbar", Vector2.ZERO)
	_prompt.add_theme_font_size_override("font_size",
		16 if small else 20)
	var prompt_w := clampf(
		_label_text_width(_prompt, 16 if small else 20)
			+ 36.0,
		120.0, minf(460.0, w - 24.0))
	if small:
		_prompt.offset_left = -w / 2.0 + 12.0
		_prompt.offset_right = _prompt.offset_left + prompt_w
	else:
		_prompt.offset_left = -prompt_w / 2.0
		_prompt.offset_right = prompt_w / 2.0
	_tool_readout.add_theme_font_size_override("font_size",
		13 if small else 16)
	var readout_w := clampf(
		_label_text_width(_tool_readout,
			13 if small else 16) + 32.0,
		110.0, minf(420.0, w - 24.0))
	# Readout centers over the tools, not the whole
	# hand+tools row.
	var bar_center := hotbar_off.x
	if _tool_bar != null:
		bar_center = (_tool_bar.offset_left
			+ _tool_bar.offset_right) / 2.0
	_tool_readout.offset_left = bar_center - readout_w / 2.0
	_tool_readout.offset_right = bar_center + readout_w / 2.0


func _refresh_tracker_visibility() -> void:
	if quest_panel == null or _chips.is_empty():
		return
	var small := is_small_screen(_viewport_size)
	var wanted := quest_panel.tracker_wanted() \
		and _panel_is_shown("tracker")
	quest_panel.tracker_card().visible = wanted \
		and not (small and _expanded_chip != "tracker")
	(_chips["tracker"] as Button).visible = small and wanted \
		and _expanded_chip != "tracker"


func _on_root_resized() -> void:
	apply_responsive(get_viewport().get_visible_rect().size)


## One responsive pass for a viewport size: caps,
## tile/stack sizing, layout offsets for the shape,
## chip/card visibility, and the heal-once check.
func apply_responsive(viewport_size: Vector2) -> void:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	_viewport_size = viewport_size
	_resize_tick += 1
	if not is_small_screen(viewport_size):
		_expanded_chip = ""
	_apply_layout_offsets()
	_cap_top_labels()
	_size_furniture()
	_refresh_furniture_visibility()
	_heal_furniture()


func _cap_top_labels() -> void:
	if _drag_groups.is_empty():
		return
	var small := is_small_screen(_viewport_size)
	var max_right := zone_label_max_right(_viewport_size)
	# The blueprint bar rides top-center on desktop;
	# the zone line ends before it, ellipsis honest.
	if _blueprint_bar != null and _blueprint_bar.visible \
			and not small:
		max_right = minf(max_right,
			_viewport_size.x / 2.0 \
				+ _blueprint_bar.offset_left - 12.0)
	var zone_off: Vector2 = _applied_offsets.get(
		"zone", Vector2.ZERO)
	_zone_label.offset_left = 24.0 + zone_off.x
	_zone_label.offset_top = 16.0 + zone_off.y
	_zone_label.offset_bottom = _zone_label.offset_top + 38.0
	_zone_label.offset_right = _zone_label.offset_left \
		+ clampf(_label_text_width(_zone_label,
				16 if small else 18) + 24.0,
			120.0, maxf(120.0, max_right - _zone_label.offset_left))
	_zone_label.add_theme_font_size_override("font_size",
		16 if small else 18)
	var status_off: Vector2 = _applied_offsets.get(
		"notifications", Vector2.ZERO)
	_status.offset_left = 24.0 + status_off.x
	_status.offset_top = 56.0 + status_off.y
	_status.offset_bottom = _status.offset_top + 36.0
	_status.offset_right = _status.offset_left \
		+ clampf(_label_text_width(_status,
				13 if small else 15) + 24.0, 120.0,
			maxf(120.0, zone_label_max_right(_viewport_size)
				- _status.offset_left))
	_status.add_theme_font_size_override("font_size",
		13 if small else 15)
	# Title is start-screen furniture (quiet pass);
	# nothing to cap in play.


## Text width at a font size (ellipsis labels report
## a shrunken minimum size, so measure the words).
func _label_text_width(label: Label, font_size: int) -> float:
	var font := label.get_theme_font("font")
	if font == null:
		return 120.0
	return font.get_string_size(label.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Rail door label at the rail's current width: full
## "OPTIONS [O]" when it fits, bare "OPTIONS" when
## narrow. The full words live in metadata so widening
## restores them; an outside rename (NEWS count) is
## adopted, never overwritten by a stale memory.
func _rail_label(button: Button, narrow: bool) -> void:
	var full := String(button.get_meta(
		"rail_label", button.text))
	var short := full.get_slice(" [", 0)
	if button.text != full and button.text != short:
		full = button.text
		short = full.get_slice(" [", 0)
	button.set_meta("rail_label", full)
	button.text = short if narrow else full


## Size the Left Hand + visible-tools row as one
## centred group. Locked tools are hidden, so the
## bar is only as wide as the tiles actually awake:
## reserving all seven seats left the hand stranded
## far left of the two early tiles it belongs beside
## (Adam 2026-12-23). Returns the tool tile size.
func _size_hotbar_row() -> Vector2:
	var small := is_small_screen(_viewport_size)
	var w := _viewport_size.x
	var hotbar_off: Vector2 = _applied_offsets.get(
		"hotbar", Vector2.ZERO)
	var visible_tools := 0
	for button: Button in _tool_buttons:
		if button.visible:
			visible_tools += 1
	visible_tools = maxi(visible_tools, 1)
	var tile_w := 88.0
	var tile_h := 68.0
	if small:
		# The hand counts as one more tile in the
		# division, so every seat in the row — hand
		# included — comes out the same width.
		var gaps := float(visible_tools - 1) * 6.0
		tile_w = clampf(
			(w - 16.0 - 8.0 - gaps)
				/ float(visible_tools + 1), 36.0, 72.0)
		tile_h = 56.0
	# Adam 2026-12-23: Left Hand about the same size
	# as the other tiles — exactly the same, both
	# ways, at every screen size.
	var hand_w := tile_w
	for button: Button in _tool_buttons:
		button.custom_minimum_size = Vector2(tile_w, tile_h)
	var bar_w := tile_w * float(visible_tools) \
		+ float(visible_tools - 1) * 6.0
	var row_w := hand_w + 8.0 + bar_w
	var row_top := (-150.0 if small else -118.0) \
		+ hotbar_off.y
	_left_hand_button.offset_left = -row_w / 2.0 \
		+ hotbar_off.x
	_left_hand_button.offset_right = \
		_left_hand_button.offset_left + hand_w
	_left_hand_button.offset_top = row_top
	_left_hand_button.offset_bottom = row_top + tile_h
	_left_hand_button.add_theme_font_size_override(
		"font_size", 9 if small else 12)
	_tool_bar.offset_left = _left_hand_button.offset_right \
		+ 8.0
	_tool_bar.offset_right = _tool_bar.offset_left + bar_w
	_tool_bar.offset_top = row_top
	_tool_bar.offset_bottom = row_top + tile_h
	_tool_readout.offset_top = (-186.0 if small else -152.0) \
		+ hotbar_off.y
	_tool_readout.offset_bottom = (-156.0 if small else -122.0) \
		+ hotbar_off.y
	return Vector2(tile_w, tile_h)


func _size_furniture() -> void:
	var small := is_small_screen(_viewport_size)
	var w := _viewport_size.x
	var h := _viewport_size.y
	var tile := _size_hotbar_row()
	for index in range(_tool_buttons.size()):
		_tool_captions[index].add_theme_font_size_override(
			"font_size", 9 if small else 12)
		_tool_captions[index].offset_left = -tile.x / 2.0
		_tool_captions[index].offset_right = tile.x / 2.0
		# Touch tiles wear icon + key (web); the badge
		# needs the caption's room on small screens.
		_tool_captions[index].text = str(index + 1) if small \
			else str(index + 1) + " " \
				+ String(TOOL_TILES[index][1])
	# Descriptor + prompt + stance stack above the bar.
	var desc_w := minf(600.0, w - 24.0)
	if small:
		# Leave the right rail to USE / BRACE thumbs.
		_descriptor.offset_left = -w / 2.0 + 12.0
		_descriptor.offset_right = w / 2.0 - 108.0
	else:
		_descriptor.offset_left = -desc_w / 2.0
		_descriptor.offset_right = desc_w / 2.0
	_descriptor.offset_top = -284.0 if small else -340.0
	_descriptor.offset_bottom = -164.0 if small else -238.0
	_size_prompt_and_readout()
	_prompt.offset_top = -356.0 if small else -186.0
	_prompt.offset_bottom = -324.0 if small else -154.0
	_stance_button.offset_top = -360.0 if small else -232.0
	_stance_button.offset_bottom = -328.0 if small else -196.0
	# Touch seats: corners, clear of the raised bar.
	if small:
		_move_button.offset_left = 12.0
		_move_button.offset_right = 96.0
		_move_button.offset_top = -84.0
		_move_button.offset_bottom = -12.0
		_jump_button.offset_left = -96.0
		_jump_button.offset_right = -12.0
		_jump_button.offset_top = -84.0
		_jump_button.offset_bottom = -12.0
		_use_button.offset_left = -96.0
		_use_button.offset_right = -12.0
		_use_button.offset_top = -168.0
		_use_button.offset_bottom = -96.0
		_brace_button.offset_left = -96.0
		_brace_button.offset_right = -12.0
		_brace_button.offset_top = -252.0
		_brace_button.offset_bottom = -180.0
	else:
		_move_button.offset_left = 24.0
		_move_button.offset_right = 154.0
		_move_button.offset_top = -116.0
		_move_button.offset_bottom = -52.0
		_jump_button.offset_left = -154.0
		_jump_button.offset_right = -24.0
		_jump_button.offset_top = -116.0
		_jump_button.offset_bottom = -52.0
		# Clear of the tracker card's column.
		_use_button.offset_left = -340.0
		_use_button.offset_right = -210.0
		_use_button.offset_top = -172.0
		_use_button.offset_bottom = -108.0
		_brace_button.offset_left = -340.0
		_brace_button.offset_right = -210.0
		_brace_button.offset_top = -276.0
		_brace_button.offset_bottom = -212.0
	# Session/quick-nav stack: one right rail sized by
	# rail_metrics (CSS clamp fractions), each group
	# keeping its drag offset. Narrow rails drop the
	# [key] hint like a CSS media query hides <kbd> —
	# the door word itself never shrinks away.
	var rail := rail_metrics(_viewport_size)
	var rail_w := float(rail["width"])
	var rail_seat := float(rail["seat"])
	var rail_step := rail_seat + float(rail["gap"])
	var rail_right := -float(rail["margin"])
	var stack: Array = []
	for button: Button in _quicknav_buttons:
		stack.append([button, "quicknav"])
	if small:
		# Chip-expanded stack: play + session, and
		# no MENU seat inside the MENU chip.
		for button: Button in _session_buttons:
			stack.append([button, "session"])
	else:
		# Desktop rest is five seats; the eight
		# session doors take their seats under MENU
		# only while it stands open.
		stack.append([_menu_button, "session"])
		if _menu_open:
			for button: Button in _session_buttons:
				stack.append([button, "session"])
	for seat in range(stack.size()):
		var button: Button = stack[seat][0]
		var off: Vector2 = _applied_offsets.get(
			String(stack[seat][1]), Vector2.ZERO)
		button.offset_left = rail_right - rail_w + off.x
		button.offset_right = rail_right + off.x
		button.offset_top = float(rail["top"]) \
			+ float(seat) * rail_step + off.y
		button.offset_bottom = button.offset_top + rail_seat
	if not small and not _menu_open:
		# Folded doors park in the MENU seat's rect,
		# wearing current rail metrics — never a stale
		# creation-size slab waiting to be shown.
		for button: Button in _session_buttons:
			button.offset_left = _menu_button.offset_left
			button.offset_right = _menu_button.offset_right
			button.offset_top = _menu_button.offset_top
			button.offset_bottom = \
				_menu_button.offset_bottom
	# Every rail door wears the metrics + label law,
	# folded or standing, so opening never reshapes.
	var rail_doors: Array[Button] = []
	rail_doors.append_array(_quicknav_buttons)
	rail_doors.append(_menu_button)
	rail_doors.append_array(_session_buttons)
	for button: Button in rail_doors:
		button.add_theme_font_size_override(
			"font_size", int(rail["font"]))
		button.add_theme_constant_override(
			"icon_max_width", 22 if rail_w < 142.0 else 26)
		_rail_label(button, rail_w < 142.0)
	# Vitals indented clear of its drag grip.
	var vitals_off: Vector2 = _applied_offsets.get(
		"vitals", Vector2.ZERO)
	$Vitals.offset_left = 36.0 + vitals_off.x
	$Vitals.offset_right = $Vitals.offset_left \
		+ (220.0 if small else 272.0)
	$Vitals.offset_top = 96.0 + vitals_off.y
	$Vitals.offset_bottom = 132.0 + vitals_off.y
	# Slim wordless bars; width shrinks on small screens.
	_health_bar.custom_minimum_size = Vector2(
		196.0 if small else 260.0, 10)
	_stamina_bar.custom_minimum_size = Vector2(
		196.0 if small else 260.0, 10)
	# Pouch + tracker cards fit the width they have.
	var pouch_off: Vector2 = _applied_offsets.get(
		"pouch", Vector2.ZERO)
	if small:
		var pouch_w := minf(316.0, w - 24.0)
		_pouch_panel.offset_left = -pouch_w - 12.0 + pouch_off.x
		_pouch_panel.offset_right = -12.0 + pouch_off.x
		_pouch_panel.offset_top = 64.0 + pouch_off.y
		_pouch_panel.offset_bottom = maxf(240.0, h - 190.0) \
			+ pouch_off.y
	else:
		_pouch_panel.offset_left = -340.0 + pouch_off.x
		_pouch_panel.offset_right = -24.0 + pouch_off.x
		_pouch_panel.offset_top = 304.0 + pouch_off.y
		_pouch_panel.offset_bottom = 560.0 + pouch_off.y
	var tracker := quest_panel.tracker_card()
	var tracker_off: Vector2 = _applied_offsets.get(
		"tracker", Vector2.ZERO)
	if small:
		var tracker_w := minf(306.0, w - 24.0)
		tracker.offset_left = -tracker_w - 12.0 + tracker_off.x
		tracker.offset_right = -12.0 + tracker_off.x
		tracker.offset_top = 116.0 + tracker_off.y
	else:
		tracker.offset_left = -330.0 + tracker_off.x
		tracker.offset_right = -24.0 + tracker_off.x
		tracker.offset_top = 428.0 + tracker_off.y
	# Natural height; the compacted stack leaves it
	# clear of the hotbar on short windows.
	# One line at rest; full card only while expanded
	# (hover/tap/change flash in the quest panel).
	var tracker_h := (140.0 if small else 118.0) \
		if quest_panel.tracker_expanded() else 64.0
	tracker.offset_bottom = tracker.offset_top + tracker_h
	# Blueprint/carry bars fit small widths.
	var banner_w := minf(660.0, w - 24.0)
	_blueprint_bar.offset_left = -banner_w / 2.0
	_blueprint_bar.offset_right = banner_w / 2.0
	if small:
		# Top belongs to chips on a phone; the
		# blueprint bar rides above the prompt.
		_blueprint_bar.anchor_top = 1.0
		_blueprint_bar.anchor_bottom = 1.0
		_blueprint_bar.offset_top = -420.0
		_blueprint_bar.offset_bottom = -368.0
		_carry_banner.anchor_top = 1.0
		_carry_banner.anchor_bottom = 1.0
		_carry_banner.offset_top = -480.0
		_carry_banner.offset_bottom = -428.0
	else:
		_blueprint_bar.anchor_top = 0.0
		_blueprint_bar.anchor_bottom = 0.0
		_blueprint_bar.offset_top = 24.0
		_blueprint_bar.offset_bottom = 76.0
		_carry_banner.anchor_top = 0.0
		_carry_banner.anchor_bottom = 0.0
		_carry_banner.offset_top = 84.0
		_carry_banner.offset_bottom = 136.0
	_blueprint_label.custom_minimum_size = Vector2(
		maxf(160.0, banner_w - 140.0), 48)
	_carry_banner.offset_left = -banner_w / 2.0
	_carry_banner.offset_right = banner_w / 2.0
	_carry_label.custom_minimum_size = Vector2(
		maxf(160.0, banner_w - 170.0), 48)


## A direct HUD child's rect in the viewport size
## this responsive pass is sizing for. Measuring the
## live global rect instead mixes coordinate systems
## whenever apply_responsive is driven for a shape
## other than the current window (tests, rotation
## previews): a centred 480-wide row looked stranded
## in a 1152-wide window and healed itself off the
## portrait screen it actually fitted.
func _viewport_rect(control: Control) -> Rect2:
	var left := control.anchor_left * _viewport_size.x \
		+ control.offset_left
	var right := control.anchor_right * _viewport_size.x \
		+ control.offset_right
	var top := control.anchor_top * _viewport_size.y \
		+ control.offset_top
	var bottom := control.anchor_bottom * _viewport_size.y \
		+ control.offset_bottom
	return Rect2(left, top, right - left, bottom - top)


## Reachability heal, once per resize tick per panel
## (web HudPanel): a stranded panel nudges back to
## 56 px visible. Zero-size rects (hidden, chipped)
## are unmeasurable and NEVER healed — that loop was
## the web's phone black-screen.
func _heal_furniture() -> void:
	var orientation := BioForgeHudLayout.orientation_of(
		_viewport_size)
	for panel_id: String in _drag_groups:
		if panel_id == _drag_id:
			continue
		if int(_healed_at_tick.get(panel_id, -1)) \
				== _resize_tick:
			continue
		var members: Array = _drag_groups[panel_id]["members"]
		# First VISIBLE member carries the group: the
		# session group's MENU seat stands while its
		# doors fold, and vice versa on small screens.
		var primary: Control = null
		for member: Control in members:
			if member.visible:
				primary = member
				break
		if primary == null:
			continue
		var nudge := BioForgeHudLayout.heal_nudge(
			_viewport_rect(primary), _viewport_size)
		if nudge == Vector2.ZERO:
			continue
		_healed_at_tick[panel_id] = _resize_tick
		_layout.set_offset(panel_id,
			_layout.offset_of(panel_id, orientation) + nudge,
			orientation)
		_apply_layout_offsets()


## Grip/close badges show only while arranging:
## Alt held, a drag under way, or the pointer near
## the panel's corner (touch tap-near reveals too).
static func grip_wanted(shown: bool, arranging: bool,
		pointer: Vector2, rect: Rect2) -> bool:
	if not shown:
		return false
	if arranging:
		return true
	return pointer.distance_to(rect.position) <= 56.0 \
		or pointer.distance_to(
			Vector2(rect.position.x + rect.size.x,
				rect.position.y)) <= 56.0


func _process(delta: float) -> void:
	# Controls hint teaches, then retires (How keeps
	# the full list; Options re-asking revives it).
	if _controls_left > 0.0:
		_controls_left -= delta
		var hint := $ControlsHint as Label
		hint.modulate.a = clampf(
			_controls_left / 5.0, 0.0, 1.0)
		if _controls_left <= 0.0:
			hint.visible = false
	# Notification fade: full voice, then quiet exit.
	if _status_left > 0.0:
		_status_left -= delta
		_status.modulate.a = clampf(
			_status_left / 1.5, 0.0, 1.0)
		if _status_left <= 0.0:
			_status.visible = false
	# Hand-sensation toast fade (Adam 2026-12-21).
	if _toast_left > 0.0 and _toast_label != null:
		_toast_left -= delta
		_toast_label.modulate.a = clampf(
			_toast_left / 2.0, 0.0, 1.0)
		if _toast_left <= 0.0:
			_toast_label.visible = false
	# Descriptor flash clocks (~3 s, web).
	if _flash_tool >= 0:
		_flash_tool_left -= delta
		if _flash_tool_left <= 0.0:
			_flash_tool = -1
			_refresh_descriptor()
	if _flash_hand:
		_flash_hand_left -= delta
		if _flash_hand_left <= 0.0:
			_flash_hand = false
			_refresh_descriptor()
	# Tracker card/chip follow quest state live.
	_refresh_tracker_visibility()
	# Grips + close badges ride their panel's corner
	# in edit mode only — at rest they were ~10 extra
	# badges shouting over the country (quiet pass).
	var arranging := Input.is_key_pressed(KEY_ALT) \
		or not _drag_id.is_empty()
	var pointer: Vector2 = get_viewport() \
		.get_mouse_position()
	for panel_id: String in _drag_groups:
		var group: Dictionary = _drag_groups[panel_id]
		var members: Array = group["members"]
		var grip := group["grip"] as Button
		var close_button := group["close"] as Button
		var primary: Control = null
		for member: Control in members:
			if member.visible:
				primary = member
				break
		if primary == null:
			grip.visible = false
			if close_button != null:
				close_button.visible = false
			continue
		var rect := primary.get_global_rect()
		var shown := primary.visible and rect.size.x > 0.0 \
			and rect.size.y > 0.0
		grip.visible = grip_wanted(shown, arranging,
			pointer, rect)
		if grip.visible:
			# Badges sit OUTSIDE the corner where the
			# screen allows — a grip over the panel's
			# first word is a blindfold, not a handle.
			grip.position = Vector2(
				clampf(rect.position.x - 30.0, 2.0,
					_viewport_size.x - 30.0),
				clampf(rect.position.y - 14.0, 2.0,
					_viewport_size.y - 30.0))
		if close_button != null:
			close_button.visible = grip.visible
			if close_button.visible:
				close_button.position = Vector2(
					clampf(rect.position.x + rect.size.x
						+ 2.0, 2.0, _viewport_size.x - 30.0),
					clampf(rect.position.y - 14.0, 2.0,
						_viewport_size.y - 30.0))
	# Collapse seat on the expanded chip card.
	var small := is_small_screen(_viewport_size)
	_collapse_button.visible = small \
		and not _expanded_chip.is_empty()
	if _collapse_button.visible:
		var primary: Control = null
		match _expanded_chip:
			"vitals":
				primary = $Vitals
			"zone":
				primary = _zone_label
			"session":
				primary = _quicknav_buttons[0] \
					if not _quicknav_buttons.is_empty() else null
			"tracker":
				primary = quest_panel.tracker_card()
		if primary != null and primary.visible:
			var rect := primary.get_global_rect()
			_collapse_button.position = rect.position \
				+ Vector2(rect.size.x - 52.0, -12.0)
		else:
			_collapse_button.visible = false
