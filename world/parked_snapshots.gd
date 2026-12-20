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
##
## P5 batch 2 adds cave_plantings: the ONE thing web persists
## about a cavern (saveSystem cavePlantings — player-planted
## flora per instance + depth; the instance itself regenerates
## from its instanceId and is never saved). Planting rides
## tools/crafting, so the record is shape-only until then.
## Additive field: older store files read as no plantings.
##
## Slice 8 batch 5 adds player_structures +
## removed_structures per zone: player-grown structures
## whole (storage contents, planter tenant, wall mounts,
## vat tier, tunnel/banner/chime/mound state ride inside
## the entity, per-piece doctrine), plus the ids of dealt
## structures the solvent took so they do not resurrect.
## Additive optional fields; STORE_VERSION stays 1 and
## older files read as no player building. This is still
## not the save system — player state rides slice 9.
##
## Parity fidelity (2026-12-20) adds flora_state +
## planted_flora per zone: harvested/regrowing wild flora
## remembers its clock across unload and restart (only
## non-default plants are stored, keyed by dealt id, with
## the wall-clock stamp so absence regrows honestly),
## dissolved wild plants stay dissolved, and
## player-planted flora re-roots where it was planted.
## Same additive law: version stays 1, older files read
## as untouched flora.

const STORE_VERSION := 1
const DEFAULT_PATH := "user://parked_snapshots.json"

var world_seed: String = ""
var created_at_ms: int = 0
var zones: Dictionary = {}
var cave_plantings: Dictionary = {}

var _path: String = DEFAULT_PATH


## Load the store for a world seed. `path` is injectable so the
## driven test never touches the player's real parked file.
func load_for_seed(seed_value: String, now_ms: int, path: String = DEFAULT_PATH) -> void:
	world_seed = seed_value
	created_at_ms = now_ms
	zones = {}
	cave_plantings = {}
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
	var raw_plantings: Variant = data.get("cave_plantings", {})
	if raw_plantings is Dictionary:
		cave_plantings = raw_plantings


## The whole store as a plain dict (slice 9): a save
## record embeds this verbatim, so each world carries
## its own parked country instead of sharing the one
## seam file. Round-trips through from_dict.
func to_dict() -> Dictionary:
	return {
		"version": STORE_VERSION,
		"world_seed": world_seed,
		"created_at_ms": created_at_ms,
		"zones": zones.duplicate(true),
		"cave_plantings": cave_plantings.duplicate(true),
	}


## Adopt a saved store dict (slice 9 load path). Same
## tolerance as the file load: malformed reads as a
## fresh world for the seed, never a crash. `path`
## becomes where save() writes from here on — per-save,
## so worlds never park into each other's country.
func from_dict(
	data: Dictionary, seed_value: String,
	now_ms: int, path: String
) -> void:
	world_seed = seed_value
	created_at_ms = now_ms
	zones = {}
	cave_plantings = {}
	_path = path
	if int(data.get("version", 0)) != STORE_VERSION:
		return
	if String(data.get("world_seed", "")) != seed_value:
		return
	if not data.get("zones", {}) is Dictionary:
		return
	created_at_ms = int(data.get("created_at_ms", now_ms))
	if created_at_ms <= 0:
		created_at_ms = now_ms
	zones = data["zones"].duplicate(true)
	var raw_plantings: Variant = data.get("cave_plantings", {})
	if raw_plantings is Dictionary:
		cave_plantings = raw_plantings.duplicate(true)


func save() -> bool:
	var payload := to_dict()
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
	var player_structures: Array = []
	for structure: Dictionary in snapshot_data.get(
			"player_structures", []):
		player_structures.append(_serialize_structure(structure))
	return {
		"coords": [coords.x, coords.y],
		"flora_state": snapshot_data.get(
			"flora_state", {}).duplicate(true),
		"planted_flora": snapshot_data.get(
			"planted_flora", []).duplicate(true),
		"census": snapshot_data.get("census", {}).duplicate(),
		"fauna": fauna,
		"parked_at_ms": int(snapshot_data.get("parked_at_ms", 0)),
		"prey_rose_at_ms": int(snapshot_data.get("prey_rose_at_ms", 0)),
		"removed": snapshot_data.get("removed", []).duplicate(),
		"settled": snapshot_data.get("settled", []).duplicate(true),
		"variant": String(snapshot_data.get("variant", "")),
		"player_structures": player_structures,
		"removed_structures": snapshot_data.get(
			"removed_structures", []).duplicate(),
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
	var player_structures: Array = []
	var raw_structures: Variant = raw.get("player_structures", [])
	if raw_structures is Array:
		for entry: Variant in raw_structures:
			if entry is Dictionary:
				var hydrated := _deserialize_structure(entry)
				if not hydrated.is_empty():
					player_structures.append(hydrated)
	var removed_structures: Array = []
	var raw_removed_structures: Variant = raw.get(
		"removed_structures", [])
	if raw_removed_structures is Array:
		for entry: Variant in raw_removed_structures:
			removed_structures.append(String(entry))
	var flora_state: Dictionary = {}
	var raw_flora_state: Variant = raw.get("flora_state", {})
	if raw_flora_state is Dictionary:
		for plant_id: String in raw_flora_state.keys():
			if raw_flora_state[plant_id] is Dictionary:
				flora_state[plant_id] = \
					raw_flora_state[plant_id].duplicate(true)
	var planted_flora: Array = []
	var raw_planted: Variant = raw.get("planted_flora", [])
	if raw_planted is Array:
		for entry: Variant in raw_planted:
			if not entry is Dictionary:
				continue
			if String(entry.get("species", "")).is_empty():
				continue
			var record: Dictionary = entry.duplicate(true)
			var raw_pos: Variant = record.get(
				"local_position", [0.0, 0.0])
			if raw_pos is Array and raw_pos.size() >= 2:
				record["local_position"] = Vector2(
					float(raw_pos[0]), float(raw_pos[1]))
			record["def"] = BioForgeSpeciesData.flora_def(
				String(record["species"]))
			planted_flora.append(record)
	return {
		"coords": coords,
		"flora_state": flora_state,
		"planted_flora": planted_flora,
		"census": census,
		"fauna": fauna,
		"parked_at_ms": int(raw.get("parked_at_ms", 0)),
		"prey_rose_at_ms": int(raw.get("prey_rose_at_ms", 0)),
		"removed": removed,
		"settled": settled,
		"variant": String(raw.get("variant", "")),
		"player_structures": player_structures,
		"removed_structures": removed_structures,
	}


## Plantings key (web plantingsKey): depth 1 keeps the bare
## instanceId, deeper levels suffix their depth.
static func plantings_key(instance_id: String, depth: int) -> String:
	if depth <= 1:
		return instance_id
	return instance_id + "#" + str(depth)


## Player plantings remembered for one cave level, hydrated
## to live flora record shape (def re-attached). Empty until
## planting lands with tools/crafting.
func plantings_for(instance_id: String, depth: int) -> Array:
	var raw: Variant = cave_plantings.get(
		plantings_key(instance_id, depth), [])
	var out: Array = []
	if not raw is Array:
		return out
	for entry: Variant in raw:
		if not entry is Dictionary:
			continue
		var species := String(entry.get("species", ""))
		if species.is_empty():
			continue
		var record: Dictionary = entry.duplicate(true)
		var raw_pos: Variant = record.get("local_position", [0.0, 0.0])
		if raw_pos is Array and raw_pos.size() >= 2:
			record["local_position"] = Vector2(
				float(raw_pos[0]), float(raw_pos[1]))
		record["def"] = BioForgeSpeciesData.flora_def(species)
		out.append(record)
	return out


## Capture a level's player-planted flora (web
## captureCavePlantings): called when leaving a level and at
## save time. Wild flora regenerates; only the garden is kept.
func capture_plantings(
	instance_id: String, depth: int, flora: Array
) -> void:
	var kept: Array = []
	for entity: Dictionary in flora:
		if bool(entity.get("is_player_planted", false)):
			kept.append(_serialize_entity(entity))
	cave_plantings[plantings_key(instance_id, depth)] = kept


## One player-grown structure, JSON-safe: vectors become
## pairs, nested per-piece state recurses whole. Unknown
## fields ride along — a newer build's state must not be
## eaten by an older reader (save law).
static func _serialize_structure(
	structure: Dictionary
) -> Dictionary:
	var out: Dictionary = {}
	for key: String in structure.keys():
		out[key] = _serialize_value(structure[key])
	return out


static func _serialize_value(value: Variant) -> Variant:
	if value is Vector2:
		return [value.x, value.y]
	if value is Vector2i:
		return [value.x, value.y]
	if value is Vector3:
		return [value.x, value.y, value.z]
	if value is Color:
		return value.to_html(false)
	if value is Dictionary:
		var out: Dictionary = {}
		for key: String in value.keys():
			out[key] = _serialize_value(value[key])
		return out
	if value is Array:
		var out: Array = []
		for entry: Variant in value:
			out.append(_serialize_value(entry))
		return out
	return value


static func _deserialize_structure(
	raw: Dictionary
) -> Dictionary:
	if String(raw.get("id", "")).is_empty() \
			or String(raw.get("type", "")).is_empty():
		return {}
	var structure: Dictionary = raw.duplicate(true)
	var pos: Variant = structure.get("local_position", [0, 0])
	if pos is Array and pos.size() >= 2:
		structure["local_position"] = Vector2(
			float(pos[0]), float(pos[1]))
	if not structure["local_position"] is Vector2:
		structure["local_position"] = Vector2.ZERO
	var grid: Variant = structure.get("grid", [0, 0])
	if grid is Array and grid.size() >= 2:
		structure["grid"] = Vector2i(
			int(grid[0]), int(grid[1]))
	if not structure.get("grid") is Vector2i:
		var local: Vector2 = structure["local_position"]
		structure["grid"] = Vector2i(
			roundi(local.x / 2.0), roundi(local.y / 2.0))
	structure["level"] = int(structure.get("level", 0))
	structure["rotation"] = float(structure.get("rotation", 0.0))
	structure["door_open"] = 0.0
	structure["player_placed"] = true
	return structure


## Park one whole player structure into an unloaded zone
## (movable-vault cancel from another zone): appends to
## that zone's player_structures, never duplicates an id.
func append_player_structure(
	coords: Vector2i, structure: Dictionary
) -> void:
	var key := _key(coords)
	var raw: Variant = zones.get(key, {})
	var zone: Dictionary = {}
	if raw is Dictionary:
		zone = raw.duplicate(true)
	if zone.is_empty():
		zone = {
			"coords": [coords.x, coords.y], "census": {},
			"fauna": [], "parked_at_ms": 0,
			"prey_rose_at_ms": 0, "removed": [],
			"settled": [], "variant": "",
		}
	var structures: Array = zone.get("player_structures", [])
	for entry: Variant in structures:
		if entry is Dictionary and String(entry.get("id", "")) \
				== String(structure.get("id", "")):
			return
	structures.append(_serialize_structure(structure))
	zone["player_structures"] = structures
	zones[key] = zone
	save()


## Count one structure type across every visited zone's
## parked player structures (BioTunnel's one-pair rule
## spans countries). Loaded zones are the caller's count;
## this reads only zones NOT in loaded_keys.
func count_parked_structures(
	type: String, loaded_keys: Dictionary
) -> int:
	var total := 0
	for key: String in zones.keys():
		if loaded_keys.has(key):
			continue
		var zone: Variant = zones[key]
		if not zone is Dictionary:
			continue
		var structures: Variant = zone.get(
			"player_structures", [])
		if not structures is Array:
			continue
		for entry: Variant in structures:
			if entry is Dictionary \
					and String(entry.get("type", "")) == type:
				total += 1
	return total


## Wire form of one structure for co-op sync: the
## same JSON-safe shape parked snapshots store.
static func wire_structure(
		structure: Dictionary) -> Dictionary:
	return _serialize_structure(structure)


static func unwire_structure(
		raw: Dictionary) -> Dictionary:
	return _deserialize_structure(raw)


## Co-op removal into an unloaded zone: drop the
## player structure if parked there, and remember a
## dealt structure's id so the deal cannot resurrect
## it when the zone loads.
func remove_parked_structure(coords: Vector2i,
		structure_id: String,
		player_placed: bool) -> void:
	var key := _key(coords)
	var raw: Variant = zones.get(key, {})
	var zone: Dictionary = {}
	if raw is Dictionary:
		zone = raw.duplicate(true)
	if zone.is_empty():
		zone = {
			"coords": [coords.x, coords.y], "census": {},
			"fauna": [], "parked_at_ms": 0,
			"prey_rose_at_ms": 0, "removed": [],
			"settled": [], "variant": "",
			"player_structures": [],
			"removed_structures": [],
		}
	if player_placed:
		var kept: Array = []
		for entry: Variant in zone.get(
				"player_structures", []):
			if entry is Dictionary and String(
					entry.get("id", "")) == structure_id:
				continue
			kept.append(entry)
		zone["player_structures"] = kept
	else:
		var removed: Array = zone.get(
			"removed_structures", [])
		if structure_id not in removed:
			removed.append(structure_id)
		zone["removed_structures"] = removed
	zones[key] = zone
	save()


## Co-op fauna fact into parked country (a tame in a
## zone this client has not loaded): update the
## parked entity in place when it is known there.
func update_parked_fauna(fauna_id: String,
		fields: Dictionary) -> bool:
	for key: String in zones.keys():
		var zone: Variant = zones[key]
		if not zone is Dictionary:
			continue
		for entity: Variant in zone.get("fauna", []):
			if entity is Dictionary and String(
					entity.get("id", "")) == fauna_id:
				for field: String in fields.keys():
					entity[field] = fields[field]
				save()
				return true
	return false


## Parked player structures of one type in zones NOT
## loaded, as [{coords, structures}] — the BioTunnel
## pairing read (loaded zones speak live, never through
## their stale parked copies). Structures hydrate to
## live shape (local_position Vector2).
func parked_structures(
	type: String, loaded_keys: Dictionary
) -> Array:
	var out: Array = []
	for key: String in zones.keys():
		if loaded_keys.has(key):
			continue
		var zone: Variant = zones[key]
		if not zone is Dictionary:
			continue
		var coords_raw: Variant = zone.get("coords", [])
		if not coords_raw is Array or coords_raw.size() < 2:
			continue
		var found: Array = []
		var structures: Variant = zone.get(
			"player_structures", [])
		if structures is Array:
			for entry: Variant in structures:
				if entry is Dictionary and String(
						entry.get("type", "")) == type:
					var hydrated := _deserialize_structure(entry)
					if not hydrated.is_empty():
						found.append(hydrated)
		if not found.is_empty():
			out.append({
				"coords": Vector2i(
					int(coords_raw[0]), int(coords_raw[1])),
				"structures": found,
			})
	return out
