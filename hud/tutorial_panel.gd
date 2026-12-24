class_name BioForgeTutorialPanel
extends PanelContainer
## New-player teaching — parity landing 1 (2026-12-20).
##
## Web shape: tutorialSteps.ts (13 plain-word steps, gates
## never trap — Next/Skip always work), TutorialChrome,
## How to Play + Controls Guide [?] + Game Info. This panel
## carries all three doors in one card: the step walk, a
## controls page, and a game-info page. Step words are the
## web's, adapted only where Godot verbs differ (E / USE
## harvests, I pouch, B forge, Q quest log, C codex).
## Gates complete from facts main reports (harvest, pouch,
## forge, quests, zone cross); manual steps wait for Next.
## State is a plain dict main persists in the save record
## as an optional field — older saves land whole.

signal closed
signal state_changed(state: Dictionary)

const STEPS: Array = [
	["welcome", "Welcome to BioForge",
		"In this world, you don't build things. You GROW them. This short walk teaches you the basics in about three minutes. You can stop at any time — the HOW [?] button brings this back.",
		"manual"],
	["vitals", "Your health bars",
		"These bars are you. Green is health. Yellow is stamina — running, blocking, and hitting things all use it up. If something bites you, watch the green one.",
		"manual"],
	["zone", "Where you are",
		"The top panel names the land you are standing in, and shows the day and the time. Walk in any direction and the land changes. The farther you walk from home, the stranger it gets — and the more dangerous.",
		"manual"],
	["tools", "Your tools",
		"Keys 1 to 7 pick your tool. Right now you have a harvesting glove and a scanner. The tile just left of your tools is your LEFT HAND. It can hold a lamp or a shield. Hold Ctrl and roll the mouse wheel to change what it holds.",
		"manual"],
	["harvest", "Pick your first plant",
		"Walk up to a plant until the prompt names it, then press E (or tap USE) with the Harvest Glove [1]. Whatever you pick lands in your pouch. Try it now — this step finishes itself when you do.",
		"harvest"],
	["pouch", "Your pouch",
		"Everything you pick up goes in your pouch. Open it now with I, or the POUCH button. See how each pile only holds a few? Making your pouch bigger is one of your first jobs.",
		"openPouch"],
	["forge", "Meet the Bio-Forge",
		"The big living forge at your home grows everything you will ever use — tools, gear, weapons, even walls. Open it now with B, or the FORGE button. Look for the WOVEN POUCH recipe while you are there.",
		"openForge"],
	["tracker", "Quests tell you what is next",
		"The quest tracker names your next making-project and exactly what to gather for it. Quests are the game teaching you, one project at a time. Follow them and you will learn everything in order.",
		"manual"],
	["questlog", "The Quest Log",
		"Press Q, or tap QUESTS. The log holds your quests — the making-things chain you are on now, and bigger mysteries for later. Open it and take a look.",
		"openQuests"],
	["platforms", "Three things you will grow",
		"Your gear comes in three kinds. Your GAUNTLET does the work — scanner, planter, builder, and more. Your HELMET learns things — like a radar that finds creatures. Your QUICKSTEPS are your boots — some let you walk through swamps, or even on lava. The quests add them one by one. A shield rides in your LEFT HAND.",
		"manual"],
	["trowel", "One trowel, two jobs",
		"Soon you will craft the Planter Trowel. Remember this: the trowel does TWO jobs. It plants seeds, AND it spreads fertilizer to feed them. One tool sows, and the same tool feeds.",
		"manual"],
	["zonecross", "The edge of the world you know",
		"See “Zone 0, 0” on the top panel? That is your home square — the Refuge, safe in every world. The world is made of squares like this, each about a hundred steps wide. Cross into a new zone now. New land means new plants, new creatures, new everything.",
		"zoneCross"],
	["ready", "You are ready",
		"That is the whole game: pick things, grow things, wear what you grow, walk farther out. If you ever feel lost, follow your quest tracker — and HOW [?] is always there. Good growing!",
		"manual"],
]

const CONTROLS_TEXT := """Move — WASD / arrows (touch: hold MOVE, drag to look)
Look — click to capture the mouse; Esc closes a dialog, or releases the mouse
Sprint — Shift · Jump — Space (touch: JUMP)
Use / harvest / doors — E (touch: USE)
Tools — keys 1–7 or tap a tile
Left Hand — Ctrl + mouse wheel, or tap the tile
Brace shield — hold right mouse (touch: BRACE)
Pouch — I · Bio-Forge — B · Quest Log — Q · Codex — C
How to Play / Controls — ? · Options — O · Mute — M
Save now — F5 (the world also autosaves)
Water stance — F · Builder/trowel choices — wheel or Up/Down"""

const GAME_INFO_TEXT := """BioForge is a first-person game about exploring a living, seeded world, befriending its creatures, and growing — rather than building — your tools, gear, and home.

The Refuge (Zone 0, 0) is safe in every world. Beyond it, the world's difficulty is its law: Peaceful keeps the theater and floors harm; Normal and Hostile let teeth be real. The host's save decides the law for everyone in a shared world.

Creatures are never respawned by a timer — the One Law of Life moves them between zones, births them where the land can carry them, and the Culture Vat regrows what is lost from samples. Tame with the lure, pen pairs to breed, and mark a zone Calling or Warded with the Player's Hand blooms.

Scan life with the Bio-Scanner to fill the Codex [C]. Follow quests [Q] to grow your gauntlet, helmet, Quicksteps, and shield in order.

The zone line names the country only as far as your helmet can read it: no identifier, no name — the land keeps its secret. A Trail Lens reads the family; a stronger identifier reads the place itself, variant and all."""

var _step_index := 0
var _done := false
var _skipped := false
var _mode := "steps" # steps | help
var _title: Label
var _body: Label
var _progress: Label
var _next_button: Button
var _back_button: Button


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -380.0
	offset_right = 380.0
	offset_top = -430.0
	offset_bottom = -170.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.09, 0.08, 0.95)
	style.border_color = Color(0.35, 0.95, 0.55, 0.65)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16.0)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	box.add_child(title_row)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 24)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title)
	_progress = Label.new()
	_progress.add_theme_font_size_override("font_size", 15)
	title_row.add_child(_progress)
	# Top-right close X like every other dialog; the
	# bottom Skip / Close button keeps its words. Both
	# doors share _skip_close so state never diverges.
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "✕"
	close_button.tooltip_text = "Close (Esc)"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 20)
	close_button.pressed.connect(_skip_close)
	title_row.add_child(close_button)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 18)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_back_button = _button(row, "Back", func() -> void:
		_step_index = maxi(0, _step_index - 1)
		_mode = "steps"
		_render()
		_emit_state())
	_next_button = _button(row, "Next", func() -> void:
		advance())
	_button(row, "Controls [?]", func() -> void:
		_mode = "help"
		_render())
	_button(row, "Restart walk", func() -> void:
		restart())
	_button(row, "Skip / Close", _skip_close)
	visible = false
	_render()


func _button(parent: Container, text: String,
		action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(128, 46)
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


## Adopt persisted state (optional save field). A fresh
## world starts at step 0, not done; an old save with no
## tutorial field is treated as already taught — the walk
## never ambushes an existing world.
func from_dict(state: Dictionary, fresh_world: bool) -> void:
	if state.is_empty() and not fresh_world:
		_done = true
		_step_index = STEPS.size() - 1
		return
	_step_index = clampi(int(state.get("step", 0)),
		0, STEPS.size() - 1)
	_done = bool(state.get("done", false))
	_skipped = bool(state.get("skipped", false))


func to_dict() -> Dictionary:
	return {"step": _step_index, "done": _done,
		"skipped": _skipped}


func is_open() -> bool:
	return visible


func open_steps() -> void:
	_mode = "steps"
	visible = true
	_render()


func open_help() -> void:
	_mode = "help"
	visible = true
	_render()


func close() -> void:
	if not visible:
		return
	# Every close door (X, Skip, Esc, ? toggle) marks a
	# mid-walk leave as skipped, so state never diverges
	# by which door the player used. Finish sets _done
	# first, so a completed walk is never marked.
	if _mode == "steps" and not _done:
		_skipped = true
	visible = false
	closed.emit()
	_emit_state()


## The X and Skip / Close door: leaving mid-walk marks
## the walk skipped (HOW [?] brings it back), then the
## state main persists is emitted whole.
func _skip_close() -> void:
	if _mode == "steps" and not _done:
		_skipped = true
	close()
	_emit_state()


func restart() -> void:
	_step_index = 0
	_done = false
	_skipped = false
	_mode = "steps"
	visible = true
	_render()
	_emit_state()


## Next always works — gates never trap (web law). The
## last step's Next finishes the walk and closes.
func advance() -> void:
	if _mode == "help":
		_mode = "steps"
		_render()
		return
	if _step_index >= STEPS.size() - 1:
		_done = true
		_skipped = false
		close()
		_emit_state()
		return
	_step_index += 1
	_render()
	_emit_state()


## A fact from the world (harvest / openPouch / openForge /
## openQuests / zoneCross). Completes the standing step
## only when its gate matches — facts never skip ahead.
func note_fact(fact: String) -> bool:
	if _done or _skipped or not visible or _mode != "steps":
		return false
	if String(STEPS[_step_index][3]) != fact:
		return false
	advance()
	return true


func current_step_id() -> String:
	return String(STEPS[_step_index][0])


func _emit_state() -> void:
	state_changed.emit(to_dict())


func _render() -> void:
	if _title == null:
		return
	if _mode == "help":
		_title.text = "How to Play"
		_progress.text = "Controls · Game Info"
		_body.text = CONTROLS_TEXT + "\n\n" + GAME_INFO_TEXT
		_next_button.text = "Back to walk"
		_back_button.visible = false
		return
	var step: Array = STEPS[_step_index]
	_title.text = String(step[1])
	_progress.text = "Step %d of %d" % [
		_step_index + 1, STEPS.size()]
	_body.text = String(step[2])
	_next_button.text = "Finish" \
		if _step_index >= STEPS.size() - 1 else "Next"
	_back_button.visible = _step_index > 0
