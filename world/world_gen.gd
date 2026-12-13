class_name BioForgeWorldGen
extends RefCounted
## Deterministic zone dealing for conversion slice 2.
##
## Web grounding: zones are 100 m tiles centered on spawn, so
## (-50..+50, -50..+50) is zone (0, 0), and home is always meadow
## (src/game/world/zones.ts). Census counts, spawn-clear radii,
## spacing, and the lantern-fern ring come from
## src/game/world/worldGen.ts. This module owns facts only; the
## view builds meshes from the dictionaries returned here.
##
## Zone dictionary shape:
## {coords:Vector2i, family:String, placeholder:bool, name:String,
##  ground_color:Color, flora:Array[Dictionary],
##  fauna:Array[Dictionary], grass:Array[Dictionary],
##  flowers:Array[Dictionary]}
## Entity dictionary shape:
## {id:String, species:String, name:String, local_position:Vector2,
##  rotation:float, scale:float, speed:float, def:Dictionary}
## Decor dictionary shape:
## {local_position:Vector2, rotation:float, scale:float, color:Color}

const ZONE_SIZE := 100.0
const ZONE_HALF_EXTENT := 50.0
const DEFAULT_WORLD_SEED := "bioforge-godot-slice-2" # DRAFT placeholder seed
const FLORA_MIN_SPACING := 1.0
const FAUNA_MIN_SPACING := 4.0
const SPAWN_CLEAR_FLORA := 2.5
const SPAWN_CLEAR_FAUNA := 3.0
const FERN_RING_MIN_RADIUS := 6.0
const FERN_RING_MAX_RADIUS := 16.0
const PLACEMENT_LIMIT := 46.0 # DRAFT margin inside the 100 m zone
const GRASS_TUFTS_PER_ZONE := 150 # DRAFT dressing density
const FLOWERS_PER_ZONE := 36 # DRAFT dressing density


static func zone_coords_at(world_position: Vector3) -> Vector2i:
	return Vector2i(
		floori((world_position.x + ZONE_HALF_EXTENT) / ZONE_SIZE),
		floori((world_position.z + ZONE_HALF_EXTENT) / ZONE_SIZE)
	)


static func zone_center(coords: Vector2i) -> Vector3:
	return Vector3(float(coords.x) * ZONE_SIZE, 0.0, float(coords.y) * ZONE_SIZE)


static func display_coords(coords: Vector2i) -> Vector2i:
	# Web display convention: north reads positive on screen while
	# engine north remains -Z (zones.ts displayZ).
	return Vector2i(coords.x, -coords.y)


static func zone_name(world_seed: String, coords: Vector2i) -> String:
	var rng := _rng_for(world_seed, coords, "zone-name")
	var first: String = BioForgeMeadowData.NAME_FIRST[rng.randi_range(0, BioForgeMeadowData.NAME_FIRST.size() - 1)]
	var second: String = BioForgeMeadowData.NAME_SECOND[rng.randi_range(0, BioForgeMeadowData.NAME_SECOND.size() - 1)]
	return first + " " + second


static func generate_zone(world_seed: String, coords: Vector2i) -> Dictionary:
	var is_home := coords == Vector2i.ZERO
	var flora_defs: Array[Dictionary] = BioForgeMeadowData.MEADOW_FLORA
	var fauna_defs: Array[Dictionary] = BioForgeMeadowData.MEADOW_FAUNA
	if is_home:
		flora_defs = BioForgeMeadowData.HOME_FLORA
		fauna_defs = BioForgeMeadowData.HOME_FAUNA

	var flora_rng := _rng_for(world_seed, coords, "flora")
	var fauna_rng := _rng_for(world_seed, coords, "fauna")
	var decor_rng := _rng_for(world_seed, coords, "decor")
	var flora_positions: Array[Vector2] = []
	var fauna_positions: Array[Vector2] = []
	var flora: Array[Dictionary] = []
	var fauna: Array[Dictionary] = []

	for def: Dictionary in flora_defs:
		var count: int = def["count"]
		for index in range(count):
			var position := _place(flora_rng, flora_positions, FLORA_MIN_SPACING, SPAWN_CLEAR_FLORA)
			if String(def["id"]) == "lantern_fern":
				position = _place_fern(flora_rng, flora_positions)
			flora_positions.append(position)
			flora.append(_entity(def, index, position, flora_rng))

	for def: Dictionary in fauna_defs:
		var count: int = def["count"]
		for index in range(count):
			var position := _place(fauna_rng, fauna_positions, FAUNA_MIN_SPACING, SPAWN_CLEAR_FAUNA)
			fauna_positions.append(position)
			fauna.append(_entity(def, index, position, fauna_rng))

	var tint_rng := _rng_for(world_seed, coords, "ground-tint")
	var ground_color := BioForgeMeadowData.GROUND_TINT.lerp(
		Color(0.34, 0.52, 0.24),
		tint_rng.randf_range(0.35, 0.75)
	)
	# Neighbor variation is intentionally modest: these are meadow
	# placeholders, not the other ten families wearing paint.
	if not is_home:
		ground_color = ground_color.lerp(Color(0.42, 0.56, 0.28), 0.18)

	return {
		"coords": coords,
		"family": BioForgeMeadowData.FAMILY_ID,
		"placeholder": not is_home,
		"name": zone_name(world_seed, coords),
		"ground_color": ground_color,
		"flora": flora,
		"fauna": fauna,
		"grass": _decor(decor_rng, GRASS_TUFTS_PER_ZONE, true),
		"flowers": _decor(decor_rng, FLOWERS_PER_ZONE, false),
	}


static func _entity(def: Dictionary, index: int, position: Vector2, rng: RandomNumberGenerator) -> Dictionary:
	var speed: float = def.get("speed", 0.0)
	var jitter: float = def.get("speed_jitter", 0.0)
	if speed > 0.0:
		speed *= 1.0 + rng.randf_range(-jitter, jitter)
	return {
		"id": String(def["id"]) + "_" + str(index + 1),
		"species": String(def["id"]),
		"name": String(def["name"]),
		"local_position": position,
		"rotation": rng.randf_range(0.0, TAU),
		"scale": rng.randf_range(0.9, 1.1), # DRAFT visual variation
		"speed": speed,
		"def": def,
	}


static func _decor(rng: RandomNumberGenerator, count: int, is_grass: bool) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var flower_colors: Array[Color] = [
		Color(0.98, 0.82, 0.35),
		Color(0.96, 0.52, 0.72),
		Color(0.72, 0.62, 1.0),
		Color(0.96, 0.94, 0.86),
	]
	for index in range(count):
		var color := Color(0.24, 0.56, 0.24).lerp(Color(0.48, 0.72, 0.28), rng.randf())
		if not is_grass:
			color = flower_colors[rng.randi_range(0, flower_colors.size() - 1)]
		items.append({
			"local_position": Vector2(
				rng.randf_range(-PLACEMENT_LIMIT, PLACEMENT_LIMIT),
				rng.randf_range(-PLACEMENT_LIMIT, PLACEMENT_LIMIT)
			),
			"rotation": rng.randf_range(0.0, TAU),
			"scale": rng.randf_range(0.75, 1.35),
			"color": color,
		})
	return items


static func _place(
	rng: RandomNumberGenerator,
	existing: Array[Vector2],
	min_spacing: float,
	spawn_clear: float
) -> Vector2:
	var best := Vector2.ZERO
	var best_score := -1.0
	for attempt in range(200):
		var candidate := Vector2(
			rng.randf_range(-PLACEMENT_LIMIT, PLACEMENT_LIMIT),
			rng.randf_range(-PLACEMENT_LIMIT, PLACEMENT_LIMIT)
		)
		if candidate.length() < spawn_clear:
			continue
		var nearest := 999.0
		for other: Vector2 in existing:
			nearest = minf(nearest, candidate.distance_to(other))
		if nearest >= min_spacing:
			return candidate
		if nearest > best_score:
			best_score = nearest
			best = candidate
	return best


static func _place_fern(rng: RandomNumberGenerator, existing: Array[Vector2]) -> Vector2:
	for attempt in range(200):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(FERN_RING_MIN_RADIUS, FERN_RING_MAX_RADIUS)
		var candidate := Vector2(cos(angle), sin(angle)) * radius
		var clear := true
		for other: Vector2 in existing:
			if candidate.distance_to(other) < FLORA_MIN_SPACING:
				clear = false
		if clear:
			return candidate
	return Vector2(FERN_RING_MIN_RADIUS, 0.0)


static func _rng_for(world_seed: String, coords: Vector2i, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash_text(world_seed + ":" + stream + ":" + str(coords.x) + "," + str(coords.y))
	return rng


static func hash_text(text: String) -> int:
	# A small explicit hash keeps dealing stable across engine
	# versions; each stream and zone receives an independent seed.
	var hash_value := 2166136261
	for byte: int in text.to_utf8_buffer():
		hash_value = int(hash_value ^ byte)
		hash_value = int((hash_value * 16777619) & 0xffffffff)
	return hash_value
