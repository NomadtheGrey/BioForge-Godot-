class_name BioForgeWorldView
extends Node3D
## Renderer and wander simulation for conversion slices 2-4.
##
## BioForgeWorldGen owns the dealt facts. This view turns those
## facts into primitive meshes and advances creature wander
## state; it does not deal species or invent census numbers.
## Wander keeps the web shape from src/hooks/useWorldEntities.ts:
## targets re-rolled within a 12 m square, arrival 0.4 m, pauses
## between walks. Pause durations and zone-bound clamping are
## DRAFT conversion adaptations for the loaded-zone simulation.
##
## Slice 4 performance shape: flora and fauna render through
## per-zone MultiMesh buckets with instance colors, so a full
## 3x3 neighborhood of dealt life costs dozens of draw calls,
## not thousands of nodes. Creature transforms update in place.
##
## Slice 5 bodies: species with extracted body data
## (BioForgeBodyBuilder) render as their web part lists through
## shape buckets; species whose family has not landed yet keep
## the slice 2/4 placeholder dress (body/head/legs/feature).
## Cheap life: wing flap and flight bob from the web flight
## specs, the puff hop. Parity P4 batch 1 (2026-12-13) added
## the web wander model, Brownian idle wiggle, blink hare,
## hermit day-hold, boiler-crab steam, and hunter alert
## regard (BioForgeCreatureMotion owns the census and math),
## and retired the DRAFT gait bob / turn lean / breathing —
## web creatures have none of them. Parity P4 batch 2
## (2026-12-13) adds the social/species engines
## (BioForgeSocialMotion): valley staff, answer-deer mirror,
## heartbearer road, meadowback sentinel, moon-moth candle
## road, fall-hawk stoop, lodestone stare, hush-hound
## pursuit + leash latch, cave citizens (motion only;
## caves are P5). Per-zone social context is built once at
## load — no engine scans the 3x3.
##
## Glow pass (2026-12-13, Adam's word): emissive creature and
## flora parts ride emissive buckets — per-instance
## custom data carries emissive rgb + web intensity into a glow
## shader (EMISSION = emissive * intensity * GLOW_ENERGY), and
## the WorldEnvironment in main.tscn blooms what crosses the
## threshold. No day cycle yet, so bloom is always on; numbers
## DRAFT until Adam's pin pass.
##
## Flora fix (2026-12-13, Adam's word after the glow-pass
## screenshot): flora wears its exact web bodies
## (BioForgeFloraBuilder part rows) through the same buckets;
## the cone grass / sphere flowers dressing is gone because the
## web build has none — its ground is vertex-colored terrain
## (quadrant colors under a biome tint, path lightened at the
## center), and the ground here now paints the same shape.
##
## Slice 6, the One Law: zones park into BioForgeParkedSnapshots
## when they unload (and on quit), and resolve immigration
## (BioForgeOneLaw) when they load again — wandering, births, the
## far country, on the absence clock. The parked store is the
## minimal slice-9 predecessor, not a save system.
##
## Parity P3, water (Adam, 2026-12-13): flat grid-look discs
## and ribbons over exact web dealing — BioForgeWaterField
## ports the landform field as math only (terrain parked).
## Parity fidelity (2026-12-20) stands the landform up:
## BioForgeTerrain displaces the ground mesh + heightmap
## collision from that same field, and flora/fauna/
## structures/water seat on ground_height_at_world.
## Dealing, saves, and the field itself are untouched;
## limits (2.5 m grid, no shared build datum yet) are
## named in world/terrain.gd. Flora hazards, flora
## persistence, and BioTunnel travel land in the same
## pass (world/flora_hazards.gd, world/tunnel.gd).
## Swimmers ride their surface less the web swim depth (night
## rise and the plunge-duck dive cycle included); land species
## surface-ride deep water/brine, never lava (Adam's land-swim
## pin, render-only). Pond citizens' wander clamps to their
## anchor disc, web pond bounds. Web water has no surface
## animation (static materials, waterField.ts) — none here.
##
## Parity P2b, flora cheap-life (Adam, 2026-12-13): plants move
## — DRAFT sway per plant, the petal-mill hub spin and the
## puffbell hour ported from web (BioForgeFloraLife owns the
## census and the math). Flora instance transforms now update
## per frame like fauna; the puffbell reads the sky phase, so
## main wires the sky in (null-safe: fresh-morning phase).
##
## Parity P5 batch 1, structures (2026-12-13): world-dealt
## cave mouths + ruin landmarks with generated dressing, root
## bridges, family scenery, the Presence, and the starter
## homestead with its beating heart tile — dealt by
## BioForgeStructures exactly as worldGen.ts deals them,
## rendered through the same part buckets as life, solid via
## static bodies shaped by the web collision table (discs,
## edge-panel boxes, story levels). Iris doors open on
## proximity (web 2.5 m trigger, 0.15 lerp, leaves slide).
## Fauna meet edge panels through the web barrier function
## (defined in web collision.ts, unwired there; wired here,
## pens-ready, fliers exempt).
##
## Parity P5 batch 2, the cavern instance (2026-12-13):
## BioForgeCavern generates the level from the mouth's
## instanceId alone (web seed law); this view builds it as
## one more record — same creature/plant/structure shapes,
## same buckets, same sim step — on a node offset far below
## the surface world, so surface zones stay loaded and
## untouched while the player is below (web parks its lists;
## the offset is the Godot shape of that separation, and
## surface stepping pauses while an instance stands open,
## as web's parked lists do). Descent pushes the level's
## record onto a stack exactly as left (web caveStack);
## exit/vine restore the surface at the mouth's clear-ground
## anchor. Only plantings persist (parked store seam).
##
## Parity P5 batch 3, the ruin interior (2026-12-13): the
## same instance office, second tenant. BioForgeRuinInterior
## generates from the landmark's instanceId alone; the record
## holds no flora/fauna (web ruins are empty of citizens),
## feature structures + scenery through the part buckets,
## wall/rubble solids, feature lights, no ceiling — dim
## daylight leaks through the fallen roof (sky ruin gloom).
## Nothing persists: re-entry regenerates pristine, web law.
## Exit lands at the landmark anchor asked against restored
## surface collision (the stuck-in-ruin law's home).
##
## Zone record shape: {data:Dictionary, node:Node3D,
##   creatures:Array[Dictionary], buckets:Dictionary,
##   fauna_nodes:Array[Node], plants:Array[Dictionary],
##   flora_buckets:Dictionary, census:Dictionary,
##   social_ctx:Dictionary, structure_buckets:Dictionary,
##   structure_dynamic:Array, door_solids:Array,
##   structure_nodes:Array, structure_body:StaticBody3D,
##   removed_structures:Array,
##   prey_rose_at_ms:int, removed:Array, settled:Array}
## Plant record shape: {entity:Dictionary, phase:float,
##   height:float, mature:bool, part_slots:Array}
## Creature record shape: {entity:Dictionary,
##   local_position:Vector2, target:Vector2,
##   phase:float, heading:float, alert:bool, anim_time:float,
##   stare_t:float, stare_committed:bool,
##   wiggle:Dictionary, steam_slot:int,
##   rng:RandomNumberGenerator, body_index:int, leg_start:int,
##   feature_start:int, part_slots:Array}
## Part slot shape: [bucket_key:String, index:int, part:Dictionary]

const LOAD_RADIUS := 1 # DRAFT: home plus immediate neighbors (3x3)
# DRAFT glow energy: web intensity 0.85 (biolum palette) lands
# at 1.36, past the environment's HDR threshold of 1.0; weak
# emissive (0.1-0.4) stays a sheen, not a halo.
const GLOW_ENERGY := 1.6
const WANDER_RADIUS := 12.0
const WANDER_ARRIVAL := 0.4
const WANDER_LIMIT := 46.0 # DRAFT zone-bound margin
# Web wild flora stands at growthStage 3: render scale is
# entity scale * (0.45 + stage * 0.14) (floraMeshes.ts
# updateFloraMeshImpl). Slice 8 batch 1: harvest resets a
# plant to stage 0 and it regrows over FLORA_MATURE_SECONDS
# to stage 5 (useWorldEntities stage law, verbatim).
const FLORA_GROWTH_SCALE := 0.87
const FLORA_DEALT_STAGE := 3
# Doorway reach (P5 batch 2): web steps through on a tool
# click; until tools land, proximity + E is the seam. DRAFT.
const INTERACT_RANGE := 3.5
# Tool slots (slice 8 batch 3), web numbers verbatim:
# solvent dissolve 8 hp/s for 4 s, provocation held 30 s
# (useWorldEntities), plant spacing 1 m
# (useToolInteractions), fertilizer boost 2.5x for 30 s
# (useWorldEntities FERTILIZED_GROWTH_MULT / duration).
const DISSOLVE_SECONDS := 4.0
const DISSOLVE_DAMAGE_PER_SECOND := 8.0
const PROVOKED_SECONDS := 30.0
const MIN_PLANT_SPACING := 1.0
const FERTILIZER_DURATION_SECONDS := 30.0
const FERTILIZED_GROWTH_MULT := 2.5

var world_seed: String = BioForgeWorldGen.DEFAULT_WORLD_SEED
## Hand-name knowing state (Adam 2026-12-21), kept
## current by main: scanner codex, used-by-hand set,
## scanner grafted. Grey impressions until named.
var knowing_codex: Dictionary = {}
var knowing_used: Dictionary = {}
var scanner_owned := false
var orbit_enabled := true
## The sky, wired by main: flora cheap-life reads its phase
## (puffbell hour). Null in headless tests that skip the sky.
var sky: BioForgeSky
## The player's world position, wired by main each frame:
## hunter alert regard reads it. Null-safe via has_player —
## headless tests that skip the player get no regard.
var player_position := Vector3.ZERO
var has_player := false
## Injectable parked-store path + clock, for the driven test;
## production leaves both at their defaults.
var parked_path: String = BioForgeParkedSnapshots.DEFAULT_PATH
var now_override_ms: int = -1
## Combat arming (web combatArmedRef): difficulty !=
## peaceful AND zone != refuge. Slice 9 wires the save's
## difficulty through set_difficulty(); Peaceful is the
## new-world default. Hunt chase/bite remain the modes
## seam closed parity landing 3: armed hunters chase
## and bite; Peaceful keeps the regard theater.
var combat_armed := false
## The world's law (slice 9): the attached save's
## difficulty. The host's save decides (web HOST'S LAW);
## single-player here, so this world's save is the host.
var difficulty := "peaceful"
## Death drops waiting for main to spawn (sample items):
## [{item_id, count, position}] in world space.
var pending_drops: Array = []
## Tool verbs office (slice 8 batch 3): targets and
## verbs against the live records; wired in setup().
var tool_office := BioForgeToolOffice.new()
## Base office (slice 8 batch 5): placement, storage,
## buildable verbs, movable vaults, dissolve reclaim.
var base_office := BioForgeBaseOffice.new()
## Chime warnings waiting for main to tell (sound slice
## owns the bell; the warning text lands batch 5). The
## meadowback sentinel bell (batch 6) queues here too.
var pending_chime_warnings: Array = []
## Companion office (slice 8 batch 6): lure verdicts,
## orders, sheds, hearth clocks. Wired in setup().
var companion_office := BioForgeCompanionOffice.new()
## Pen office (Clarissa's pens, 2026-12-14): yards,
## residents, fed cycles, the teaching panel. Wired
## in setup(); stepped at 1 Hz beside the chimes.
var pen_office := BioForgePenOffice.new()
## Pen births waiting for main to announce.
var pending_pen_births: Array = []
## Loose drops, wired by main: guard-collectors read the
## snapshot and the world removes what they fetch;
## pending_collected credits through main's pouch gain.
var drop_source: BioForgeDroppedItems
var pending_collected: Array = []
## Bites waiting for main's shield resolution (parity
## landing 3): [{species, attacker_id, damage, position}]
## position is world XZ of the attacker for the arc read.
var pending_player_hits: Array = []
## Asks Back office (parity landing): main owns it and
## seats the reference here so zone builds can apply
## saga consequences (abundance/removals/settled) to
## the dealt lists. Null-safe: no office, no change —
## base dealing stays byte-identical.
var asks_back: BioForgeAsksBack
## Flora hazard tells waiting for main (warn events):
## [{title, body}] — the readable tell, never silent.
var pending_flora_warnings: Array = []
## Mouth-vine snare deadline on the sim clock: while
## _elapsed stands under it, main holds the player at
## BioForgeFloraHazards.SNARE_FACTOR speed (web 40%).
var flora_snare_until := -1.0
var _ghost_node: Node3D
var _ghost_key := ""
var _chime_accum := 0.0

var _camera: Camera3D
var _zones: Dictionary = {}
# Cave stamp caches (2026-12-28): dealt zone data
# generated early for a neighbour's stamp is kept
# and consumed by that zone's own load, so the
# neighbour-aware stamp costs no extra dealing;
# stamp lists are immutable (mouths cannot dissolve)
# and cache per zone for the seed's life.
var _dealt_cache: Dictionary = {}
var _stamp_cache: Dictionary = {}
# Instance state (P5 batches 2/3): {} on the surface, or
# {kind:"cavern"|"ruin", record, stack, mouth_id,
# mouth_coords, instance_id, family, hops, depth, tier}.
var _instance: Dictionary = {}
var _parked := BioForgeParkedSnapshots.new()
var _materials: Dictionary = {}
var _meshes: Dictionary = {}
var _orbit_angle := 0.65
var _elapsed := 0.0
# Player pace, measured web-shape (useWorldEntities): the
# deer's mirror and the taster's hundred paces read it.
var _prev_player_xz := Vector2.ZERO
var _has_prev_player := false
var _player_speed := 0.0
# Batch 6 session clocks: loaded center (follower
# migration), hearth arrival quiet times (web hearthRef).
var _loaded_center := Vector2i(99999, 99999)
var _zone_entered_at := 0.0
var _hearth_last_departure_at := -1000000.0
var _hearth_last_arrival_at := -1000000.0


func setup(seed_value: String, camera: Camera3D) -> void:
	world_seed = seed_value
	_dealt_cache.clear()
	_stamp_cache.clear()
	_camera = camera
	tool_office.world = self
	base_office.world = self
	companion_office.world = self
	pen_office.world = self
	_ghost_node = Node3D.new()
	_ghost_node.name = "PlacementGhost"
	_ghost_node.visible = false
	add_child(_ghost_node)
	_parked.load_for_seed(world_seed, _now_ms(), parked_path)
	ensure_zones_around(Vector2i.ZERO)
	if orbit_enabled:
		_update_orbit(0.0)


func _now_ms() -> int:
	if now_override_ms >= 0:
		return now_override_ms
	return int(Time.get_unix_time_from_system() * 1000.0)


## Wall-clock now for timestamp-law readers (planter,
## wall bin): one clock, injectable for the driven test.
func now_ms() -> int:
	return _now_ms()


## The world's wall-clock age in days — the calendar clock the
## HUD Day count and the sky's moon drift read (web skyCalendar:
## the world keeps its own time, watched or not).
func world_day_float() -> float:
	return BioForgeOneLaw.sky_day_float(_parked.created_at_ms, _now_ms())


## The parked record for a zone (test seam + future save seam).
func parked_snapshot(coords: Vector2i) -> Dictionary:
	var info := BioForgeWorldGen.zone_info(world_seed, coords)
	return _parked.snapshot(coords, info)


func ensure_zones_around(center: Vector2i) -> void:
	if in_instance():
		return # streaming is a surface office (P5 batch 2)
	# Follow companions cross with the player (web zone
	# travel): extract before departing zones park, so a
	# follower is never parked behind and never duplicated.
	# Stay/guard companions remain where they were posted.
	var followers: Array = []
	if _loaded_center != center and _loaded_center.x != 99999:
		followers = _extract_followers()
		_zone_entered_at = _elapsed
	var wanted: Dictionary = {}
	for dx in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
		for dz in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
			var coords := center + Vector2i(dx, dz)
			wanted[_zone_key(coords)] = coords
	# Departing zones park first, stamped now: their absence clock
	# starts at unload, and they stand as donors for what loads.
	for key: String in _zones.keys():
		if wanted.has(key):
			continue
		var record: Dictionary = _zones[key]
		_park_record(record, _now_ms())
		var node: Node3D = record["node"]
		node.queue_free()
		_zones.erase(key)
	_parked.save()
	# The player's zone resolves first, then neighbors in a stable
	# order, so a donor update lands before that donor's own load.
	var ordered: Array[Vector2i] = [center]
	var rest: Array[Vector2i] = []
	for coords: Vector2i in wanted.values():
		if coords != center:
			rest.append(coords)
	rest.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.x != b.x:
			return a.x < b.x
		return a.y < b.y
	)
	ordered.append_array(rest)
	for coords: Vector2i in ordered:
		if _zones.has(_zone_key(coords)):
			continue
		_build_zone(coords)
	_loaded_center = center
	if not followers.is_empty():
		_insert_followers(center, followers)


## Pull follow companions out of every loaded record
## (entities whole, live position/target folded in).
## Records that lose one rebuild their fauna buckets.
func _extract_followers() -> Array:
	var followers: Array = []
	for record: Dictionary in _zones.values():
		var kept: Array = []
		var lost := false
		for creature: Dictionary in record["creatures"]:
			var entity: Dictionary = creature["entity"]
			var command := String(entity.get("command", ""))
			var following := bool(entity.get("is_tamed", false)) \
				and (command == "follow" or (command.is_empty()
					and String(entity.get("state", "")) == "following"))
			if following:
				var carried := entity.duplicate(true)
				carried["local_position"] = creature["local_position"]
				carried["target"] = creature["target"]
				carried["rotation"] = float(creature["heading"])
				followers.append(carried)
				lost = true
			if not following:
				kept.append(entity)
		if lost:
			record["data"]["fauna"] = kept
			_rebuild_fauna(record)
	return followers


## Materialize followers beside the player in the new
## center zone, web's loose entry ring. An id already
## resident is never duplicated.
func _insert_followers(center: Vector2i, followers: Array) -> void:
	var record: Dictionary = _zones.get(_zone_key(center), {})
	if record.is_empty():
		return
	var center_world := BioForgeWorldGen.zone_center(center)
	var player_local := Vector2(
		player_position.x - center_world.x,
		player_position.z - center_world.z)
	var resident: Dictionary = {}
	for entity: Dictionary in record["data"]["fauna"]:
		resident[String(entity["id"])] = true
	var added := false
	for index in range(followers.size()):
		var entity: Dictionary = followers[index]
		if resident.has(String(entity["id"])):
			continue
		var offset := Vector2(
			float(index % 3 - 1) * 1.6,
			(float(index / 3) - 0.5) * 1.6)
		var born := _clamp_wander(player_local + offset)
		entity["local_position"] = born
		entity["target"] = born
		record["data"]["fauna"].append(entity)
		added = true
	if added:
		_rebuild_fauna(record)
		park_record_now(record)


## Park every loaded zone and write the store — the quit seam, so
## time away from the game is absence too. Mid-delve, the
## level's plantings capture first (web save-time capture).
func park_all() -> void:
	if in_instance() and instance_kind() == "cavern":
		_capture_instance_plantings()
	# Movable-vault projection: a quit mid-haul parks the
	# carried entity at the player's feet in the saved
	# copy only; the carry itself is never persisted.
	var projection := base_office.carry_projection(
		player_position)
	for record: Dictionary in _zones.values():
		var snapshot := _snapshot_from_live(record, _now_ms())
		if not projection.is_empty() \
				and projection["record"] == record:
			snapshot["player_structures"].append(
				projection["entity"])
		_parked.store(snapshot)
	_parked.save()


## Set the world's law and re-read arming for the zone
## the player stands in (slice 9; web isArmedAt). Main
## calls this on create/load and on every zone change.
func set_difficulty(value: String, player_zone: Vector2i) -> void:
	difficulty = value
	combat_armed = BioForgeSaveSystem.is_armed_at(
		difficulty, player_zone)


## The parked store whole, for a save record (slice 9):
## park every loaded zone first (absence clocks stamp
## now, carry projects at the feet — web saveNow), then
## hand main the dict to embed. Live zones keep living;
## their parked copies are the save's snapshot, and
## unload re-parks fresher truth over them.
func export_parked() -> Dictionary:
	park_all()
	return _parked.to_dict()


## Adopt a saved world (slice 9 create/load): drop every
## live zone and instance, take the seed + parked store
## the record carries, and deal the 3x3 around the
## player's zone — parked snapshots resolve their absence
## through the ordinary zone-load path, so a week away
## is an absence too (web applySavedGame).
func adopt_world(
	seed_value: String, parked_data: Dictionary,
	save_parked_path: String, center: Vector2i
) -> void:
	if in_instance():
		var record: Dictionary = _instance["record"]
		_free_record(record)
		for frame: Dictionary in _instance["stack"]:
			_free_record(frame["record"])
		_instance = {}
	for zone_record: Dictionary in _zones.values():
		_free_record(zone_record)
	_zones = {}
	_dealt_cache.clear()
	_stamp_cache.clear()
	_loaded_center = Vector2i(99999, 99999)
	world_seed = seed_value
	parked_path = save_parked_path
	_parked.from_dict(
		parked_data, seed_value, _now_ms(), save_parked_path)
	ensure_zones_around(center)


## Where a save taken mid-delve wakes the player (web
## buildCurrentPlayerState): outside the instance, at
## the mouth's exit anchor, on solid ground. Read-only —
## the delve itself is never saved. {} on the surface.
func instance_exit_anchor() -> Dictionary:
	if not in_instance():
		return {}
	var coords: Vector2i = _instance["mouth_coords"]
	var mouth_id := String(_instance["mouth_id"])
	var link_key := "cave"
	if instance_kind() == "ruin":
		link_key = "ruin"
	var center := BioForgeWorldGen.zone_center(coords)
	var mouth: Dictionary = {}
	var zone_record: Dictionary = _zones.get(
		_zone_key(coords), {})
	if not zone_record.is_empty():
		for structure: Dictionary in zone_record["data"].get(
				"structures", []):
			if String(structure["id"]) == mouth_id:
				mouth = structure
	var exit_local := Vector2.ZERO
	var mouth_local := Vector2.ZERO
	if not mouth.is_empty():
		mouth_local = mouth["local_position"]
		exit_local = mouth[link_key]["exit"]
	var structures: Array = []
	if not zone_record.is_empty():
		structures = zone_record["data"].get("structures", [])
	var exit_ground := _ground_local(coords, exit_local)
	var clear := BioForgeStructures.find_clear_ground(
		exit_local, structures,
		BioForgeStructures.story_index_for_height(exit_ground),
		1.0, 20.0, false, exit_ground)
	if clear.x > 9000.0:
		clear = exit_local
	var facing := clear - mouth_local
	var yaw := 0.0
	if facing.length() > 0.001:
		yaw = _player_yaw(facing.normalized())
	return {
		# Stamped: exit lands on the approach cut,
		# not the natural field under it.
		"position": Vector3(center.x + clear.x,
			_ground_local_stamped(coords, clear) + 0.05,
			center.z + clear.y),
		"yaw": yaw,
		"coords": coords,
	}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		park_all()


func _exit_tree() -> void:
	park_all()


func _park_record(record: Dictionary, parked_at_ms: int) -> void:
	_parked.store(_snapshot_from_live(record, parked_at_ms))


## A live zone as a snapshot: creature positions/targets/headings
## fold back into their entities; census and law notes ride along.
func _snapshot_from_live(record: Dictionary, parked_at_ms: int) -> Dictionary:
	var data: Dictionary = record["data"]
	var fauna: Array = []
	for creature: Dictionary in record["creatures"]:
		var entity: Dictionary = creature["entity"].duplicate(true)
		entity["local_position"] = creature["local_position"]
		entity["target"] = creature["target"]
		entity["rotation"] = float(creature["heading"])
		fauna.append(entity)
	var variant: Dictionary = data.get("variant", {})
	# Player-grown structures whole, plus stateful dealt
	# pieces (the starter mound's stock) as overrides.
	var player_structures: Array = []
	for structure: Dictionary in data.get("structures", []):
		if bool(structure.get("player_placed", false)) \
				or String(structure["type"]) \
					== "cultivation_mound":
			player_structures.append(structure.duplicate(true))
	# Flora persistence (parity fidelity): only non-default
	# plants store a clock; dissolved wild plants store a
	# removal; player-planted flora stores whole so it
	# re-roots. Dealt flora otherwise re-deals from seed.
	_fold_plant_state(record)
	var flora_state: Dictionary = {}
	for plant: Dictionary in record.get("plants", []):
		var entity: Dictionary = plant["entity"]
		if bool(entity.get("is_player_planted", false)):
			continue
		if float(plant.get("harvest_timer", 0.0)) > 0.0 \
				or int(plant.get("growth_stage",
					FLORA_DEALT_STAGE)) != FLORA_DEALT_STAGE \
				or bool(plant.get("fertilized_yield", false)) \
				or float(plant.get("fertilizer_timer", 0.0)) > 0.0:
			flora_state[String(entity["id"])] = {
				"harvest_timer": float(plant["harvest_timer"]),
				"growth_stage": int(plant["growth_stage"]),
				"fertilized_yield": bool(
					plant.get("fertilized_yield", false)),
				"fertilizer_timer": float(
					plant.get("fertilizer_timer", 0.0)),
				"saved_at_ms": _now_ms(),
			}
	for removed_id: String in record.get("flora_removed", []):
		flora_state[removed_id] = {"removed": true}
	var planted_flora: Array = []
	for entity: Dictionary in data.get("flora", []):
		if bool(entity.get("is_player_planted", false)):
			planted_flora.append(
				BioForgeParkedSnapshots.wire_structure(entity))
	return {
		"coords": data["coords"],
		"flora_state": flora_state,
		"planted_flora": planted_flora,
		"census": record["census"].duplicate(),
		"fauna": fauna,
		"parked_at_ms": parked_at_ms,
		"prey_rose_at_ms": int(record["prey_rose_at_ms"]),
		"removed": record["removed"].duplicate(),
		"settled": record["settled"].duplicate(true),
		"variant": String(variant.get("id", "")),
		"player_structures": player_structures,
		"removed_structures": record.get(
			"removed_structures", []).duplicate(),
	}


func zone_count() -> int:
	return _zones.size()


func creature_count() -> int:
	var total := 0
	for record: Dictionary in _zones.values():
		var creatures: Array = record["creatures"]
		total += creatures.size()
	return total


func creature_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for record: Dictionary in _zones.values():
		var data: Dictionary = record["data"]
		var center := BioForgeWorldGen.zone_center(data["coords"])
		for creature: Dictionary in record["creatures"]:
			var local_position: Vector2 = creature["local_position"]
			positions.append(center + Vector3(local_position.x, 0.0, local_position.y))
	return positions


## Liquid at the player's feet for the player
## controller: {liquid, depth, surface_y} or {} when
## dry (P3). Feet-aware (Adam 2026-12-27, hovering is
## not wading): a deck, a jump, or an upper story over
## liquid is dry; depth is over the feet, not over the
## carved basin floor under a submerged deck. The
## caller passes global_position, whose origin is the
## feet. Creatures/flora keep the XZ liquid_at read.
func liquid_at_world(world_position: Vector3) -> Dictionary:
	return BioForgeWaterField.liquid_at_feet(
		world_seed, world_position)


## Exact carved ground height under a world point — the
## one seating query (BioForgeTerrain). Surface only:
## instances keep their flat floors and never ask.
func ground_height_at_world(world_position: Vector3) -> float:
	return BioForgeTerrain.height_at(
		world_seed, world_position.x, world_position.z)


## Ground height under a zone-local point.
func _ground_local(coords: Vector2i, local: Vector2) -> float:
	var center := BioForgeWorldGen.zone_center(coords)
	return BioForgeTerrain.height_at(
		world_seed, center.x + local.x, center.z + local.y)


## Cave stamps touching one zone, neighbour mouths
## included: a stamp reaches 7.5 m and can cross the
## seam, so both sides must raise the same vertices
## or the hill tears at the border. Neighbour data
## comes from the live record, the dealt cache, or a
## fresh deal kept in the cache for that zone's own
## load to consume — neighbour-aware at no extra
## dealing cost. Mouths are dealt facts and cannot
## dissolve, so the list caches for the seed's life.
func _cave_stamps(coords: Vector2i, data: Dictionary = {}) -> Array:
	var key := _zone_key(coords)
	if _stamp_cache.has(key):
		return _stamp_cache[key]
	var stamps: Array = []
	var center := BioForgeWorldGen.zone_center(coords)
	var half := BioForgeWorldGen.ZONE_SIZE * 0.5
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var ncoords := coords + Vector2i(dx, dz)
			var ndata := data
			if ncoords != coords or ndata.is_empty():
				ndata = _zone_data_for_stamps(ncoords)
			for stamp: Dictionary in BioForgeTerrain.cave_stamps_for(
					world_seed, ncoords,
					ndata.get("structures", [])):
				# Only stamps that can touch this zone.
				var sx := clampf(float(stamp["x"]),
					center.x - half, center.x + half)
				var sz := clampf(float(stamp["z"]),
					center.z - half, center.z + half)
				if Vector2(float(stamp["x"]) - sx,
						float(stamp["z"]) - sz).length() \
						<= BioForgeTerrain.CAVE_STAMP_RADIUS:
					stamps.append(stamp)
	_stamp_cache[key] = stamps
	return stamps


func _zone_data_for_stamps(coords: Vector2i) -> Dictionary:
	var key := _zone_key(coords)
	if _zones.has(key):
		return _zones[key]["data"]
	if _dealt_cache.has(key):
		return _dealt_cache[key]
	var dealt := BioForgeWorldGen.generate_zone(world_seed, coords)
	_dealt_cache[key] = dealt
	return dealt


## Stamped ground under a zone-local point: natural
## field plus cave hills. Dressing, glow flora,
## creatures and exit spawn seat on this inside
## stamp radius; dealing, floor snap and liquid
## stay natural (see BioForgeTerrain).
func _ground_local_stamped(
	coords: Vector2i, local: Vector2
) -> float:
	var center := BioForgeWorldGen.zone_center(coords)
	return BioForgeTerrain.stamped_height_at(
		world_seed, center.x + local.x, center.z + local.y,
		_cave_stamps(coords))


## Seat a world XZ on the ground (+lift): teleports,
## spawns, and tunnel arrivals land on the land, not y=0.
func seated_world_position(xz: Vector2, lift: float = 0.05) -> Vector3:
	return Vector3(xz.x,
		BioForgeTerrain.height_at(world_seed, xz.x, xz.y) + lift,
		xz.y)


## The Player's Hand dial standing in a loaded zone:
## "calling", "warded", or "" — read from the zone's
## own structures, the same truth the resolver reads
## from the parked snapshot. No save state.
func dial_at(coords: Vector2i) -> String:
	var record: Dictionary = _zones.get(_zone_key(coords), {})
	if record.is_empty():
		return ""
	return BioForgeHandOffice.dial_of(
		record["data"].get("structures", []))


func zone_data(coords: Vector2i) -> Dictionary:
	var record: Dictionary = _zones.get(_zone_key(coords), {})
	if record.is_empty():
		return {}
	return record["data"]


## World facts for the audio conductor (P6): the
## standing record's fauna/structures in world XZ and
## its flora count. The conductor is a listener — it
## reads transitions, never writes. Instance records
## answer while underground/in a ruin (web snapshot
## fauna is the standing list either way).
func audio_facts(coords: Vector2i) -> Dictionary:
	var record: Dictionary = {}
	if in_instance():
		record = _instance["record"]
	if not in_instance():
		record = _zones.get(_zone_key(coords), {})
	if record.is_empty():
		return {"fauna": [], "structures": [],
			"flora_count": 0}
	var origin := (record["node"] as Node3D).position
	var fauna: Array = []
	for creature: Dictionary in record.get("creatures", []):
		var entity: Dictionary = creature["entity"]
		var local: Vector2 = creature["local_position"]
		fauna.append({
			"id": String(entity["id"]),
			"species": String(creature["species"]),
			"state": String(entity.get("state", "")),
			"alert": bool(creature.get("alert", false)),
			"x": origin.x + local.x,
			"z": origin.z + local.y,
			"is_tamed": bool(entity.get("is_tamed", false)),
			"health": float(entity.get("health", 0.0)),
			"max_health": float(
				entity.get("max_health", 0.0)),
		})
	var structures: Array = []
	var data: Dictionary = record.get("data", {})
	for structure: Dictionary in data.get("structures", []):
		var local: Vector2 = structure.get(
			"local_position", Vector2.ZERO)
		structures.append({
			"type": String(structure["type"]),
			"id": String(structure.get("id", "")),
			"door_open": float(
				structure.get("door_open", 0.0)),
			"x": origin.x + local.x,
			"z": origin.z + local.y,
		})
	return {
		"fauna": fauna,
		"structures": structures,
		"flora_count": record.get("plants", []).size(),
	}


## Every live light source in the standing records,
## ground-seated, for the pooled lighting system
## (world/light_pool.gd; Adam 2026-12-22 rebuild).
## Surface: every loaded zone's flora and structures
## (web gathered its live meshes the same way).
## Instance: the cavern/ruin record only — the
## surface stands down underground, as its node
## hides. Flora seat on their plant origin (terrain
## or pond surface or instance floor, already
## resolved at build); structures on their ground
## plus a story per level (web placement formula).
func light_sources() -> Array:
	var records: Array = []
	if in_instance():
		records.append(_instance["record"])
	else:
		for record: Dictionary in _zones.values():
			records.append(record)
	var sources: Array = []
	for record: Dictionary in records:
		var origin := (record["node"] as Node3D).position
		var data: Dictionary = record.get("data", {})
		var instance := bool(data.get("instance", false))
		var coords: Vector2i = data.get("coords", Vector2i.ZERO)
		for plant: Dictionary in record.get("plants", []):
			var spec := BioForgeLightPool.flora_spec(
				String(plant["species"]),
				int(plant.get("growth_stage", 3)))
			if spec.is_empty():
				continue
			var plant_origin: Vector3 = plant["origin"]
			sources.append({
				"id": "flora:" + String(
					plant["entity"].get("id", "")),
				"pos": origin + plant_origin
					+ Vector3(0.0, float(spec["y"]), 0.0),
				"color": spec["color"],
				"intensity": float(spec["intensity"]),
				"distance": float(spec["distance"]),
				"gesture": String(spec["gesture"]),
			})
		for structure: Dictionary in data.get("structures", []):
			var spec := BioForgeLightPool.structure_spec(structure)
			if spec.is_empty():
				continue
			var pos: Vector2 = structure.get(
				"local_position", Vector2.ZERO)
			var ground_y := 0.0
			if not instance:
				ground_y = BioForgeStructures.seat_y(
					structure, _ground_local(coords, pos))
			sources.append({
				"id": "struct:" + String(structure.get("id", "")),
				"pos": origin + Vector3(pos.x,
					ground_y + float(spec["y"]), pos.y),
				"color": spec["color"],
				"intensity": float(spec["intensity"]),
				"distance": float(spec["distance"]),
				"gesture": String(spec["gesture"]),
			})
	return sources


func _process(delta: float) -> void:
	step_simulation(delta)
	if orbit_enabled:
		_update_orbit(delta)


func step_simulation(delta: float) -> void:
	_elapsed += delta
	_player_speed = 0.0
	if has_player and _has_prev_player and delta > 0.0:
		_player_speed = Vector2(player_position.x,
			player_position.z).distance_to(_prev_player_xz) / delta
	if has_player:
		_prev_player_xz = Vector2(player_position.x,
			player_position.z)
		_has_prev_player = true
	if in_instance():
		# Web parks the surface lists underground; only the
		# instance steps. The surface resumes as left.
		var record: Dictionary = _instance["record"]
		_step_structures(record, delta)
		_step_record_creatures(record, delta)
		for plant: Dictionary in record["plants"]:
			_step_plant_growth(plant, delta)
			_place_plant(record, plant)
		return
	_step_hearth_arrival()
	_chime_accum += delta
	var chime_due := _chime_accum >= 1.0
	if chime_due:
		_chime_accum = 0.0
	if chime_due:
		_step_pens()
	for record: Dictionary in _zones.values():
		_step_structures(record, delta)
		if chime_due:
			base_office.step_chimes(record, _elapsed)
		_step_record_creatures(record, delta)
		for plant: Dictionary in record["plants"]:
			_step_plant_growth(plant, delta)
			_place_plant(record, plant)
		_step_flora_hazards(record, delta)


## Flora hazards (parity fidelity): hazardous plants
## near the player run web's pure step — warn tell,
## snare heartbeat, ankle bite around the shield.
## Peaceful (combat_armed false) keeps warn theater
## only. Surface only; instances hold no hazard flora
## in web either (cave citizens are fauna).
func _step_flora_hazards(record: Dictionary, delta: float) -> void:
	if not has_player:
		return
	var center: Vector3 = (record["node"] as Node3D).position
	var player_local := Vector2(
		player_position.x - center.x,
		player_position.z - center.z)
	for plant: Dictionary in record["plants"]:
		var spec := BioForgeFloraHazards.spec_for(
			String(plant["species"]))
		if spec.is_empty():
			continue
		var origin: Vector3 = plant["origin"]
		var dist := player_local.distance_to(
			Vector2(origin.x, origin.z))
		if dist > float(spec["radius"]) + 1.0 \
				and float(plant["hazard_state"]["windup"]) <= 0.0:
			continue
		var result := BioForgeFloraHazards.step(
			plant["hazard_state"], spec, {
				"dt": delta, "dist": dist,
				"pacified": _elapsed
					< float(plant.get("pacified_until", -1.0)),
				"armed": combat_armed,
			})
		plant["hazard_state"] = result["state"]
		for event: String in result["events"]:
			if event == "warn":
				pending_flora_warnings.append(
					BioForgeFloraHazards.warn_text(
						String(plant["species"])))
			if event == "snare":
				flora_snare_until = maxf(flora_snare_until,
					_elapsed
					+ BioForgeFloraHazards.SNARE_BEAT_SECONDS)
			if event == "bite":
				pending_player_hits.append({
					"species": String(plant["species"]),
					"attacker_id": String(
						plant["entity"].get("id", "")),
					"damage": float(spec["bite"]),
					"position": Vector2(
						center.x + origin.x,
						center.z + origin.z),
					"bypass_shield": true,
				})


## Feed a mouth-vine Sweet Nectar (web pacify): slack
## for a minute, no wind-up. Main owns the pouch spend.
func pacify_plant(plant: Dictionary) -> void:
	plant["pacified_until"] = _elapsed \
		+ BioForgeFloraHazards.PACIFY_SECONDS
	plant["hazard_state"] = BioForgeFloraHazards.rest_state()


## True while a constrictor holds the ankle (main reads
## this onto the player's speed factor each frame).
func flora_snare_active() -> bool:
	return _elapsed < flora_snare_until


## Clarissa's pens at 1 Hz: settle fed cycles against
## the timestamp clock, spawn the young where they were
## born, park the records they changed, and queue the
## announcement for main. The managed layer is taught,
## so a birth is told — the wild layers stay silent.
func _step_pens() -> void:
	var births := pen_office.step(now_ms())
	for birth: Dictionary in births:
		spawn_creature(birth["record"], birth["entity"])
		park_record_now(birth["record"])
		pending_pen_births.append({
			"title": birth["title"], "body": birth["body"],
		})


## One record's creatures, with the sweeps: dissolve
## deaths, defender bites, guard-collected drops, hearth
## departures, and sheds (batch 6). Queues apply after the
## pass, never mid-iteration (web death-sweep shape).
func _step_record_creatures(
	record: Dictionary, delta: float
) -> void:
	var dead: Array = []
	var defender_hits: Array = []
	var collected_ids: Dictionary = {}
	for creature: Dictionary in record["creatures"]:
		var directive := _step_creature(record, creature, delta)
		companion_office.step_sheds(record, creature, delta)
		if String(creature["species"]) == "hearth_dog" \
				and companion_office.step_hearth(
					creature["entity"], delta):
			_hearth_last_departure_at = _elapsed
			dead.append(creature)
			continue
		var threat: Dictionary = directive.get(
			"defender_target", {})
		if not threat.is_empty():
			defender_hits.append([threat,
				float(directive["defender_damage"])])
		var collect_id := String(directive.get(
			"collect_drop_id", ""))
		if not collect_id.is_empty():
			collected_ids[collect_id] = true
		if _step_dissolve(record, creature, delta):
			dead.append(creature)
	for hit: Array in defender_hits:
		var threat: Dictionary = hit[0]
		if threat in record["creatures"] and threat not in dead:
			harm_creature(record, threat, float(hit[1]), 0.0)
	for drop_id: String in collected_ids.keys():
		if drop_source != null:
			var taken := drop_source.take(drop_id)
			if not taken.is_empty():
				pending_collected.append(taken)
	for creature: Dictionary in dead:
		if creature in record["creatures"]:
			_remove_creature(record, creature)


## Solvent dissolve tick (Adam's pin, web verbatim):
## fractional damage accrues with the timer at 8 hp/s;
## a tamed creature is washed clean by the bond; being
## dissolved holds provocation at full. Returns true when
## the creature dies this step. Health lives on the
## entity, seeded from the species table on first harm.
func _step_dissolve(
	record: Dictionary, creature: Dictionary, delta: float
) -> bool:
	var entity: Dictionary = creature["entity"]
	if bool(entity.get("is_tamed", false)):
		entity["dissolve_timer"] = 0.0
		return false
	var timer := float(entity.get("dissolve_timer", 0.0))
	if timer <= 0.0:
		return false
	var elapsed := minf(delta, timer)
	entity["dissolve_timer"] = timer - elapsed
	entity["provoked_timer"] = PROVOKED_SECONDS
	if float(entity.get("health", 0.0)) <= 0.0:
		# Census species carry health 0 in the extracted
		# table (slice 4 gap: web census health lives in
		# worldGen, not the species rows). Seed from
		# max_health, else the dealing default 60 — DRAFT
		# until the census health column is extracted.
		var seed_health := float(entity.get("max_health", 0.0))
		if seed_health <= 0.0:
			seed_health = 60.0
		entity["health"] = seed_health
	entity["health"] = float(entity["health"]) \
		- DISSOLVE_DAMAGE_PER_SECOND * elapsed
	if float(entity["health"]) > 0.0:
		return false
	queue_death_drops(record, creature)
	return true


## Shield counter-hits (parity landing 3): reflect lands
## on the attacker by id; the Spore Answer bursts around
## the player. Wild only — tamed creatures are never
## counter-hit by their own person's shield.
func harm_creature_by_id(
	attacker_id: String, damage: float, flinch: float
) -> bool:
	if damage <= 0.0 and flinch <= 0.0:
		return false
	for record: Dictionary in active_records():
		for creature: Dictionary in record["creatures"]:
			if String(creature["entity"].get("id", "")) \
					!= attacker_id:
				continue
			if bool(creature["entity"].get("is_tamed", false)):
				return false
			return harm_creature(record, creature, damage, flinch)
	return false


func spore_burst_around(
	player_xz: Vector2, radius: float, damage: float,
	flinch: float
) -> int:
	var struck := 0
	for record: Dictionary in active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		var targets: Array = []
		for creature: Dictionary in record["creatures"]:
			if bool(creature["entity"].get("is_tamed", false)):
				continue
			var local: Vector2 = creature["local_position"]
			var world := Vector2(center.x + local.x,
				center.z + local.y)
			if world.distance_to(player_xz) <= radius:
				targets.append(creature)
		for creature: Dictionary in targets:
			harm_creature(record, creature, damage, flinch)
			struck += 1
	return struck


## Strike harm (batch 4, web damageCreature shape):
## health seeds as dissolve does (DRAFT 60), flinch and
## provocation stamp, death drops the creature sample
## through the same sweep dissolve uses. Callers gate
## combat_armed + companion immunity before this.
func harm_creature(
	record: Dictionary, creature: Dictionary,
	damage: float, flinch: float
) -> bool:
	var entity: Dictionary = creature["entity"]
	if float(entity.get("health", 0.0)) <= 0.0:
		var seed_health := float(entity.get("max_health", 0.0))
		if seed_health <= 0.0:
			seed_health = 60.0
		entity["health"] = seed_health
	entity["health"] = float(entity["health"]) - damage
	entity["flinch_timer"] = flinch
	entity["provoked_timer"] = PROVOKED_SECONDS
	if float(entity["health"]) > 0.0:
		return false
	queue_death_drops(record, creature)
	_remove_creature(record, creature)
	return true


## The shared death sweep (batch 6): every death leaves a
## sample where it fell, plus its kill-loot table fanned
## beside it (web offsets verbatim). Dissolve, striker,
## projectile, and defender kills all queue here, so the
## remains can never drift between killers.
func queue_death_drops(
	record: Dictionary, creature: Dictionary
) -> void:
	var center: Vector3 = (record["node"] as Node3D).position
	var local: Vector2 = creature["local_position"]
	var at := center + Vector3(local.x,
		_creature_ground_y(record, creature), local.y)
	pending_drops.append({
		"item_id": "sample_" + String(creature["species"]),
		"count": 1, "position": at,
	})
	var def := BioForgeSpeciesInteractionData.def_of(
		String(creature["species"]))
	var loot: Array = def.get("kill_loot", [])
	for index in range(loot.size()):
		var line: Array = loot[index]
		pending_drops.append({
			"item_id": String(line[0]),
			"count": int(line[1]),
			"position": at + Vector3(
				float(index % 3 - 1) * 0.7, 0.0,
				(float(index / 3) - 0.5) * 0.7),
		})


## Remove one creature: record + data list out, instances
## scaled to nothing (buckets are fixed-count; the slot
## stands empty until the zone rebuilds).
func _remove_creature(
	record: Dictionary, creature: Dictionary
) -> void:
	record["creatures"].erase(creature)
	record["data"]["fauna"].erase(creature["entity"])
	var buckets: Dictionary = record["buckets"]
	var gone := Transform3D(Basis.IDENTITY.scaled(
		Vector3.ZERO), Vector3(0.0, -100.0, 0.0))
	for slot: Array in creature["part_slots"]:
		buckets[slot[0]].set_instance_transform(
			int(slot[1]), gone)
	var body_index := int(creature["body_index"])
	if body_index >= 0:
		buckets["body"].set_instance_transform(body_index, gone)
		buckets["head"].set_instance_transform(body_index, gone)
		var def: Dictionary = creature["entity"]["def"]
		for offset in range(int(def["leg_count"])):
			buckets["leg"].set_instance_transform(
				int(creature["leg_start"]) + offset, gone)


## Spawn one creature entity into a live record (vat
## hatch, hearth arrival): visual dress hydrates from the
## record's country, buckets rebuild whole — rare, correct.
## Returns the live creature record, {} if the id stands.
func spawn_creature(
	record: Dictionary, entity: Dictionary
) -> Dictionary:
	for standing: Dictionary in record["data"]["fauna"]:
		if String(standing["id"]) == String(entity["id"]):
			return {}
	var hydrated := BioForgeWorldGen.hydrate_fauna(
		entity, record["data"])
	record["data"]["fauna"].append(hydrated)
	_rebuild_fauna(record)
	for creature: Dictionary in record["creatures"]:
		if String(creature["entity"]["id"]) \
				== String(entity["id"]):
			return creature
	return {}


## Playtest Kit spawn (parity landing): one wild
## individual at a world position, through the same
## fauna path as a vat hatch — stamped wild, never
## tamed, nothing debug-flagged enters the save.
## Returns false when the species or zone is unknown.
func playtest_spawn(species_id: String,
		world_position: Vector3) -> bool:
	var def := BioForgeSpeciesData.fauna_def(species_id)
	if def.is_empty():
		return false
	var coords := BioForgeWorldGen.zone_coords_at(
		world_position)
	var record: Dictionary = _zones.get(
		_zone_key(coords), {})
	if record.is_empty():
		return false
	var center := BioForgeWorldGen.zone_center(coords)
	var local := Vector2(
		clampf(world_position.x - center.x, -48.0, 48.0),
		clampf(world_position.z - center.z, -48.0, 48.0))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var spawned := spawn_creature(record, {
		"id": "fauna_bonus_" + species_id + "_"
			+ str(rng.randi_range(100000, 999999)),
		"species": species_id,
		"name": String(def["name"]),
		"local_position": local,
		"target": local,
		"rotation": rng.randf() * TAU,
		"scale": 1.0,
		"state": "wandering",
		"is_tamed": false,
		"anchor_x": local.x,
		"anchor_z": local.y,
		"speed": float(def.get("speed", 1.4)),
		"health": float(def.get("health", 60)),
		"max_health": float(def.get("health", 60)),
	})
	return not spawned.is_empty()


## THE HEARTH DOG ARRIVES (web slice 39): not found, not
## caught — it arrives. Heart tile in the player's zone,
## player settled, quiet clocks honored, no dog about in
## the loaded country (web reads its one zone; the 3x3
## check is the loaded-world adaptation). It walks in
## beside the player and takes up on a 7 m perimeter;
## its thirty-day decision clock starts.
func _step_hearth_arrival() -> void:
	if not has_player:
		return
	if _elapsed - _zone_entered_at \
			<= BioForgeCompanionOffice.HEARTH_ARRIVE_SETTLE:
		return
	if _elapsed - _hearth_last_departure_at \
			<= BioForgeCompanionOffice.HEARTH_DEPARTURE_QUIET:
		return
	if _elapsed - _hearth_last_arrival_at \
			<= BioForgeCompanionOffice.HEARTH_ARRIVAL_QUIET:
		return
	var coords := BioForgeWorldGen.zone_coords_at(player_position)
	var record: Dictionary = _zones.get(_zone_key(coords), {})
	if record.is_empty():
		return
	var has_heart := false
	for structure: Dictionary in record["data"].get("structures", []):
		if String(structure["type"]) == "heart_tile":
			has_heart = true
	if not has_heart:
		return
	for loaded: Dictionary in _zones.values():
		for creature: Dictionary in loaded["creatures"]:
			if String(creature["species"]) == "hearth_dog":
				return
	_hearth_last_arrival_at = _elapsed
	var center := BioForgeWorldGen.zone_center(coords)
	var player_local := Vector2(
		player_position.x - center.x,
		player_position.z - center.z)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var angle := rng.randf() * TAU
	var born := Vector2(
		clampf(player_local.x + cos(angle)
			* BioForgeCompanionOffice.HEARTH_SPAWN_DISTANCE,
			-48.0, 48.0),
		clampf(player_local.y + sin(angle)
			* BioForgeCompanionOffice.HEARTH_SPAWN_DISTANCE,
			-48.0, 48.0))
	spawn_creature(record, {
		"id": "fauna_hearth_dog_" + str(int(_elapsed)),
		"species": "hearth_dog",
		"name": "Hearth Dog",
		"local_position": born,
		"target": born,
		"rotation": rng.randf() * TAU,
		"scale": 1.0,
		"state": "wandering",
		"is_tamed": false,
		"anchor_x": born.x,
		"anchor_z": born.y,
		"pond_radius": BioForgeCompanionOffice.HEARTH_PERIMETER,
		"speed": 1.8,
		"health": 22.0,
		"max_health": 22.0,
		"byproduct_timer": 0.0,
		"sample_timer": 0.0,
		"hearth_feedings": 0,
		"hearth_decide_timer":
			BioForgeCompanionOffice.HEARTH_DECIDE_SECONDS,
		"hearth_fed_timer": 999.0,
		"hearth_age_days": 0.0,
	})
	park_record_now(record)


## Regrowth after a glove harvest (slice 8 batch 1): the
## timer counts down from FLORA_MATURE_SECONDS and the
## stage follows web useWorldEntities verbatim — ready at
## stage 5, else min(4, floor((1 - timer / mature) * 5)).
## Render scale rides the stage in _place_plant.
func _step_plant_growth(plant: Dictionary, delta: float) -> void:
	# The fertilizer clock runs in real time; the 2.5x boost
	# lives exactly as long as the timer (web verbatim).
	var fert_timer := maxf(0.0,
		float(plant.get("fertilizer_timer", 0.0)) - delta)
	plant["fertilizer_timer"] = fert_timer
	plant["fertilized_growth"] = fert_timer > 0.0
	var timer := float(plant.get("harvest_timer", 0.0))
	if timer <= 0.0:
		return
	var growth_mult := 1.0
	if fert_timer > 0.0:
		growth_mult = FERTILIZED_GROWTH_MULT
	timer = maxf(0.0, timer - delta * growth_mult)
	plant["harvest_timer"] = timer
	var stage := 5
	if timer > 0.0:
		stage = mini(4, int(floor(
			(1.0 - timer / BioForgeHarvest.MATURE_SECONDS) * 5.0)))
	plant["growth_stage"] = stage
	plant["scale_factor"] = float(plant["base_scale"]) \
		* (0.45 + float(stage) * 0.14)


## One plant's instance transforms for this frame (P2b): sway
## tilt on the whole plant, hub spin on petal-mill hub parts,
## the puffbell hour on bell and ring. Math lives in
## BioForgeFloraLife; this only composes and writes instances.
func _place_plant(record: Dictionary, plant: Dictionary) -> void:
	var buckets: Dictionary = record["flora_buckets"]
	var species: String = plant["species"]
	var origin: Vector3 = plant["origin"]
	var life: Basis = plant["yaw"]
	life = life * BioForgeFloraLife.sway_basis(
		_elapsed, float(plant["phase"]), float(plant["height"]))
	life = life.scaled(Vector3.ONE * float(plant["scale_factor"]))
	var spin := Basis.IDENTITY
	if species == "petal_mill":
		spin = Basis(Vector3.UP, BioForgeFloraLife.spin_angle(
			_elapsed, float(plant["phase"])))
	var puff: Dictionary = {}
	if species == "puffbell" and bool(plant["mature"]):
		var day_phase := BioForgeSky.FRESH_PHASE
		if sky != null:
			day_phase = sky.phase
		puff = BioForgeFloraLife.puff_state(day_phase)
	for slot: Array in plant["part_slots"]:
		var part: Dictionary = slot[2]
		var placed := part
		if species == "petal_mill" and absf(
				(part["pos"] as Vector3).y
				- BioForgeFloraLife.PETAL_HUB_Y) < 0.01:
			# Hub parts orbit the hub center in plant space:
			# rotate position and basis around the hub axis.
			placed = part.duplicate()
			var hub := Vector3(0.0, BioForgeFloraLife.PETAL_HUB_Y, 0.0)
			placed["pos"] = hub + spin * ((part["pos"] as Vector3) - hub)
			placed["basis"] = spin * (part["basis"] as Basis)
		if not puff.is_empty():
			placed = _puff_part(part, puff, buckets, slot)
		buckets[slot[0]].set_instance_transform(
			int(slot[1]),
			BioForgeBodyBuilder.part_transform(placed, origin, life, 0.0)
		)


## Puffbell bell/ring adjustment (web puffBell/puffRing): the
## bell swells in place, the ring breathes outward and fades.
## Ring opacity rides instance color alpha; returns the part
## to place (stalk passes through untouched).
func _puff_part(
	part: Dictionary, puff: Dictionary, buckets: Dictionary, slot: Array
) -> Dictionary:
	var shape := String(part["shape"])
	if shape == "sphere":
		var bell := part.duplicate()
		bell["extents"] = (part["extents"] as Vector3) \
			* float(puff["bell_scale"])
		return bell
	if shape == "torus":
		var ring := part.duplicate()
		var ring_scale := float(puff["ring_scale"])
		ring["extents"] = (part["extents"] as Vector3) * Vector3(
			ring_scale, ring_scale, 1.0)
		var color: Color = part["color"]
		color.a = float(puff["ring_opacity"])
		buckets[slot[0]].set_instance_color(int(slot[1]), color)
		return ring
	return part


func _step_creature(record: Dictionary, creature: Dictionary, delta: float) -> Dictionary:
	# Live aging on the shared field (web useWorldEntities): one
	# game day is 600 s; parked aging is the resolver's office.
	var entity: Dictionary = creature["entity"]
	if entity.has("age_days"):
		entity["age_days"] = float(entity["age_days"]) + delta / 600.0
	# Idle wiggle advances every frame, alert or ambling: it is
	# how the body is drawn, never where it stands.
	BioForgeCreatureMotion.wiggle_step(creature["wiggle"], delta)
	creature["anim_time"] = float(creature["anim_time"]) + delta
	# Striker flinch (batch 4): struck creatures neither
	# move nor bite while the flinch runs (web law).
	var flinch := float(entity.get("flinch_timer", 0.0))
	if flinch > 0.0:
		entity["flinch_timer"] = maxf(0.0, flinch - delta)
		_place_creature(record, creature, false)
		return {}
	var rng: RandomNumberGenerator = creature["rng"]
	var position: Vector2 = creature["local_position"]
	var species := String(creature["species"])
	var center := BioForgeWorldGen.zone_center(record["data"]["coords"])
	var player_local := position
	if has_player:
		player_local = Vector2(
			player_position.x - center.x, player_position.z - center.z)

	# Companion orders (batch 6) decide before the wild
	# engines: a tamed creature's social life is its bond.
	if bool(entity.get("is_tamed", false)):
		var order := companion_office.step_companion(
			record, creature, player_local, has_player,
			delta, _elapsed)
		if bool(order["engaged"]):
			creature["alert"] = false
			var order_target: Vector2 = order["target"]
			creature["target"] = order_target
			var order_moving := false
			if not bool(order["hold"]):
				order_moving = _move_toward(record, creature,
					order_target, float(order["speed_mult"]), delta)
			if bool(order["sentinel"]):
				creature["heading"] = _sentinel_heading(
					record, creature)
			_place_creature(record, creature, order_moving)
			return order

	# Social/species engines (P4 batch 2) decide first, web
	# order: hunter regard/stare/pursuit, staff, mirror,
	# road, sentinel, hawk, cave citizens. Not engaged =
	# generic wander below. The zone context is built once
	# at load; no engine scans the 3x3.
	var directive := BioForgeSocialMotion.step(
		creature, record["social_ctx"], position, player_local,
		has_player, _player_speed, delta, _elapsed,
		combat_armed)
	var bite_damage := float(directive.get("player_damage", 0.0))
	if bite_damage > 0.0 and combat_armed:
		var node_center: Vector3 = (record["node"] as Node3D).position
		pending_player_hits.append({
			"species": species,
			"attacker_id": String(entity.get("id", "")),
			"damage": bite_damage,
			"position": Vector2(node_center.x + position.x,
				node_center.z + position.y),
		})
	creature["alert"] = bool(directive["alert"])
	if bool(directive["engaged"]):
		var social_target: Vector2 = _clamp_anchor(
			entity, directive["target"])
		creature["target"] = social_target
		var moving := false
		if not bool(directive["hold"]):
			moving = _move_toward(record, creature, social_target,
				float(directive["speed_mult"]), delta)
		if bool(directive["face_player"]) and has_player:
			creature["heading"] = atan2(
				player_local.x - position.x,
				player_local.y - position.y)
		if bool(directive["sentinel"]):
			creature["heading"] = _sentinel_heading(record, creature)
		var drop_item := String(directive.get("drop_item", ""))
		if not drop_item.is_empty():
			var drop_local: Vector2 = directive.get(
				"drop_local", position)
			var node_center: Vector3 = (
				record["node"] as Node3D).position
			pending_drops.append({
				"item_id": drop_item, "count": 1,
				"position": node_center + Vector3(
					drop_local.x,
					_creature_ground_y(record, creature),
					drop_local.y)})
		_place_creature(record, creature, moving)
		return directive

	# Web wander: re-roll chances per 10 Hz tick, converted to
	# this frame's dt. At target the re-roll is restless
	# (short pauses, long roams); en route it stays rare so a
	# walk actually finishes. No invented pause timer.
	var target: Vector2 = creature["target"]
	var at_target := position.distance_to(target) <= WANDER_ARRIVAL
	var chance := BioForgeCreatureMotion.wander_chance(at_target, delta)
	if rng.randf() < chance:
		target = _clamp_anchor(entity, _clamp_wander(position + Vector2(
			rng.randf_range(-WANDER_RADIUS * 0.5, WANDER_RADIUS * 0.5),
			rng.randf_range(-WANDER_RADIUS * 0.5, WANDER_RADIUS * 0.5)
		)))
		creature["target"] = target
		# The blink (slice 38): the blink hare does not walk to
		# its new target — it is simply THERE, most of the time.
		# Placement law (P5): a blink never writes the hare
		# inside solid structure — blocked target, it walks.
		if species == "blink_hare" \
				and rng.randf() < BioForgeCreatureMotion.BLINK_CHANCE \
				and not BioForgeStructures.is_position_blocked(
					target, record["data"].get("structures", []),
					BioForgeStructures.story_index_for_height(
						_ground_local(
							record["data"]["coords"], target)),
					_ground_local(
						record["data"]["coords"], target)):
			position = target
			creature["local_position"] = position
		# The candle road (slice 42): on night re-rolls a moon
		# moth mostly makes for the nearest night candle
		# instead of wandering. Candle list is the zone
		# context's, pre-filtered at load.
		if species == "moon_moth" and _is_night() \
				and rng.randf() < BioForgeSocialMotion.CANDLE_CHANCE:
			var candle := BioForgeSocialMotion.candle_target(
				record["social_ctx"], position, rng)
			if bool(candle["found"]):
				target = _clamp_wander(candle["target"])
				creature["target"] = target

	var moving := false
	# The hermit's schedule (slice 42): by day it is scenery —
	# a husk that does not walk while the light is up. It
	# walks only in the night band, very slowly, preferably
	# unobserved. Heading still turns (web).
	var hermit_holds := species == "hollow_hermit" and sky != null \
		and sky.phase >= 0.25 and sky.phase < 0.75
	if hermit_holds:
		var to_target := target - position
		if to_target.length() > WANDER_ARRIVAL:
			creature["heading"] = atan2(to_target.x, to_target.y)
	if not hermit_holds:
		moving = _move_toward(record, creature, target, 1.0, delta)
	_place_creature(record, creature, moving)
	return {}


## Walk one creature toward its target at dealt speed times
## the engine's multiplier (web moveSpeed ladder). Arrival
## 0.4 m; step clamps to the remaining distance (batch 1
## DRAFT, web overshoots). Position clamps to the zone
## margin — the loaded-zone adaptation, as batch 1.
func _move_toward(
	record: Dictionary, creature: Dictionary, target: Vector2,
	speed_mult: float, delta: float
) -> bool:
	var position: Vector2 = creature["local_position"]
	var to_target := target - position
	var distance := to_target.length()
	if distance <= WANDER_ARRIVAL:
		return false
	creature["heading"] = atan2(to_target.x, to_target.y)
	var entity: Dictionary = creature["entity"]
	var step := minf(distance,
		float(entity["speed"]) * speed_mult * delta)
	var landed := _clamp_wander(
		position + to_target.normalized() * step)
	# Fauna panel barrier (P5): ground creatures meet edge
	# panels as the player does; fliers pass over (flight is
	# the caller's call, web collision.ts). Radius DRAFT.
	var body := BioForgeBodyBuilder.body_for(String(creature["species"]))
	if float(body.get("altitude", 0.0)) <= 1.0:
		landed = BioForgeStructures.resolve_fauna_panel_step(
			landed, 0.35, record["data"].get("structures", []),
			_ground_local(record["data"]["coords"], landed))
	# Pen containment (Clarissa's pens): a resident
	# roams its yard's whole union and no farther.
	# Followers are visitors and pass through whole.
	if bool(entity.get("is_tamed", false)) \
			and String(entity.get("command", "")) != "follow":
		landed = pen_office.contain(
			String(entity["id"]), record, landed)
	creature["local_position"] = landed
	return true


## A sentinel's head (slice 49): face the nearest wild
## hunter in 40 m regard; with nothing to watch, sweep at
## web's 0.25 rad/s on the creature's own anim clock. The
## scan is the sentinel's alone, once per step, one zone.
func _sentinel_heading(record: Dictionary, creature: Dictionary) -> float:
	var position: Vector2 = creature["local_position"]
	var best := Vector2.ZERO
	var best_dist := BioForgeSocialMotion.SENTINEL_REGARD_RANGE
	var found := false
	for other: Dictionary in record["creatures"]:
		if other == creature:
			continue
		var other_entity: Dictionary = other["entity"]
		if bool(other_entity.get("is_tamed", false)):
			continue
		if BioForgeSpeciesData.hunt_kind(
				String(other["species"])).is_empty():
			continue
		var other_pos: Vector2 = other["local_position"]
		var d := other_pos.distance_to(position)
		if d <= best_dist:
			best_dist = d
			best = other_pos
			found = true
	if found:
		return atan2(best.x - position.x, best.y - position.y)
	return fposmod(float(creature["anim_time"]) * 0.25, TAU)


## Web night band: phase >= 0.75 or < 0.25. No sky wired
## (headless tests) reads fresh-morning phase, as flora.
func _is_night() -> bool:
	var phase := BioForgeSky.FRESH_PHASE
	if sky != null:
		phase = sky.phase
	return phase >= 0.75 or phase < 0.25


## Growth scale: shared ageDays curve, and the Hearth
## Dog's own clock (web threeEngine, same curve).
func _growth_scale(entity: Dictionary) -> float:
	if String(entity.get("species", "")) == "hearth_dog":
		return BioForgeCompanionOffice.hearth_growth(entity)
	return BioForgeOneLaw.age_scale(entity)


## Writes one creature's instance transforms into its zone
## buckets. Bodied species (slice 5) place their extracted web
## parts; the rest keep the placeholder dress below.
## Ground height under a creature, cached per 0.5 m cell
## like the liquid lookup (the field math is not free at
## 503 creatures a frame). Instances stand on their flat
## floor. Water ride overrides this line, web order.
func _creature_ground_y(
	record: Dictionary, creature: Dictionary
) -> float:
	if bool(record["data"].get("instance", false)):
		return 0.0
	var local_position: Vector2 = creature["local_position"]
	var cell := Vector2i(
		floori(local_position.x * 2.0),
		floori(local_position.y * 2.0))
	if creature.get("ground_cell", Vector2i(99999, 99999)) != cell:
		# Stamped: creatures wandering over a cave
		# hill ride it instead of clipping through.
		creature["ground_y"] = _ground_local_stamped(
			record["data"]["coords"], local_position)
		creature["ground_cell"] = cell
	return float(creature["ground_y"])


func _place_creature(record: Dictionary, creature: Dictionary, _moving: bool) -> void:
	var part_slots: Array = creature["part_slots"]
	if not part_slots.is_empty():
		_place_bodied(record, creature, _moving)
		return
	var buckets: Dictionary = record["buckets"]
	var entity: Dictionary = creature["entity"]
	var def: Dictionary = entity["def"]
	var body_scale: Vector3 = def["body_scale"]
	var scale_factor: float = entity["scale"] * _growth_scale(entity)
	var local_position: Vector2 = creature["local_position"]
	var bob := _creature_ground_y(record, creature)
	var water_lift := _water_lift(record, creature, 0.0)
	if water_lift > -900.0:
		bob = water_lift
	# Brownian idle wiggle (P4): centimeters of drawn offset
	# and rock, never simulated position.
	var wiggle: Vector3 = creature["wiggle"]["sample"]
	var origin := Vector3(
		local_position.x + wiggle.x, bob, local_position.y + wiggle.y)
	var yaw := Basis(Vector3.UP, float(creature["heading"])) \
		* Basis(Vector3.BACK, wiggle.z)
	var index: int = creature["body_index"]

	_set_instance(buckets["body"], index,
		origin + yaw * Vector3(0.0, (body_scale.y + 0.28) * scale_factor, 0.0),
		yaw, body_scale * 2.0 * scale_factor)
	_set_instance(buckets["head"], index,
		origin + yaw * Vector3(0.0, (body_scale.y + 0.48) * scale_factor, (body_scale.z + 0.18) * scale_factor),
		yaw, Vector3(body_scale.x, body_scale.y, body_scale.x) * 1.15 * scale_factor)

	var leg_count: int = def["leg_count"]
	for leg_index in range(leg_count):
		var side := -1.0
		if leg_index % 2 == 1:
			side = 1.0
		var row := float(leg_index / 2)
		var rows := maxf(1.0, float((leg_count + 1) / 2))
		var z := 0.0
		if rows > 1.0:
			z = lerpf(-body_scale.z * 0.65, body_scale.z * 0.65, row / (rows - 1.0))
		_set_instance(buckets["leg"], int(creature["leg_start"]) + leg_index,
			origin + yaw * Vector3(side * body_scale.x * 0.72, 0.28, z) * scale_factor,
			yaw, Vector3(0.13, 0.55, 0.13) * scale_factor)

	_place_feature(buckets, creature, origin, yaw, body_scale, scale_factor)


## Slice 5 placement: web parts plus cheap life. Flight species
## ride at their web altitude with its bob; the puffs hop (web
## updateFaunaMesh); wings flap at the web flap rate. P4 adds
## the Brownian idle wiggle and the boiler crab's steam vent,
## and retires the DRAFT gait bob / lean / breathing.
func _place_bodied(record: Dictionary, creature: Dictionary, _moving: bool) -> void:
	var buckets: Dictionary = record["buckets"]
	var entity: Dictionary = creature["entity"]
	var species := String(entity["species"])
	var body := BioForgeBodyBuilder.body_for(species)
	var local_position: Vector2 = creature["local_position"]
	var phase: float = creature["phase"]
	var scale_factor: float = entity["scale"] * _growth_scale(entity)

	# The ground line is the landform now; flight altitude
	# and the puff hop ride above it, water overrides it.
	var ground_y := _creature_ground_y(record, creature)
	var lift := ground_y
	var altitude: float = body["altitude"]
	if altitude > 0.0:
		lift = ground_y + altitude + sin(_elapsed * float(body["bob_rate"]) + phase) * float(body["bob_height"])
	if species == "soft_puff" or species == "rime_puff":
		lift = ground_y + absf(sin(_elapsed * 6.0 + phase)) * 0.25
	# Water ride (P3) overrides the ground line, web order:
	# swim spec, then land-swim; the puff hop stays ashore.
	var water_lift := _water_lift(record, creature, altitude)
	if water_lift > -900.0:
		lift = water_lift

	# Brownian idle wiggle (P4): drawn offset + rock, web
	# updateFaunaMesh order — after every ride height.
	var wiggle: Vector3 = creature["wiggle"]["sample"]
	var life := Basis(Vector3.UP, float(creature["heading"]))
	life = life * Basis(Vector3.BACK, wiggle.z)
	life = life.scaled(Vector3.ONE * scale_factor)
	# Altitude/bob scale with the body (web); the ground
	# line does not — a big creature still stands ON the
	# land, not scaled into it. Water ride is absolute.
	var origin_y := lift
	if water_lift <= -900.0:
		origin_y = ground_y + (lift - ground_y) * scale_factor
	var origin := Vector3(
		local_position.x + wiggle.x,
		origin_y,
		local_position.y + wiggle.y)

	var flap := 0.0
	var flap_rate: float = body["flap_rate"]
	if flap_rate > 0.0:
		flap = sin(_elapsed * flap_rate + phase) * 0.3

	# Boiler-crab steam (P4): the vent part breathes out on
	# its seven-second cycle; scale, rise, and opacity ride
	# the part copy and instance color, puffbell-style.
	var steam: Dictionary = {}
	if int(creature["steam_slot"]) >= 0:
		steam = BioForgeCreatureMotion.steam_state(
			String(entity["id"]), _elapsed + phase)

	var slot_index := 0
	for slot: Array in creature["part_slots"]:
		var part: Dictionary = slot[2]
		var placed := part
		if slot_index == int(creature["steam_slot"]):
			placed = part.duplicate()
			placed["extents"] = (part["extents"] as Vector3) \
				* (steam["scale"] as Vector3)
			var pos: Vector3 = part["pos"]
			pos.y += float(steam["rise"])
			placed["pos"] = pos
			var color: Color = part["color"]
			color.a = float(steam["opacity"])
			buckets[slot[0]].set_instance_color(int(slot[1]), color)
		buckets[slot[0]].set_instance_transform(
			int(slot[1]),
			BioForgeBodyBuilder.part_transform(placed, origin, life, flap)
		)
		slot_index += 1


func _place_feature(
	buckets: Dictionary, creature: Dictionary, origin: Vector3,
	yaw: Basis, body_scale: Vector3, scale_factor: float
) -> void:
	var entity: Dictionary = creature["entity"]
	var def: Dictionary = entity["def"]
	var feature := String(def["feature"])
	var start: int = creature["feature_start"]
	if feature == "puff":
		_set_instance(buckets["torus"], start,
			origin + yaw * Vector3(0.0, body_scale.y * 2.0 + 0.42, 0.0) * scale_factor,
			yaw * Basis(Vector3.RIGHT, PI * 0.5),
			Vector3(0.92, 0.92, 0.24) * scale_factor)
		return
	if feature == "ears" or feature == "horns":
		for side_index in range(2):
			var side := -1.0
			if side_index == 1:
				side = 1.0
			_set_instance(buckets["cone"], start + side_index,
				origin + yaw * Vector3(
					side * body_scale.x * 0.55,
					body_scale.y * 2.0 + 0.35,
					body_scale.z + 0.12
				) * scale_factor,
				yaw * Basis(Vector3.BACK, -side * 0.35),
				Vector3(0.22, 0.42, 0.22) * scale_factor)
		return
	if feature == "spikes" or feature == "shell" or feature == "broad_back" or feature == "crest":
		_set_instance(buckets["box"], start,
			origin + yaw * Vector3(0.0, body_scale.y * 2.0 + 0.32, 0.0) * scale_factor,
			yaw,
			Vector3(body_scale.x * 1.25, 0.18, body_scale.z * 1.45) * scale_factor)
		return
	if feature == "beak":
		_set_instance(buckets["cone"], start,
			origin + yaw * Vector3(0.0, body_scale.y + 0.48, body_scale.z + 0.55) * scale_factor,
			yaw * Basis(Vector3.RIGHT, PI * 0.5),
			Vector3(0.26, 0.42, 0.26) * scale_factor)
		return
	if feature == "wings" or feature == "hopper":
		for side_index in range(2):
			var side := -1.0
			if side_index == 1:
				side = 1.0
			_set_instance(buckets["box"], start + side_index,
				origin + yaw * Vector3(side * 0.48, body_scale.y + 0.55, -0.05) * scale_factor,
				yaw * Basis(Vector3.BACK, side * 0.35),
				Vector3(0.72, 0.05, 0.34) * scale_factor)


func _set_instance(
	multi: MultiMesh, index: int, origin: Vector3,
	rotation: Basis, scale_value: Vector3
) -> void:
	multi.set_instance_transform(index, Transform3D(rotation.scaled(scale_value), origin))


func _clamp_wander(position: Vector2) -> Vector2:
	return Vector2(
		clampf(position.x, -WANDER_LIMIT, WANDER_LIMIT),
		clampf(position.y, -WANDER_LIMIT, WANDER_LIMIT)
	)


## Pond bounds (web useWorldEntities): a pond citizen's world
## is its pond — wander targets clamp to the anchor disc.
func _clamp_anchor(entity: Dictionary, target: Vector2) -> Vector2:
	# Dog pin (Adam 2026-12-21): untamed hearth dog
	# stays at the hearth until befriended.
	if String(entity.get("species", "")) == "hearth_dog":
		return BioForgeImmersion.dog_target(
			entity, target,
			BioForgeCompanionOffice.HEARTH_PERIMETER * 0.95)
	if bool(entity.get("is_tamed", false)):
		return target
	var radius := float(entity.get("pond_radius", 0.0))
	if radius <= 0.0:
		return target
	var anchor := Vector2(
		float(entity.get("anchor_x", 0.0)), float(entity.get("anchor_z", 0.0)))
	var offset := target - anchor
	var max_dist := radius * 0.95
	if offset.length() > max_dist and offset.length() > 0.0:
		return anchor + offset.normalized() * max_dist
	return target


## Water ride height for one creature (P3), or -999 when the
## ground line stands. Swim spec first (web generic swim:
## surface less depth, night rise, dive cycle water phase),
## then Adam's land-swim surface ride for land species in
## deep water/brine — never lava, render-only.
func _water_lift(
	record: Dictionary, creature: Dictionary, altitude: float
) -> float:
	if bool(record["data"].get("instance", false)):
		return -999.0 # instances hold no liquids (web)
	var species := String(creature["species"])
	if altitude > 0.0 and species != "plunge_duck":
		return -999.0 # flyers fly; the dive cycle owns its duck
	var local_position: Vector2 = creature["local_position"]
	# Liquid lookup cached per 0.5 m cell (P4 perf): the field
	# math was the sim step's whole cost at 503 creatures
	# (150 ms/step headless before this cache), and ride
	# height does not change inside a cell. Depth reads at
	# cell granularity — a DRAFT adaptation, invisible at the
	# surface. Time-varying bob/night-rise stay live below.
	var cell := Vector2i(
		floori(local_position.x * 2.0), floori(local_position.y * 2.0))
	var liquid: Dictionary = creature["liquid"]
	if creature["liquid_cell"] != cell:
		var center := BioForgeWorldGen.zone_center(record["data"]["coords"])
		liquid = BioForgeWaterField.liquid_at(world_seed, Vector2(
			center.x + local_position.x, center.z + local_position.y))
		creature["liquid"] = liquid
		creature["liquid_cell"] = cell
	if liquid.is_empty():
		return -999.0
	var swim_depth := BioForgeSpeciesData.swim_depth(species)
	var in_water_phase := false
	if BioForgeSpeciesData.DIVE_CYCLE.has(species):
		var cycle: Array = BioForgeSpeciesData.DIVE_CYCLE[species]
		var cycle_t := fposmod(_elapsed + float(creature["phase"]),
			float(cycle[0]))
		in_water_phase = cycle_t >= float(cycle[0]) - float(cycle[1])
	var swim_active := swim_depth >= 0.0 \
		and (altitude <= 0.0 or in_water_phase)
	if not swim_active and altitude > 0.0:
		return -999.0
	var bob := sin(_elapsed * 1.4 + float(creature["phase"])) * 0.04
	if swim_active:
		var ride_depth := swim_depth
		if BioForgeSpeciesData.SWIM_NIGHT_RISE.has(species) and sky != null:
			var dist_midnight := minf(sky.phase, 1.0 - sky.phase)
			var night_factor := maxf(0.0, 1.0 - dist_midnight / 0.25)
			ride_depth = swim_depth + (
				float(BioForgeSpeciesData.SWIM_NIGHT_RISE[species])
				- swim_depth) * night_factor
		return float(liquid["water_y"]) - ride_depth + bob
	# Land swim: no swim spec, no flight, water over the legs.
	if String(liquid["liquid"]) == "lava":
		return -999.0
	if float(liquid["depth"]) >= 0.45:
		return float(liquid["water_y"]) - 0.28 + bob
	return -999.0


func _update_orbit(delta: float) -> void:
	if _camera == null:
		return
	_orbit_angle += delta * 0.035 # DRAFT composed-view speed
	_camera.global_position = Vector3(
		sin(_orbit_angle) * 36.0, 24.0, cos(_orbit_angle) * 36.0
	)
	_camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)


func _build_zone(coords: Vector2i) -> void:
	# Consume dealt data a neighbour's cave stamp
	# generated early, when there is some: same deal,
	# dealt once.
	var data: Dictionary
	var dealt_key := _zone_key(coords)
	if _dealt_cache.has(dealt_key):
		data = _dealt_cache[dealt_key]
		_dealt_cache.erase(dealt_key)
	if data.is_empty():
		data = BioForgeWorldGen.generate_zone(world_seed, coords)
	var dealt_cast: Array = data["fauna"]
	var census := BioForgeOneLaw.census_from_fauna(dealt_cast)
	var prey_rose_at_ms := 0
	var removed: Array = []
	var settled: Array = []
	var removed_structures: Array = []
	var parked := _parked.snapshot(coords, data)
	var first_visit := parked.is_empty()
	if parked.is_empty():
		# First visit: the dealt cast stands, and the zone joins
		# the parked record so its future absence has a clock.
		_parked.store({
			"coords": coords, "census": census, "fauna": dealt_cast,
			"parked_at_ms": 0, "prey_rose_at_ms": 0,
			"removed": [], "settled": [],
			"variant": String(data.get("variant", {}).get("id", "")),
		})
		_parked.save()
	if not parked.is_empty():
		# A returning zone resolves the One Law before it renders:
		# absence earned, spent, and never re-earned on reload.
		if BioForgeOneLaw.census_total(parked["census"]) > 0:
			census = parked["census"]
		parked["census"] = census
		var variant: Dictionary = data.get("variant", {})
		parked["variant"] = String(variant.get("id", ""))
		var pressure := BioForgeWorldGen.wild_pressure(data)
		var parked_at := int(parked.get("parked_at_ms", 0))
		var result := BioForgeOneLaw.resolve({
			"now_ms": _now_ms(),
			"world_seed": world_seed,
			"receiver": parked,
			"donors": _donors_for(coords),
			"dealt_cast": dealt_cast,
			"shower_spanned": BioForgeOneLaw.absence_spanned_shower(
				world_seed, _parked.created_at_ms, parked_at, _now_ms()
			),
			"in_growing_season": BioForgeOneLaw.is_growing_season(
				BioForgeOneLaw.sky_day_float(_parked.created_at_ms, _now_ms())
			),
			"native_dmg": float(pressure["dmg"]),
			"native_aggro": float(pressure["aggro"]),
			"allow_settled_moves": true,
		})
		_apply_donor_updates(result["donor_updates"])
		_parked.apply_settled_moves(result["settled_moves"])
		var resolved: Dictionary = result["receiver"]
		data["fauna"] = resolved["fauna"]
		prey_rose_at_ms = int(resolved.get("prey_rose_at_ms", 0))
		removed = resolved.get("removed", [])
		# The settled list of record is the store's, post-migration.
		var stored := _parked.snapshot(coords, data)
		settled = stored.get("settled", resolved.get("settled", []))
		resolved["settled"] = settled
		_parked.store(resolved)
		_parked.save()
	# Player building merges over the dealt set (batch 5):
	# dissolved dealt pieces stay gone, player pieces and
	# stateful overrides replace/append by id.
	var parked_now := _parked.snapshot(coords, data)
	removed_structures = parked_now.get(
		"removed_structures", [])
	var kept_structures: Array = []
	for structure: Dictionary in data.get("structures", []):
		if String(structure["id"]) not in removed_structures:
			kept_structures.append(structure)
	data["structures"] = kept_structures
	for structure: Dictionary in parked_now.get(
			"player_structures", []):
		var replaced := false
		for index in range(data["structures"].size()):
			if String(data["structures"][index]["id"]) \
					== String(structure["id"]):
				data["structures"][index] = structure
				replaced = true
		if not replaced:
			data["structures"].append(structure)
	# Flora persistence (parity fidelity): planted flora
	# re-roots, dissolved wild flora stays gone, harvest
	# clocks resume with absence regrowth already spent.
	# Runs before Asks Back so planted flora is present
	# for the saga sparing law to see.
	var flora_removed: Array = []
	_apply_parked_flora(data, parked_now, flora_removed)
	# Asks Back consequences (web applyConsequences):
	# one read-side apply after the One Law and the
	# structure merge, before nodes build. A fresh roll
	# scales abundance; a lived-in zone only loses
	# removed species and gains its settled names —
	# scaling it would double-count the player. The
	# player's own (tamed/planted) are always spared.
	if asks_back != null:
		var applied := asks_back.apply_consequences(
			data["fauna"], data["flora"], coords,
			"generate" if first_visit else "load")
		data["fauna"] = applied["fauna"]
		data["flora"] = applied["flora"]
	var zone_node := Node3D.new()
	zone_node.name = "Zone_" + str(coords.x) + "_" + str(coords.y)
	zone_node.position = BioForgeWorldGen.zone_center(coords)
	add_child(zone_node)
	var ground_built := _build_ground(zone_node, data)
	_build_water(zone_node, data, coords)
	var structures_built := _build_structures(zone_node, data)
	var flora_built := _build_flora(zone_node, data, coords)
	var built := _build_fauna(zone_node, data, coords)
	var record := {
		"social_ctx": BioForgeSocialMotion.zone_context(data),
		"data": data,
		"node": zone_node,
		"creatures": built["creatures"],
		"buckets": built["buckets"],
		"fauna_nodes": built["nodes"],
		"plants": flora_built["plants"],
		"flora_buckets": flora_built["buckets"],
		"flora_nodes": flora_built["nodes"],
		"structure_buckets": structures_built["buckets"],
		"structure_dynamic": structures_built["dynamic"],
		"door_solids": structures_built["door_solids"],
		"structure_nodes": structures_built["nodes"],
		"structure_body": structures_built["body"],
		"ground_mesh_node": ground_built["mesh_node"],
		"ground_collision_node":
			ground_built["collision_node"],
		"removed_structures": removed_structures,
		"flora_removed": flora_removed,
		"census": census,
		"prey_rose_at_ms": prey_rose_at_ms,
		"removed": removed,
		"settled": settled,
	}
	_zones[_zone_key(coords)] = record
	for creature: Dictionary in record["creatures"]:
		_place_creature(record, creature, false)
	for plant: Dictionary in record["plants"]:
		_place_plant(record, plant)


## Stamp parked flora truth onto a freshly dealt zone:
## planted entities append (never duplicated), removed
## ids erase, harvest clocks decay by the absence since
## they were stamped (fertilizer boost spends first).
func _apply_parked_flora(
	data: Dictionary, parked_now: Dictionary,
	flora_removed: Array
) -> void:
	var flora_state: Dictionary = parked_now.get("flora_state", {})
	var present: Dictionary = {}
	for entity: Dictionary in data.get("flora", []):
		present[String(entity["id"])] = true
	for entity: Dictionary in parked_now.get("planted_flora", []):
		if not present.has(String(entity["id"])):
			data["flora"].append(entity)
			present[String(entity["id"])] = true
	var kept: Array = []
	for entity: Dictionary in data.get("flora", []):
		var plant_id := String(entity["id"])
		var state: Dictionary = flora_state.get(plant_id, {})
		if bool(state.get("removed", false)):
			flora_removed.append(plant_id)
			continue
		if not state.is_empty():
			var absence_s := maxf(0.0,
				float(_now_ms() - int(state.get(
					"saved_at_ms", _now_ms()))) / 1000.0)
			var fert := maxf(0.0, float(
				state.get("fertilizer_timer", 0.0)) - absence_s)
			var boosted := minf(absence_s, float(
				state.get("fertilizer_timer", 0.0)))
			var timer := maxf(0.0, float(
				state.get("harvest_timer", 0.0))
				- absence_s
				- boosted * (FERTILIZED_GROWTH_MULT - 1.0))
			entity["harvest_timer"] = timer
			entity["fertilizer_timer"] = fert
			entity["fertilized_growth"] = fert > 0.0
			entity["fertilized_yield"] = bool(
				state.get("fertilized_yield", false))
			var stage := 5
			if timer > 0.0:
				stage = mini(4, int(floor(
					(1.0 - timer
						/ BioForgeHarvest.MATURE_SECONDS)
					* 5.0)))
			entity["growth_stage"] = stage
		kept.append(entity)
	data["flora"] = kept


## A dissolved wild plant stays dissolved (flora
## persistence): note the removal and park at once, so
## a quit never resurrects it.
func note_flora_removed(record: Dictionary, plant_id: String) -> void:
	var removed: Array = record.get("flora_removed", [])
	if plant_id not in removed:
		removed.append(plant_id)
	record["flora_removed"] = removed
	park_record_now(record)


## Adjacent parked zones as law donors. A loaded neighbor donates
## from its live record; an unloaded one from its parked snapshot;
## a never-visited neighbor is not a donor at all.
func _donors_for(coords: Vector2i) -> Array:
	var donors: Array = []
	for offset: Vector2i in [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	]:
		var donor_coords := coords + offset
		var key := _zone_key(donor_coords)
		if _zones.has(key):
			donors.append({
				"coords": donor_coords,
				"snapshot": _snapshot_from_live(_zones[key], 0),
			})
			continue
		var info := BioForgeWorldGen.zone_info(world_seed, donor_coords)
		var snapshot := _parked.snapshot(donor_coords, info)
		if snapshot.is_empty():
			continue
		if BioForgeOneLaw.census_total(snapshot["census"]) <= 0:
			var dealt := BioForgeWorldGen.generate_zone(world_seed, donor_coords)
			snapshot["census"] = BioForgeOneLaw.census_from_fauna(dealt["fauna"])
		donors.append({"coords": donor_coords, "snapshot": snapshot})
	return donors


## Donor snapshots that lost a wanderer: parked donors update in
## the store; a loaded donor's fauna rebuilds in place so the
## walker is never standing in two zones at once.
func _apply_donor_updates(updates: Dictionary) -> void:
	for key: String in updates.keys():
		var updated: Dictionary = updates[key]
		_parked.store(updated)
		if not _zones.has(key):
			continue
		var record: Dictionary = _zones[key]
		record["data"]["fauna"] = updated["fauna"]
		_rebuild_fauna(record)
	_parked.save()


func _rebuild_fauna(record: Dictionary) -> void:
	for node: Node in record["fauna_nodes"]:
		node.queue_free()
	var data: Dictionary = record["data"]
	var built := _build_fauna(record["node"], data, data["coords"])
	record["creatures"] = built["creatures"]
	record["buckets"] = built["buckets"]
	record["fauna_nodes"] = built["nodes"]
	record["social_ctx"] = BioForgeSocialMotion.zone_context(
		record["data"])
	for creature: Dictionary in record["creatures"]:
		_place_creature(record, creature, false)


## Structures through the same part buckets as life (P5
## batch 1): static transforms written once; heart-organ and
## iris-leaf parts keep dynamic slots for the life passes.
## Solids are static bodies shaped by the web collision table
## — discs for round masses, boxes for edge panels, a deck
## box for level-1 floors. Walk-over kinds get no body.
func _build_structures(parent: Node3D, data: Dictionary) -> Dictionary:
	var structures: Array = data.get("structures", [])
	var coords: Vector2i = data["coords"]
	var entries: Array = []
	for structure: Dictionary in structures:
		var pos: Vector2 = structure["local_position"]
		var structure_parts := BioForgeStructures.parts_for(structure)
		if String(structure["type"]) == "cave_mouth":
			# Dressing seats on its own stamped ground,
			# not the anchor's sill: boulders on the hill
			# shoulder ride the hill, path stones ride
			# the approach cut. Arch/throat/sigil keep
			# sill heights (flag "dressing"/"sigil").
			var sill := _ground_local(coords, pos)
			# Seat on the terrain GRID the mesh draws,
			# not the analytic stamp: the cone query
			# stands above the 2.5 m mesh between
			# vertices, and discs seated on it floated
			# as planks on the crest (Buffy 2026-12-28).
			var dress_grid := BioForgeTerrain.flattened_grid(
				world_seed, coords, [], _cave_stamps(coords))
			var seated: Array[Dictionary] = []
			for part: Dictionary in structure_parts:
				if String(part["flag"]) == "dressing_ground":
					var adjusted := part.duplicate()
					var part_pos: Vector3 = adjusted["pos"]
					part_pos.y += BioForgeTerrain.grid_height_at(
						dress_grid,
						pos + Vector2(part_pos.x, part_pos.z)) - sill
					adjusted["pos"] = part_pos
					seated.append(adjusted)
				if String(part["flag"]) != "dressing_ground":
					seated.append(part)
			structure_parts = seated
		# Seat by the one law (BioForgeStructures.seat_y):
		# placed/build pieces snap to the closest story
		# increment so floors and walls share a datum
		# (Adam 2026-12-27); dealt landmarks ride their
		# own ground.
		entries.append({
			"parts": structure_parts,
			"origin": Vector3(pos.x,
				BioForgeStructures.seat_y(structure,
					_ground_local(coords, pos)), pos.y),
			"life": Basis(Vector3.UP, float(structure["rotation"])),
			"structure": structure,
		})
	var built := _build_part_entries(parent, entries)
	var solids := _build_structure_solids(parent, structures, coords)
	return {
		"buckets": built["buckets"], "dynamic": built["dynamic"],
		"door_solids": solids["door_solids"],
		"nodes": built["nodes"], "body": solids["body"],
	}


## Part entries through shape buckets: {parts, origin, life,
## structure} — structures and cavern scenery share the one
## bucket office (P5 batch 2). Dressing parts are yaw-free
## (pos already anchor-relative); heart/iris parts keep
## dynamic slots for the life passes.
func _build_part_entries(parent: Node3D, entries: Array) -> Dictionary:
	var part_totals: Dictionary = {}
	for entry: Dictionary in entries:
		for part: Dictionary in entry["parts"]:
			var key := BioForgeBodyBuilder.bucket_key(part)
			part_totals[key] = int(part_totals.get(key, 0)) + 1
	var buckets: Dictionary = {}
	var nodes: Array = []
	for key: String in part_totals.keys():
		var glow := key.ends_with("_glow")
		var multi := _empty_multi(
			key.trim_prefix("part_").trim_suffix("_glow")
				.trim_suffix("_alpha"),
			int(part_totals[key]), glow)
		buckets[key] = multi
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multi
		# Parts spread across a zone/instance; the unit mesh's
		# own AABB at the bucket origin would cull them.
		instance.custom_aabb = AABB(
			Vector3(-60.0, -5.0, -60.0), Vector3(120.0, 30.0, 120.0))
		instance.material_override = _bucket_material(
			key.contains("_alpha"), glow)
		parent.add_child(instance)
		nodes.append(instance)
	var dynamic: Array[Dictionary] = []
	var part_cursors: Dictionary = {}
	for entry: Dictionary in entries:
		var origin: Vector3 = entry["origin"]
		var life: Basis = entry["life"]
		for part: Dictionary in entry["parts"]:
			var key := BioForgeBodyBuilder.bucket_key(part)
			var slot_index := int(part_cursors.get(key, 0))
			part_cursors[key] = slot_index + 1
			buckets[key].set_instance_color(slot_index, part["color"])
			if key.ends_with("_glow"):
				var emissive: Color = part["emissive"]
				emissive.a = float(part["emissive_intensity"])
				buckets[key].set_instance_custom_data(
					slot_index, emissive)
			var part_life := life
			if String(part["flag"]).begins_with("dressing") \
					or String(part["flag"]) == "sigil":
				part_life = Basis.IDENTITY
			buckets[key].set_instance_transform(slot_index,
				BioForgeBodyBuilder.part_transform(
					part, origin, part_life, 0.0))
			if String(part["flag"]) in ["heart", "iris_l",
					"iris_r", "hearth", "husk", "vat",
					"chime", "banner_cloth", "tenant",
					"sigil"]:
				dynamic.append({
					"structure": entry.get("structure", {}),
					"part": part,
					"key": key, "index": slot_index,
					"origin": origin, "life": part_life,
				})
	return {"buckets": buckets, "dynamic": dynamic,
		"nodes": nodes}


## Static collision for one zone's structures. Edge
## panels collide as their full 2.5x2.5 module panel
## (Adam 2026-12-21); discs govern round masses.
func _build_structure_solids(
	parent: Node3D, structures: Array, coords: Vector2i
) -> Dictionary:
	var body := StaticBody3D.new()
	body.name = "StructureBody"
	parent.add_child(body)
	var door_solids: Array[Dictionary] = []
	for structure: Dictionary in structures:
		var pos: Vector2 = structure["local_position"]
		var level := int(structure.get("level", 0))
		var base_y := BioForgeStructures.seat_y(
			structure, _ground_local(coords, pos))
		var radius := BioForgeStructures.obstacle_radius(structure)
		if radius >= 0.0:
			var collision := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = maxf(radius, 0.05)
			shape.height = 3.2
			collision.shape = shape
			collision.position = Vector3(pos.x, base_y + 1.6, pos.y)
			body.add_child(collision)
			continue
		if radius < -1.5:
			var collision := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(
				BioForgeStructures.BUILD_CELL,
				BioForgeStructures.STORY_HEIGHT, 0.7)
			collision.shape = shape
			collision.position = Vector3(pos.x,
				base_y + BioForgeStructures.STORY_HEIGHT * 0.5,
				pos.y)
			collision.rotation.y = float(structure["rotation"])
			body.add_child(collision)
			if String(structure["type"]) in BioForgeStructures.DOORS:
				door_solids.append({
					"structure": structure, "node": collision,
				})
			continue
		# Floors carry a deck at every level: a snapped
		# ground floor can stand proud of the terrain,
		# and feet must meet the floor top, not walk
		# through the slab on the landform below it.
		if String(structure["type"]) in [
				"root_tile_floor", "heart_tile"]:
			var collision := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(
				BioForgeStructures.BUILD_CELL, 0.1,
				BioForgeStructures.BUILD_CELL)
			collision.shape = shape
			collision.position = Vector3(pos.x, base_y + 0.05, pos.y)
			body.add_child(collision)
	return {"door_solids": door_solids, "body": body}


## Structure life (P5 + batch 5): iris doors open on
## proximity (web updateIrisDoorsProximity: 2.5 m trigger,
## 0.15 lerp, leaves slide 0.9 m, passable above 65%); the
## heart tile beats on the shared double-thump (1.1 s,
## per-id phase); grown organs breathe (hearth/husk/vat),
## chimes and banner cloth sway, planter tenants grow on
## their timestamp. Breathing/sway numbers DRAFT.
func _step_structures(record: Dictionary, _delta: float) -> void:
	var dynamic: Array = record.get("structure_dynamic", [])
	if dynamic.is_empty():
		return
	var center := BioForgeWorldGen.zone_center(record["data"]["coords"])
	var player_local := Vector2(9999.0, 9999.0)
	if has_player:
		player_local = Vector2(
			player_position.x - center.x,
			player_position.z - center.z)
	var seen_doors := {}
	for slot: Dictionary in dynamic:
		var structure: Dictionary = slot["structure"]
		var flag := String(slot["part"]["flag"])
		if flag == "iris_l" or flag == "iris_r":
			if not seen_doors.has(structure["id"]):
				seen_doors[structure["id"]] = true
				var door_base := BioForgeStructures.seat_y(
					structure, _ground_local(
						record["data"]["coords"],
						structure["local_position"]))
				var door_story := BioForgeStructures \
					.story_index_of(structure, _ground_local(
						record["data"]["coords"],
						structure["local_position"]))
				var story := door_story \
					+ roundi((player_position.y - door_base)
						/ BioForgeStructures.STORY_HEIGHT)
				var near := player_local.distance_to(
					structure["local_position"]) \
					< BioForgeStructures.IRIS_DOOR_TRIGGER_RADIUS \
					and story == door_story
				var target := BioForgeImmersion.door_target(
					structure, near)
				structure["door_open"] = float(structure["door_open"]) \
					+ (target - float(structure["door_open"])) * 0.15
			var slide := float(structure["door_open"]) * 0.9
			if flag == "iris_l":
				slide = -slide
			var part: Dictionary = slot["part"].duplicate()
			part["pos"] = Vector3(part["pos"]) + Vector3(slide, 0, 0)
			record["structure_buckets"][slot["key"]] \
				.set_instance_transform(int(slot["index"]),
					BioForgeBodyBuilder.part_transform(
						part, slot["origin"], slot["life"], 0.0))
		if flag == "heart":
			var pulse := BioForgeStructures.pulse_heartbeat(
				_elapsed, 1.1,
				BioForgeStructures.phase_for_id(
					String(structure["id"])))
			var part: Dictionary = slot["part"].duplicate()
			var extents: Vector3 = part["extents"]
			part["extents"] = Vector3(
				extents.x * (1.0 + 0.09 * pulse),
				extents.y * (1.0 + 0.055 * pulse),
				extents.z * (1.0 + 0.09 * pulse))
			var bucket: MultiMesh = \
				record["structure_buckets"][slot["key"]]
			bucket.set_instance_transform(int(slot["index"]),
				BioForgeBodyBuilder.part_transform(
					part, slot["origin"], slot["life"], 0.0))
			var emissive: Color = part["emissive"]
			emissive.a = float(part["emissive_intensity"]) \
				+ 0.55 * pulse
			bucket.set_instance_custom_data(
				int(slot["index"]), emissive)
		if flag in ["hearth", "husk", "vat"]:
			var phase := BioForgeStructures.phase_for_id(
				String(structure["id"]))
			var breath := 1.0 + 0.035 * sin(
				_elapsed * 1.4 + phase * TAU)
			var part: Dictionary = slot["part"].duplicate()
			part["extents"] = Vector3(part["extents"]) * breath
			record["structure_buckets"][slot["key"]] \
				.set_instance_transform(int(slot["index"]),
					BioForgeBodyBuilder.part_transform(
						part, slot["origin"], slot["life"], 0.0))
		if flag == "chime":
			var part: Dictionary = slot["part"].duplicate()
			var sway := sin(_elapsed * 2.2
				+ Vector3(part["pos"]).x * 3.0) * 0.045
			part["pos"] = Vector3(part["pos"]) \
				+ Vector3(sway, 0, 0)
			record["structure_buckets"][slot["key"]] \
				.set_instance_transform(int(slot["index"]),
					BioForgeBodyBuilder.part_transform(
						part, slot["origin"], slot["life"], 0.0))
		if flag == "banner_cloth":
			var part: Dictionary = slot["part"].duplicate()
			part["basis"] = Basis(Vector3.UP,
				sin(_elapsed * 1.1) * 0.08) \
				* Basis(part["basis"])
			record["structure_buckets"][slot["key"]] \
				.set_instance_transform(int(slot["index"]),
					BioForgeBodyBuilder.part_transform(
						part, slot["origin"], slot["life"], 0.0))
		if flag == "tenant":
			var planter: Dictionary = structure.get(
				"planter", {})
			var growth := BioForgeBaseOffice \
				.planter_growth_effective(planter, now_ms())
			var current := BioForgeBaseOffice.PLANTER_POT_SCALE \
				* (0.3 + 0.7 * growth)
			var built_scale := float(slot["part"].get(
				"tenant_build_scale", current))
			var ratio := current / maxf(built_scale, 0.001)
			var part: Dictionary = slot["part"].duplicate()
			var base_pos: Vector3 = part["pos"]
			part["extents"] = Vector3(part["extents"]) * ratio
			part["pos"] = Vector3(
				base_pos.x * ratio,
				0.68 + (base_pos.y - 0.68) * ratio,
				base_pos.z * ratio)
			record["structure_buckets"][slot["key"]] \
				.set_instance_transform(int(slot["index"]),
					BioForgeBodyBuilder.part_transform(
						part, slot["origin"], slot["life"], 0.0))
		if flag == "sigil":
			# The descend sigil breathes (web pulse):
			# emissive swell on a slow sine, per-mouth
			# phase so two mouths never blink in step.
			var phase := BioForgeStructures.phase_for_id(
				String(structure.get("id", "")))
			var breath := 0.5 + 0.5 * sin(
				_elapsed * 1.6 + phase * TAU)
			var bucket: MultiMesh = \
				record["structure_buckets"][slot["key"]]
			var sigil_part: Dictionary = slot["part"]
			var emissive: Color = sigil_part["emissive"]
			emissive.a = float(sigil_part["emissive_intensity"]) \
				* (0.72 + 0.5 * breath)
			bucket.set_instance_custom_data(
				int(slot["index"]), emissive)
	for door: Dictionary in record.get("door_solids", []):
		var node: CollisionShape3D = door["node"]
		node.disabled = float(door["structure"]["door_open"]) > 0.65


## The landform standing up (parity fidelity): displaced
## heightfield mesh + heightmap collision from the carved
## field, quadrant paint under the biome tint (web
## paintTerrainColors). Mesh and collision share the one
## 2.5 m grid (BioForgeTerrain); seating queries stay
## exact. Flora stays non-solid (web law).
##
## Dressing (Adam 2026-12-23): the ground material is the
## layered biome-pattern shader (BioForgeBiomePatterns) —
## fine grain, second scale + macro mottle, litter flecks,
## tint+pattern cross-fading to neighbours over the same
## 9 m the heights use. Mesh vertex colours still carry
## the unsoftened web paint law as fallback/oracle.
## Ground-story floors terrace the terrain to their
## story height (Adam 2026-12-27): one pad per
## floor/heart tile standing on the story index
## closest to its ground — a hillside floor at
## index 2 terraces to 5.0 exactly as the starter
## pad terraces to 0. Overhead floors (index above
## their ground story) never flatten.
func _floor_pads(data: Dictionary) -> Array:
	var coords: Vector2i = data["coords"]
	var pads: Array = []
	for structure: Dictionary in data.get("structures", []):
		if String(structure["type"]) not in [
				"root_tile_floor", "heart_tile"]:
			continue
		var pos: Vector2 = structure["local_position"]
		var ground_y := _ground_local(coords, pos)
		# A ground floor terraces even when it inherited
		# its story across a contour and now stands
		# proud of its own ground: the apron banks down
		# to country instead of the slab floating.
		var ground_floor := bool(
			structure.get("ground_story", false)) \
			or String(structure.get("id", "")) \
				.begins_with("struct_start_") \
			or BioForgeStructures.story_index_of(
				structure, ground_y) \
				== BioForgeStructures \
					.story_index_for_height(ground_y)
		if not ground_floor:
			continue
		pads.append({
			"local": pos,
			"y": BioForgeStructures.seat_y(
				structure, ground_y),
		})
	return pads


func _build_ground(
	parent: Node3D, data: Dictionary
) -> Dictionary:
	var coords: Vector2i = data["coords"]
	var pads := _floor_pads(data)
	var stamps := _cave_stamps(coords, data)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = BioForgeTerrain.ground_mesh(
		world_seed, coords, data["tint"],
		float(data["tint_strength"]), pads, stamps)
	ground.material_override = BioForgeBiomePatterns \
		.material_for(world_seed, coords, data)
	parent.add_child(ground)

	var body := StaticBody3D.new()
	body.name = "GroundBody"
	var collision := CollisionShape3D.new()
	collision.shape = BioForgeTerrain.ground_shape(
		world_seed, coords, pads, stamps)
	var cell := BioForgeTerrain.ground_collision_scale()
	collision.scale = Vector3(cell, 1.0, cell)
	body.add_child(collision)
	parent.add_child(body)

	# Low corner posts make the 100 m zone grid legible without
	# pretending to be a fence or a wall. They seat on the
	# land like everything else now.
	var posts: Array[Dictionary] = []
	for corner: Vector2 in [
		Vector2(-49.0, -49.0), Vector2(49.0, -49.0),
		Vector2(-49.0, 49.0), Vector2(49.0, 49.0),
	]:
		posts.append({
			"local_position": corner, "rotation": 0.0,
			"scale": 1.0, "color": Color(0.45, 0.34, 0.22),
			"origin_y": _ground_local(coords, corner) + 0.7,
		})
	parent.add_child(_multi_mesh("cylinder", posts, 0.7, Vector3(0.4, 1.4, 0.4)))
	return {"mesh_node": ground, "collision_node": collision}


## Water in its bowls (P3 dealing, parity-fidelity seat):
## pond discs + wet river ribbons at the field's absolute
## water_y, inside the basins/channels the landform
## carves — the flat phase's basin suggestion discs are
## gone, the carve is real now. Liquid dress from web
## waterMaterial (lava emissive, so the glow bloom takes
## it). River segments render in the zone holding their
## midpoint, so neighbors never double-draw a ribbon;
## dry segments are gullies and draw nothing, as web.
## A ribbon is one flat quad at the segment's water_y;
## the channel floor falls along the segment, so a long
## segment's ends can sit proud/sunk against the banks
## (named limit; web drapes per-vertex).
func _build_water(parent: Node3D, data: Dictionary, coords: Vector2i) -> void:
	var center := BioForgeWorldGen.zone_center(coords)
	var disc_items := {"water": [], "brine": [], "lava": []}
	for pond: Dictionary in data.get("ponds", []):
		var local := Vector2(
			float(pond["cx"]) - center.x, float(pond["cz"]) - center.z)
		var radius := float(pond["radius"])
		disc_items[String(pond["liquid"])].append({
			"origin": Vector3(local.x, float(pond["water_y"]), local.y),
			"rotation": 0.0,
			"scale": Vector3(radius * 2.0, 0.04, radius * 2.0),
			"color": Color.WHITE,
		})
	for liquid: String in disc_items.keys():
		if disc_items[liquid].is_empty():
			continue
		var discs := _bucket_mesh("disc", disc_items[liquid])
		discs.material_override = _water_material(liquid)
		parent.add_child(discs)
	# River ribbons: one ArrayMesh per liquid (web merges the
	# same way), quads 4 m wide at each segment's render height.
	var ribbon_verts := {"water": PackedVector3Array(),
		"brine": PackedVector3Array(), "lava": PackedVector3Array()}
	for seg: Dictionary in data.get("rivers", []):
		if not bool(seg["wet"]):
			continue
		var mid := Vector2(
			(float(seg["x1"]) + float(seg["x2"])) / 2.0 - center.x,
			(float(seg["z1"]) + float(seg["z2"])) / 2.0 - center.z)
		if absf(mid.x) > 50.0 or absf(mid.y) > 50.0:
			continue
		_append_ribbon(ribbon_verts[String(seg["liquid"])], seg,
			center, BioForgeWaterField.CHANNEL_HALF_WIDTH,
			float(seg["water_y"]))
	for liquid: String in ribbon_verts.keys():
		if ribbon_verts[liquid].is_empty():
			continue
		parent.add_child(_ribbon_node(
			ribbon_verts[liquid], _water_material(liquid)))


func _append_ribbon(
	verts: PackedVector3Array, seg: Dictionary, center: Vector3,
	half_width: float, y: float
) -> void:
	var a := Vector2(float(seg["x1"]) - center.x, float(seg["z1"]) - center.z)
	var b := Vector2(float(seg["x2"]) - center.x, float(seg["z2"]) - center.z)
	var dir := b - a
	var length := dir.length()
	if length == 0.0:
		length = 1.0
	var perp := Vector2(-dir.y, dir.x) / length * half_width
	var a1 := Vector3(a.x + perp.x, y, a.y + perp.y)
	var a2 := Vector3(a.x - perp.x, y, a.y - perp.y)
	var b1 := Vector3(b.x + perp.x, y, b.y + perp.y)
	var b2 := Vector3(b.x - perp.x, y, b.y - perp.y)
	verts.append_array([a1, b1, a2, a2, b1, b2])


func _ribbon_node(verts: PackedVector3Array, material: Material) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for index in range(verts.size()):
		normals[index] = Vector3.UP
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	return node


## Liquid material from the web dress table; basin is the flat
## phase's carve suggestion (instance colors carry it).
func _water_material(liquid: String) -> StandardMaterial3D:
	var key := "water_" + liquid
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.render_priority = 1
	if liquid == "basin":
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.9
	if liquid != "basin":
		var dress: Dictionary = BioForgeWaterField.LIQUID_DRESS[liquid]
		var color: Color = dress["color"]
		color.a = float(dress["alpha"])
		material.albedo_color = color
		material.roughness = float(dress["roughness"])
		if float(dress["emissive_energy"]) > 0.0:
			material.emission_enabled = true
			material.emission = dress["emissive"]
			material.emission_energy_multiplier = float(dress["emissive_energy"])
	_materials[key] = material
	return material


## Flora through buckets: every dealt plant replays its exact
## web part list (BioForgeFloraBuilder) into shape buckets, glow
## parts into emissive buckets with per-instance custom data —
## the fauna machinery. Since P2b the plants also keep records
## (phase, height, part slots) so cheap-life can move them;
## transforms are placed by _place_plant, not baked here.
## Flora stays non-solid (web law); no collision to add.
func _build_flora(parent: Node3D, data: Dictionary, coords: Vector2i) -> Dictionary:
	var part_totals: Dictionary = {}
	var heights: Dictionary = {}
	for entity: Dictionary in data["flora"]:
		var species := String(entity["species"])
		if not BioForgeFloraBuilder.has_body(species):
			continue
		var body := BioForgeFloraBuilder.body_for(species)
		if not heights.has(species):
			heights[species] = BioForgeFloraLife.body_height(body)
		for part: Dictionary in body["parts"]:
			var key := BioForgeBodyBuilder.bucket_key(part)
			part_totals[key] = int(part_totals.get(key, 0)) + 1
	var buckets: Dictionary = {}
	var nodes: Array[Node] = []
	for key: String in part_totals.keys():
		var glow := key.ends_with("_glow")
		var multi := _empty_multi(
			key.trim_prefix("part_").trim_suffix("_glow")
				.trim_suffix("_alpha"),
			int(part_totals[key]), glow)
		buckets[key] = multi
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multi
		instance.material_override = _bucket_material(
			key.contains("_alpha"), glow)
		parent.add_child(instance)
		nodes.append(instance)
	var plants: Array[Dictionary] = []
	var part_cursors: Dictionary = {}
	for entity: Dictionary in data["flora"]:
		var species := String(entity["species"])
		if not BioForgeFloraBuilder.has_body(species):
			continue
		var body := BioForgeFloraBuilder.body_for(species)
		var part_slots: Array = []
		for part: Dictionary in body["parts"]:
			var key := BioForgeBodyBuilder.bucket_key(part)
			var slot_index := int(part_cursors.get(key, 0))
			part_cursors[key] = slot_index + 1
			buckets[key].set_instance_color(slot_index, part["color"])
			if key.ends_with("_glow"):
				var emissive: Color = part["emissive"]
				emissive.a = float(part["emissive_intensity"])
				buckets[key].set_instance_custom_data(slot_index, emissive)
			part_slots.append([key, slot_index, part])
		var pos: Vector2 = entity["local_position"]
		# Seat on the landform (parity fidelity); pond flora
		# fruits in the water, not on the bank: origin rides
		# just under the absolute surface. Instances keep
		# their flat floor at the record offset.
		var origin_y := 0.0
		var center := BioForgeWorldGen.zone_center(coords)
		var liquid: Dictionary = {}
		if not bool(data.get("instance", false)):
			# Stamped: glow flora ringed around a mouth
			# rides the cave hill instead of burying.
			origin_y = _ground_local_stamped(coords, pos)
			liquid = BioForgeWaterField.liquid_at(world_seed, Vector2(
				center.x + pos.x, center.z + pos.y))
		if not liquid.is_empty() and bool(entity["def"].get("pond", false)):
			origin_y = float(liquid["water_y"]) - 0.2
		plants.append({
			"entity": entity,
			"species": species,
			"origin": Vector3(pos.x, origin_y, pos.y),
			"yaw": Basis(Vector3.UP, float(entity["rotation"])),
			"scale_factor": float(entity["scale"]) * (0.45
				+ float(int(entity.get(
					"growth_stage", FLORA_DEALT_STAGE))) * 0.14),
			"base_scale": float(entity["scale"]),
			"growth_stage": int(entity.get(
				"growth_stage", FLORA_DEALT_STAGE)),
			"harvest_timer": float(entity.get(
				"harvest_timer", 0.0)),
			"fertilized_yield": bool(entity.get(
				"fertilized_yield", false)),
			"fertilized_growth": bool(entity.get(
				"fertilized_growth", false)),
			"fertilizer_timer": float(entity.get(
				"fertilizer_timer", 0.0)),
			"is_player_planted": bool(entity.get(
				"is_player_planted", false)),
			"phase": BioForgeFloraLife.phase_for(
				world_seed, coords, String(entity["id"])),
			"height": float(heights[species]),
			"mature": BioForgeFloraLife.puffbell_mature(
				world_seed, coords, String(entity["id"])),
			"part_slots": part_slots,
			"hazard_state": BioForgeFloraHazards.rest_state(),
			"pacified_until": -1.0,
		})
	return {"plants": plants, "buckets": buckets, "nodes": nodes}


## Fauna through buckets. Bodied species (slice 5) allocate
## part instances in shape buckets; the rest keep placeholder
## body/head/leg/feature buckets. Returns creature records
## plus the bucket MultiMeshes their transforms live in.
func _build_fauna(parent: Node3D, data: Dictionary, coords: Vector2i) -> Dictionary:
	var fauna: Array = data["fauna"]
	var placeholder_count := 0
	var leg_total := 0
	var feature_totals := {"cone": 0, "box": 0, "torus": 0}
	var part_totals: Dictionary = {}
	for entity: Dictionary in fauna:
		if BioForgeBodyBuilder.has_body(String(entity["species"])):
			var body := BioForgeBodyBuilder.body_for(String(entity["species"]))
			for part: Dictionary in body["parts"]:
				var key := BioForgeBodyBuilder.bucket_key(part)
				part_totals[key] = int(part_totals.get(key, 0)) + 1
			continue
		placeholder_count += 1
		var def: Dictionary = entity["def"]
		leg_total += int(def["leg_count"])
		var feature := String(def["feature"])
		if feature == "puff":
			feature_totals["torus"] += 1
		if feature == "ears" or feature == "horns" or feature == "wings" or feature == "hopper":
			var bucket := "cone"
			if feature == "wings" or feature == "hopper":
				bucket = "box"
			feature_totals[bucket] += 2
		if feature == "spikes" or feature == "shell" or feature == "broad_back" or feature == "crest":
			feature_totals["box"] += 1
		if feature == "beak":
			feature_totals["cone"] += 1

	var buckets := {
		"body": _empty_multi("sphere", placeholder_count),
		"head": _empty_multi("sphere", placeholder_count),
		"leg": _empty_multi("cylinder", leg_total),
		"cone": _empty_multi("cone", feature_totals["cone"]),
		"box": _empty_multi("box", feature_totals["box"]),
		"torus": _empty_multi("torus", feature_totals["torus"]),
	}
	for key: String in part_totals.keys():
		buckets[key] = _empty_multi(
			key.trim_prefix("part_").trim_suffix("_glow").trim_suffix("_alpha"),
			int(part_totals[key]), key.ends_with("_glow"))
	var fauna_nodes: Array[Node] = []
	for bucket: String in buckets.keys():
		# Empty buckets keep their MultiMesh (placement indexes
		# into it) but get no node: no draw call for no life.
		if buckets[bucket].instance_count == 0:
			continue
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = buckets[bucket]
		instance.material_override = _bucket_material(
			bucket.contains("_alpha"), bucket.ends_with("_glow"))
		parent.add_child(instance)
		fauna_nodes.append(instance)

	var creatures: Array[Dictionary] = []
	var leg_cursor := 0
	var placeholder_cursor := 0
	var feature_cursors := {"cone": 0, "box": 0, "torus": 0}
	var part_cursors: Dictionary = {}
	for entity: Dictionary in fauna:
		var def: Dictionary = entity["def"]
		var local_position: Vector2 = entity["local_position"]
		var rng := RandomNumberGenerator.new()
		rng.seed = BioForgeWorldGen.hash_text(
			world_seed + ":wander:" + str(coords.x) + "," + str(coords.y) + ":" + String(entity["id"])
		)
		var part_slots: Array = []
		var body_index := -1
		var leg_start := leg_cursor
		var feature_start := 0
		if BioForgeBodyBuilder.has_body(String(entity["species"])):
			var body := BioForgeBodyBuilder.body_for(String(entity["species"]))
			for part: Dictionary in body["parts"]:
				var key := BioForgeBodyBuilder.bucket_key(part)
				var slot_index := int(part_cursors.get(key, 0))
				part_cursors[key] = slot_index + 1
				buckets[key].set_instance_color(
					slot_index, _dressed_color(entity, part["color"])
				)
				if key.ends_with("_glow"):
					# Custom data: emissive rgb + web intensity.
					# The weathered wash greys the glow too — a
					# far-country stranger's lantern is dimmed
					# like its coat. Young scale rides the
					# transform, so it needs no help here.
					var emissive: Color = _dressed_color(
						entity, part["emissive"])
					emissive.a = float(part["emissive_intensity"])
					buckets[key].set_instance_custom_data(
						slot_index, emissive)
				part_slots.append([key, slot_index, part])
		if part_slots.is_empty():
			body_index = placeholder_cursor
			placeholder_cursor += 1
			var feature := String(def["feature"])
			var feature_bucket := ""
			var feature_count := 0
			if feature == "puff":
				feature_bucket = "torus"
				feature_count = 1
			if feature == "ears" or feature == "horns" or feature == "beak":
				feature_bucket = "cone"
				feature_count = 1
				if feature != "beak":
					feature_count = 2
			if feature == "spikes" or feature == "shell" or feature == "broad_back" or feature == "crest":
				feature_bucket = "box"
				feature_count = 1
			if feature == "wings" or feature == "hopper":
				feature_bucket = "box"
				feature_count = 2
			if not feature_bucket.is_empty():
				feature_start = feature_cursors[feature_bucket]
				feature_cursors[feature_bucket] += feature_count
				for offset in range(feature_count):
					buckets[feature_bucket].set_instance_color(
						feature_start + offset,
						_dressed_color(entity, def["accent_color"])
					)
			buckets["body"].set_instance_color(
				body_index, _dressed_color(entity, def["body_color"])
			)
			buckets["head"].set_instance_color(
				body_index, _dressed_color(entity, def["accent_color"])
			)
			for offset in range(int(def["leg_count"])):
				buckets["leg"].set_instance_color(
					leg_cursor + offset,
					_dressed_color(entity, def["accent_color"])
				)
			leg_cursor += int(def["leg_count"])
		# A law arrival carries its interior target and walks at
		# once; a dealt resident re-rolls a nearby wander target.
		var target: Vector2 = entity.get("target", local_position)
		if target.distance_to(local_position) <= WANDER_ARRIVAL:
			target = _clamp_wander(local_position + Vector2(
				rng.randf_range(-6.0, 6.0), rng.randf_range(-6.0, 6.0)
			))
		# The boiler crab's steam vent part: the alpha-0 sphere
		# at the vent nub (web steamPuff, extracted invisible).
		var steam_slot := -1
		if String(entity["species"]) == "boiler_crab":
			var index := 0
			for slot: Array in part_slots:
				if float(slot[2]["alpha"]) <= 0.0:
					steam_slot = index
				index += 1
		creatures.append({
			"entity": entity,
			"local_position": local_position,
			"target": _clamp_anchor(entity, _clamp_wander(target)),
			"phase": rng.randf_range(0.0, TAU),
			"heading": float(entity["rotation"]),
			"alert": false,
			"anim_time": 0.0,
			"stare_t": 0.0,
			"stare_committed": false,
			"alert_range": BioForgeCreatureMotion.alert_range(entity),
			"species": String(entity["species"]),
			# Interaction row cached at build (batch 6 shed
			# sweep reads it per creature per step).
			"interaction": BioForgeSpeciesInteractionData.def_of(
				String(entity["species"])),
			"liquid": {},
			"liquid_cell": Vector2i(99999, 99999),
			"wiggle": BioForgeCreatureMotion.wiggle_new(
				String(entity["id"]), String(entity["species"])),
			"steam_slot": steam_slot,
			"rng": rng,
			"body_index": body_index,
			"leg_start": leg_start,
			"feature_start": feature_start,
			"part_slots": part_slots,
		})
	return {"creatures": creatures, "buckets": buckets, "nodes": fauna_nodes}


## The far-country stranger's coat (web weatherWash): instance
## colors wash 45% toward storm-grey, per individual — MultiMesh
## instance color makes the web's material clone unnecessary.
func _dressed_color(entity: Dictionary, color: Color) -> Color:
	if String(entity.get("color_variant", "")) == "weathered":
		return color.lerp(Color(0.553, 0.553, 0.518), 0.45)
	return color


func _empty_multi(mesh_key: String, count: int, glow: bool = false) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	# Glow buckets carry per-instance emissive in custom data;
	# the flag must be set before instance_count allocates.
	multi.use_custom_data = glow
	multi.mesh = _mesh(mesh_key)
	multi.instance_count = count
	return multi


## Static bucket from authored instance dictionaries:
## {origin:Vector3, scale:Vector3, color:Color,
##  rotation:float (yaw) or basis:Basis,
##  glow:{color:Color, intensity:float} (glow buckets only)}
func _bucket_mesh(
	mesh_key: String, items: Array, glow: bool = false
) -> MultiMeshInstance3D:
	var multi := _empty_multi(mesh_key, items.size(), glow)
	for index in range(items.size()):
		var item: Dictionary = items[index]
		var basis := Basis(Vector3.UP, float(item.get("rotation", 0.0)))
		if item.has("basis"):
			basis = item["basis"]
		multi.set_instance_transform(
			index,
			Transform3D(basis.scaled(item["scale"]), item["origin"])
		)
		multi.set_instance_color(index, item["color"])
		if glow:
			var item_glow: Dictionary = item.get("glow", {})
			var emissive: Color = item_glow.get("color", Color.BLACK)
			emissive.a = float(item_glow.get("intensity", 0.0))
			multi.set_instance_custom_data(index, emissive)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = _bucket_material(false, glow)
	return instance


func _multi_mesh(
	mesh_key: String, items: Array, y_offset: float, base_scale: Vector3
) -> MultiMeshInstance3D:
	var authored: Array[Dictionary] = []
	for item: Dictionary in items:
		var local_position: Vector2 = item["local_position"]
		authored.append({
			"origin": Vector3(local_position.x,
				float(item.get("origin_y", y_offset)),
				local_position.y),
			"rotation": float(item["rotation"]),
			"scale": base_scale * float(item["scale"]),
			"color": item["color"],
		})
	return _bucket_mesh(mesh_key, authored)


## Jittered icosahedron, unit diameter, flat normals:
## every face shades as one cut plane, which is the
## whole difference between stone and egg at this size.
func _rock_mesh() -> Mesh:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = []
	for v: Vector3 in [
			Vector3(-1, t, 0), Vector3(1, t, 0),
			Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t),
			Vector3(t, 0, -1), Vector3(t, 0, 1),
			Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		verts.append(v.normalized() * 0.5)
	# Seeded radial jitter, fixed for every rock: the
	# per-part rotation/scale carries the variety.
	var rng := BioForgeWorldGen.WebRng.new(0xCA7E)
	for i in range(verts.size()):
		verts[i] *= 0.88 + rng.next_float() * 0.24
	var faces: Array = [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10],
		[0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2],
		[3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5],
		[2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	for face: Array in faces:
		var a: Vector3 = verts[int(face[0])]
		var b: Vector3 = verts[int(face[1])]
		var c: Vector3 = verts[int(face[2])]
		var normal := (b - a).cross(c - a).normalized()
		if normal.dot(a + b + c) < 0.0:
			normal = -normal
			var swap := b
			b = c
			c = swap
		for v: Vector3 in [a, b, c]:
			positions.append(v)
			normals.append(normal)
	var uvs := PackedVector2Array()
	for i in range(positions.size()):
		uvs.append(Vector2.ZERO)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Shared unit meshes (radius/height 1, centered): instance
## scale carries every dimension, so buckets never allocate
## per-entity geometry.
func _mesh(key: String) -> Mesh:
	if _meshes.has(key):
		return _meshes[key]
	var mesh: Mesh
	match key:
		"sphere":
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 12
			sphere.rings = 6
			mesh = sphere
		"rock":
			# Faceted stone (cave arch, 2026-12-28):
			# web boulders were dodecahedra. A low
			# sphere still shades smooth and reads as
			# an egg in frame, so the rock is a jittered
			# icosahedron with flat face normals.
			mesh = _rock_mesh()
		"cone":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.5
			cone.height = 1.0
			cone.radial_segments = 8
			mesh = cone
		"cylinder":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 1.0
			cylinder.radial_segments = 8
			mesh = cylinder
		"box":
			var box := BoxMesh.new()
			box.size = Vector3.ONE
			mesh = box
		"torus":
			var torus := TorusMesh.new()
			torus.inner_radius = 0.36
			torus.outer_radius = 0.5
			mesh = torus
		"plane":
			# QuadMesh faces +Z in the XY plane, matching the
			# web PlaneGeometry the wing parts were authored on.
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE
			mesh = quad
		"disc":
			# Pond disc (P3): web CircleGeometry radius, 28
			# segments; instance scale carries the diameter.
			var disc := CylinderMesh.new()
			disc.top_radius = 0.5
			disc.bottom_radius = 0.5
			disc.height = 1.0
			disc.radial_segments = 28
			mesh = disc
	_meshes[key] = mesh
	return mesh


## Bucket material: instance colors carry the dress, so vertex
## color must feed albedo. Alpha buckets blend; planes and
## membranes are double-sided like their web materials. Glow
## buckets ride a shader instead: StandardMaterial3D emission
## cannot read per-instance color, so custom data (emissive rgb
## + web intensity) feeds EMISSION directly and the environment
## bloom does the halo. One shader, two render modes.
func _bucket_material(alpha: bool, glow: bool = false) -> Material:
	var key := "bucket"
	if alpha:
		key += "_alpha"
	if glow:
		key += "_glow"
	if _materials.has(key):
		return _materials[key]
	var material: Material
	if glow:
		material = _glow_material(alpha)
	if not glow:
		var standard := StandardMaterial3D.new()
		standard.vertex_color_use_as_albedo = true
		standard.roughness = 0.85
		standard.cull_mode = BaseMaterial3D.CULL_DISABLED
		if alpha:
			standard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material = standard
	_materials[key] = material
	return material


func _glow_material(alpha: bool) -> ShaderMaterial:
	var shader := Shader.new()
	var render_mode := "cull_disabled"
	if alpha:
		render_mode = "cull_disabled, blend_mix, depth_prepass_alpha"
	shader.code = (
		"shader_type spatial;\n"
		+ "render_mode " + render_mode + ";\n"
		+ "uniform float glow_energy = " + str(GLOW_ENERGY) + ";\n"
		+ "varying vec4 glow_data;\n"
		+ "void vertex() { glow_data = INSTANCE_CUSTOM; }\n"
		+ "void fragment() {\n"
		+ "	ALBEDO = COLOR.rgb;\n"
		+ "	ALPHA = COLOR.a;\n"
		+ "	EMISSION = glow_data.rgb * glow_data.a * glow_energy;\n"
		+ "	ROUGHNESS = 0.85;\n"
		+ "}\n"
	)
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _zone_key(coords: Vector2i) -> String:
	return str(coords.x) + "," + str(coords.y)



# ---------------------------------------------------------------------
# Cavern instance (P5 batch 2) — the portal office.
# Web flow (useInstances): mouth -> level 1; descent pushes
# the level exactly as left and generates depth+1; exit
# portal pops the stack (depth > 1) or restores the surface
# at the mouth's clear-ground anchor; vine climbs straight
# out from any depth. Every teleport destination is asked
# against real collision before it is written (placement
# law). Main owns the player write, sky dark, and HUD; this
# view owns the instance state and records.
# ---------------------------------------------------------------------

func in_instance() -> bool:
	return not _instance.is_empty()


func instance_depth() -> int:
	return int(_instance.get("depth", 0))


func instance_kind() -> String:
	return String(_instance.get("kind", ""))


## The standing instance's identity (ruin/cavern id),
## for survey space keys and ruin signal ledgers.
func instance_id() -> String:
	return String(_instance.get("instance_id", ""))


## HUD name of the standing instance: cavern stratum, or
## "Precursor Ruin" — the fate is never named (web law: the
## story is discovered by reading the ruin).
func instance_stratum() -> String:
	if not in_instance():
		return ""
	if instance_kind() == "ruin":
		return "Precursor Ruin"
	return BioForgeCavern.stratum_name(instance_depth())


## The standing Heart's world position (sanctuary), or {}.
func heart_world_position() -> Dictionary:
	if not in_instance():
		return {}
	var record: Dictionary = _instance["record"]
	if not bool(record.get("has_heart", false)):
		return {}
	var local: Vector2 = record["heart_local"]
	return {"position": BioForgeCavern.INSTANCE_OFFSET
		+ Vector3(local.x, 0.0, local.y)}


## Draw calls + citizens of the standing instance (report
## seam): bucket nodes under the instance node, lights apart.
func instance_stats() -> Dictionary:
	if not in_instance():
		return {}
	var record: Dictionary = _instance["record"]
	var node: Node3D = record["node"]
	var buckets := 0
	var lights := 0
	var parts := 0
	for child: Node in node.get_children():
		if child is MultiMeshInstance3D:
			buckets += 1
			parts += (child as MultiMeshInstance3D).multimesh.instance_count
		if child is OmniLight3D:
			lights += 1
	return {
		"buckets": buckets, "lights": lights, "parts": parts,
		"citizens": record["creatures"].size(),
		"plants": record["plants"].size(),
	}


## The nearest doorway within reach, or {}: a cave mouth on
## the surface, a portal inside the instance. Kinds: enter /
## exit / descent / vine. The label is the HUD prompt.
func nearest_doorway(player_pos: Vector3) -> Dictionary:
	if in_instance():
		var record: Dictionary = _instance["record"]
		var local := Vector2(player_pos.x, player_pos.z)
		var best: Dictionary = {}
		var best_dist := INTERACT_RANGE
		for structure: Dictionary in record["data"]["structures"]:
			var type := String(structure["type"])
			if type not in ["cave_exit", "cave_descent",
					"vine_shaft", "ruin_exit"]:
				continue
			var dist := local.distance_to(structure["local_position"])
			if dist > best_dist:
				continue
			best_dist = dist
			match type:
				"cave_exit":
					var label := "E — Climb to the surface"
					if instance_depth() > 1:
						label = "E — Climb up"
					best = {"kind": "exit", "label": label}
				"cave_descent":
					best = {"kind": "descent",
						"label": "E — Descend deeper"}
				"vine_shaft":
					best = {"kind": "vine",
						"label": "E — Climb the vine to daylight"}
				"ruin_exit":
					best = {"kind": "ruin_exit",
						"label": "E — Step back out"}
		return best
	var best_surface: Dictionary = {}
	var best_surface_dist := INTERACT_RANGE
	for record: Dictionary in _zones.values():
		var coords: Vector2i = record["data"]["coords"]
		var center := BioForgeWorldGen.zone_center(coords)
		for structure: Dictionary in record["data"].get("structures", []):
			var type := String(structure["type"])
			if type != "cave_mouth" and type != "ruin_landmark":
				continue
			var pos: Vector2 = structure["local_position"]
			var world := Vector3(center.x + pos.x, 0.0, center.z + pos.y)
			var dist := Vector2(player_pos.x, player_pos.z).distance_to(
				Vector2(world.x, world.z))
			if dist > best_surface_dist:
				continue
			best_surface_dist = dist
			best_surface = {
				"kind": "enter",
				"label": "E — Enter the cavern",
				"mouth": structure,
				"coords": coords,
			}
			if type == "ruin_landmark":
				var tier := String(structure.get("ruin", {})
					.get("tier", ""))
				best_surface["kind"] = "ruin_enter"
				best_surface["label"] = "E — Enter the ruin"
				if tier == "traces":
					best_surface["label"] = "E — Examine the traces"
	return best_surface


## Crafting access (slice 8 batch 2): within 6 m of any
## bio-forge station in the loaded zones (web
## checkCraftAccess, structuresList scan). Instances hold
## no forge — the tether reads surface structures only.
func near_forge(player_pos: Vector3) -> bool:
	if in_instance():
		return false
	for record: Dictionary in _zones.values():
		var coords: Vector2i = record["data"]["coords"]
		var center := BioForgeWorldGen.zone_center(coords)
		for structure: Dictionary in record["data"] \
				.get("structures", []):
			if String(structure["type"]) != "bio_forge_station":
				continue
			var pos: Vector2 = structure["local_position"]
			var dist := Vector2(player_pos.x, player_pos.z) \
				.distance_to(Vector2(
					center.x + pos.x, center.z + pos.y))
			if dist < BioForgeForge.FORGE_RANGE:
				return true
	return false


## The forge prompt target (slice 8 batch 2): a station
## within interact reach offers the workstation on E / USE.
## Main ranks it doorway-first, forge second, glove last —
## a plant never steals a portal, and the forge never
## steals a doorway.
func nearest_forge(player_pos: Vector3) -> Dictionary:
	if in_instance():
		return {}
	var best: Dictionary = {}
	var best_dist := INTERACT_RANGE
	for record: Dictionary in _zones.values():
		var coords: Vector2i = record["data"]["coords"]
		var center := BioForgeWorldGen.zone_center(coords)
		for structure: Dictionary in record["data"] \
				.get("structures", []):
			if String(structure["type"]) != "bio_forge_station":
				continue
			var pos: Vector2 = structure["local_position"]
			var world := Vector3(
				center.x + pos.x, 0.0, center.z + pos.y)
			var dist := Vector2(player_pos.x, player_pos.z) \
				.distance_to(Vector2(world.x, world.z))
			if dist > best_dist:
				continue
			best_dist = dist
			best = {
				"kind": "forge",
				"label": "E — Bio-Forge Workstation",
				"position": world,
			}
	return best


## Nearest harvestable plant to the player (slice 8 batch 1):
## the glove's target on the E / USE seam until tool slots
## land (batch 2). Doorways keep priority in main — a plant
## never steals a portal prompt. Returns {kind:"harvest",
## label, record, plant} or {}.
func nearest_harvestable(player_pos: Vector3) -> Dictionary:
	var records: Array = []
	if in_instance():
		records = [_instance["record"]]
	if not in_instance():
		records = _zones.values()
	var best: Dictionary = {}
	var best_dist := INTERACT_RANGE
	for record: Dictionary in records:
		# Record node position is the origin law for both
		# surface zones (zone center) and instances (offset).
		var center: Vector3 = (record["node"] as Node3D).position
		for plant: Dictionary in record["plants"]:
			var origin: Vector3 = plant["origin"]
			var world := center + origin
			var dist := Vector2(player_pos.x, player_pos.z) \
				.distance_to(Vector2(world.x, world.z))
			if dist > best_dist:
				continue
			best_dist = dist
			var species := String(plant["species"])
			# Hand names (Adam 2026-12-21): grey impression
			# until the scanner names it; main keeps the
			# knowing state below current.
			var shown := BioForgeImmersion.display_name(
				species, knowing_codex, knowing_used,
				scanner_owned)
			var name := String(shown["text"])
			var label := "E — Harvest " + name
			if float(plant.get("harvest_timer", 0.0)) > 0.0:
				label = name + " — regrowing"
			best = {
				"kind": "harvest", "label": label,
				"record": record, "plant": plant,
				"position": world, "distance": dist,
			}
	return best


## Work the glove on one plant (web handleHarvestFlora):
## refusals read as {ok:false, title, body}; success resets
## regrowth and returns the collected ledger for main to
## pouch (overflow drops at the plant). phase is the sky
## phase for window crops.
func harvest_plant(target: Dictionary, phase: float) -> Dictionary:
	var plant: Dictionary = target.get("plant", {})
	if plant.is_empty():
		return {}
	var species := String(plant["species"])
	var name := String(plant["entity"].get("name", species))
	if float(plant.get("harvest_timer", 0.0)) > 0.0:
		return {
			"ok": false, "title": "Botanical Immature",
			"body": "Specimen is still synthesizing nutrients. "
				+ "Give it time or apply Growth Fertilizer.",
		}
	var refusal := BioForgeHarvest.window_refusal(species, phase)
	if not refusal.is_empty():
		return {"ok": false, "title": "Out of Its Hour",
			"body": refusal}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var collected := BioForgeHarvest.yields_for(
		species, bool(plant.get("fertilized_yield", false)), rng)
	plant["harvest_timer"] = BioForgeHarvest.MATURE_SECONDS
	plant["growth_stage"] = 0
	plant["fertilized_yield"] = false
	plant["scale_factor"] = float(plant["base_scale"]) * 0.45
	# The regrowth clock persists from this moment
	# (flora persistence), not from the next unload.
	if target.has("record"):
		park_record_now(target["record"])
	return {
		"ok": true, "title": "Harvest Successful",
		"collected": collected, "species": species,
		"position": target["position"],
	}


func active_records() -> Array:
	if in_instance():
		return [_instance["record"]]
	return _zones.values()


func instance_kind_name() -> String:
	if in_instance():
		return String(_instance["kind"])
	return "surface"


func _fold_plant_state(record: Dictionary) -> void:
	for plant: Dictionary in record["plants"]:
		var entity: Dictionary = plant["entity"]
		entity["growth_stage"] = int(plant["growth_stage"])
		entity["harvest_timer"] = float(plant["harvest_timer"])
		entity["fertilized_yield"] = bool(plant["fertilized_yield"])
		entity["fertilized_growth"] = bool(
			plant.get("fertilized_growth", false))
		entity["fertilizer_timer"] = float(
			plant.get("fertilizer_timer", 0.0))
		entity["is_player_planted"] = bool(
			plant.get("is_player_planted", false))


func rebuild_flora(record: Dictionary) -> void:
	_fold_plant_state(record)
	for node: Node in record.get("flora_nodes", []):
		(record["node"] as Node3D).remove_child(node)
		node.queue_free()
	var coords := Vector2i.ZERO
	if not in_instance():
		coords = record["data"]["coords"]
	var built := _build_flora(
		record["node"], record["data"], coords)
	record["plants"] = built["plants"]
	record["flora_buckets"] = built["buckets"]
	record["flora_nodes"] = built["nodes"]
	for plant: Dictionary in record["plants"]:
		_place_plant(record, plant)


## Rebuild one surface record's structure buckets + solids
## after a player-grown change (batch 5): the whole zone
## set re-buckets — simple, correct, and rare (a placement,
## not a frame). Instance scenery never routes here;
## building is surface-only.
func rebuild_structures(record: Dictionary) -> void:
	for node: Node in record.get("structure_nodes", []):
		(record["node"] as Node3D).remove_child(node)
		node.queue_free()
	var body: Variant = record.get("structure_body")
	if body is Node:
		(record["node"] as Node3D).remove_child(body)
		(body as Node).queue_free()
	var built := _build_structures(record["node"], record["data"])
	record["structure_buckets"] = built["buckets"]
	record["structure_dynamic"] = built["dynamic"]
	record["door_solids"] = built["door_solids"]
	record["structure_nodes"] = built["nodes"]
	record["structure_body"] = built["body"]
	# Floors terrace the terrain: a placed/dissolved
	# floor re-flattens (or releases) its pad in the
	# same rebuild. Mesh + collision swap only; the
	# pattern material and its atlas stay standing.
	if record.has("ground_mesh_node"):
		var data: Dictionary = record["data"]
		var coords: Vector2i = data["coords"]
		var pads := _floor_pads(data)
		var stamps := _cave_stamps(coords, data)
		(record["ground_mesh_node"] as MeshInstance3D).mesh = \
			BioForgeTerrain.ground_mesh(
				world_seed, coords, data["tint"],
				float(data["tint_strength"]), pads, stamps)
		(record["ground_collision_node"]
				as CollisionShape3D).shape = \
			BioForgeTerrain.ground_shape(
				world_seed, coords, pads, stamps)


## A one-shot structure is taken (ruin heart/cache):
## erase it from the record and rebuild the buckets.
## Ruin records rebuild with their scenery entry, or
## the shell would vanish with the prize; feature
## lights stay (a taken heart's glow lingering until
## re-entry is the honest, cheap remainder).
func consume_structure(record: Dictionary,
		structure: Dictionary) -> void:
	var structures: Array = record["data"].get(
		"structures", [])
	for i in range(structures.size() - 1, -1, -1):
		if String(structures[i]["id"]) \
				== String(structure["id"]):
			structures.remove_at(i)
	record["data"]["structures"] = structures
	if not record.has("ruin"):
		rebuild_structures(record)
		return
	for node: Node in record.get("structure_nodes", []):
		(record["node"] as Node3D).remove_child(node)
		node.queue_free()
	var ruin: Dictionary = record["ruin"]
	var entries: Array = [{
		"parts": BioForgeRuinInterior.scenery_parts(ruin),
		"origin": Vector3.ZERO, "life": Basis.IDENTITY,
		"structure": {"id": "ruin_scenery_"
			+ String(ruin["zone_id"])},
	}]
	for kept: Dictionary in structures:
		var pos: Vector2 = kept["local_position"]
		entries.append({
			"parts": BioForgeStructures.parts_for(kept),
			"origin": Vector3(pos.x, 0.0, pos.y),
			"life": Basis(Vector3.UP,
				float(kept["rotation"])),
			"structure": kept,
		})
	var built := _build_part_entries(record["node"], entries)
	record["structure_buckets"] = built["buckets"]
	record["structure_dynamic"] = built["dynamic"]
	record["structure_nodes"] = built["nodes"]


## Park one live record now (a placement or transfer just
## changed its player building): snapshot + save, so a
## quit never eats a grown base.
func park_record_now(record: Dictionary) -> void:
	if in_instance():
		return
	_park_record(record, _now_ms())
	_parked.save()


## A dealt structure the solvent took: remember its id so
## the deal does not resurrect it on return.
func mark_structure_removed(
	record: Dictionary, structure: Dictionary
) -> void:
	var removed: Array = record.get("removed_structures", [])
	if String(structure["id"]) not in removed:
		removed.append(String(structure["id"]))
	record["removed_structures"] = removed


## Movable-vault cancel into an unloaded origin zone.
func append_parked_player_structure(
	coords: Vector2i, structure: Dictionary
) -> void:
	_parked.append_player_structure(coords, structure)


## One structure type across every visited country
## (BioTunnel's one living pair): loaded records live,
## parked zones from the store, never double-counted.
func count_structures_everywhere(type: String) -> int:
	var total := 0
	var loaded_keys := {}
	for record: Dictionary in _zones.values():
		var coords: Vector2i = record["data"]["coords"]
		loaded_keys[_zone_key(coords)] = true
		for structure: Dictionary in record["data"] \
				.get("structures", []):
			if String(structure["type"]) == type:
				total += 1
	total += _parked.count_parked_structures(type, loaded_keys)
	return total


## Every BioTunnel mouth in the known world (web
## findTunnelMouths): loaded zones live, parked zones
## through snapshots, never double-counted.
func tunnel_mouths() -> Array:
	var loaded: Array = []
	var loaded_keys := {}
	for record: Dictionary in _zones.values():
		var coords: Vector2i = record["data"]["coords"]
		loaded_keys[_zone_key(coords)] = true
		loaded.append({
			"coords": coords,
			"structures": record["data"].get("structures", []),
		})
	var parked := _parked.parked_structures(
		BioForgeTunnel.MOUTH_TYPE, loaded_keys)
	return BioForgeTunnel.find_mouths(loaded, parked)


## Step through a BioTunnel mouth (parity fidelity):
## pairing derived at the moment of travel. Dormant
## mouth refuses with the teaching; whole pair delivers
## to clear ground beside the far mouth, seated on the
## landform, facing away from the throat. The far zone
## loads first so its structures can vouch for the
## landing (placement law). Returns {ok, spawn, yaw,
## coords, title, body}; main writes the teleport.
func travel_through_tunnel(
	structure: Dictionary, from_coords: Vector2i
) -> Dictionary:
	var mouths := tunnel_mouths()
	var pair := BioForgeTunnel.pair_for(
		mouths, String(structure.get("id", "")))
	if pair.is_empty():
		return {
			"ok": false, "title": "The Tunnel Sleeps",
			"body": "One mouth alone is a throat to nowhere. "
				+ "Grow the pair and set the other end down "
				+ "where the tunnel should lead — then step "
				+ "through.",
		}
	var dest_coords: Vector2i = pair["coords"]
	ensure_zones_around(dest_coords)
	var dest_center := BioForgeWorldGen.zone_center(dest_coords)
	var mouth_local: Vector2 = pair["local_position"]
	var structures: Array = []
	var dest_record: Dictionary = _zones.get(
		_zone_key(dest_coords), {})
	if not dest_record.is_empty():
		structures = dest_record["data"].get("structures", [])
	# Land beside the far mouth, not inside it: clear
	# ground asked against the destination's own pieces.
	var mouth_ground := _ground_local(dest_coords, mouth_local)
	var clear := BioForgeStructures.find_clear_ground(
		mouth_local, structures,
		BioForgeStructures.story_index_for_height(mouth_ground),
		1.6, 20.0, false, mouth_ground)
	if clear.x > 9000.0:
		clear = mouth_local + Vector2(0.0, 2.2)
	var facing := clear - mouth_local
	var yaw := 0.0
	if facing.length() > 0.001:
		yaw = _player_yaw(facing.normalized())
	return {
		"ok": true, "surface": true,
		"spawn": seated_world_position(Vector2(
			dest_center.x + clear.x,
			dest_center.z + clear.y)),
		"yaw": yaw, "coords": dest_coords,
		"title": "Through the BioTunnel",
		"body": "The membrane takes you, the throat "
			+ "contracts once, and the far mouth lets you "
			+ "out into different country. One organism, "
			+ "two mouths — the road is alive.",
	}


## Placement ghost (batch 5): the blueprint's own parts,
## translucent green where the law allows, red where it
## refuses — same verdict as the click, so the ghost
## never promises a refused spot.
func set_ghost(
	type: String, world_position: Vector3,
	rotation_y: float, valid: bool,
	extra_rings: Array = []
) -> void:
	if _ghost_node == null:
		return
	var key := type + "|" + str(valid) + "|" \
		+ str(extra_rings.size())
	for ring: Vector2 in extra_rings:
		key += "|" + str(snappedf(ring.x, 0.1)) \
			+ "," + str(snappedf(ring.y, 0.1))
	if not extra_rings.is_empty():
		key += "@" + str(snappedf(world_position.x, 0.1)) \
			+ "," + str(snappedf(world_position.z, 0.1))
	if key != _ghost_key:
		_ghost_key = key
		for child: Node in _ghost_node.get_children():
			_ghost_node.remove_child(child)
			child.queue_free()
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_color = Color(0.35, 1.0, 0.45, 0.38)
		if not valid:
			material.albedo_color = Color(1.0, 0.3, 0.25, 0.38)
		var sample := {
			"id": "ghost", "type": type,
			"storage": {"tier": 1, "items": {}},
			"vat": {"tier": 1}, "banner": {},
			"planter": {"species": ""},
			"wall": {"mounted": []},
			"mound": {"stock": 0},
			"pen": {"trough": 0, "cycles": {}},
		}
		for part: Dictionary in BioForgeStructures.parts_for(
				sample):
			if String(part["flag"]) in ["iris_l", "iris_r"]:
				continue
			var instance := MeshInstance3D.new()
			instance.mesh = _mesh(String(part["shape"]))
			instance.material_override = material
			instance.transform = BioForgeBodyBuilder \
				.part_transform(part, Vector3.ZERO,
					Basis.IDENTITY, 0.0)
			_ghost_node.add_child(instance)
		# The merged outline (pen teaching): rings of
		# the pens this placement would join, drawn at
		# their own centres so the yard reads as one
		# place before the pen exists.
		for ring: Vector2 in extra_rings:
			var ring_part := BioForgeStructures.part(
				"torus",
				Vector3(11.98, 11.98, 0.18),
				Vector3(ring.x - world_position.x, 0.12,
					ring.y - world_position.z),
				"65a30d", Basis(Vector3.RIGHT, PI / 2.0))
			var ring_instance := MeshInstance3D.new()
			ring_instance.mesh = _mesh("torus")
			ring_instance.material_override = material
			ring_instance.transform = BioForgeBodyBuilder \
				.part_transform(ring_part, Vector3.ZERO,
					Basis.IDENTITY, 0.0)
			_ghost_node.add_child(ring_instance)
	_ghost_node.global_position = world_position
	_ghost_node.rotation = Vector3(0, rotation_y, 0)
	_ghost_node.visible = true


func clear_ghost() -> void:
	if _ghost_node != null:
		_ghost_node.visible = false



## Step through a cave mouth (web handleEnterCave): generate
## level 1 from the instanceId alone, build the record, land
## at the entrance facing into the cave.
func enter_cave(doorway: Dictionary) -> Dictionary:
	if in_instance():
		return {"ok": false}
	var mouth: Dictionary = doorway["mouth"]
	var coords: Vector2i = doorway["coords"]
	var link: Dictionary = mouth.get("cave", {})
	if link.is_empty():
		return {
			"ok": false, "title": "Sealed Shut",
			"body": "This mouth leads nowhere — its cavern was never linked.",
		}
	var instance_id := String(link["instance_id"])
	var hops := BioForgeWorldGen.zone_hops(coords)
	var family := BioForgeWorldGen.family_at(world_seed, coords)
	var cavern := BioForgeCavern.generate_level(instance_id, 1, hops, family)
	if not bool(cavern["validation"]["pass"]):
		return {
			"ok": false, "title": "Unstable Cavern",
			"body": "The way down collapses before it forms. (This cave failed its validation — a bug, not a feature.)",
		}
	var record := _build_cavern_record(cavern, 1)
	_instance = {
		"kind": "cavern",
		"record": record,
		"stack": [],
		"mouth_id": String(mouth["id"]),
		"mouth_coords": coords,
		"instance_id": instance_id,
		"family": family,
		"hops": hops,
		"depth": 1,
	}
	var body := "You descend into the dark. The fungus and crystals down here are alive — harvest them like any plant and they will regrow. The glowing ring is the way home."
	if (cavern["descent"] as Vector2i).x >= 0:
		body = "You descend into the dark. The fungus and crystals down here are alive — harvest them like any plant and they will regrow. The glowing ring is the way home — and this cave goes deeper: a violet shaft waits in the deep dark."
	return _entry_result(cavern, 1, "Biolume Caverns", body)


## Down a shaft (web handleDescendCave): the level as left
## pushes onto the stack; depth+1 generates from the same
## instanceId; land at its entrance.
func descend_cave() -> Dictionary:
	if not in_instance() or instance_kind() != "cavern":
		return {"ok": false}
	var depth := instance_depth() + 1
	var cavern := BioForgeCavern.generate_level(
		String(_instance["instance_id"]), depth,
		int(_instance["hops"]), String(_instance["family"]))
	if not bool(cavern["validation"]["pass"]):
		return {
			"ok": false, "title": "Unstable Cavern",
			"body": "The shaft crumbles before it deepens. (This level failed its validation — a bug, not a feature.)",
		}
	_capture_instance_plantings()
	var record: Dictionary = _instance["record"]
	var shaft := Vector2.ZERO
	for structure: Dictionary in record["data"]["structures"]:
		if String(structure["type"]) == "cave_descent":
			shaft = structure["local_position"]
	_set_record_active(record, false)
	var stack: Array = _instance["stack"]
	stack.append({"record": record, "shaft": shaft})
	_instance["stack"] = stack
	_instance["record"] = _build_cavern_record(cavern, depth)
	_instance["depth"] = depth
	var body := "Depth " + str(depth) + " of the Biolume Caverns — the deepest dark. Darker, richer, and from here the only way is back up."
	if (cavern["descent"] as Vector2i).x >= 0:
		body = "Depth " + str(depth) + " of the Biolume Caverns. Darker, richer — and the cave goes deeper still."
	return _entry_result(
		cavern, depth, BioForgeCavern.stratum_name(depth), body)


## The exit portal (web handleExitCave): below level 1 it
## climbs one level (stack pop, exact restore, land at the
## shaft); at level 1 it restores the surface.
func exit_cave() -> Dictionary:
	if not in_instance() or instance_kind() != "cavern":
		return {"ok": false}
	_capture_instance_plantings()
	_parked.save()
	if instance_depth() > 1:
		var stack: Array = _instance["stack"]
		if not stack.is_empty():
			var frame: Dictionary = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			_instance["stack"] = stack
			var leaving: Dictionary = _instance["record"]
			_free_record(leaving)
			var record: Dictionary = frame["record"]
			_instance["record"] = record
			_instance["depth"] = instance_depth() - 1
			_set_record_active(record, true)
			var cavern: Dictionary = record["cavern"]
			var shaft: Vector2 = frame["shaft"]
			var clear := BioForgeCavern.find_clear_local(cavern, shaft)
			if clear.x > 9000.0:
				clear = shaft
			return {
				"ok": true, "surface": false,
				"depth": instance_depth(),
				"tint": cavern["biome_tint"],
				"spawn": BioForgeCavern.INSTANCE_OFFSET
					+ Vector3(clear.x, 0.0, clear.y),
				"yaw": _player_yaw(cavern["entry_facing"]),
				"title": BioForgeCavern.stratum_name(instance_depth()),
				"body": "You climb back up the shaft.",
			}
	return _exit_to_surface(
		"Surface", "You climb back into the open air.")


## The vine climb (web handleVineClimb): any depth, straight
## to the surface in one motion.
func vine_climb() -> Dictionary:
	if not in_instance() or instance_kind() != "cavern":
		return {"ok": false}
	_capture_instance_plantings()
	_parked.save()
	return _exit_to_surface("Daylight",
		"Hand over hand up the living vine — the whole cave falls away below you, and then there is sky.")


## Player yaw for a facing vector: camera forward is -Z, so
## yaw = atan2(-dx, -dz) (creature heading is the +Z form).
func _player_yaw(facing: Vector2) -> float:
	return atan2(-facing.x, -facing.y)


func _entry_result(
	cavern: Dictionary, depth: int, title: String, body: String
) -> Dictionary:
	var entrance: Vector2i = cavern["entrance"]
	var local := BioForgeCavern.cell_to_local(
		entrance.x, entrance.y,
		int(cavern["width"]), int(cavern["height"]))
	var clear := BioForgeCavern.find_clear_local(cavern, local)
	if clear.x > 9000.0:
		clear = local
	return {
		"ok": true, "surface": false, "depth": depth,
		"tint": cavern["biome_tint"],
		"spawn": BioForgeCavern.INSTANCE_OFFSET
			+ Vector3(clear.x, 0.0, clear.y),
		"yaw": _player_yaw(cavern["entry_facing"]),
		"title": title, "body": body,
	}


## The final leg home (web exitToSurface): land at the
## mouth's stored exit anchor, asked against the restored
## surface's real collision before it is written.
func _exit_to_surface(title: String, body: String) -> Dictionary:
	var coords: Vector2i = _instance["mouth_coords"]
	var mouth_id := String(_instance["mouth_id"])
	var link_key := "cave"
	if instance_kind() == "ruin":
		link_key = "ruin"
	var record: Dictionary = _instance["record"]
	_free_record(record)
	for frame: Dictionary in _instance["stack"]:
		_free_record(frame["record"])
	_instance = {}
	var center := BioForgeWorldGen.zone_center(coords)
	var mouth: Dictionary = {}
	var structures: Array = []
	var zone_record: Dictionary = _zones.get(_zone_key(coords), {})
	if not zone_record.is_empty():
		structures = zone_record["data"].get("structures", [])
		for structure: Dictionary in structures:
			if String(structure["id"]) == mouth_id:
				mouth = structure
	var exit_local := Vector2.ZERO
	var mouth_local := Vector2.ZERO
	if not mouth.is_empty():
		mouth_local = mouth["local_position"]
		exit_local = mouth[link_key]["exit"]
	var exit_ground := _ground_local(coords, exit_local)
	var clear := BioForgeStructures.find_clear_ground(
		exit_local, structures,
		BioForgeStructures.story_index_for_height(exit_ground),
		1.0, 20.0, false, exit_ground)
	if clear.x > 9000.0:
		clear = exit_local
	var facing := clear - mouth_local
	var yaw := 0.0
	if facing.length() > 0.001:
		yaw = _player_yaw(facing.normalized())
	return {
		"ok": true, "surface": true, "depth": 0,
		"spawn": Vector3(center.x + clear.x,
			_ground_local_stamped(coords, clear) + 0.05,
			center.z + clear.y),
		"yaw": yaw, "title": title, "body": body,
	}


func _capture_instance_plantings() -> void:
	var record: Dictionary = _instance["record"]
	_fold_plant_state(record)
	_parked.capture_plantings(
		String(_instance["instance_id"]), instance_depth(),
		record["data"]["flora"])


func _set_record_active(record: Dictionary, active: bool) -> void:
	var node: Node3D = record["node"]
	node.visible = active
	for body: StaticBody3D in record.get("bodies", []):
		body.collision_layer = 1 if active else 0
		body.collision_mask = 1 if active else 0


func _free_record(record: Dictionary) -> void:
	var node: Node3D = record["node"]
	node.queue_free()


## Build one cavern level as a record in the zone shape:
## shell scenery + doorways through the part buckets, flora
## and citizens through the life buckets, wall/floor/ceiling
## solids, the Heart's own light. Portal and fungus light
## rides the pool (world/light_pool.gd).
func _build_cavern_record(cavern: Dictionary, depth: int) -> Dictionary:
	var flora := BioForgeCavern.deal_flora(cavern, depth)
	# The player's garden comes back (web plantedBack): merged
	# behind the dealt flora, dealt ids win duplicates.
	var dealt_ids := {}
	for entity: Dictionary in flora:
		dealt_ids[String(entity["id"])] = true
	for planted: Dictionary in _parked.plantings_for(
			String(cavern["instance_id"]), depth):
		if not dealt_ids.has(String(planted["id"])):
			flora.append(planted)
	var data := {
		"coords": Vector2i.ZERO,
		"instance": true,
		"structures": BioForgeCavern.deal_doorways(cavern, depth),
		"flora": flora,
		"fauna": BioForgeCavern.deal_citizens(cavern, depth),
	}
	var node := Node3D.new()
	node.name = "Cavern_" + String(cavern["zone_id"]).replace(":", "_") \
		.replace(",", "_").replace("@", "_").replace("#", "_")
	node.position = BioForgeCavern.INSTANCE_OFFSET
	add_child(node)
	var bodies := _build_cavern_shell(node, cavern)
	var entries: Array = [{
		"parts": BioForgeCavern.scenery_parts(cavern),
		"origin": Vector3.ZERO, "life": Basis.IDENTITY,
		# The heart pulse pass reads structure id for phase.
		"structure": {"id": "cavern_heart_" + String(cavern["zone_id"])},
	}]
	for structure: Dictionary in data["structures"]:
		var pos: Vector2 = structure["local_position"]
		entries.append({
			"parts": BioForgeStructures.parts_for(structure),
			"origin": Vector3(pos.x, 0.0, pos.y),
			"life": Basis(Vector3.UP, float(structure["rotation"])),
			"structure": structure,
		})
	var structures_built := _build_part_entries(node, entries)
	_build_cavern_heart_light(node, cavern)
	var flora_built := _build_flora(node, data, Vector2i.ZERO)
	var built := _build_fauna(node, data, Vector2i.ZERO)
	var heart: Vector2i = cavern["heart"]
	var record := {
		"social_ctx": BioForgeSocialMotion.zone_context(data),
		"data": data,
		"node": node,
		"bodies": bodies,
		"cavern": cavern,
		"has_heart": heart.x >= 0,
		"heart_local": BioForgeCavern.cell_to_local(
			maxi(heart.x, 0), maxi(heart.y, 0),
			int(cavern["width"]), int(cavern["height"])),
		"creatures": built["creatures"],
		"buckets": built["buckets"],
		"fauna_nodes": built["nodes"],
		"plants": flora_built["plants"],
		"flora_buckets": flora_built["buckets"],
		"flora_nodes": flora_built["nodes"],
		"structure_buckets": structures_built["buckets"],
		"structure_dynamic": structures_built["dynamic"],
		"door_solids": [],
		"structure_nodes": structures_built["nodes"],
		"structure_body": null,
		"removed_structures": [],
		"census": {},
		"prey_rose_at_ms": 0,
		"removed": [],
		"settled": [],
	}
	for creature: Dictionary in record["creatures"]:
		_place_creature(record, creature, false)
	for plant: Dictionary in record["plants"]:
		_place_plant(record, plant)
	return record


## Floor/ceiling planes + solids (web buildCavern): floor
## 0x232030, ceiling 0x14111d at 4.6 m, wall boxes only
## where rock touches floor — deep solid is never seen and
## never collided with. Player capsule meets real boxes;
## sliding is the physics engine's, as web's resolver slid.
func _build_cavern_shell(node: Node3D, cavern: Dictionary) -> Array:
	var size := float(cavern["width"]) * BioForgeCavern.CELL_METERS
	var floor_mesh := MeshInstance3D.new()
	var floor_quad := PlaneMesh.new()
	floor_quad.size = Vector2(size + 8.0, size + 8.0)
	floor_mesh.mesh = floor_quad
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color.html("232030")
	floor_mat.roughness = 1.0
	floor_mesh.material_override = floor_mat
	node.add_child(floor_mesh)
	var ceiling_mesh := MeshInstance3D.new()
	var ceiling_quad := PlaneMesh.new()
	ceiling_quad.size = Vector2(size + 8.0, size + 8.0)
	ceiling_mesh.mesh = ceiling_quad
	var ceiling_mat := StandardMaterial3D.new()
	ceiling_mat.albedo_color = Color.html("14111d")
	ceiling_mat.roughness = 1.0
	ceiling_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ceiling_mesh.material_override = ceiling_mat
	ceiling_mesh.position.y = BioForgeCavern.CEILING_HEIGHT
	node.add_child(ceiling_mesh)

	var body := StaticBody3D.new()
	body.name = "CavernBody"
	node.add_child(body)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(size + 8.0, 1.0, size + 8.0)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.5
	body.add_child(floor_shape)
	var ceiling_shape := CollisionShape3D.new()
	var ceiling_box := BoxShape3D.new()
	ceiling_box.size = Vector3(size + 8.0, 1.0, size + 8.0)
	ceiling_shape.shape = ceiling_box
	ceiling_shape.position.y = BioForgeCavern.CEILING_HEIGHT + 0.5
	body.add_child(ceiling_shape)
	var grid: Array = cavern["grid"]
	var w := int(cavern["width"])
	var h := int(cavern["height"])
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(2.04, BioForgeCavern.CEILING_HEIGHT, 2.04)
	for cy in range(h):
		for cx in range(w):
			if grid[cy][cx] != 1:
				continue
			var touches := false
			if cx > 0 and grid[cy][cx - 1] == 0:
				touches = true
			if cx < w - 1 and grid[cy][cx + 1] == 0:
				touches = true
			if cy > 0 and grid[cy - 1][cx] == 0:
				touches = true
			if cy < h - 1 and grid[cy + 1][cx] == 0:
				touches = true
			if not touches:
				continue
			var local := BioForgeCavern.cell_to_local(cx, cy, w, h)
			var collision := CollisionShape3D.new()
			collision.shape = wall_shape
			collision.position = Vector3(
				local.x, BioForgeCavern.CEILING_HEIGHT / 2.0, local.y)
			body.add_child(collision)
	return [body]


## The cavern Heart's own light (web buildCavern:
## a dedicated PointLight 9 / 11 at the heart, not a
## pooled source — the sanctuary's lamp stands apart
## from the fungus economy). Portal lights retired
## 2026-12-22: cave_exit/descent/vine_shaft are
## pooled structure sources now (world/light_pool.gd),
## as the web always had them. Energy DRAFT re-base.
func _build_cavern_heart_light(
	node: Node3D, cavern: Dictionary
) -> void:
	var heart: Vector2i = cavern["heart"]
	if heart.x < 0:
		return
	var local := BioForgeCavern.cell_to_local(
		heart.x, heart.y, int(cavern["width"]),
		int(cavern["height"]))
	var heart_light := OmniLight3D.new()
	heart_light.light_color = Color.html("ec4899")
	heart_light.omni_range = 11.0
	heart_light.light_energy = 2.2
	heart_light.position = Vector3(local.x, 1.4, local.y)
	node.add_child(heart_light)


# ---------------------------------------------------------------------
# Ruin interior (P5 batch 3) — second tenant of the instance
# office. Web flow (useInstances handleEnterRuin/ExitRuin):
# landmark -> generated interior from the instanceId alone;
# traces refuse with their remnant line; exit restores the
# surface at the landmark's clear-ground anchor. Nothing of
# the instance persists — re-entry regenerates pristine.
# ---------------------------------------------------------------------

## Step through a ruin gate (web handleEnterRuin): generate
## from the link record alone, build the record, land at the
## entrance cell facing into the ruin.
func enter_ruin(doorway: Dictionary) -> Dictionary:
	if in_instance():
		return {"ok": false}
	var landmark: Dictionary = doorway["mouth"]
	var coords: Vector2i = doorway["coords"]
	var link: Dictionary = landmark.get("ruin", {})
	if link.is_empty():
		return {
			"ok": false, "title": "Sealed Shut",
			"body": "This ruin leads nowhere — its interior was never linked.",
		}
	if String(link["tier"]) == "traces":
		return {
			"ok": false, "title": "A Scattered Remnant",
			"body": "Broken shards of something far older, half-swallowed by the soil. Whatever stood here, only its teeth remain.",
		}
	var ruin := BioForgeRuinInterior.generate_game(link)
	if ruin.is_empty():
		return {
			"ok": false, "title": "Unstable Ruin",
			"body": "The way in collapses before it forms. (This ruin failed its validation — a bug, not a feature.)",
		}
	var record := _build_ruin_record(ruin)
	_instance = {
		"kind": "ruin",
		"record": record,
		"stack": [],
		"mouth_id": String(landmark["id"]),
		"mouth_coords": coords,
		"instance_id": String(link["instance_id"]),
		"family": "",
		"hops": BioForgeWorldGen.zone_hops(coords),
		"depth": 0,
		"tier": String(link["tier"]),
	}
	var entrance: Vector2i = ruin["entrance"]
	var local := BioForgeRuinInterior.cell_to_local(
		entrance.x, entrance.y,
		int(ruin["width"]), int(ruin["height"]))
	var clear := BioForgeRuinInterior.find_clear_local(ruin, local)
	if clear.x > 9000.0:
		clear = local
	return {
		"ok": true, "surface": false, "depth": 0,
		"spawn": BioForgeRuinInterior.INSTANCE_OFFSET
			+ Vector3(clear.x, 0.0, clear.y),
		"yaw": _player_yaw(ruin["entry_facing"]),
		"title": "Precursor Ruin",
		"body": "You step through the gate into the precursor ruin. What the centuries left is yours to read — and the deepest room keeps the heart of the place.",
	}


## Step back out (web handleExitRuin): restore the surface
## at the landmark's stored exit anchor, asked against real
## collision before it is written — the stuck-in-ruin law.
func exit_ruin() -> Dictionary:
	if not in_instance() or instance_kind() != "ruin":
		return {"ok": false}
	return _exit_to_surface("Surface",
		"You step back out into the open air, the ruin's silence behind you.")


## Build the ruin as a record in the zone shape: scenery +
## feature structures through the part buckets, wall/rubble
## solids. Feature light rides the pool. No flora, no
## fauna — web ruins
## hold no citizens; overgrowth is scenery. has_heart false:
## the artifact heart is a prize, not a sanctuary.
func _build_ruin_record(ruin: Dictionary) -> Dictionary:
	var structures := BioForgeRuinInterior.deal_structures(ruin)
	var data := {
		"coords": Vector2i.ZERO,
		"instance": true,
		"structures": structures,
		"flora": [],
		"fauna": [],
	}
	var node := Node3D.new()
	node.name = "Ruin_" + String(ruin["zone_id"]).replace(":", "_") \
		.replace(",", "_").replace("#", "_")
	node.position = BioForgeRuinInterior.INSTANCE_OFFSET
	add_child(node)
	var bodies := _build_ruin_shell(node, ruin, structures)
	var entries: Array = [{
		"parts": BioForgeRuinInterior.scenery_parts(ruin),
		"origin": Vector3.ZERO, "life": Basis.IDENTITY,
		"structure": {"id": "ruin_scenery_" + String(ruin["zone_id"])},
	}]
	for structure: Dictionary in structures:
		var pos: Vector2 = structure["local_position"]
		entries.append({
			"parts": BioForgeStructures.parts_for(structure),
			"origin": Vector3(pos.x, 0.0, pos.y),
			"life": Basis(Vector3.UP, float(structure["rotation"])),
			"structure": structure,
		})
	var structures_built := _build_part_entries(node, entries)
	return {
		"social_ctx": BioForgeSocialMotion.zone_context(data),
		"data": data,
		"node": node,
		"bodies": bodies,
		"ruin": ruin,
		"has_heart": false,
		"heart_local": Vector2.ZERO,
		"creatures": [],
		"buckets": {},
		"fauna_nodes": [],
		"plants": [],
		"flora_buckets": {},
		"flora_nodes": [],
		"structure_buckets": structures_built["buckets"],
		"structure_dynamic": structures_built["dynamic"],
		"door_solids": [],
		"structure_nodes": structures_built["nodes"],
		"structure_body": null,
		"removed_structures": [],
		"census": {},
		"prey_rose_at_ms": 0,
		"removed": [],
		"settled": [],
	}


## Floor slab + solids: one dark ground plane under the
## per-cell floor tiles (gaps read as shadow, web floor is
## per-cell planes), wall boxes where wall touches open
## floor, rubble boxes on collapsed cells, feature discs
## from the web collision table. No ceiling — roofs fell in.
func _build_ruin_shell(
	node: Node3D, ruin: Dictionary, structures: Array
) -> Array:
	var size := float(ruin["width"]) \
		* BioForgeRuinInterior.CELL_METERS
	var floor_mesh := MeshInstance3D.new()
	var floor_quad := PlaneMesh.new()
	floor_quad.size = Vector2(size + 8.0, size + 8.0)
	floor_mesh.mesh = floor_quad
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color.html("1c1917")
	floor_mat.roughness = 1.0
	floor_mesh.material_override = floor_mat
	floor_mesh.position.y = -0.02
	node.add_child(floor_mesh)

	var body := StaticBody3D.new()
	body.name = "RuinBody"
	node.add_child(body)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(size + 8.0, 1.0, size + 8.0)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.5
	body.add_child(floor_shape)
	var grid: Array = ruin["grid"]
	var w := int(ruin["width"])
	var h := int(ruin["height"])
	var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(
		2.04, BioForgeRuinInterior.WALL_HEIGHT, 2.04)
	var rubble_shape := BoxShape3D.new()
	rubble_shape.size = Vector3(2.04, 1.4, 2.04)
	for cy in range(h):
		for cx in range(w):
			var ch: int = grid[cy][cx]
			var shape: BoxShape3D = null
			var shape_y := 0.0
			if ch == 35 and _ruin_wall_touches_open(grid, w, h, cx, cy):
				shape = wall_shape
				shape_y = BioForgeRuinInterior.WALL_HEIGHT / 2.0
			if ch == 120:
				shape = rubble_shape
				shape_y = 0.7
			if shape == null:
				continue
			var local := BioForgeRuinInterior.cell_to_local(
				cx, cy, w, h)
			var collision := CollisionShape3D.new()
			collision.shape = shape
			collision.position = Vector3(local.x, shape_y, local.y)
			body.add_child(collision)
	# Feature discs (web collision table): cache/heart/glyph/
	# scar 0.5, portal ring 1.3, ruin_exit never blocks.
	for structure: Dictionary in structures:
		var radius := BioForgeStructures.obstacle_radius(structure)
		if radius < 0.0:
			continue
		var pos: Vector2 = structure["local_position"]
		var collision := CollisionShape3D.new()
		var disc := CylinderShape3D.new()
		disc.radius = maxf(radius, 0.05)
		disc.height = 3.2
		collision.shape = disc
		collision.position = Vector3(pos.x, 1.6, pos.y)
		body.add_child(collision)
	return [body]


func _ruin_wall_touches_open(
	grid: Array, w: int, h: int, cx: int, cy: int
) -> bool:
	if cx > 0 and grid[cy][cx - 1] != 35 and grid[cy][cx - 1] != 120:
		return true
	if cx < w - 1 and grid[cy][cx + 1] != 35 \
			and grid[cy][cx + 1] != 120:
		return true
	if cy > 0 and grid[cy - 1][cx] != 35 and grid[cy - 1][cx] != 120:
		return true
	if cy < h - 1 and grid[cy + 1][cx] != 35 \
			and grid[cy + 1][cx] != 120:
		return true
	return false


## Ruin feature lights retired 2026-12-22: exit,
## cache, artifact heart, portal ring, scar, and
## glyphs are pooled structure sources now
## (world/light_pool.gd), as the web always had them.


## --- Shared co-op remote appliers (parity landing 6).
## Each mirrors the local mutation it answers: find by
## id in the loaded record, mutate, rebuild, park.
## Unloaded zones write through the parked store, so
## the fact is waiting when the zone deals.

func apply_remote_structure(coords: Vector2i,
		wire: Dictionary) -> bool:
	var structure := BioForgeParkedSnapshots \
		.unwire_structure(wire)
	if structure.is_empty():
		return false
	var record: Dictionary = _zones.get(
		_zone_key(coords), {})
	if record.is_empty():
		append_parked_player_structure(coords, structure)
		return true
	var structures: Array = record["data"]["structures"]
	for i: int in structures.size():
		if String(structures[i].get("id", "")) == String(
				structure["id"]):
			structures[i] = structure
			rebuild_structures(record)
			park_record_now(record)
			return true
	structures.append(structure)
	rebuild_structures(record)
	park_record_now(record)
	return true


func apply_remote_structure_removed(coords: Vector2i,
		structure_id: String,
		player_placed: bool) -> bool:
	var record: Dictionary = _zones.get(
		_zone_key(coords), {})
	if record.is_empty():
		_parked.remove_parked_structure(
			coords, structure_id, player_placed)
		return true
	var structures: Array = record["data"]["structures"]
	for i: int in structures.size():
		if String(structures[i].get("id", "")) \
				== structure_id:
			var gone: Dictionary = structures[i]
			structures.remove_at(i)
			if not player_placed:
				mark_structure_removed(record, gone)
			rebuild_structures(record)
			park_record_now(record)
			return true
	if not player_placed:
		mark_structure_removed(record,
			{"id": structure_id})
		park_record_now(record)
	return false


func apply_remote_harvest(coords: Vector2i,
		plant_id: String) -> bool:
	var record: Dictionary = _zones.get(
		_zone_key(coords), {})
	if record.is_empty():
		return false
	for plant: Dictionary in record.get("plants", []):
		if String(plant["entity"].get("id", "")) \
				== plant_id:
			plant["harvest_timer"] = \
				BioForgeHarvest.MATURE_SECONDS
			plant["growth_stage"] = 0
			plant["fertilized_yield"] = false
			plant["scale_factor"] = float(
				plant["base_scale"]) * 0.45
			rebuild_flora(record)
			park_record_now(record)
			return true
	return false


func apply_remote_tame(fauna_id: String,
		custom_name: String, tamed_by: String) -> bool:
	for record: Dictionary in _zones.values():
		for creature: Dictionary in record.get(
				"creatures", []):
			var entity: Dictionary = creature["entity"]
			if String(entity.get("id", "")) == fauna_id:
				entity["is_tamed"] = true
				entity["custom_name"] = custom_name
				entity["tamed_by"] = tamed_by
				entity["command"] = "follow"
				park_record_now(record)
				return true
	return _parked.update_parked_fauna(fauna_id, {
		"is_tamed": true,
		"custom_name": custom_name,
		"tamed_by": tamed_by,
		"command": "follow",
	})
