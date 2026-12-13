class_name BioForgeParkedSnapshots
extends RefCounted
## The minimal persistence seam for the One Law (slice 6).
##
## Full saves are slice 9 and are NOT built here. This store keeps
## only parked zone snapshots — census, fauna identity/law fields,
## parked_at_ms, prey_rose_at_ms, saga removals, settled records —
## in memory for every visited zone and in one small JSON file
## under user:// so the absence clock survives an app restart.
## It is the slice-9 predecessor, named plainly: one world, one
## seed, no player state, no flora (flora re-deals deterministically
## from the seed), no structures.
##
## Loads never crash: a missing, corrupt, wrong-version, or
## wrong-seed file reads as a fresh world. Saves are best-effort;
## a failed write keeps the in-memory truth for the session.

const STORE_VERSION := 1
const DEFAULT_PATH := "user://parked_snapshots.json"

var world_seed: String = ""
var created_at_ms: int = 0
var zones: Dictionary = {}

var _path: String = DEFAULT_PATH


## Load the store for a world seed. `path` is injectable so the
## driven test never touches the player's real parked file.
func load_for_seed(seed_value: String, now_ms: int, path: String = DEFAULT_PATH) -> void:
	world_seed = seed_value
	created_at_ms = now_ms
	zones = {}
	_path = path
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
	if int(data.get("version", 0)) != STORE_VERSION:
		return
	if String(data.get("world_seed", "")) != seed_value:
		return
	if not data.get("zones", {}) is Dictionary:
		return
	created_at_ms = int(data.get("created_at_ms", now_ms))
	if created_at_ms <= 0:
		created_at_ms = now_ms
	zones = data["zones"]


func save() -> bool:
	var payload := {
		"version": STORE_VERSION,
		"world_seed": world_seed,
		"created_at_ms": created_at_ms,
		"zones": zones,
	}
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	file.close()
	return true


func has_snapshot(coords: Vector2i) -> bool:
	return zones.has(_key(coords))


## The parked record for a zone, hydrated to live entity shape,
## or {} when the zone has never been visited. A malformed record
## reads as unvisited rather than crashing the load.
func snapshot(coords: Vector2i, info: Dictionary) -> Dictionary:
	var raw: Variant = zones.get(_key(coords), {})
	if not raw is Dictionary or raw.is_empty():
		return {}
	return _deserialize(raw, info)


func store(snapshot_data: Dictionary) -> void:
	var coords: Vector2i = snapshot_data["coords"]
	zones[_key(coords)] = _serialize(snapshot_data)


## Settled-record migration (web applySettledMoves): the record
## travels with its animal, origin stamped from the zone it
## leaves when an older record has none, and a record already
## resident at the destination is never duplicated.
func apply_settled_moves(moves: Array) -> void:
	for move: Dictionary in moves:
		var from_key := String(move["from_key"])
		var to_key := String(move["to_key"])
		var record_id := String(move["id"])
		var from_raw: Variant = zones.get(from_key, {})
		if not from_raw is Dictionary:
			continue
		var from_zone: Dictionary = from_raw
		var settled: Array = from_zone.get("settled", [])
		var record: Dictionary = {}
		var remaining: Array = []
		for entry: Dictionary in settled:
			if String(entry.get("id", "")) == record_id:
				record = entry
			if String(entry.get("id", "")) != record_id:
				remaining.append(entry)
		if record.is_empty():
			continue
		from_zone["settled"] = remaining
		zones[from_key] = from_zone
		var to_raw: Variant = zones.get(to_key, {})
		var to_zone: Dictionary = {}
		if to_raw is Dictionary:
			to_zone = to_raw
		var to_settled: Array = to_zone.get("settled", [])
		var already := false
		for entry: Dictionary in to_settled:
			if String(entry.get("id", "")) == record_id:
				already = true
		if already:
			continue
		var moved := record.duplicate(true)
		moved["zone_key"] = to_key
		if not moved.has("origin_zone"):
			moved["origin_zone"] = from_key
		to_settled.append(moved)
		to_zone["settled"] = to_settled
		zones[to_key] = to_zone


static func _key(coords: Vector2i) -> String:
	return str(coords.x) + "," + str(coords.y)


static func _serialize(snapshot_data: Dictionary) -> Dictionary:
	var coords: Vector2i = snapshot_data["coords"]
	var fauna: Array = []
	for entity: Dictionary in snapshot_data.get("fauna", []):
		fauna.append(_serialize_entity(entity))
	return {
		"coords": [coords.x, coords.y],
		"census": snapshot_data.get("census", {}).duplicate(),
		"fauna": fauna,
		"parked_at_ms": int(snapshot_data.get("parked_at_ms", 0)),
		"prey_rose_at_ms": int(snapshot_data.get("prey_rose_at_ms", 0)),
		"removed": snapshot_data.get("removed", []).duplicate(),
		"settled": snapshot_data.get("settled", []).duplicate(true),
		"variant": String(snapshot_data.get("variant", "")),
	}


static func _serialize_entity(entity: Dictionary) -> Dictionary:
	var record: Dictionary = {}
	for key: String in entity.keys():
		if key == "def":
			continue
		var value: Variant = entity[key]
		if value is Vector2:
			record[key] = [value.x, value.y]
			continue
		if value is Vector3 or value is Color:
			continue
		record[key] = value
	return record


static func _deserialize(raw: Dictionary, info: Dictionary) -> Dictionary:
	var coords_raw: Variant = raw.get("coords", [])
	if not coords_raw is Array or coords_raw.size() < 2:
		return {}
	var coords := Vector2i(int(coords_raw[0]), int(coords_raw[1]))
	var fauna: Array = []
	var raw_fauna: Variant = raw.get("fauna", [])
	if raw_fauna is Array:
		for entry: Variant in raw_fauna:
			if not entry is Dictionary:
				continue
			if String(entry.get("species", "")).is_empty():
				continue
			fauna.append(BioForgeWorldGen.hydrate_fauna(entry, info))
	var census: Dictionary = {}
	var raw_census: Variant = raw.get("census", {})
	if raw_census is Dictionary:
		for species: String in raw_census.keys():
			census[species] = int(raw_census[species])
	var removed: Array = []
	var raw_removed: Variant = raw.get("removed", [])
	if raw_removed is Array:
		for species: Variant in raw_removed:
			removed.append(String(species))
	var settled: Array = []
	var raw_settled: Variant = raw.get("settled", [])
	if raw_settled is Array:
		for entry: Variant in raw_settled:
			if entry is Dictionary:
				settled.append(entry.duplicate(true))
	return {
		"coords": coords,
		"census": census,
		"fauna": fauna,
		"parked_at_ms": int(raw.get("parked_at_ms", 0)),
		"prey_rose_at_ms": int(raw.get("prey_rose_at_ms", 0)),
		"removed": removed,
		"settled": settled,
		"variant": String(raw.get("variant", "")),
	}
