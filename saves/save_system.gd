class_name BioForgeSaveSystem
extends RefCounted
## Local saves — slice 9, port of web src/game/saveSystem.ts.
##
## THE LAWS (web, verbatim in spirit): SAVE_FORMAT_VERSION
## is 1 and NEVER bumps — new fields are optional with
## fallbacks, because a bump orphans every existing save
## (the loader rejects version mismatches). Local is the
## master; the cloud is a mirror (saves/cloud_saves.gd).
## Imports land as NEW saves under a fresh id, never over
## an existing world (Adam's no-silent-overwrite law).
##
## Shape: one JSON file per world under user://saves/,
## named by save id. The record is metadata (what the
## start screen lists) plus the world: player state,
## pouch/tools/equipment dicts, sky phase, ground drops,
## and the parked store whole (zones with census/fauna/
## player structures/companions/vat state, cave
## plantings) — the slice-6 seam grown into the save it
## was predecessor to. Unvisited zones are NOT stored;
## they deal deterministically from the seed on arrival.
##
## Loads never crash: a missing, corrupt, or
## wrong-version record reads as unreadable, and the
## caller says so in the web's words instead of guessing.

## Bump ONLY when the record shape changes incompatibly —
## which, per Adam's law, means effectively never: add
## optional fields instead.
const SAVE_FORMAT_VERSION := 1
## Web AUTOSAVE_INTERVAL_MS: autosave while a world is open.
const AUTOSAVE_SECONDS := 30.0
const MAX_SAVE_NAME_LENGTH := 40
const MAX_WORLD_SEED_LENGTH := 32
const DEFAULT_DIR := "user://saves"

## The difficulty choices, in start-screen order, web
## words verbatim (StartScreenModal DIFFICULTY_OPTIONS).
## All three are selectable as on web; hunt chase/bite
## and explorer duels remain the modes seam in Godot, so
## Normal/Hostile arm player-side harm (solvent/striker)
## today and creature harm when modes land.
const DIFFICULTY_OPTIONS: Array = [
	{"id": "peaceful", "label": "PEACEFUL",
		"blurb": "Creatures never attack. Tend, tame, build."},
	{"id": "normal", "label": "NORMAL",
		"blurb": "Hunters hunt and the land can kill you — death wakes you at the spawn base. Your weapons are live out there; the spawn zone itself stays a refuge."},
	{"id": "hostile", "label": "HOSTILE",
		"blurb": "Normal, plus explorers can fight each other."},
]

var _dir: String = DEFAULT_DIR


## `dir` is injectable so the driven test never touches
## the player's real library.
func _init(dir: String = DEFAULT_DIR) -> void:
	_dir = dir


## Whether the world is ARMED at a zone (Adam, 2026-10-18,
## web isArmedAt): the difficulty is the WORLD's law — the
## host's save decides for everyone in it — and THE REFUGE
## (0,0) stands outside the law, safe as Peaceful under
## any difficulty.
static func is_armed_at(
	difficulty: String, coords: Vector2i
) -> bool:
	return difficulty != "peaceful" and coords != Vector2i.ZERO


## HOSTILE (web isHostileAt): explorer-vs-explorer gate,
## Refuge excepted the same way.
static func is_hostile_at(
	difficulty: String, coords: Vector2i
) -> bool:
	return difficulty == "hostile" \
		and is_armed_at(difficulty, coords)


## Human label for a save's difficulty (web difficultyLabel).
static func difficulty_label(difficulty: String) -> String:
	var labels := {
		"normal": "Normal", "hostile": "Hostile",
	}
	return String(labels.get(difficulty, "Peaceful"))


## Rolls a fresh world seed: a six-digit number as text
## (web generateWorldSeed) — short enough to read aloud,
## and any text works as a seed besides.
static func generate_world_seed() -> String:
	return str(randi_range(100000, 999999))


## Metadata for a brand-new world (web createSaveMetadata).
## Ids follow the codebase style: prefixed random string.
static func create_metadata(
	name: String, difficulty: String, world_seed: String,
	now_ms: int
) -> Dictionary:
	var trimmed := name.strip_edges().substr(
		0, MAX_SAVE_NAME_LENGTH)
	var seed_value := world_seed.strip_edges().substr(
		0, MAX_WORLD_SEED_LENGTH)
	if trimmed.is_empty():
		trimmed = "Unnamed World"
	if seed_value.is_empty():
		seed_value = generate_world_seed()
	var known := false
	for option: Dictionary in DIFFICULTY_OPTIONS:
		if String(option["id"]) == difficulty:
			known = true
	if not known:
		difficulty = "peaceful"
	return {
		"id": new_save_id(),
		"name": trimmed,
		"difficulty": difficulty,
		"world_seed": seed_value,
		"created_at": now_ms,
		"saved_at": now_ms,
	}


static func new_save_id() -> String:
	var alphabet := "abcdefghijklmnopqrstuvwxyz0123456789"
	var tail := ""
	for i in range(8):
		tail += alphabet[randi() % alphabet.length()]
	return "save_" + tail


func _path_for(save_id: String) -> String:
	return _dir + "/" + save_id + ".json"


func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(_dir))


## Metadata for every saved world, most recently played
## first — exactly what the start screen renders (web
## listSaveMetadata). Corrupt files are skipped, never
## fatal: one bad record must not hide the library.
func list_metadata() -> Array:
	_ensure_dir()
	var out: Array = []
	var dir := DirAccess.open(_dir)
	if dir == null:
		return out
	for file_name: String in dir.get_files():
		if not file_name.ends_with(".json"):
			continue
		var record := _read_record(_dir + "/" + file_name)
		if record.is_empty():
			continue
		out.append({
			"id": String(record.get("id", "")),
			"name": String(record.get("name", "Unnamed World")),
			"difficulty": String(
				record.get("difficulty", "peaceful")),
			"world_seed": String(record.get("world_seed", "")),
			"created_at": int(record.get("created_at", 0)),
			"saved_at": int(record.get("saved_at", 0)),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["saved_at"]) > int(b["saved_at"]))
	return out


## One full record by id, or {} when missing/corrupt/
## wrong-version (web loadSavedGame returns null the
## same way; the caller treats {} as "cannot load").
func load_record(save_id: String) -> Dictionary:
	if save_id.is_empty() or save_id.contains("/"):
		return {}
	return _read_record(_path_for(save_id))


func _read_record(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return {}
	var record: Dictionary = parsed
	if int(record.get("version", 0)) != SAVE_FORMAT_VERSION:
		return {}
	if String(record.get("id", "")).is_empty():
		return {}
	return record


## Write (or overwrite) one complete record. The write
## goes to a temp sibling first and renames over, so a
## crash mid-save leaves the previous world standing
## instead of half a JSON (local master law: the master
## copy is never the casualty).
func store_record(record: Dictionary) -> bool:
	var save_id := String(record.get("id", ""))
	if save_id.is_empty() or save_id.contains("/"):
		return false
	_ensure_dir()
	var path := _path_for(save_id)
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(record))
	file.close()
	var err := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(temp_path),
		ProjectSettings.globalize_path(path))
	return err == OK


## Permanently remove one world. No undo — the UI
## confirms first (web deleteSavedGame).
func delete_record(save_id: String) -> bool:
	if save_id.is_empty() or save_id.contains("/"):
		return false
	var path := _path_for(save_id)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(
		ProjectSettings.globalize_path(path)) == OK


## A world brought in from outside (cloud door, file
## import): it lands as a NEW local save under a fresh
## id — NEVER over an existing world. The record's
## insides key on zone coordinates, not the save id, so
## a fresh id is a clean re-birth; duplicate names are
## the player's to tidy by hand (web handleImportCloudSave).
func import_record(record: Dictionary) -> Dictionary:
	if int(record.get("version", 0)) != SAVE_FORMAT_VERSION:
		return {}
	var landed := record.duplicate(true)
	landed["id"] = new_save_id()
	if not store_record(landed):
		return {}
	return landed
