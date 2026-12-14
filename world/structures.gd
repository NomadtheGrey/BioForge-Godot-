class_name BioForgeStructures
extends RefCounted
## Parity P5, structures — census, dealing, collision math, and
## part authoring for the world's grown architecture.
##
## THE CENSUS (web truth, verified 2026-12-13 against
## bioforge-verify main c84811a). StructureType has 46 kinds in
## four families:
##
## WORLD-DEALT (generateSeededWorld, worldGen.ts) — batch 1:
##   cave_mouth (+ generated dressing, caveSurface.ts; spawn
##     zone guaranteed exactly one, presence by biome, second
##     mouth far/fungal/ember; footprint 5.2 m, portal 1.4 m,
##     exit anchor +2 m facing; glow_spore_cluster flora ring
##     dealt around every mouth, outside the census)
##   ruin_landmark (+ dressing + gate, ruins.ts; world fate
##     from seed alone picks variant/tint; tier by hops
##     traces/small/medium/grand, footprint 3/5.5/8/10.5 m;
##     spawn at most traces 55%, presence 62%+3%/hop cap 88%,
##     second 12%+2%/hop cap 30%, one tier smaller)
##   root bridges (rootwood only; assemblies of existing
##     types: chitin_glass_wall towers + vine_ladder at both
##     ends, root_tile_floor deck at level 1, 5-7 cells;
##     canopy/rootfall variants deal 2, else 1)
##   tender_husk (precursor scenery; tending 3-4, garden 1-2,
##     untended 1, else 50% one)
##   bone_fragment (bone, 5; bonefields 8) + leviathan_ribs
##     (leviathan_graveyard only, one)
##   fulgurite (storm; magnetic_dunes 7, charged_flats 4,
##     else 2)
##   petrified_shroom (petrified_grove variant, 5)
##   the_presence (Departure D3, ANSWER fates only — becoming:
##     living heart of living zones; return_to_water: largest
##     bright pond shore, 3+ hops, 40% of ponded zones)
## STARTER HOMESTEAD (INITIAL_STRUCTURES, spawn zone, fixed):
##   heart_tile (0,0), root_tile_floor x3, chitin_glass_wall,
##   iris_slit_door, bio_forge_station, cultivation_mound.
##   Batch 1 with the world-dealt set: the heart tile is the
##   social engines' fallback heart (flora heart first, then
##   tile, then zone middle — web order).
## INSTANCE INTERIORS — batch 2/3 (landed):
##   cavern (cavern.ts: 44-56 cell cellular instance behind a
##     cave_mouth; features glow_fungus/common_resource/
##     rare_mineral/hazard/heart/descent/vine_shaft; citizens
##     gloom_skitter + spore_husk deal inside — their motion
##     landed P4 batch 2; structures cave_exit/cave_descent/
##     vine_shaft are the doorways)
##   ruin interior (ruinInterior.ts: room-graph/BSP/placed
##     rooms by fate variant; traces have none; features
##     clue/cache/artifact_heart/portal_ring/the_scar;
##     structures ruin_exit/precursor_cache/artifact_heart/
##     ruin_glyph; lore + fragments ride quests).
##     LANDED 2026-12-13 batch 3: world/ruin_interior.gd owns
##     gen/dealer/scenery; feature parts authored here; view
##     owns the instance. Web ruins hold no citizens/hazards
##     and persist nothing — renew-identical re-entry.
## PLAYER-GROWN (recipes/placement) — slice 8 tools/crafting,
##   NOT P5: root_tile_floor, walls/panes/doors (rootweave,
##   saltglass, pen_fence/pen_gate), hearthpod, lantern post,
##   spore_canopy, turret, storage_pod, sample_rack, furniture
##   (table/stool/rug/shelf/bed), banner_post, culture_vat,
##   biotunnel_mouth (paired, tunnel.ts), bone_chime_sentinel,
##   planter, mycologist_wall, slumber_husk. Their builders
##   exist in structureBuilders.ts; batch 1 authors parts only
##   for the types it deals.
## DEPARTURE SET-PIECES — quest-gated, census + seam only:
##   portal_ring, deep_biotunnel_mouth, memorial (+beanstalk),
##   the_scar, the_presence (dealt above; interaction is the
##   Answer road). Departure content is not parity scope;
##   pure dealing/rendering of the_presence is, because
##   worldGen deals it like any landmark.
## "Three platforms" are worn equipment (gauntlet/helmet/
## quicksteps), not structures — census note, no build.
##
## BATCH PLAN (tracker carries it too):
##   Batch 1 (this landing): dealing + rendering + collision
##     for the world-dealt set + starter homestead + heart
##     tile; cave/ruin dressing; iris door proximity; heart
##     beat; clear-ground placement law; fauna panel barrier.
##   Batch 2: cavern instance (gen + render + citizens deal +
##     exit/descent/shaft doorways + portal travel seam).
##     LANDED 2026-12-13: world/cavern.gd owns gen/dealer;
##     portal parts authored here; view owns the instance.
##   Batch 3: ruin interior instance (gen by fate variant +
##     features + exit; loot/lore seams named for quests).
##     LANDED 2026-12-13. Structures parity complete modulo
##     named seams: player-grown set + Departure quest roads
##     (tools/crafting + quests), terrain settling, ladder
##     climb, sigil texture, capsule radius 0.35 vs web 0.42.
##   Later phases: terrain carving settles structures onto
##     shaped ground (flat grid-look until Adam's word);
##     Departure set-pieces with their quest roads.
##
## Collision truth (engine/collision.ts): flora never blocks;
## floors/mound/ladder walk-over; portal kinds never push
## back; edge panels are boxes (half 1.05 x 0.35, player
## radius 0.42); discs per type (cave_mouth 1.3, ruin gate
## 0.8/1.6/2.1 by tier, forge 1.15, presence 0.9, default
## 0.5); doors pass above 65% open; story level scopes all
## of it (STORY_HEIGHT 2.4). Fauna meet only edge panels
## (pens barrier) — discs are the player's law, web-exact.
## THE PLACEMENT LAW (structures/clearGround.ts, the
## stuck-in-ruin lesson): never write a player position the
## resolver would refuse; find_clear_ground spirals out.
##
## Structure record shape: {id, type, local_position:Vector2,
##   rotation:float, level:int, health:int, max_health:int,
##   door_open:float, grid:Vector2i,
##   cave:{instance_id, exit:Vector2, facing, dressing:Array},
##   ruin:{instance_id, fate, variant, tier, exit, dressing}}
## Dressing piece shape: {id, type, local_position, rotation,
##   scale, blocking}
## Parts are part dictionaries in the body-builder shape
## (shape/extents/pos/basis/color/alpha/flag/emissive/
## emissive_intensity), authored from structureBuilders.ts +
## landmarkDressing.ts numbers; tubes read as cylinder runs,
## dodecahedra as spheres, the cave sigil as emissive rings
## (its canvas texture is a named fidelity gap).

const STORY_HEIGHT := 2.4
const PLAYER_RADIUS := 0.42
const WORLD_BOUNDARY := 48.0
const IRIS_DOOR_TRIGGER_RADIUS := 2.5

const WORLD_FATES: Array[String] = [
	"gardeners", "crash", "long_experiment", "evacuation",
	"becoming", "war", "sickness", "taken_out", "uplift",
	"departure", "return_to_water",
]
# Fate -> finale family (quests/finale.ts FATE_FAMILY).
const FATE_FAMILY := {
	"gardeners": "follow", "long_experiment": "follow",
	"evacuation": "follow", "uplift": "follow",
	"departure": "follow", "becoming": "answer",
	"return_to_water": "answer", "taken_out": "confront",
	"crash": "honor", "war": "honor", "sickness": "honor",
}
# Fate -> interior variant + landmark tint (world/ruins.ts).
const FATE_STYLES := {
	"gardeners": ["roomGraph", "65a30d"],
	"crash": ["bsp", "b45309"],
	"long_experiment": ["roomGraph", "0ea5e9"],
	"evacuation": ["bsp", "94a3b8"],
	"becoming": ["roomGraph", "a855f7"],
	"war": ["bsp", "dc2626"],
	"sickness": ["placedRooms", "9da32e"],
	"taken_out": ["placedRooms", "64748b"],
	"uplift": ["roomGraph", "f59e0b"],
	"departure": ["bsp", "38bdf8"],
	"return_to_water": ["placedRooms", "0d9488"],
}
const RUIN_TIER_FOOTPRINT := {
	"traces": 3.0, "small": 5.5, "medium": 8.0, "grand": 10.5,
}
const WALK_OVER := [
	"root_tile_floor", "heart_tile", "cultivation_mound",
	"vine_ladder", "woven_rug", "spore_canopy",
]
const EDGE_PANELS := [
	"chitin_glass_wall", "iris_slit_door", "rootweave_wall",
	"pen_fence", "pen_gate", "saltglass_pane",
]
const DOORS := ["iris_slit_door", "pen_gate"]
const PORTALS := [
	"cave_exit", "cave_descent", "vine_shaft", "ruin_exit",
]
# Starter homestead blockers (caveSurface.ts HOMESTEAD_BLOCKERS,
# mirroring INITIAL_STRUCTURES): x, z, radius.
const HOMESTEAD_BLOCKERS := [
	[0.0, 0.0, 1.4], [2.0, 0.0, 1.4], [0.0, 2.0, 1.4],
	[2.0, 2.0, 1.4], [0.0, -1.0, 1.2], [2.0, -1.0, 1.2],
	[4.0, 4.0, 1.5], [-4.0, 0.0, 1.4],
]


## A world's fate, from its seed alone (ruins.ts fateForWorld).
static func fate_for_world(world_seed: String) -> String:
	var rng := BioForgeWorldGen.WebRng.new(
		BioForgeWorldGen.hash_text(world_seed + ":fate"))
	return WORLD_FATES[int(rng.next_float() * WORLD_FATES.size())]


## Deal one zone's structures exactly as worldGen.ts does:
## cave mouths last over the dealt life, ruins after them,
## bridges, family scenery, the Presence. Returns
## {structures, cave_flora} — the glow-spore ring flora rides
## along because the mouths deal it.
static func deal_zone(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora: Array, fauna: Array
) -> Dictionary:
	var family := String(info["family"])
	var variant_id := String(info.get("variant", {}).get("id", ""))
	var is_home := coords == Vector2i.ZERO
	var structures: Array[Dictionary] = []
	if is_home:
		structures.append_array(_starter_homestead())

	var blockers: Array = []
	if is_home:
		for b: Array in HOMESTEAD_BLOCKERS:
			blockers.append([Vector2(b[0], b[1]), float(b[2])])
	for entity: Dictionary in flora:
		blockers.append([entity["local_position"], 0.6])
	for entity: Dictionary in fauna:
		blockers.append([entity["local_position"], 1.2])

	var mouths := _deal_cave_mouths(world_seed, coords, family, blockers)
	structures.append_array(mouths)
	var cave_flora := _deal_cave_flora(
		world_seed, coords, info, flora, mouths)

	var ruin_blockers := blockers.duplicate()
	for mouth: Dictionary in mouths:
		ruin_blockers.append([mouth["local_position"], 3.4])
	var ruins := _deal_ruins(world_seed, coords, ruin_blockers)
	structures.append_array(ruins)

	var bridges := _deal_root_bridges(
		world_seed, coords, family, variant_id, mouths, ruins)
	structures.append_array(bridges)
	structures.append_array(_deal_tender_husks(
		world_seed, coords, family, variant_id, mouths, ruins))
	structures.append_array(_deal_bone_scenery(
		world_seed, coords, family, variant_id, mouths, ruins))
	structures.append_array(_deal_fulgurite(
		world_seed, coords, family, variant_id, mouths, ruins))
	structures.append_array(_deal_petrified(
		world_seed, coords, variant_id, mouths, ruins))
	structures.append_array(_deal_presence(
		world_seed, coords, family))
	return {"structures": structures, "cave_flora": cave_flora}


## INITIAL_STRUCTURES verbatim (hooks/useWorldEntities.ts):
## the heart tile at the pad's heart cell, three root floors,
## wall + iris door on the north edge, forge, mound.
static func _starter_homestead() -> Array[Dictionary]:
	return [
		_record("struct_start_heart_tile", "heart_tile",
			Vector2(0, 0), 0.0, 0, 100),
		_record("struct_start_floor_2", "root_tile_floor",
			Vector2(2, 0), 0.0, 0, 100),
		_record("struct_start_floor_3", "root_tile_floor",
			Vector2(0, 2), 0.0, 0, 100),
		_record("struct_start_floor_4", "root_tile_floor",
			Vector2(2, 2), 0.0, 0, 100),
		_record("struct_start_wall_1", "chitin_glass_wall",
			Vector2(0, -1), 0.0, 0, 150),
		_record("struct_start_door", "iris_slit_door",
			Vector2(2, -1), 0.0, 0, 120),
		_record("struct_start_forge", "bio_forge_station",
			Vector2(4, 4), 0.0, 0, 250),
		_record("struct_start_mound", "cultivation_mound",
			Vector2(-4, 0), 0.0, 0, 80),
	]


static func _record(
	id: String, type: String, pos: Vector2, rotation: float,
	level: int, health: int
) -> Dictionary:
	return {
		"id": id, "type": type, "local_position": pos,
		"rotation": rotation, "level": level,
		"health": health, "max_health": health,
		"door_open": 0.0,
		"grid": Vector2i(roundi(pos.x / 2.0), roundi(pos.y / 2.0)),
	}


## Web stream seeding for structure dealing (worldGen.ts
## stream()): spawn zone keeps legacy names, every other zone
## mixes coordinates in. Identity streams (cave/ruin stages)
## hash "seed:stage-family:zx,zz:stage" directly.
static func _web_stream(
	world_seed: String, name: String, coords: Vector2i
) -> BioForgeWorldGen.WebRng:
	if coords == Vector2i.ZERO:
		return BioForgeWorldGen.WebRng.new(
			BioForgeWorldGen.hash_text(world_seed + ":" + name))
	return BioForgeWorldGen.WebRng.new(BioForgeWorldGen.hash_text(
		world_seed + ":" + name + "@" + str(coords.x)
		+ "," + str(coords.y)))


static func _stage_rng(
	world_seed: String, family: String, coords: Vector2i,
	stage: String
) -> BioForgeWorldGen.WebRng:
	return BioForgeWorldGen.WebRng.new(BioForgeWorldGen.hash_text(
		world_seed + ":" + family + ":" + str(coords.x) + ","
		+ str(coords.y) + ":" + stage))


# ---------------------------------------------------------------------
# Cave mouths (world/caveSurface.ts, ported whole)
# ---------------------------------------------------------------------

const CAVE_FOOTPRINT := 5.2
const CAVE_PORTAL_RADIUS := 1.4
const CAVE_EXIT_OFFSET := 2.0
const CAVE_PRESENCE := {
	"meadow": 0.55, "wetland": 0.65, "fungal": 0.8, "ember": 0.75,
}
const CAVE_SECOND := {
	"meadow": 0.1, "wetland": 0.15, "fungal": 0.3, "ember": 0.3,
}
const CAVE_ACCENTS := {
	"meadow": [],
	"wetland": [["reed_cluster", 3]],
	"fungal": [["glow_fungus_cluster", 4]],
	"ember": [["heat_cracked_stone", 3], ["ember_vent", 1]],
	"saltglass": [["heat_cracked_stone", 3]],
	"frost": [["heat_cracked_stone", 2]],
	"rootwood": [["reed_cluster", 3]],
	"precursor": [["glow_fungus_cluster", 3]],
	"bone": [["heat_cracked_stone", 2]],
	"storm": [["heat_cracked_stone", 2]],
	"living": [["glow_fungus_cluster", 2]],
}


static func _deal_cave_mouths(
	world_seed: String, coords: Vector2i, family: String,
	blockers: Array
) -> Array[Dictionary]:
	var is_home := coords == Vector2i.ZERO
	var hops := BioForgeWorldGen.zone_hops(coords)
	var presence_rng := _stage_rng(
		world_seed, "cave-surface", coords, "presence")
	var target := 1
	if not is_home:
		target = 0
		if presence_rng.next_float() < float(
				CAVE_PRESENCE.get(family, 0.6)):
			var second := float(CAVE_SECOND.get(family, 0.15))
			if hops >= 4:
				second += 0.1
			target = 1
			if presence_rng.next_float() < second:
				target = 2
	var min_radius := 12.0
	var max_radius := 43.0
	if is_home:
		min_radius = 20.0
		max_radius = 42.0
	var mouths: Array[Dictionary] = []
	for i in range(target):
		var place_rng := _stage_rng(
			world_seed, "cave-surface", coords, "place:" + str(i))
		var spot := _place_mouth(
			place_rng, mouths, blockers, min_radius, max_radius,
			BioForgeWorldGen.hash_text(world_seed
				+ ":cave-surface:" + str(coords.x) + ","
				+ str(coords.y) + ":scan"))
		if spot.x > 9000.0:
			continue
		var face_rng := _stage_rng(
			world_seed, "cave-surface", coords, "facing:" + str(i))
		var to_center := atan2(-spot.y, -spot.x)
		var facing := wrapf(
			to_center + (face_rng.next_float() * 2.0 - 1.0) * 0.3,
			-PI, PI)
		var dress_rng := _stage_rng(
			world_seed, "cave-surface", coords, "dress:" + str(i))
		var record := _record(
			"cave_" + str(coords.x) + "_" + str(coords.y)
				+ "_" + str(i),
			"cave_mouth", spot, facing, 0, 9999)
		record["cave"] = {
			"instance_id": "cavern:" + str(coords.x) + ","
				+ str(coords.y) + ":" + str(i),
			"exit": spot + Vector2(cos(facing), sin(facing))
				* CAVE_EXIT_OFFSET,
			"facing": facing,
			"dressing": _dress_mouth(dress_rng, spot, facing, family),
		}
		mouths.append(record)
	return mouths


static func _mouth_candidate_ok(
	pos: Vector2, placed: Array, blockers: Array,
	min_radius: float, max_radius: float
) -> bool:
	if absf(pos.x) + CAVE_FOOTPRINT > 50.0 - 0.001:
		return false
	if absf(pos.y) + CAVE_FOOTPRINT > 50.0 - 0.001:
		return false
	var r := pos.length()
	if r < min_radius or r > max_radius:
		return false
	for mouth: Dictionary in placed:
		if Vector2(mouth["local_position"]).distance_to(pos) < 24.0:
			return false
	for blocker: Array in blockers:
		if Vector2(blocker[0]).distance_to(pos) \
				< CAVE_FOOTPRINT + float(blocker[1]):
			return false
	return true


## Seeded annulus tries, then the deterministic ring-and-spoke
## scan that makes the spawn guarantee a guarantee.
static func _place_mouth(
	rng: BioForgeWorldGen.WebRng, placed: Array, blockers: Array,
	min_radius: float, max_radius: float, scan_seed: int
) -> Vector2:
	for attempt in range(500):
		var angle := rng.next_float() * TAU
		var r := sqrt(min_radius * min_radius + rng.next_float()
			* (max_radius * max_radius - min_radius * min_radius))
		var pos := Vector2(cos(angle), sin(angle)) * r
		if _mouth_candidate_ok(
				pos, placed, blockers, min_radius, max_radius):
			return pos
	var angle_offset := float(scan_seed % 360) * PI / 180.0
	var r := min_radius
	while r <= max_radius:
		for step in range(24):
			var angle := angle_offset + float(step) / 24.0 * TAU
			var pos := Vector2(cos(angle), sin(angle)) * r
			if _mouth_candidate_ok(
					pos, placed, blockers, min_radius, max_radius):
				return pos
		r += 2.0
	return Vector2(9999.0, 9999.0)


## Dressing layout law: rock BEHIND and BESIDE the mouth, never
## in the approach; path stones lead out front; biome accent
## ties the mouth to its zone. Local frame: behind runs inward.
static func _dress_mouth(
	rng: BioForgeWorldGen.WebRng, anchor: Vector2, facing: float,
	family: String
) -> Array[Dictionary]:
	var out := Vector2(cos(facing), sin(facing))
	var inward := -out
	var side := Vector2(-out.y, out.x)
	var pieces: Array[Dictionary] = []
	var add := func(
		type: String, behind: float, s: float, scale_value: float,
		blocking: bool
	) -> void:
		pieces.append({
			"id": "d" + str(pieces.size()), "type": type,
			"local_position": anchor + inward * behind + side * s,
			"rotation": rng.next_float() * TAU,
			"scale": scale_value, "blocking": blocking,
		})
	add.call("cave_mouth", 0.0, 0.0, 1.0, false)
	add.call("dark_soil_patch", 0.6, 0.0, 1.3, false)
	add.call("rock_lip", 0.8, -1.7, 1.0, true)
	add.call("rock_lip", 0.8, 1.7, 1.0, true)
	var boulders := 5 + int(rng.next_float() * 4.0)
	for i in range(boulders):
		var behind := 0.6 + rng.next_float() * 3.8
		var s := (1.9 + rng.next_float() * 3.1) \
			* (1.0 if rng.next_float() >= 0.5 else -1.0)
		add.call("boulder", behind, s,
			0.6 + rng.next_float() * 1.2, true)
	var rubble := 6 + int(rng.next_float() * 5.0)
	for i in range(rubble):
		var behind := 1.0 + rng.next_float() * 3.6
		var s := (0.8 + rng.next_float() * 3.4) \
			* (1.0 if rng.next_float() >= 0.5 else -1.0)
		if behind < 2.8:
			s = signf(s) * maxf(absf(s), 2.2)
		add.call("rubble", behind, s,
			0.3 + rng.next_float() * 0.5, false)
	for i in range(3):
		add.call("path_stone", -(2.5 + float(i) * 2.0),
			(rng.next_float() - 0.5) * 1.0,
			0.7 + rng.next_float() * 0.4, false)
	for accent: Array in CAVE_ACCENTS.get(family, []):
		for i in range(int(accent[1])):
			var behind := 0.4 + rng.next_float() * 2.6
			var s := (1.9 + rng.next_float() * 2.4) \
				* (1.0 if rng.next_float() >= 0.5 else -1.0)
			add.call(String(accent[0]), behind, s,
				0.7 + rng.next_float() * 0.6, false)
	return pieces


## Glow spore clusters ring every mouth (worldGen.ts): real
## harvestable flora, outside the census, never in the doorway.
static func _deal_cave_flora(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora: Array, mouths: Array
) -> Array[Dictionary]:
	var rng := _web_stream(world_seed, "cave:flora", coords)
	var out: Array[Dictionary] = []
	for mouth: Dictionary in mouths:
		var anchor: Vector2 = mouth["local_position"]
		var facing := float(mouth["rotation"])
		for k in range(4):
			for attempt in range(12):
				var angle := rng.next_float() * TAU
				var rel := absf(wrapf(
					angle - facing, -PI, PI))
				if rel < 0.6:
					continue
				var r := 3.0 + rng.next_float() * 1.8
				var pos := anchor + Vector2(cos(angle), sin(angle)) * r
				if absf(pos.x) > 48.0 or absf(pos.y) > 48.0:
					continue
				var crowded := false
				for entity: Dictionary in flora:
					if Vector2(entity["local_position"]) \
							.distance_to(pos) < 1.0:
						crowded = true
				for entity: Dictionary in out:
					if Vector2(entity["local_position"]) \
							.distance_to(pos) < 1.0:
						crowded = true
				if crowded:
					continue
				out.append({
					"id": "flora_cave_" + str(coords.x) + "_"
						+ str(coords.y) + "_" + str(out.size()),
					"species": "glow_spore_cluster",
					"local_position": pos,
					"rotation": rng.next_float() * TAU,
					"scale": 0.9 + rng.next_float() * 0.4,
					"def": BioForgeSpeciesData.flora_def(
						"glow_spore_cluster"),
				})
				break
	return out


# ---------------------------------------------------------------------
# Ruin landmarks (world/ruins.ts, ported whole)
# ---------------------------------------------------------------------

static func ruin_tier_for_hops(hops: int) -> String:
	if hops <= 0:
		return "traces"
	if hops <= 2:
		return "small"
	if hops <= 5:
		return "medium"
	return "grand"


static func _deal_ruins(
	world_seed: String, coords: Vector2i, blockers: Array
) -> Array[Dictionary]:
	var hops := BioForgeWorldGen.zone_hops(coords)
	var fate := fate_for_world(world_seed)
	var rng := _stage_rng(world_seed, "ruin-surface", coords, "presence")
	var tiers: Array[String] = []
	if hops == 0:
		if rng.next_float() < 0.55:
			tiers.append("traces")
	if hops > 0:
		if rng.next_float() < minf(0.88, 0.62 + float(hops) * 0.03):
			tiers.append(ruin_tier_for_hops(hops))
			if rng.next_float() < minf(0.3, 0.12 + float(hops) * 0.02):
				var ladder := ["traces", "small", "medium", "grand"]
				tiers.append(ladder[maxi(0,
					ladder.find(ruin_tier_for_hops(hops)) - 1)])
	var place_rng := _stage_rng(
		world_seed, "ruin-surface", coords, "placement")
	var dress_rng := _stage_rng(
		world_seed, "ruin-surface", coords, "dressing")
	var sites: Array[Dictionary] = []
	for i in range(tiers.size()):
		var tier := tiers[i]
		var footprint := float(RUIN_TIER_FOOTPRINT[tier])
		var margin := 46.0 - footprint
		var placed := Vector2(9999.0, 9999.0)
		for attempt in range(60):
			if placed.x < 9000.0:
				break
			var pos := Vector2(
				(place_rng.next_float() * 2.0 - 1.0) * margin,
				(place_rng.next_float() * 2.0 - 1.0) * margin)
			var core_radius := footprint * 0.72
			var blocked := false
			for blocker: Array in blockers:
				if Vector2(blocker[0]).distance_to(pos) \
						< float(blocker[1]) + core_radius:
					blocked = true
			for site: Dictionary in sites:
				if Vector2(site["local_position"]).distance_to(pos) \
						< float(RUIN_TIER_FOOTPRINT[
							site["ruin"]["tier"]]) + footprint + 4.0:
					blocked = true
			if not blocked:
				placed = pos
		if placed.x > 9000.0:
			continue
		var facing := atan2(-placed.y, -placed.x)
		var site_id := "ruin_" + str(coords.x) + "_" \
			+ str(coords.y) + "_" + str(i)
		var record := _record(site_id, "ruin_landmark",
			placed, facing, 0, 9999)
		record["ruin"] = {
			"instance_id": "ruin:" + str(coords.x) + ","
				+ str(coords.y) + ":" + str(i),
			"fate": fate,
			"variant": String(FATE_STYLES[fate][0]),
			"tier": tier,
			"exit": placed + Vector2(cos(facing), sin(facing)) * 2.0,
			"dressing": _dress_ruin(
				dress_rng, site_id, placed, facing, tier, footprint),
		}
		sites.append(record)
	return sites


## Broken stone, seeded per site; the approach corridor stays
## clear of blocking pieces. Traces are shards and rubble only.
static func _dress_ruin(
	rng: BioForgeWorldGen.WebRng, site_id: String, anchor: Vector2,
	facing: float, tier: String, footprint: float
) -> Array[Dictionary]:
	var counts := {
		"traces": [3, 5], "small": [6, 9],
		"medium": [9, 13], "grand": [13, 18],
	}
	var span: Array = counts[tier]
	var total := int(span[0]) + int(rng.next_float()
		* float(int(span[1]) - int(span[0]) + 1))
	var pillars_left := 0
	if tier == "grand":
		pillars_left = 2
	if tier == "medium":
		pillars_left = 1
	var stubs_left := 2
	if tier == "traces":
		stubs_left = 0
	if tier == "small":
		stubs_left = 1
	var pieces: Array[Dictionary] = []
	for i in range(total):
		var angle := rng.next_float() * TAU
		var r := footprint * (0.3 + rng.next_float() * 0.7)
		var offset := Vector2(cos(angle), sin(angle)) * r
		var rel := absf(wrapf(angle - facing, -PI, PI))
		var in_approach := rel < 0.5 and r < 3.5
		var roll := rng.next_float()
		# Web else-if chain, guard-flagged (no else in GDScript
		# house style): first matching band wins, exhausted
		# pillar/stub budgets fall through to the next band.
		var type := "rubble"
		var decided := false
		if pillars_left > 0 and roll < 0.16 and not in_approach:
			type = "pillar"
			pillars_left -= 1
			decided = true
		if not decided and stubs_left > 0 and roll < 0.34 \
				and not in_approach:
			type = "wall_stub"
			stubs_left -= 1
			decided = true
		if not decided and roll < 0.46:
			type = "toppled_pillar"
			decided = true
		if not decided and roll < 0.62:
			type = "arch_fragment"
			decided = true
		if not decided and roll < 0.82:
			type = "shard"
			decided = true
		if tier == "traces" and type != "shard" and type != "rubble":
			type = "shard" if rng.next_float() < 0.5 else "rubble"
		var scale_value := 0.6 + rng.next_float() * 0.7
		if type == "pillar":
			scale_value = 0.85 + rng.next_float() * 0.5
		pieces.append({
			"id": site_id + "_d" + str(pieces.size()),
			"type": type,
			"local_position": anchor + offset,
			"rotation": rng.next_float() * TAU,
			"scale": scale_value,
			"blocking": (type == "pillar" or type == "wall_stub")
				and not in_approach,
		})
	return pieces


# ---------------------------------------------------------------------
# Root bridges + family scenery (worldGen.ts blocks, verbatim)
# ---------------------------------------------------------------------

static func _near_any(
	pos: Vector2, records: Array, radius: float
) -> bool:
	for record: Dictionary in records:
		if Vector2(record["local_position"]).distance_to(pos) < radius:
			return true
	return false


static func _deal_root_bridges(
	world_seed: String, coords: Vector2i, family: String,
	variant_id: String, mouths: Array, ruins: Array
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if family != "rootwood":
		return out
	var rng := _web_stream(world_seed, "structures:rootbridges", coords)
	var bridge_count := 1
	if variant_id == "rootwood_canopy" \
			or variant_id == "rootwood_rootfall":
		bridge_count = 2
	var occupied := {}
	for record: Dictionary in mouths:
		var g: Vector2i = record["grid"]
		occupied[str(g.x) + "," + str(g.y)] = true
	for record: Dictionary in ruins:
		var g: Vector2i = record["grid"]
		occupied[str(g.x) + "," + str(g.y)] = true
	var built := 0
	for attempt in range(24):
		if built >= bridge_count:
			break
		var along_x := rng.next_float() < 0.5
		var length := 5 + int(rng.next_float() * 3.0)
		var gx := int(rng.next_float() * 25.0) - 12
		var gz := int(rng.next_float() * 25.0) - 12
		var cells: Array[Vector2i] = []
		var ok_run := true
		for i in range(length):
			var cell := Vector2i(gx, gz + i)
			if along_x:
				cell = Vector2i(gx + i, gz)
			if absi(cell.x) > 19 or absi(cell.y) > 19 \
					or occupied.has(str(cell.x) + "," + str(cell.y)):
				ok_run = false
			cells.append(cell)
		if not ok_run:
			continue
		var rot := 0.0
		if along_x:
			rot = PI / 2.0
		for ei in range(2):
			var cell := cells[0] if ei == 0 else cells[cells.size() - 1]
			var pos := Vector2(cell.x * 2.0, cell.y * 2.0)
			out.append(_record(
				"struct_rootwall_" + str(built) + "_" + str(ei),
				"chitin_glass_wall", pos, rot, 0, 200))
			out.append(_record(
				"struct_rootladder_" + str(built) + "_" + str(ei),
				"vine_ladder", pos, rot, 0, 120))
		for ci in range(cells.size()):
			var cell := cells[ci]
			out.append(_record(
				"struct_rootdeck_" + str(built) + "_" + str(ci),
				"root_tile_floor",
				Vector2(cell.x * 2.0, cell.y * 2.0), 0.0, 1, 200))
			occupied[str(cell.x) + "," + str(cell.y)] = true
		built += 1
	return out


static func _deal_tender_husks(
	world_seed: String, coords: Vector2i, family: String,
	variant_id: String, mouths: Array, ruins: Array
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if family != "precursor":
		return out
	var rng := _web_stream(world_seed, "structures:tenderhusks", coords)
	var count := 0
	if variant_id == "precursor_tending":
		count = 3 + int(rng.next_float() * 2.0)
	if variant_id == "precursor_garden":
		count = 1 + int(rng.next_float() * 2.0)
	if variant_id == "precursor_untended":
		count = 1
	if variant_id != "precursor_tending" \
			and variant_id != "precursor_garden" \
			and variant_id != "precursor_untended":
		count = 1 if rng.next_float() < 0.5 else 0
	var placed := 0
	for attempt in range(count * 6):
		if placed >= count:
			break
		var pos := Vector2(
			(rng.next_float() * 2.0 - 1.0) * 40.0,
			(rng.next_float() * 2.0 - 1.0) * 40.0)
		if _near_any(pos, mouths, 7.0) or _near_any(pos, ruins, 7.0) \
				or _near_any(pos, out, 9.0):
			continue
		out.append(_record(
			"husk_" + str(coords.x) + "_" + str(coords.y)
				+ "_" + str(placed),
			"tender_husk", pos, rng.next_float() * TAU, 0, 9999))
		placed += 1
	return out


static func _deal_bone_scenery(
	world_seed: String, coords: Vector2i, family: String,
	variant_id: String, mouths: Array, ruins: Array
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if family != "bone":
		return out
	var rng := _web_stream(world_seed, "structures:bonescenery", coords)
	if variant_id == "leviathan_graveyard":
		var pos := Vector2(
			(rng.next_float() * 2.0 - 1.0) * 16.0,
			(rng.next_float() * 2.0 - 1.0) * 16.0)
		out.append(_record(
			"leviathan_" + str(coords.x) + "_" + str(coords.y),
			"leviathan_ribs", pos, rng.next_float() * TAU, 0, 9999))
	var frag_count := 5
	if variant_id == "bonefields":
		frag_count = 8
	var placed := 0
	for attempt in range(frag_count * 6):
		if placed >= frag_count:
			break
		var pos := Vector2(
			(rng.next_float() * 2.0 - 1.0) * 42.0,
			(rng.next_float() * 2.0 - 1.0) * 42.0)
		if _near_any(pos, out, 8.0) or _near_any(pos, mouths, 5.0) \
				or _near_any(pos, ruins, 5.0):
			continue
		out.append(_record(
			"bonefrag_" + str(coords.x) + "_" + str(coords.y)
				+ "_" + str(placed),
			"bone_fragment", pos, rng.next_float() * TAU, 0, 9999))
		placed += 1
	return out


static func _deal_fulgurite(
	world_seed: String, coords: Vector2i, family: String,
	variant_id: String, mouths: Array, ruins: Array
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if family != "storm":
		return out
	var rng := _web_stream(world_seed, "structures:fulgurite", coords)
	var count := 2
	if variant_id == "magnetic_dunes":
		count = 7
	if variant_id == "charged_flats":
		count = 4
	var placed := 0
	for attempt in range(count * 6):
		if placed >= count:
			break
		var pos := Vector2(
			(rng.next_float() * 2.0 - 1.0) * 42.0,
			(rng.next_float() * 2.0 - 1.0) * 42.0)
		if _near_any(pos, mouths, 5.0) or _near_any(pos, ruins, 5.0):
			continue
		out.append(_record(
			"fulgurite_" + str(coords.x) + "_" + str(coords.y)
				+ "_" + str(placed),
			"fulgurite", pos, rng.next_float() * TAU, 0, 9999))
		placed += 1
	return out


static func _deal_petrified(
	world_seed: String, coords: Vector2i, variant_id: String,
	mouths: Array, ruins: Array
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if variant_id != "petrified_grove":
		return out
	var rng := _web_stream(world_seed, "structures:petrified", coords)
	var placed := 0
	for attempt in range(40):
		if placed >= 5:
			break
		var pos := Vector2(
			(rng.next_float() * 2.0 - 1.0) * 42.0,
			(rng.next_float() * 2.0 - 1.0) * 42.0)
		if _near_any(pos, mouths, 6.0) or _near_any(pos, ruins, 6.0) \
				or _near_any(pos, out, 8.0):
			continue
		out.append(_record(
			"petrified_" + str(coords.x) + "_" + str(coords.y)
				+ "_" + str(placed),
			"petrified_shroom", pos, rng.next_float() * TAU, 0, 9999))
		placed += 1
	return out


## THE PRESENCE (Departure D3): dealt only in answer worlds;
## other fates' zones are untouched by this block.
static func _deal_presence(
	world_seed: String, coords: Vector2i, family: String
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var fate := fate_for_world(world_seed)
	if String(FATE_FAMILY[fate]) != "answer":
		return out
	if fate == "becoming" and family == "living":
		var heart := living_heart_at(world_seed, coords)
		out.append(_record(
			"presence_" + str(coords.x) + "_" + str(coords.y),
			"the_presence", heart, 0.0, 0, 9999))
	if fate == "return_to_water":
		var rng := BioForgeWorldGen.WebRng.new(
			BioForgeWorldGen.hash_text(world_seed + ":presence:"
				+ str(coords.x) + "," + str(coords.y)))
		if BioForgeWorldGen.zone_hops(coords) >= 3 \
				and rng.next_float() < 0.4:
			var ponds := BioForgeWaterField.water_ponds_at(
				world_seed, coords)
			if not ponds.is_empty():
				var largest: Dictionary = ponds[0]
				for pond: Dictionary in ponds:
					if float(pond["radius"]) > float(largest["radius"]):
						largest = pond
				var center := BioForgeWorldGen.zone_center(coords)
				out.append(_record(
					"presence_" + str(coords.x) + "_"
						+ str(coords.y),
					"the_presence",
					Vector2(float(largest["cx"]) - center.x,
						float(largest["cz"]) - center.z),
					0.0, 0, 9999))
	return out


## The living valley's heart point (zones.ts livingHeartAt).
static func living_heart_at(
	world_seed: String, coords: Vector2i
) -> Vector2:
	var rng := BioForgeWorldGen.WebRng.new(
		BioForgeWorldGen.hash_text(world_seed
			+ ":zone-livingheart:" + str(coords.x) + ","
			+ str(coords.y)))
	return Vector2(
		(rng.next_float() * 2.0 - 1.0) * 22.0,
		(rng.next_float() * 2.0 - 1.0) * 22.0)


# ---------------------------------------------------------------------
# Collision math (engine/collision.ts + structures/clearGround.ts)
# ---------------------------------------------------------------------

## Disc radius by type; -1 = walk-over/portal (never blocks),
## -2 = edge panel (box). Web table verbatim, default 0.5.
static func obstacle_radius(structure: Dictionary) -> float:
	var type := String(structure["type"])
	if WALK_OVER.has(type) or PORTALS.has(type):
		return -1.0
	if EDGE_PANELS.has(type):
		return -2.0
	match type:
		"bio_forge_station":
			return 1.15
		"tamed_snap_trap_turret":
			return 0.6
		"lantern_fern_post":
			return 0.35
		"banner_post", "bone_chime_sentinel", "root_stool":
			return 0.3
		"planter":
			return 0.4
		"mycologist_wall":
			return 0.9
		"slumber_husk":
			return 0.6
		"portal_ring":
			return 1.3
		"the_presence":
			return 0.9
		"deep_biotunnel_mouth":
			return 1.5
		"memorial":
			return 0.0
		"root_bed":
			return 0.85
		"hearthpod":
			return 0.55
		"cave_mouth":
			return 1.3
		"ruin_landmark":
			var tier := String(structure.get("ruin", {})
				.get("tier", ""))
			if tier == "traces":
				return 0.8
			if tier == "small":
				return 1.6
			return 2.1
	return 0.5


## Is this exact point blocked for a standing player?
## (isPositionBlocked; flora never blocks, Adam's ruling.)
static func is_position_blocked(
	pos: Vector2, structures: Array, player_level: int = 0
) -> bool:
	for structure: Dictionary in structures:
		if int(structure.get("level", 0)) != player_level:
			continue
		var type := String(structure["type"])
		if DOORS.has(type) \
				and float(structure.get("door_open", 0.0)) > 0.65:
			continue
		var radius := obstacle_radius(structure)
		if radius < -1.5:
			var rotated := absf(sin(float(structure["rotation"]))) > 0.7
			var half_w := 1.05
			var half_d := 0.35
			if rotated:
				half_w = 0.35
				half_d = 1.05
			var at: Vector2 = structure["local_position"]
			if absf(pos.x - at.x) < half_w + PLAYER_RADIUS \
					and absf(pos.y - at.y) < half_d + PLAYER_RADIUS:
				return true
			continue
		if radius < 0.0:
			continue
		if pos.distance_to(structure["local_position"]) \
				< radius + PLAYER_RADIUS:
			return true
	return false


## THE PLACEMENT LAW (clearGround.ts): the nearest standable
## point to pos, spiraling out in fixed angle order; returns
## Vector2(9999,9999) when the neighborhood is boxed in and
## the caller owns the fallback. Never write a blocked point.
static func find_clear_ground(
	pos: Vector2, structures: Array, player_level: int = 0,
	first_ring: float = 1.0, max_radius: float = 12.0,
	skip_identity: bool = false
) -> Vector2:
	var clamped := Vector2(
		clampf(pos.x, -WORLD_BOUNDARY, WORLD_BOUNDARY),
		clampf(pos.y, -WORLD_BOUNDARY, WORLD_BOUNDARY))
	if not skip_identity \
			and not is_position_blocked(clamped, structures, player_level):
		return clamped
	var r := maxf(first_ring, 1.0)
	while r <= max_radius + 0.000000001:
		for a in range(12):
			var theta := float(a) / 12.0 * TAU
			var candidate := Vector2(
				clampf(clamped.x + cos(theta) * r,
					-WORLD_BOUNDARY, WORLD_BOUNDARY),
				clampf(clamped.y + sin(theta) * r,
					-WORLD_BOUNDARY, WORLD_BOUNDARY))
			if not is_position_blocked(
					candidate, structures, player_level):
				return candidate
		r += 1.0
	return Vector2(9999.0, 9999.0)


## Fauna barrier (collision.ts resolveFaunaPanelStep):
## creatures meet edge panels as the player does; push out
## along the shallower penetration. Ground story only.
static func resolve_fauna_panel_step(
	pos: Vector2, radius: float, structures: Array
) -> Vector2:
	var out := pos
	for structure: Dictionary in structures:
		var type := String(structure["type"])
		if not EDGE_PANELS.has(type):
			continue
		if int(structure.get("level", 0)) != 0:
			continue
		if DOORS.has(type) \
				and float(structure.get("door_open", 0.0)) > 0.65:
			continue
		var rotated := absf(sin(float(structure["rotation"]))) > 0.7
		var half_w := 1.05
		var half_d := 0.35
		if rotated:
			half_w = 0.35
			half_d = 1.05
		var at: Vector2 = structure["local_position"]
		var dx := absf(out.x - at.x)
		var dy := absf(out.y - at.y)
		if dx < half_w + radius and dy < half_d + radius:
			var pen_x := half_w + radius - dx
			var pen_y := half_d + radius - dy
			if pen_x < pen_y:
				out.x = at.x + (half_w + radius) \
					* (1.0 if out.x >= at.x else -1.0)
			if pen_x >= pen_y:
				out.y = at.y + (half_d + radius) \
					* (1.0 if out.y >= at.y else -1.0)
	return out


## Heartbeat (structures/lifePulse.ts pulseHeartbeat): quick
## double-thump, then rest. Phase from the entity id hash.
static func pulse_heartbeat(
	t_sec: float, period_sec: float, phase_frac: float
) -> float:
	var local := fposmod(t_sec / period_sec + phase_frac, 1.0)
	var total := 0.0
	for thump: Array in [[0.0, 1.0], [0.22, 0.75]]:
		var d := absf(local - float(thump[0]))
		d = minf(d, 1.0 - d)
		total += float(thump[1]) * exp(-pow(d / 0.075, 2.0))
	return minf(1.0, total)


static func phase_for_id(id: String) -> float:
	return float(BioForgeWorldGen.hash_text(id)) / 4294967295.0


# ---------------------------------------------------------------------
# Part authoring (structureBuilders.ts + landmarkDressing.ts)
# ---------------------------------------------------------------------

static func _p(
	shape: String, extents: Vector3, pos: Vector3, color_hex: String,
	basis: Basis = Basis.IDENTITY, alpha: float = 1.0,
	flag: String = "", emissive_hex: String = "",
	emissive_intensity: float = 0.0
) -> Dictionary:
	var color := Color.html(color_hex)
	color.a = alpha
	var emissive := Color.BLACK
	if not emissive_hex.is_empty():
		emissive = Color.html(emissive_hex)
	return {
		"shape": shape, "extents": extents, "pos": pos,
		"basis": basis, "color": color, "alpha": alpha,
		"flag": flag, "emissive": emissive,
		"emissive_intensity": emissive_intensity,
	}


static func _torus(radius: float, tube: float) -> Vector3:
	return Vector3(
		2.0 * (radius + tube), 2.0 * (radius + tube), 2.0 * tube)


## Public part authoring for instance scenery (cavern shell,
## P5 batch 2) — one part-dictionary shape for all grown
## architecture, authored in one place.
static func part(
	shape: String, extents: Vector3, pos: Vector3, color_hex: String,
	basis: Basis = Basis.IDENTITY, alpha: float = 1.0,
	flag: String = "", emissive_hex: String = "",
	emissive_intensity: float = 0.0
) -> Dictionary:
	return _p(shape, extents, pos, color_hex, basis, alpha,
		flag, emissive_hex, emissive_intensity)


## Every part of one structure, structure-local. Dressing
## parts carry flag "dressing": their pos is already an
## anchor-relative world offset, so the view must not yaw them.
static func parts_for(structure: Dictionary) -> Array[Dictionary]:
	var type := String(structure["type"])
	var parts: Array[Dictionary] = []
	match type:
		"root_tile_floor":
			parts.append_array(_root_floor_parts())
		"heart_tile":
			parts.append_array(_heart_tile_parts())
		"chitin_glass_wall":
			parts.append_array(_chitin_wall_parts())
		"iris_slit_door":
			parts.append_array(_iris_door_parts())
		"bio_forge_station":
			parts.append(_p("cylinder", Vector3(2.0, 0.6, 2.0),
				Vector3(0, 0.3, 0), "f3f4f6"))
			parts.append(_p("sphere", Vector3(0.7, 0.7, 0.7),
				Vector3(0, 1.1, 0), "06b6d4",
				Basis.IDENTITY, 1.0, "", "06b6d4", 0.9))
		"cultivation_mound":
			parts.append(_p("cylinder", Vector3(2.0, 0.22, 2.0),
				Vector3(0, 0.11, 0), "1e3a34"))
		"vine_ladder":
			parts.append_array(_vine_ladder_parts())
		"cave_mouth":
			parts.append(_p("sphere", Vector3(4.75, 2.74, 4.18),
				Vector3(0, 0.55, 0), "57534e"))
			parts.append_array(_cave_dressing_parts(structure))
		"ruin_landmark":
			parts.append(_p("cylinder", Vector3(5.2, 0.28, 5.2),
				Vector3(0, 0.12, 0), "78716c"))
			parts.append_array(_ruin_dressing_parts(structure))
		"tender_husk":
			parts.append_array(_tender_husk_parts())
		"bone_fragment":
			parts.append_array(_bone_fragment_parts())
		"leviathan_ribs":
			parts.append_array(_leviathan_parts())
		"fulgurite":
			parts.append_array(_fulgurite_parts())
		"petrified_shroom":
			parts.append_array(_petrified_parts())
		"the_presence":
			parts.append_array(_presence_parts())
		"cave_exit":
			parts.append_array(_cave_exit_parts())
		"cave_descent":
			parts.append_array(_cave_descent_parts())
		"vine_shaft":
			parts.append_array(_vine_shaft_parts())
		"ruin_exit":
			parts.append_array(_ruin_exit_parts())
		"precursor_cache":
			parts.append_array(_precursor_cache_parts())
		"artifact_heart":
			parts.append_array(_artifact_heart_parts())
		"ruin_glyph":
			parts.append_array(_ruin_glyph_parts())
		"portal_ring":
			parts.append_array(_portal_ring_parts())
		"the_scar":
			parts.append_array(_the_scar_parts())
	return parts


## The portal home (structureBuilders cave_exit): standing
## ring of dark rock and violet light, translucent inner
## disc, rock base. Reads as "door" at a glance.
static func _cave_exit_parts() -> Array[Dictionary]:
	return [
		_p("torus", _torus(1.05, 0.14), Vector3(0, 1.35, 0),
			"44403c", Basis.IDENTITY, 1.0, "", "7c3aed", 0.55),
		_p("plane", Vector3(1.96, 1.96, 0.02), Vector3(0, 1.35, 0),
			"a855f7", Basis.IDENTITY, 0.32, "", "a855f7", 0.9),
		_p("sphere", Vector3(2.08, 0.72, 1.6), Vector3(0, 0.15, 0),
			"57534e"),
	]


## The shaft down (structureBuilders cave_descent): rock
## collar around a black pit, violet breath glowing up.
## Where the exit stands tall, the descent lies flat.
static func _cave_descent_parts() -> Array[Dictionary]:
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	var parts: Array[Dictionary] = [
		_p("torus", _torus(1.05, 0.17), Vector3(0, 0.1, 0),
			"44403c", flat, 1.0, "", "5b21b6", 0.5),
		_p("plane", Vector3(2.0, 0.02, 2.0), Vector3(0, 0.05, 0),
			"010103", Basis(Vector3.RIGHT, -PI * 0.5)),
		_p("plane", Vector3(1.24, 0.02, 1.24), Vector3(0, 0.08, 0),
			"7c3aed", Basis(Vector3.RIGHT, -PI * 0.5), 0.3,
			"", "7c3aed", 0.9),
	]
	for i in range(3):
		var a := float(i) / 3.0 * TAU + 0.5
		parts.append(_p("sphere", Vector3(0.84, 0.5, 0.84),
			Vector3(cos(a) * 1.3, 0.12, sin(a) * 1.3), "57534e"))
	return parts


## The vine shaft (structureBuilders vine_shaft): alien vine
## through a ceiling crack — exit stands, descent lies flat,
## the vine hangs. Trunk + tendrils + glow-leaves + crack.
static func _vine_shaft_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("sphere", Vector3(2.125, 0.765, 2.125),
			Vector3(0, 0.18, 0), "365314"),
		_p("cylinder", Vector3(0.43, 4.6, 0.43),
			Vector3(0, 2.3, 0), "365314",
			Basis(Vector3.BACK, 0.03)),
		_p("plane", Vector3(1.6, 1.6, 0.02), Vector3(0, 4.58, 0),
			"010103", Basis(Vector3.RIGHT, PI * 0.5)),
	]
	for i in range(3):
		var a := float(i) / 3.0 * TAU + 0.6
		parts.append(_p("cylinder", Vector3(0.13, 2.6, 0.13),
			Vector3(cos(a) * 0.3, 2.5, sin(a) * 0.3), "365314",
			Basis(Vector3.RIGHT, sin(a) * 0.35)
				* Basis(Vector3.BACK, cos(a) * 0.35)))
	for i in range(6):
		var a := float(i) / 6.0 * TAU + 0.3
		parts.append(_p("sphere", Vector3(0.32, 0.144, 0.512),
			Vector3(cos(a) * 0.34, 3.1 + float(i % 3) * 0.55,
				sin(a) * 0.34),
			"166534", Basis(Vector3.UP, -a), 1.0, "",
			"34d399", 0.85))
	return parts


static func _root_floor_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(_p("box", Vector3(2, 0.12, 2),
		Vector3(0, 0.06, 0), "5b4632"))
	# Raised root ridges crossing the slab (web tube curves
	# read as cylinder runs; representative).
	for ridge: Array in [[-0.38, 0.30], [0.05, -0.42], [0.62, 0.05]]:
		var a := Vector3(-1.16, 0.12, float(ridge[0]))
		var b := Vector3(1.16, 0.10, float(ridge[1]))
		parts.append(_run(a, b, 0.09, "4a3320"))
	parts.append(_p("sphere", Vector3(0.24, 0.12, 0.19),
		Vector3(0, 0.15, 0), "4a3320"))
	return parts


static func _heart_tile_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(_p("box", Vector3(2, 0.12, 2),
		Vector3(0, 0.06, 0), "5b4632"))
	# The organ: two lobes + tapered point, half-sunk, beating
	# (flag "heart" — the view swells it on the double-thump).
	parts.append(_p("sphere", Vector3(0.31, 0.31, 0.31),
		Vector3(-0.09, 0.45, 0), "b0211f",
		Basis.IDENTITY, 1.0, "heart", "7f1d1d", 0.18))
	parts.append(_p("sphere", Vector3(0.31, 0.31, 0.31),
		Vector3(0.09, 0.44, 0), "b0211f",
		Basis.IDENTITY, 1.0, "heart", "7f1d1d", 0.18))
	parts.append(_p("cone", Vector3(0.37, 0.40, 0.37),
		Vector3(0, 0.27, 0), "b0211f",
		Basis(Vector3.RIGHT, PI), 1.0, "heart", "7f1d1d", 0.18))
	for i in range(7):
		var a := float(i) / 7.0 * TAU
		parts.append(_run(
			Vector3(cos(a) * 0.30, 0.13, sin(a) * 0.30),
			Vector3(cos(a) * 0.94, 0.12, sin(a) * 0.94),
			0.04, "7f2d24"))
	parts.append(_p("torus", _torus(0.56, 0.04),
		Vector3(0, 0.125, 0), "881337",
		Basis(Vector3.RIGHT, PI / 2.0), 1.0, "", "f43f5e", 0.25))
	return parts


static func _chitin_wall_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-0.95, 0.95]:
		parts.append(_p("cylinder", Vector3(0.17, 2.42, 0.17),
			Vector3(sx, 1.21, 0), "8a5a1e"))
		for p in range(1, 7):
			parts.append(_p("torus", _torus(0.095, 0.03),
				Vector3(sx, 2.42 * float(p) / 7.0, 0),
				"6b4215" if p % 2 == 0 else "8a5a1e",
				Basis(Vector3.RIGHT, PI / 2.0)))
		for k in range(3):
			var a := -0.5 + float(k) * 0.5
			parts.append(_p("cone", Vector3(0.1, 0.34, 0.1),
				Vector3(sx + sin(a) * 0.16, 0.1, cos(a) * 0.16),
				"6b4215",
				Basis(Vector3(cos(a) * 0.7, 0, -sin(a) * 0.7)
					.normalized(), 0.7)))
	parts.append(_p("box", Vector3(1.8, 2.2, 0.1),
		Vector3(0, 1.2, 0), "38bdf8",
		Basis.IDENTITY, 0.65))
	return parts


static func _iris_door_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(_p("torus", Vector3(2.24, 0.857, 0.627),
		Vector3(0, 1.2, 0), "f3f4f6"))
	# Leaves read as one pink disc split by the view's slide:
	# two half-width discs flagged for the proximity pass.
	for side: Array in [["iris_l", -0.425], ["iris_r", 0.425]]:
		parts.append(_p("disc", Vector3(0.85, 1.7, 0.08),
			Vector3(float(side[1]), 1.2, 0), "ec4899",
			Basis(Vector3.RIGHT, PI / 2.0), 1.0, String(side[0]),
			"ec4899", 0.85))
	return parts


static func _vine_ladder_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-0.7, 0.7]:
		parts.append(_p("box", Vector3(0.07, 2.4, 0.07),
			Vector3(sx, 1.2, 0), "4d7c0f"))
	for i in range(6):
		parts.append(_p("cylinder", Vector3(0.06, 1.4, 0.06),
			Vector3(0, 0.3 + float(i) * 0.36, 0), "84cc16",
			Basis(Vector3.BACK, PI / 2.0), 1.0, "", "3f6212", 0.35))
	return parts


## A cylinder run between two points (web TubeGeometry kin).
static func _run(
	a: Vector3, b: Vector3, diameter: float, color_hex: String
) -> Dictionary:
	var mid := (a + b) * 0.5
	var dir := (b - a).normalized()
	var basis := Basis.looking_at(dir, Vector3.UP) \
		* Basis(Vector3.RIGHT, PI / 2.0)
	if absf(dir.y) > 0.99:
		basis = Basis.IDENTITY
	return _p("cylinder",
		Vector3(diameter, a.distance_to(b), diameter),
		mid, color_hex, basis)


## Cave dressing parts (landmarkDressing.ts buildCaveDressing):
## portal boulder + black dome + sigil rings, soil patch,
## rock lips, tall boulders, rubble, path stones, accents.
static func _cave_dressing_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var anchor: Vector2 = structure["local_position"]
	var facing := float(structure["rotation"])
	var out := Vector2(cos(facing), sin(facing))
	for piece: Dictionary in structure["cave"]["dressing"]:
		var at: Vector2 = piece["local_position"]
		var d := at - anchor
		var s := float(piece["scale"])
		var rot := float(piece["rotation"])
		var yaw := Basis(Vector3.UP, rot)
		match String(piece["type"]):
			"cave_mouth":
				var rock_at := d - out * 1.45
				parts.append(_p("sphere",
					Vector3(4.0, 4.2, 2.2),
					Vector3(rock_at.x, 1.45, rock_at.y), "6b6560",
					Basis(Vector3.UP, PI / 2.0 - facing),
					1.0, "dressing"))
				var dome_at := d - out * 0.3
				parts.append(_p("sphere",
					Vector3(2.88, 2.19, 1.27),
					Vector3(dome_at.x, 0.72, dome_at.y), "030303",
					Basis(Vector3.UP, PI / 2.0 - facing),
					1.0, "dressing"))
				# The sigil: emissive rings tangent to the rock
				# face (web canvas texture is a fidelity gap).
				var sigil_at := d - out * 0.28
				for ring: Array in [[1.15, 0.05], [0.92, 0.035]]:
					var ring_d := 2.0 * (float(ring[0])
						+ float(ring[1]))
					parts.append(_p("torus",
						Vector3(ring_d, float(ring[1]) * 7.14,
							ring_d * 0.28),
						Vector3(sigil_at.x, 1.5, sigil_at.y),
						"38bdf8",
						Basis(Vector3.UP, PI / 2.0 - facing),
						0.85, "dressing", "22d3ee", 0.9))
			"dark_soil_patch":
				parts.append(_p("disc",
					Vector3(4.2 * s, 0.04, 4.2 * s),
					Vector3(d.x, 0.03, d.y), "292019",
					Basis.IDENTITY, 1.0, "dressing"))
			"rock_lip":
				parts.append(_p("sphere",
					Vector3(1.9 * s, 1.9 * s, 1.9 * s),
					Vector3(d.x, 0.5 * s, d.y), "6b6560",
					yaw, 1.0, "dressing"))
			"boulder":
				parts.append(_p("sphere",
					Vector3(2.19 * s, 5.7 * s, 2.19 * s),
					Vector3(d.x, 1.25 * s, d.y), "6b6560",
					yaw, 1.0, "dressing"))
			"rubble":
				parts.append(_p("sphere",
					Vector3(0.8 * s, 0.8 * s, 0.8 * s),
					Vector3(d.x, 0.16, d.y), "44403c",
					yaw, 1.0, "dressing"))
			"heat_cracked_stone":
				parts.append(_p("sphere",
					Vector3(1.6 * s, 1.6 * s, 1.6 * s),
					Vector3(d.x, 0.42 * s, d.y), "571f1f",
					yaw, 1.0, "dressing", "7c2d12", 0.25))
			"path_stone":
				parts.append(_p("cylinder",
					Vector3(1.24 * s, 0.09, 1.24 * s),
					Vector3(d.x, 0.045, d.y), "9c958c",
					yaw, 1.0, "dressing"))
			"glow_fungus_cluster", "glow_spore_cluster":
				var glow_hex := "a855f7"
				if String(piece["type"]) == "glow_spore_cluster":
					glow_hex = "06b6d4"
				for i in range(3):
					var r := (0.09 + float(i) * 0.035) * 2.0 * s
					parts.append(_p("sphere", Vector3(r, r, r),
						Vector3(d.x + float(i - 1) * 0.22,
							(0.12 + float(i) * 0.09) * s,
							d.y + (0.14 if i % 2 == 0 else -0.12)),
						glow_hex, Basis.IDENTITY, 1.0,
						"dressing", glow_hex, 0.85))
			"reed_cluster":
				for i in range(4):
					parts.append(_p("cylinder",
						Vector3(0.09 * s, (1.1 + float(i) * 0.12) * s,
							0.09 * s),
						Vector3(d.x + (float(i) - 1.5) * 0.16,
							0.55 * s, d.y + (0.1 if i % 2 == 0 else -0.1)),
						"3f6212",
						Basis(Vector3.BACK, (float(i) - 1.5) * 0.06),
						1.0, "dressing"))
			"ember_vent":
				parts.append(_p("cone",
					Vector3(0.64 * s, 0.7 * s, 0.64 * s),
					Vector3(d.x, 0.3 * s, d.y), "44403c",
					Basis.IDENTITY, 1.0, "dressing"))
				parts.append(_p("sphere",
					Vector3(0.26 * s, 0.26 * s, 0.26 * s),
					Vector3(d.x, 0.62 * s, d.y), "f59e0b",
					Basis.IDENTITY, 1.0, "dressing",
					"f59e0b", 0.8))
	return parts


## Ruin dressing + gate (landmarkDressing.ts buildRuinDressing):
## fate-tinted stone, gate pillars + lintel + threshold above
## traces. Stone color = grey lerped 0.38 toward fate tint.
static func _ruin_dressing_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var anchor: Vector2 = structure["local_position"]
	var facing := float(structure["rotation"])
	var ruin: Dictionary = structure["ruin"]
	var tint := Color.html(String(FATE_STYLES[ruin["fate"]][1]))
	var stone := Color.html("8a8378").lerp(tint, 0.38)
	var stone_hex := stone.to_html(false)
	var dark_hex := (stone * 0.62).to_html(false)
	for piece: Dictionary in ruin["dressing"]:
		var d: Vector2 = Vector2(piece["local_position"]) - anchor
		var s := float(piece["scale"])
		var rot := float(piece["rotation"])
		match String(piece["type"]):
			"pillar":
				parts.append(_p("box",
					Vector3(0.72, 2.6, 0.72) * s,
					Vector3(d.x, 1.3 * s - 0.18, d.y), stone_hex,
					Basis(Vector3.UP, rot), 1.0, "dressing"))
			"toppled_pillar":
				parts.append(_p("box",
					Vector3(0.72, 2.6, 0.72) * s,
					Vector3(d.x, 0.36 * s, d.y), dark_hex,
					Basis(Vector3.UP, rot)
						* Basis(Vector3.BACK, PI / 2.0 - 0.06),
					1.0, "dressing"))
			"wall_stub":
				parts.append(_p("box",
					Vector3(1.9, 0.95, 0.5) * s,
					Vector3(d.x, 0.42 * s, d.y), stone_hex,
					Basis(Vector3.UP, rot), 1.0, "dressing"))
			"arch_fragment":
				parts.append(_p("box",
					Vector3(1.5, 0.42, 0.55) * s,
					Vector3(d.x, 0.24 * s, d.y), dark_hex,
					Basis(Vector3.UP, rot), 1.0, "dressing"))
			"shard":
				parts.append(_p("cone",
					Vector3(0.64, 1.15, 0.64) * s,
					Vector3(d.x, 0.5 * s, d.y), stone_hex,
					Basis(Vector3.UP, rot), 1.0, "dressing"))
			"rubble":
				parts.append(_p("sphere",
					Vector3(1.0, 0.55, 1.0) * s,
					Vector3(d.x, 0.22 * s, d.y), dark_hex,
					Basis(Vector3.UP, rot), 1.0, "dressing"))
	if String(ruin["tier"]) != "traces":
		var perp := Vector2(-sin(facing), cos(facing))
		var fwd := Vector2(cos(facing), sin(facing))
		for side_sign: float in [-1.0, 1.0]:
			var at := perp * 1.7 * side_sign + fwd * 0.4
			parts.append(_p("box", Vector3(0.78, 3.1, 0.78),
				Vector3(at.x, 1.38, at.y), stone_hex,
				Basis.IDENTITY, 1.0, "dressing"))
		var lintel_at := fwd * 0.4
		parts.append(_p("box", Vector3(0.62, 0.55, 4.3),
			Vector3(lintel_at.x, 3.05, lintel_at.y), dark_hex,
			Basis(Vector3.UP, PI / 2.0 - facing), 1.0, "dressing"))
		var threshold_at := fwd * 0.95
		parts.append(_p("box", Vector3(1.15, 0.22, 2.6),
			Vector3(threshold_at.x, 0.1, threshold_at.y), dark_hex,
			Basis(Vector3.UP, PI / 2.0 - facing), 1.0, "dressing"))
	return parts


static func _tender_husk_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(_p("box", Vector3(0.35, 0.3, 4.4),
		Vector3(0, 1.55, 0), "8a7f63"))
	for i in range(6):
		var t := float(i) / 5.0
		var radius := 1.5 - t * 0.55
		var z := -1.9 + float(i) * 0.72
		if i == 2 or i == 4:
			parts.append(_p("torus",
			Vector3(radius * 2.18, radius * 2.18, radius * 0.61),
				Vector3(0.9, 0.4, z), "d6cdb4",
				Basis(Vector3.UP, PI / 2.0)
					* Basis(Vector3.BACK, 0.5)))
			continue
		parts.append(_p("torus",
			Vector3(radius * 2.18, radius * 2.18, radius * 0.61),
			Vector3(0, 0.25, z), "d6cdb4",
			Basis(Vector3.UP, PI / 2.0)))
	parts.append(_p("sphere", Vector3(1.7, 1.7, 1.7),
		Vector3(0, 1.35, 2.35), "d6cdb4",
		Basis(Vector3.RIGHT, 0.5)))
	parts.append(_p("box", Vector3(0.7, 0.18, 0.9),
		Vector3(0, 0.55, 2.6), "8a7f63",
		Basis(Vector3.RIGHT, 0.25)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.3, 1.3]:
			parts.append(_p("cylinder", Vector3(0.15, 1.5, 0.15),
				Vector3(sx * 0.75, 0.75, sz), "8a7f63",
				Basis(Vector3.BACK, sx * 0.18)))
	return parts


static func _bone_fragment_parts() -> Array[Dictionary]:
	return [
		_p("torus", _torus(0.85, 0.08), Vector3(0, -0.15, 0),
			"e2dac6", Basis(Vector3.UP, PI / 2.0)),
		_p("box", Vector3(0.7, 0.14, 0.22), Vector3(0.5, 0.08, 0.4),
			"e2dac6", Basis(Vector3.UP, 0.7)),
		_p("box", Vector3(0.45, 0.12, 0.18),
			Vector3(-0.45, 0.06, -0.3), "e2dac6",
			Basis(Vector3.UP, -0.4)),
	]


static func _leviathan_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for i in range(7):
		var t := float(i) / 6.0
		var radius := 5.2 + sin(t * PI) * 2.1
		var z := -9.0 + float(i) * 3.0
		parts.append(_p("torus", _torus(radius, 0.32),
			Vector3(0, -1.6, z), "e6dfca",
			Basis(Vector3.UP, PI / 2.0)))
		parts.append(_p("cylinder", Vector3(2.1, 0.7, 2.1),
			Vector3(0, 0.1, z), "a3987c"))
	parts.append(_p("sphere", Vector3(4.42, 3.9, 7.02),
		Vector3(0, 1.2, 11.5), "e6dfca"))
	parts.append(_p("box", Vector3(2.6, 0.5, 4.2),
		Vector3(0, 0.25, 12.5), "a3987c",
		Basis(Vector3.RIGHT, 0.12)))
	return parts


static func _fulgurite_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for i in range(5):
		var a := float(i) / 5.0 * TAU + 0.4
		parts.append(_p("cone",
			Vector3(0.18, 0.7 + float(i % 3) * 0.25, 0.18),
			Vector3(cos(a) * 0.28, 0.35, sin(a) * 0.28), "f5c35c",
			Basis(Vector3(sin(a) * 0.35, 0, cos(a) * 0.35)
				.normalized(), 0.35),
			1.0, "", "d97706", 0.35))
	parts.append(_p("cylinder", Vector3(1.3, 0.14, 1.3),
		Vector3(0, 0.05, 0), "57534e"))
	return parts


static func _petrified_parts() -> Array[Dictionary]:
	return [
		_p("cylinder", Vector3(1.9, 3.4, 1.9),
			Vector3(0, 1.7, 0), "8f8a94"),
		_p("sphere", Vector3(3.8, 2.36, 3.8),
			Vector3(0, 3.35, 0), "8f8a94"),
		_p("cylinder", Vector3(3.1, 0.16, 3.1),
			Vector3(0, 3.3, 0), "625d6b"),
		_p("box", Vector3(0.8, 0.5, 0.6),
			Vector3(1.3, 0.25, 0.7), "625d6b",
			Basis(Vector3.UP, 0.6)),
	]


## The Presence (structureBuilders verbatim): seven pale
## standing stones, the heart-growth trunk, its crown, five
## glowing orbs. Interaction is the Answer road seam.
static func _presence_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for i in range(7):
		var a := float(i) / 7.0 * TAU
		parts.append(_p("cylinder",
			Vector3(0.68, 2.2 + float(i % 3) * 0.35, 0.68),
			Vector3(cos(a) * 2.6, 1.1, sin(a) * 2.6), "d6d3cd"))
	parts.append(_p("cylinder", Vector3(1.3, 2.9, 1.3),
		Vector3(0, 1.45, 0), "3f6212",
		Basis.IDENTITY, 1.0, "", "65a30d", 0.35))
	parts.append(_p("sphere", Vector3(2.1, 1.58, 2.1),
		Vector3(0, 3.3, 0), "4d7c0f",
		Basis.IDENTITY, 1.0, "", "84cc16", 0.4))
	for i in range(5):
		var a := float(i) / 5.0 * TAU + 0.5
		parts.append(_p("sphere", Vector3(0.26, 0.26, 0.26),
			Vector3(cos(a) * 1.5, 2.2 + float(i % 2) * 0.5,
				sin(a) * 1.5), "365314",
			Basis.IDENTITY, 1.0, "", "a3e635", 1.3))
	return parts


## The threshold back out (structureBuilders ruin_exit): two
## stone pillars — the right one shorter, time did that — a
## tilted lintel, a teal shimmer plane, a slab underfoot.
## Reads as a doorway at a glance, P5 batch 3.
static func _ruin_exit_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("box", Vector3(1.9, 0.16, 1.1), Vector3(0, 0.08, 0),
			"8a8378"),
		_p("box", Vector3(0.42, 2.7, 0.42),
			Vector3(-0.85, 1.35, 0), "8a8378",
			Basis(Vector3.BACK, 0.03)),
		_p("box", Vector3(0.42, 2.25, 0.42),
			Vector3(0.85, 1.125, 0), "8a8378",
			Basis(Vector3.BACK, -0.05)),
		_p("box", Vector3(2.1, 0.38, 0.5),
			Vector3(-0.05, 2.78, 0), "8a8378",
			Basis(Vector3.BACK, 0.1)),
		_p("plane", Vector3(1.3, 2.35, 0.02),
			Vector3(0, 1.28, 0), "2dd4bf",
			Basis.IDENTITY, 0.28, "", "2dd4bf", 0.9),
	]
	for i in range(3):
		parts.append(_p("sphere", Vector3(0.52, 0.52, 0.52),
			Vector3(-1.15 + float(i) * 1.1, 0.13,
				0.72 - float(i % 2) * 1.35), "78716c"))
	return parts


## A precursor coffer (structureBuilders precursor_cache):
## stone box, heavier lid, one cyan seam of light where the
## two meet. Loot roll is the tools-slice seam.
static func _precursor_cache_parts() -> Array[Dictionary]:
	return [
		_p("box", Vector3(0.95, 0.55, 0.68),
			Vector3(0, 0.28, 0), "57534e"),
		_p("box", Vector3(1.05, 0.2, 0.76),
			Vector3(0, 0.65, 0), "44403c"),
		_p("box", Vector3(1.0, 0.06, 0.72),
			Vector3(0, 0.55, 0), "67e8f9",
			Basis.IDENTITY, 1.0, "", "67e8f9", 1.2),
		_p("box", Vector3(0.18, 0.3, 0.08),
			Vector3(0, 0.45, 0.36), "a8a29e"),
	]


## The artifact heart (structureBuilders artifact_heart):
## tapered pedestal, a rose octahedron turning above it
## (flag "heart" — the view swells it on the double-thump,
## same pulse law as the heart tile), three shardlets.
static func _artifact_heart_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(0.84, 0.95, 0.84),
			Vector3(0, 0.48, 0), "57534e"),
		_p("torus", _torus(0.46, 0.05), Vector3(0, 0.98, 0),
			"881337", Basis(Vector3.RIGHT, PI * 0.5), 1.0, "",
			"fb7185", 0.6),
		_p("sphere", Vector3(0.62, 0.84, 0.62),
			Vector3(0, 1.5, 0), "fb7185",
			Basis.IDENTITY, 1.0, "heart", "fb7185", 1.1),
	]
	for i in range(3):
		var a := float(i) / 3.0 * TAU + 0.4
		parts.append(_p("sphere", Vector3(0.16, 0.24, 0.16),
			Vector3(cos(a) * 0.55, 1.28 + float(i) * 0.18,
				sin(a) * 0.55), "fda4af",
			Basis.IDENTITY, 1.0, "heart", "fb7185", 0.8))
	return parts


## A glyph stone (structureBuilders ruin_glyph): rubble base,
## leaning tablet, three indigo script bars. The lore line it
## carries is the quest seam (ruin_feature fate/band).
static func _ruin_glyph_parts() -> Array[Dictionary]:
	var lean := Basis(Vector3.RIGHT, -0.28)
	var parts: Array[Dictionary] = [
		_p("sphere", Vector3(1.1, 0.55, 0.9),
			Vector3(0, 0.16, 0), "78716c"),
		_p("box", Vector3(0.78, 1.15, 0.18),
			Vector3(0, 0.78, 0), "8a8378", lean),
	]
	for i in range(3):
		parts.append(_p("box",
			Vector3(0.5 - float(i) * 0.08, 0.07, 0.04),
			Vector3(0, 1.08 - float(i) * 0.26, 0.13),
			"a5b4fc", lean, 1.0, "", "a5b4fc", 1.0))
	return parts


## The station ring (structureBuilders portal_ring): broken
## pillars, a violet torus hanging in the frame, a dark disc
## where the road would open, rootwood lintel, stonelets.
## Repair is the Departure quest seam — census shape only.
static func _portal_ring_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("box", Vector3(0.55, 3.1, 0.55),
			Vector3(-1.55, 1.55, 0), "57534e",
			Basis(Vector3.BACK, 0.04)),
		_p("box", Vector3(0.55, 2.6, 0.55),
			Vector3(1.55, 1.3, 0), "57534e",
			Basis(Vector3.BACK, -0.06)),
		_p("box", Vector3(0.8, 0.5, 0.8),
			Vector3(-1.55, 0.25, 0), "44403c"),
		_p("box", Vector3(0.8, 0.5, 0.8),
			Vector3(1.55, 0.25, 0), "44403c"),
		_p("box", Vector3(3.7, 0.42, 0.6),
			Vector3(0, 3.28, 0), "365314",
			Basis(Vector3.BACK, 0.05)),
		_p("torus", _torus(1.15, 0.13), Vector3(0, 1.85, 0),
			"a78bfa", Basis.IDENTITY, 1.0, "", "a78bfa", 1.1),
		_p("plane", Vector3(2.1, 2.1, 0.02),
			Vector3(0, 1.85, 0), "0b0714",
			Basis.IDENTITY, 0.82),
	]
	for i in range(5):
		var a := float(i) / 5.0 * TAU + 0.3
		parts.append(_p("sphere", Vector3(0.34, 0.34, 0.34),
			Vector3(cos(a) * 1.9, 0.17, sin(a) * 1.9),
			"78716c"))
	return parts


## The Scar (structureBuilders the_scar): eight black-glass
## shards around a dark wound disc, red cracks of light.
## Motive/descent are the Departure quest seam.
static func _the_scar_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("plane", Vector3(2.6, 0.02, 2.6),
			Vector3(0, 0.04, 0), "0a0505",
			Basis(Vector3.RIGHT, -PI * 0.5), 0.9),
	]
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		var height := 0.9 + float(i % 3) * 0.45
		var tilt_axis := Vector3(cos(a), 0.0, -sin(a))
		parts.append(_p("cone",
			Vector3(0.34, height, 0.34),
			Vector3(cos(a) * 0.85, height * 0.42, sin(a) * 0.85),
			"111827", Basis(tilt_axis, 0.32)))
		parts.append(_p("box", Vector3(0.05, height * 0.7, 0.05),
			Vector3(cos(a) * 0.72, height * 0.4, sin(a) * 0.72),
			"dc2645", Basis(tilt_axis, 0.32), 1.0, "",
			"dc2645", 1.2))
	return parts
