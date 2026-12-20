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
