class_name BioForgeSettings
extends RefCounted
## Device settings — slice 9, port of web
## src/hooks/useAudioSettings.ts + the HUD Options shelf.
##
## Like the web original, this is a DEVICE preference, not
## world data: it persists in user://settings.json on
## this device only and never touches the save file.
##
## THE MIX (web law): a channel's EFFECTIVE gain is its
## own slider folded through Master — Master off (or at
## zero) silences everything, whatever the channels say.
## Nothing ever normalizes or floors a gain upward:
## silence in this game is a designed material. The
## channels exist ahead of the sound slice on purpose —
## the shelf is built first, the synth core plugs in
## (P6), reading effective_gain() at trigger time.
##
## The PANELS shelf is web's HudOptionsPanel first
## section: which HUD furniture shows. Godot's HUD is
## younger than web's, so the rows name the panels this
## build actually has (ids kept web-shaped where the
## panel exists in both). Drag offsets are web's layout
## system; Godot panels are anchored, so offsets are a
## named seam, not faked.

const DEFAULT_PATH := "user://settings.json"

## Gauntlet colour schemes (Adam 2026-12-20): amber/rust
## shows the veins best and is the default; the player can
## choose teal, violet, or the original green in Options.
## Device preference, like sound/panels — never save data.
## Rows are data: shell / vein / scale / bone dress roles
## the viewmodel resolves; glow is vein emission strength.
const GAUNTLET_COLOR_SCHEMES: Array = [
	{"id": "amber_rust", "label": "Amber / Rust",
		"blurb": "Amber veins, rust scales, dark bark.",
		"shell": "3a2417", "vein": "f59e0b",
		"scale": "9a3b1e", "bone": "d8cdb4", "glow": 0.6},
	{"id": "teal_bone", "label": "Teal / Bone",
		"blurb": "Quiet teal veins, bone scales, charcoal shell.",
		"shell": "20262b", "vein": "14b8a6",
		"scale": "cbbfa8", "bone": "d8cdb4", "glow": 0.45},
	{"id": "violet_copper", "label": "Violet / Copper",
		"blurb": "Violet veins, copper scales, plum-brown shell.",
		"shell": "452b3d", "vein": "8b5cf6",
		"scale": "b4622d", "bone": "d8cdb4", "glow": 0.7},
	{"id": "green", "label": "Green",
		"blurb": "The original green veins and leaf scales.",
		"shell": "2f2418", "vein": "22c55e",
		"scale": "3f6212", "bone": "d8cdb4", "glow": 1.2},
]
const DEFAULT_GAUNTLET_COLOR_SCHEME := "amber_rust"

## Display shelf (2026-12-21): window mode, windowed
## resolution, stretch mode, and stretch aspect —
## device preference like the rest of this file, never
## save data. Defaults match project.godot (1152x648,
## canvas_items, expand) so a fresh device boots exactly
## as before. The design size stays 1152x648; stretch
## scales the HUD/world from there to the real window.
const DISPLAY_DESIGN_SIZE := Vector2i(1152, 648)
const DISPLAY_WINDOW_MODES: Array = [
	{"id": "windowed", "label": "Windowed",
		"blurb": "A normal window at the chosen resolution."},
	{"id": "fullscreen", "label": "Fullscreen",
		"blurb": "Fill the screen; resolution waits for windowed."},
]
const DISPLAY_RESOLUTIONS: Array = [
	{"id": "960x540", "label": "960 × 540",
		"width": 960, "height": 540},
	{"id": "1152x648", "label": "1152 × 648",
		"width": 1152, "height": 648},
	{"id": "1280x720", "label": "1280 × 720",
		"width": 1280, "height": 720},
	{"id": "1600x900", "label": "1600 × 900",
		"width": 1600, "height": 900},
	{"id": "1920x1080", "label": "1920 × 1080",
		"width": 1920, "height": 1080},
]
const DISPLAY_STRETCH_MODES: Array = [
	{"id": "canvas_items", "label": "Scale HUD",
		"blurb": "HUD and menus scale with the window; the world renders at full size. The usual choice."},
	{"id": "viewport", "label": "Scale Everything",
		"blurb": "World and HUD both render at the design size, then scale up — softer, cheaper."},
	{"id": "disabled", "label": "No Stretch",
		"blurb": "Native pixels: a bigger window simply shows more country, HUD stays its pixel size."},
]
const DISPLAY_ASPECTS: Array = [
	{"id": "expand", "label": "Expand",
		"blurb": "Fill the window; wider or taller windows see more."},
	{"id": "keep", "label": "Keep (Bars)",
		"blurb": "Hold the design shape; bars fill the leftover space."},
	{"id": "keep_width", "label": "Keep Width",
		"blurb": "Hold the design width; height follows the window."},
	{"id": "keep_height", "label": "Keep Height",
		"blurb": "Hold the design height; width follows the window."},
	{"id": "ignore", "label": "Ignore (Squash)",
		"blurb": "Stretch to fill exactly, even if shapes squash."},
]
const DEFAULT_DISPLAY := {
	"window_mode": "windowed",
	"resolution": "1152x648",
	"stretch_mode": "canvas_items",
	"aspect": "expand",
}

## Every kind of sound the game will make, as its own
## channel (web AUDIO_CHANNELS, words verbatim).
const AUDIO_CHANNELS: Array = [
	{"id": "master", "label": "Master",
		"blurb": "Everything you hear, through one hand. Master off silences the whole mix.",
		"default_level": 1.0},
	{"id": "music", "label": "Background Music",
		"blurb": "The grown tunes — seeded by the country you are standing in, layered by day and night.",
		"default_level": 0.8},
	{"id": "creatures", "label": "Creature Voices",
		"blurb": "Calls, warnings, and greetings — each voice computed from the creature itself.",
		"default_level": 0.9},
	{"id": "plants", "label": "Plants & Garden",
		"blurb": "Rustles, creaks, and growing sounds from the flora around you.",
		"default_level": 0.8},
	{"id": "interface", "label": "Interface",
		"blurb": "Clicks, confirmations, and the little sounds the screens make.",
		"default_level": 0.7},
]

## HUD furniture rows (web HUD_PANELS, trimmed to the
## panels this build has; blurbs DRAFT-adapted to the
## Godot furniture where it differs from web's).
const HUD_PANELS: Array = [
	{"id": "vitals", "label": "Bio-Suit Vitals",
		"blurb": "Health and stamina bars (top-left)."},
	{"id": "zone", "label": "Zone Name & Sol-Cycle",
		"blurb": "Current country, biome, and the day / night clock (top-left)."},
	{"id": "notifications", "label": "Notifications",
		"blurb": "Status messages under the zone name."},
	{"id": "controls", "label": "Controls Card",
		"blurb": "The glanceable everyday-keys line (bottom)."},
	{"id": "session", "label": "Session Bar",
		"blurb": "Save, options, codex, how-to, quests, and online seats (right column)."},
	{"id": "quicknav", "label": "Quick Nav",
		"blurb": "Pouch and Bio-Forge buttons (right column)."},
	{"id": "tracker", "label": "Mini-Quest Tracker",
		"blurb": "The little quest card that follows your tracked quest."},
	{"id": "radar", "label": "Radar / Minimap",
		"blurb": "The tactical minimap. Appears only while the Prismatic Field Radar is installed."},
	{"id": "hotbar", "label": "Tool Hotbar & Left Hand",
		"blurb": "The 1–7 tool slots and the Left Hand instrument slot."},
	{"id": "reticle", "label": "Center Reticle",
		"blurb": "The aiming marker at true screen center."},
]

var _path: String = DEFAULT_PATH
var _audio: Dictionary = {}
var _panels_hidden: Dictionary = {}
var _gauntlet_color_scheme := DEFAULT_GAUNTLET_COLOR_SCHEME
var _display: Dictionary = DEFAULT_DISPLAY.duplicate()


## `path` is injectable so the driven test never touches
## the player's real settings.
func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	_audio = _default_audio()
	load_settings()


static func _default_audio() -> Dictionary:
	var out: Dictionary = {}
	for channel: Dictionary in AUDIO_CHANNELS:
		out[String(channel["id"])] = {
			"on": true,
			"level": float(channel["default_level"]),
		}
	return out


## Read the saved balance, tolerating anything malformed
## (web loadAudioSettings): unknown channels ignored,
## levels clamped 0..1, a corrupt file reads as defaults.
func load_settings() -> void:
	if not FileAccess.file_exists(_path):
		return
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		return
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	var raw_audio: Variant = data.get("audio", {})
	if raw_audio is Dictionary:
		for channel: Dictionary in AUDIO_CHANNELS:
			var id := String(channel["id"])
			var saved: Variant = raw_audio.get(id, {})
			if not saved is Dictionary:
				continue
			if saved.get("on") is bool:
				_audio[id]["on"] = bool(saved["on"])
			if saved.get("level") is float \
					or saved.get("level") is int:
				_audio[id]["level"] = clampf(
					float(saved["level"]), 0.0, 1.0)
	var raw_scheme: Variant = data.get("gauntlet_color_scheme", "")
	if raw_scheme is String and scheme_row(String(raw_scheme)) != {}:
		_gauntlet_color_scheme = String(raw_scheme)
	var raw_display: Variant = data.get("display", {})
	if raw_display is Dictionary:
		# Each key validated against its table; a bogus
		# saved value falls back to the default, never
		# reaches the window.
		if display_row(DISPLAY_WINDOW_MODES,
				String(raw_display.get("window_mode", ""))) != {}:
			_display["window_mode"] = \
				String(raw_display["window_mode"])
		if display_row(DISPLAY_RESOLUTIONS,
				String(raw_display.get("resolution", ""))) != {}:
			_display["resolution"] = \
				String(raw_display["resolution"])
		if display_row(DISPLAY_STRETCH_MODES,
				String(raw_display.get("stretch_mode", ""))) != {}:
			_display["stretch_mode"] = \
				String(raw_display["stretch_mode"])
		if display_row(DISPLAY_ASPECTS,
				String(raw_display.get("aspect", ""))) != {}:
			_display["aspect"] = String(raw_display["aspect"])
	var raw_panels: Variant = data.get("panels_hidden", {})
	if raw_panels is Dictionary:
		for panel: Dictionary in HUD_PANELS:
			var id := String(panel["id"])
			if raw_panels.get(id) is bool:
				_panels_hidden[id] = bool(raw_panels[id])


## Persist. A device that refuses storage just loses
## persistence; the mix still works for the session.
func save_settings() -> bool:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({
		"audio": _audio,
		"panels_hidden": _panels_hidden,
		"gauntlet_color_scheme": _gauntlet_color_scheme,
		"display": _display,
	}))
	file.close()
	return true


func is_on(channel_id: String) -> bool:
	return bool(_audio.get(channel_id, {}).get("on", true))


func level_of(channel_id: String) -> float:
	return float(_audio.get(channel_id, {}).get("level", 0.0))


func set_on(channel_id: String, on: bool) -> void:
	if not _audio.has(channel_id):
		return
	_audio[channel_id]["on"] = on
	save_settings()


func set_level(channel_id: String, level: float) -> void:
	if not _audio.has(channel_id):
		return
	_audio[channel_id]["level"] = clampf(level, 0.0, 1.0)
	save_settings()


## A channel's gain as the engine should spend it: the
## channel's own switch and slider, folded through
## Master (web effectiveGain). Master off silences all.
func effective_gain(channel_id: String) -> float:
	if not is_on("master") or level_of("master") <= 0.0:
		return 0.0
	if channel_id == "master":
		return level_of("master")
	if not is_on(channel_id):
		return 0.0
	return level_of("master") * level_of(channel_id)


## Flip the MASTER switch (web's HUD mute button writes
## the same store the Options switches read, so the two
## never disagree).
func toggle_master() -> bool:
	set_on("master", not is_on("master"))
	return is_on("master")


func panel_hidden(panel_id: String) -> bool:
	return bool(_panels_hidden.get(panel_id, false))


func set_panel_hidden(panel_id: String, hidden: bool) -> void:
	_panels_hidden[panel_id] = hidden
	save_settings()


## Options screen: bring every panel back at once
## (web showAll — the close badges' undo).
func show_all_panels() -> void:
	_panels_hidden = {}
	save_settings()


static func scheme_row(scheme_id: String) -> Dictionary:
	for row: Dictionary in GAUNTLET_COLOR_SCHEMES:
		if String(row["id"]) == scheme_id:
			return row
	return {}


func gauntlet_color_scheme() -> String:
	return _gauntlet_color_scheme


## The full preset row (shell/vein/scale/bone/glow).
func gauntlet_color_row() -> Dictionary:
	var row := scheme_row(_gauntlet_color_scheme)
	return row if row != {} else scheme_row(DEFAULT_GAUNTLET_COLOR_SCHEME)


## Unknown ids are refused, never stored: the viewmodel
## always resolves a real preset.
func set_gauntlet_color_scheme(scheme_id: String) -> bool:
	if scheme_row(scheme_id) == {}:
		return false
	_gauntlet_color_scheme = scheme_id
	save_settings()
	return true


## --- Display shelf ---

static func display_row(table: Array, row_id: String) -> Dictionary:
	for row: Dictionary in table:
		if String(row["id"]) == row_id:
			return row
	return {}


func display_window_mode() -> String:
	return String(_display["window_mode"])


func display_resolution() -> String:
	return String(_display["resolution"])


func display_stretch_mode() -> String:
	return String(_display["stretch_mode"])


func display_aspect() -> String:
	return String(_display["aspect"])


func display_resolution_size() -> Vector2i:
	var row := display_row(
		DISPLAY_RESOLUTIONS, display_resolution())
	if row == {}:
		return DISPLAY_DESIGN_SIZE
	return Vector2i(int(row["width"]), int(row["height"]))


## Unknown ids are refused, never stored (same law as
## the gauntlet schemes).
func set_display_choice(key: String, row_id: String) -> bool:
	var tables := {
		"window_mode": DISPLAY_WINDOW_MODES,
		"resolution": DISPLAY_RESOLUTIONS,
		"stretch_mode": DISPLAY_STRETCH_MODES,
		"aspect": DISPLAY_ASPECTS,
	}
	if not tables.has(key):
		return false
	if display_row(tables[key], row_id) == {}:
		return false
	_display[key] = row_id
	save_settings()
	return true


func display_summary() -> String:
	var mode_label := String(display_row(
		DISPLAY_WINDOW_MODES, display_window_mode())["label"])
	var stretch_label := String(display_row(
		DISPLAY_STRETCH_MODES, display_stretch_mode())["label"])
	var aspect_label := String(display_row(
		DISPLAY_ASPECTS, display_aspect())["label"])
	if display_window_mode() == "fullscreen":
		return mode_label + " · " + stretch_label \
			+ " · " + aspect_label
	return mode_label + " " + display_resolution() \
		+ " · " + stretch_label + " · " + aspect_label


## Push the shelf onto a real window. Stretch/aspect are
## content-scale law (design size fixed); resolution is
## the windowed window size and waits while fullscreen.
func apply_display(window: Window) -> void:
	if window == null:
		return
	var stretch_modes := {
		"canvas_items": Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,
		"viewport": Window.CONTENT_SCALE_MODE_VIEWPORT,
		"disabled": Window.CONTENT_SCALE_MODE_DISABLED,
	}
	var aspects := {
		"expand": Window.CONTENT_SCALE_ASPECT_EXPAND,
		"keep": Window.CONTENT_SCALE_ASPECT_KEEP,
		"keep_width": Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH,
		"keep_height": Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT,
		"ignore": Window.CONTENT_SCALE_ASPECT_IGNORE,
	}
	window.content_scale_size = DISPLAY_DESIGN_SIZE
	window.content_scale_mode = stretch_modes[display_stretch_mode()]
	window.content_scale_aspect = aspects[display_aspect()]
	if display_window_mode() == "fullscreen":
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		window.size = display_resolution_size()
		window.move_to_center()
