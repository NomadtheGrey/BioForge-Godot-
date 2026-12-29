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
##     exit anchor +2 m facing; lantern flower tended only where residents used
##     the door; look rebuilt 2026-12-28 nine-point
##     package — natural hole in rocky turf rise,
##     diagonal stones, path round, purple/warm/cyan
##     light order, old saves render the new mouth)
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
## PLAYER-GROWN (recipes/placement) — slice 8 batch 5
##   LANDED 2026-12-13: floors/walls/panes/doors, hearthpod,
##   lantern post, spore_canopy, turret, storage_pod,
##   sample_rack, furniture (table/stool/rug/shelf/bed),
##   banner_post, culture_vat, biotunnel_mouth,
##   bone_chime_sentinel, planter, mycologist_wall,
##   slumber_husk. Placement/storage law lives in
##   world/base_office.gd + items/storage.gd; parts for the
##   whole grown set are authored here. Clarissa's pens
##   LANDED 2026-12-14 (holding_pen ring + trough, briar
##   fence/gate panels); pen law lives in
##   world/pen_office.gd. Player's Hand LANDED
##   2026-12-14 (calling_bloom + bitterthorn_ward);
##   dial law lives in world/hand_office.gd.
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
## back; edge panels are boxes (half 1.25 x 0.35, player
## radius 0.42); discs per type (cave_mouth 1.3, ruin gate
## 0.8/1.6/2.1 by tier, forge 1.15, presence 0.9, default
## 0.5); doors pass above 65% open; story level scopes all
## of it (STORY_HEIGHT 2.5). Fauna meet only edge panels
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

## THE BUILDING INCREMENT (Adam 2026-12-21, building
## standard pinned 2026-12-17): one 2.5 m module governs
## the whole grown architecture — wall/socket panels
## 2.5x2.5, floor slab 2.5x2.5x0.1, story 2.5, placement
## grid 2.5. BUILD_CELL is the single home; base_office
## reads it as CELL_SIZE. The old web-parity 2.0 m cell /
## 2.4 m story is retired: new placements snap to 2.5,
## existing saves keep their stored positions untouched
## (no SAVE_FORMAT_VERSION bump; old pieces simply stand
## where they were grown, off the new grid).
const BUILD_CELL := 2.5
const STORY_HEIGHT := 2.5
const PLAYER_RADIUS := 0.42
const WORLD_BOUNDARY := 48.0
const IRIS_DOOR_TRIGGER_RADIUS := 2.5

## THE STORY INDEX (Adam 2026-12-27): placed floors —
## and the walls/doors standing with them — seat at
## clean story increments 0, 2.5, 5.0, ... (and -2.5
## below), never at whatever random height their own
## centre ground happens to be. Height is derived
## from the story index ONLY: a piece's stored level
## IS its absolute story index, assigned once when
## it is placed (ground placement takes the index
## closest to the ground there; stacking, ceiling,
## base-panel, and ladder verbs inherit the target
## piece's index, plus one where they rise). No
## reader re-derives height from ground, so a wall
## and the floor beside it cannot disagree, and the
## iris step matches its floor. The terrace answers
## the burial fear: terrain under a ground-story
## floor flattens to its index height
## (BioForgeTerrain.flattened_grid), so the starter
## pad's ground pulls down to 0 and the one-cell
## apron banks back up to country. STORY_HEIGHT
## stays the pinned 2.5 m module (2026-12-21), not
## the retired web 2.4 m story, so indexed floors
## and 2.5 m walls stay flush story over story.
## Records grown before the index law carry no
## story_indexed flag; their index derives from
## ground + level exactly as the old snap seated
## them, so old builds do not move.
const STORY_DATUM_Y := 0.0
## Build pieces that always snap, placed or starter:
## floors, edge panels, ladder, rug, canopy. Anything
## player-placed snaps too (furniture sits on the
## snapped floor, not on its own ground); world-dealt
## landmarks (cave mouths, ruins, Presence) keep
## seating on their own ground.
const STORY_SNAP_TYPES: Array[String] = [
	"root_tile_floor", "heart_tile", "chitin_glass_wall",
	"iris_slit_door", "rootweave_wall", "saltglass_pane",
	"pen_fence", "pen_gate", "vine_ladder", "woven_rug",
	"spore_canopy",
]


## The story index closest to a height. Pure; used
## at placement time and for legacy records, never
## to re-derive a placed piece's height.
static func story_index_for_height(height: float) -> int:
	return roundi(
		(height - STORY_DATUM_Y) / STORY_HEIGHT)


## Height of a story index — the only height law
## placed pieces have.
static func story_y(index: int) -> float:
	return STORY_DATUM_Y + float(index) * STORY_HEIGHT


## Closest clean increment to a height.
static func snapped_story_y(height: float) -> float:
	return story_y(story_index_for_height(height))


## Does this record seat on the story ladder?
static func snaps_to_story(structure: Dictionary) -> bool:
	if bool(structure.get("player_placed", false)):
		return true
	if String(structure.get("id", "")).begins_with(
			"struct_start_"):
		return true
	return String(structure.get("type", "")) \
		in STORY_SNAP_TYPES


## Does this record's level already speak story
## index? Pieces born under the index law are
## stamped story_indexed; the starter homestead is
## index 0 by construction.
static func is_story_indexed(structure: Dictionary) -> bool:
	if bool(structure.get("story_indexed", false)):
		return true
	return String(structure.get("id", "")).begins_with(
		"struct_start_")


## The story index a snapped piece stands on.
## Indexed records answer from their stored level
## alone; legacy records derive the index the old
## ground snap would have seated them on, so their
## height does not move under the new law.
static func story_index_of(
	structure: Dictionary, ground_y: float
) -> int:
	var level := int(structure.get("level", 0))
	if is_story_indexed(structure):
		return level
	return story_index_for_height(
		ground_y + float(level) * STORY_HEIGHT)


## THE seating read: base Y for a structure. Snapped
## pieces derive height from their story index
## only — ground_y is asked solely to derive a
## legacy record's index. Dealt landmarks ride
## their own ground. Rendering, solids, ghost, aim,
## ladder, lights, and model drop-ins all ask here,
## so no reader can disagree with the piece it
## addresses.
static func seat_y(
	structure: Dictionary, ground_y: float
) -> float:
	var level := int(structure.get("level", 0))
	if snaps_to_story(structure):
		return story_y(story_index_of(structure, ground_y))
	return ground_y + float(level) * STORY_HEIGHT


## Seat Y for a piece not yet placed (ghost/spot):
## the spot's level is the story index it will be
## born with, and height derives from that index
## only. Ground is not consulted.
static func seat_y_for_placement(
	_ground_y: float, story_index: int
) -> float:
	return story_y(story_index)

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
	[0.0, 0.0, 1.4], [2.5, 0.0, 1.4], [0.0, 2.5, 1.4],
	[2.5, 2.5, 1.4], [0.0, -1.25, 1.2], [2.5, -1.25, 1.2],
	[5.0, 5.0, 1.5], [-5.0, 0.0, 1.4],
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


## INITIAL_STRUCTURES re-dealt on the 2.5 m module
## (Adam 2026-12-21; web dealt it on 2.0 m centres, where
## the 2.5 m iris panel overlapped the chitin wall): heart
## tile at the pad's heart cell, three root floors, wall +
## iris door flush on the north edge, forge, mound.
static func _starter_homestead() -> Array[Dictionary]:
	var dealt: Array[Dictionary] = [
		_record("struct_start_heart_tile", "heart_tile",
			Vector2(0, 0), 0.0, 0, 100),
		_record("struct_start_floor_2", "root_tile_floor",
			Vector2(BUILD_CELL, 0), 0.0, 0, 100),
		_record("struct_start_floor_3", "root_tile_floor",
			Vector2(0, BUILD_CELL), 0.0, 0, 100),
		_record("struct_start_floor_4", "root_tile_floor",
			Vector2(BUILD_CELL, BUILD_CELL), 0.0, 0, 100),
		_record("struct_start_wall_1", "chitin_glass_wall",
			Vector2(0, -BUILD_CELL * 0.5), 0.0, 0, 150),
		_record("struct_start_door", "iris_slit_door",
			Vector2(BUILD_CELL, -BUILD_CELL * 0.5),
			0.0, 0, 120),
		_record("struct_start_forge", "bio_forge_station",
			Vector2(2.0 * BUILD_CELL, 2.0 * BUILD_CELL),
			0.0, 0, 250),
		_record("struct_start_mound", "cultivation_mound",
			Vector2(-2.0 * BUILD_CELL, 0), 0.0, 0, 80),
	]
	# Immersion pin (Adam 2026-12-21): the starter iris
	# is the door Jonah came through, grown shut by a
	# country that healed a portal not knowing it was a
	# door. Closed, not locked, not revertible — see
	# BioForgeImmersion.door_target.
	for record: Dictionary in dealt:
		if String(record["id"]) == "struct_start_door":
			record["arrival_iris"] = true
	return dealt


static func _record(
	id: String, type: String, pos: Vector2, rotation: float,
	level: int, health: int
) -> Dictionary:
	return {
		"id": id, "type": type, "local_position": pos,
		"rotation": rotation, "level": level,
		"health": health, "max_health": health,
		"door_open": 0.0,
		"grid": Vector2i(roundi(pos.x / BUILD_CELL),
			roundi(pos.y / BUILD_CELL)),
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


## Residents' lantern flower (nine-point package
## points 5+7, 2026-12-28): the old glow-spore ring
## collared every mouth in cyan and is retired. In
## its place, only where residents used the door, a
## tended clump of forge_bloom — a warm world species
## — stands on the warm side only, opposite the
## cave's dim fungus wall. Its pooled warm light
## (light_pool forge_bloom row) sits second to the
## mouth's purple. The eye is not dealt here: rare,
## hand-placed, never every cave.
static func _deal_cave_flora(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora: Array, mouths: Array
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mouth: Dictionary in mouths:
		if not cave_lantern_tended(mouth):
			continue
		var slot := cave_enticing_slot(mouth)
		var pos: Vector2 = slot["local_position"]
		if absf(pos.x) > 48.0 or absf(pos.y) > 48.0:
			continue
		var rng := _web_stream(world_seed,
			"cave:lantern:" + String(mouth.get("id", "")), coords)
		# A tended clump, not a lone specimen: three
		# blooms in the one bed, warm side only.
		for i in range(3):
			var jittered := pos + Vector2(
				(rng.next_float() - 0.5) * 0.9,
				(rng.next_float() - 0.5) * 0.9)
			out.append({
				"id": "flora_cave_lantern_" + str(coords.x) + "_"
					+ str(coords.y) + "_" + str(out.size()),
				"species": "forge_bloom",
				"local_position": jittered,
				"rotation": rng.next_float() * TAU,
				"scale": 1.05 + rng.next_float() * 0.35,
				"def": BioForgeSpeciesData.flora_def("forge_bloom"),
			})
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
			var pos := Vector2(cell.x * BUILD_CELL,
				cell.y * BUILD_CELL)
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
				Vector2(cell.x * BUILD_CELL,
					cell.y * BUILD_CELL), 0.0, 1, 200))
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
	var radii := {
		"bio_forge_station": 1.15,
		"tamed_snap_trap_turret": 0.6,
		"lantern_fern_post": 0.35,
		"banner_post": 0.3, "bone_chime_sentinel": 0.3,
		"root_stool": 0.3, "planter": 0.4,
		"mycologist_wall": 0.9, "slumber_husk": 0.6,
		"portal_ring": 1.3, "the_presence": 0.9,
		"deep_biotunnel_mouth": 1.5, "memorial": 0.0,
		"root_bed": 0.85, "hearthpod": 0.55,
		"cave_mouth": 1.3,
		# The pen's trough heart blocks; its ring is
		# kept ground, walked over like a floor.
		"holding_pen": 0.7,
		"calling_bloom": 0.45, "bitterthorn_ward": 0.45,
	}
	if radii.has(type):
		return float(radii[type])
	if type == "ruin_landmark":
		var tier := String(structure.get("ruin", {})
			.get("tier", ""))
		var by_tier := {"traces": 0.8, "small": 1.6}
		return float(by_tier.get(tier, 2.1))
	return 0.5


## Is this exact point blocked for a standing player?
## (isPositionBlocked; flora never blocks, Adam's ruling.)
## player_level is a story index; ground_y (the ground
## under the point, when the caller knows it) derives
## legacy records' indices so a pre-index wall on a
## hillside still blocks the story it stands on.
static func is_position_blocked(
	pos: Vector2, structures: Array, player_level: int = 0,
	ground_y: float = -9999.0
) -> bool:
	for structure: Dictionary in structures:
		var story := int(structure.get("level", 0))
		if ground_y > -9000.0 and snaps_to_story(structure):
			story = story_index_of(structure, ground_y)
		if story != player_level:
			continue
		var type := String(structure["type"])
		if DOORS.has(type) \
				and float(structure.get("door_open", 0.0)) > 0.65:
			continue
		var radius := obstacle_radius(structure)
		if radius < -1.5:
			var rotated := absf(sin(float(structure["rotation"]))) > 0.7
			var half_w := BUILD_CELL * 0.5
			var half_d := 0.35
			if rotated:
				half_w = 0.35
				half_d = BUILD_CELL * 0.5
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
	skip_identity: bool = false, ground_y: float = -9999.0
) -> Vector2:
	var clamped := Vector2(
		clampf(pos.x, -WORLD_BOUNDARY, WORLD_BOUNDARY),
		clampf(pos.y, -WORLD_BOUNDARY, WORLD_BOUNDARY))
	if not skip_identity \
			and not is_position_blocked(
				clamped, structures, player_level, ground_y):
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
					candidate, structures, player_level,
					ground_y):
				return candidate
		r += 1.0
	return Vector2(9999.0, 9999.0)


## Fauna barrier (collision.ts resolveFaunaPanelStep):
## creatures meet edge panels as the player does; push out
## along the shallower penetration. Ground story only —
## the story index closest to the ground under the
## creature, so a hillside wall at index 2 still bars
## the country it stands in. Legacy panels derive
## their index from that same ground.
static func resolve_fauna_panel_step(
	pos: Vector2, radius: float, structures: Array,
	ground_y: float = -9999.0
) -> Vector2:
	var ground_story := 0
	if ground_y > -9000.0:
		ground_story = story_index_for_height(ground_y)
	var out := pos
	for structure: Dictionary in structures:
		var type := String(structure["type"])
		if not EDGE_PANELS.has(type):
			continue
		var story := int(structure.get("level", 0))
		if ground_y > -9000.0:
			story = story_index_of(structure, ground_y)
		if story != ground_story:
			continue
		if DOORS.has(type) \
				and float(structure.get("door_open", 0.0)) > 0.65:
			continue
		var rotated := absf(sin(float(structure["rotation"]))) > 0.7
		var half_w := BUILD_CELL * 0.5
		var half_d := 0.35
		if rotated:
			half_w = 0.35
			half_d = BUILD_CELL * 0.5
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
	# Keeper-model drop-in (2026-12-20): modeled kinds
	# wear their GLB (world/model_dropin.gd spawns it);
	# primitive dress stands down so the two never stack.
	# The placement ghost (id "ghost", world_view set_ghost)
	# reads parts too: it keeps the primitive dress, sized
	# to the 2.5 m module, so a modeled kind ghosts its
	# footprint honestly instead of ghosting empty
	# (2026-12-21; the GLB itself is not ghosted).
	if BioForgeModelLibrary.has_model(type) \
			and String(structure.get("id", "")) != "ghost":
		return []
	# Data-table dispatch (Law 7 draft): one row per kind,
	# no switch over the census. Player-grown rows landed
	# batch 5; world/instance rows are P5's.
	var builders := {
		"root_tile_floor": func() -> Array: return _root_floor_parts(),
		"heart_tile": func() -> Array: return _heart_tile_parts(),
		"chitin_glass_wall": func() -> Array: return _chitin_wall_parts(),
		"rootweave_wall": func() -> Array: return _rootweave_parts(),
		"saltglass_pane": func() -> Array: return _saltglass_parts(),
		"iris_slit_door": func() -> Array: return _iris_door_parts(),
		"bio_forge_station": func() -> Array: return _forge_parts(),
		"cultivation_mound": func() -> Array: return _mound_parts(structure),
		"vine_ladder": func() -> Array: return _vine_ladder_parts(),
		"spore_canopy": func() -> Array: return _canopy_parts(),
		"woven_rug": func() -> Array: return _rug_parts(),
		"lantern_fern_post": func() -> Array: return _lantern_post_parts(),
		"tamed_snap_trap_turret": func() -> Array: return _turret_parts(),
		"root_table": func() -> Array: return _table_parts(),
		"root_stool": func() -> Array: return _stool_parts(),
		"root_shelf": func() -> Array: return _shelf_parts(),
		"root_bed": func() -> Array: return _bed_parts(),
		"hearthpod": func() -> Array: return _hearthpod_parts(),
		"banner_post": func() -> Array: return _banner_parts(structure),
		"bone_chime_sentinel": func() -> Array: return _sentinel_parts(),
		"planter": func() -> Array: return _planter_parts(structure),
		"mycologist_wall": func() -> Array: return _wall_parts(structure),
		"slumber_husk": func() -> Array: return _husk_parts(),
		"storage_pod": func() -> Array: return _storage_pod_parts(structure),
		"sample_rack": func() -> Array: return _sample_rack_parts(),
		"culture_vat": func() -> Array: return _vat_parts(structure),
		"holding_pen": func() -> Array: return _pen_parts(structure),
		"calling_bloom": func() -> Array: return _calling_bloom_parts(),
		"bitterthorn_ward": func() -> Array: return _bitterthorn_parts(),
		"pen_fence": func() -> Array: return _pen_fence_parts(),
		"pen_gate": func() -> Array: return _pen_gate_parts(),
		"biotunnel_mouth": func() -> Array: return _tunnel_parts(1.0),
		"deep_biotunnel_mouth": func() -> Array: return _tunnel_parts(1.45),
		"memorial": func() -> Array: return _memorial_parts(),
		"cave_mouth": func() -> Array: return _cave_mouth_parts(structure),
		"ruin_landmark": func() -> Array: return _ruin_parts(structure),
		"tender_husk": func() -> Array: return _tender_husk_parts(),
		"bone_fragment": func() -> Array: return _bone_fragment_parts(),
		"leviathan_ribs": func() -> Array: return _leviathan_parts(),
		"fulgurite": func() -> Array: return _fulgurite_parts(),
		"petrified_shroom": func() -> Array: return _petrified_parts(),
		"the_presence": func() -> Array: return _presence_parts(),
		"cave_exit": func() -> Array: return _cave_exit_parts(),
		"cave_descent": func() -> Array: return _cave_descent_parts(),
		"vine_shaft": func() -> Array: return _vine_shaft_parts(),
		"ruin_exit": func() -> Array: return _ruin_exit_parts(),
		"precursor_cache": func() -> Array: return _precursor_cache_parts(),
		"artifact_heart": func() -> Array: return _artifact_heart_parts(),
		"ruin_glyph": func() -> Array: return _ruin_glyph_parts(),
		"portal_ring": func() -> Array: return _portal_ring_parts(),
		"the_scar": func() -> Array: return _the_scar_parts(),
	}
	var builder: Callable = builders.get(type, Callable())
	var parts: Array[Dictionary] = []
	if builder.is_valid():
		for part: Dictionary in builder.call():
			parts.append(part)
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
	# Floor slab standard (2026-12-17): 2.5x2.5x0.1.
	parts.append(_p("box", Vector3(BUILD_CELL, 0.1, BUILD_CELL),
		Vector3(0, 0.05, 0), "5b4632"))
	# Raised root ridges crossing the slab (web tube curves
	# read as cylinder runs; representative).
	for ridge: Array in [[-0.48, 0.38], [0.06, -0.52], [0.78, 0.06]]:
		var a := Vector3(-1.45, 0.10, float(ridge[0]))
		var b := Vector3(1.45, 0.09, float(ridge[1]))
		parts.append(_run(a, b, 0.09, "4a3320"))
	parts.append(_p("sphere", Vector3(0.24, 0.12, 0.19),
		Vector3(0, 0.13, 0), "4a3320"))
	return parts


## Clarissa's pen (2026-12-14): a briar ring whose
## footprint radius IS the pen (pen_office PEN_RADIUS
## 6 m — the two numbers are one law, named in both
## places), kept-ground tint inside the disc so a
## yard's union reads on foot, and the trough at the
## heart, pellet-mound rising with stock. Stakes lean
## uneven, thorns out; the ring is a boundary animals
## respect, not a wall the player climbs.
static func _pen_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var radius := 6.0 # pen_office PEN_RADIUS
	parts.append(_p("cylinder",
		Vector3(radius * 2.0, 0.04, radius * 2.0),
		Vector3(0, 0.02, 0), "84cc16",
		Basis.IDENTITY, 0.20))
	var stakes := 28
	for i in range(stakes):
		var a := float(i) / float(stakes) * TAU
		var lean := sin(float(i) * 2.39) * 0.10
		var height := 1.05 + 0.40 * absf(sin(float(i) * 1.71))
		var at := Vector3(cos(a) * radius, height * 0.5,
			sin(a) * radius)
		var basis := Basis(Vector3(-sin(a), 0, cos(a)), lean)
		parts.append(_p("cone",
			Vector3(0.17, height, 0.17), at, "3d621f",
			basis))
		parts.append(_p("sphere",
			Vector3(0.16, 0.16, 0.16),
			Vector3(cos(a) * radius, height + 0.04,
				sin(a) * radius), "84cc16"))
	# The trough: a hollowed root bowl at the heart.
	parts.append(_p("cylinder", Vector3(1.5, 0.42, 1.5),
		Vector3(0, 0.21, 0), "5b4632"))
	parts.append(_p("torus", _torus(0.72, 0.09),
		Vector3(0, 0.44, 0), "4a3320",
		Basis(Vector3.RIGHT, PI / 2.0)))
	var pen: Dictionary = structure.get("pen", {})
	var stock := int(pen.get("trough", 0))
	if stock > 0:
		var fill := clampf(float(stock) / 50.0, 0.08, 1.0)
		parts.append(_p("sphere",
			Vector3(1.15 * fill + 0.3, 0.34 * fill + 0.1,
				1.15 * fill + 0.3),
			Vector3(0, 0.40, 0), "10b981"))
	return parts


## Briar fence panel (web item copy): stakes of uneven
## heights, thorned, lashed with withies. An edge
## panel — ground creatures respect it, wings do not.
## The Calling Bloom (Player's Hand, 2026-12-14): a
## grown flower breathing scent on the wind — tall
## stem, open pink petals around a glowing heart,
## scent-motes implied by the emissive crown. Reads
## as invitation at a glance, across a zone.
static func _calling_bloom_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(_p("cylinder", Vector3(0.9, 0.18, 0.9),
		Vector3(0, 0.09, 0), "365314"))
	parts.append(_run(Vector3(0, 0.1, 0),
		Vector3(0.08, 1.55, 0.04), 0.13, "3f6212"))
	for i in range(3):
		var a := float(i) / 3.0 * TAU + 0.7
		parts.append(_p("sphere",
			Vector3(0.62, 0.10, 0.30),
			Vector3(cos(a) * 0.34, 0.55 + float(i) * 0.3,
				sin(a) * 0.34),
			"4d7c0f", Basis(Vector3.UP, -a)
				* Basis(Vector3.BACK, 0.35)))
	var crown := Vector3(0.08, 1.62, 0.04)
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		parts.append(_p("sphere",
			Vector3(0.72, 0.13, 0.34),
			crown + Vector3(cos(a) * 0.42, 0.10,
				sin(a) * 0.42),
			"f472b6", Basis(Vector3.UP, -a)
				* Basis(Vector3.BACK, -0.45),
			1.0, "", "ec4899", 0.35))
	parts.append(_p("sphere", Vector3(0.42, 0.36, 0.42),
		crown + Vector3(0, 0.16, 0), "fde68a",
		Basis.IDENTITY, 1.0, "", "f59e0b", 0.9))
	return parts


## The Bitterthorn Ward (Player's Hand, 2026-12-14):
## a thorn grown bitter on every wind — dark
## root-knot, thorns out in every direction, one
## dull ember eye. Reads as refusal at a glance.
static func _bitterthorn_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(_p("sphere", Vector3(1.0, 0.55, 1.0),
		Vector3(0, 0.22, 0), "292524"))
	parts.append(_run(Vector3(0, 0.2, 0),
		Vector3(-0.06, 1.35, -0.03), 0.24, "44403c"))
	for i in range(9):
		var a := float(i) / 9.0 * TAU + 0.4
		var y := 0.45 + float(i % 3) * 0.38
		var lean := 0.85 + float(i % 2) * 0.25
		parts.append(_p("cone",
			Vector3(0.15, 0.85, 0.15),
			Vector3(cos(a) * 0.38, y, sin(a) * 0.38),
			"7c2d12",
			Basis(Vector3(-sin(a), 0, cos(a)), lean)))
	parts.append(_p("cone", Vector3(0.20, 0.95, 0.20),
		Vector3(-0.06, 1.72, -0.03), "7c2d12",
		Basis(Vector3.BACK, 0.10)))
	parts.append(_p("sphere", Vector3(0.20, 0.20, 0.20),
		Vector3(-0.06, 1.30, 0.16), "991b1b",
		Basis.IDENTITY, 1.0, "", "dc2626", 0.45))
	return parts


static func _pen_fence_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for i in range(9):
		var x := -1.2 + float(i) * 0.3
		var height := 1.15 + 0.35 * absf(sin(float(i) * 2.1))
		parts.append(_p("cone", Vector3(0.12, height, 0.12),
			Vector3(x, height * 0.5, 0), "4d7c0f",
			Basis(Vector3.FORWARD,
				sin(float(i) * 1.3) * 0.07)))
	for y: float in [0.45, 0.95]:
		parts.append(_run(Vector3(-1.25, y, 0.05),
			Vector3(1.25, y + 0.06, 0.05), 0.035, "65a30d"))
	return parts


## Briar gate: a framed panel on a resin hinge. The
## leaves ride the iris dynamic flags so proximity
## opens it — for people; the fauna barrier reads
## door_open and the penned never trigger it, because
## only the player's nearness moves the leaves.
static func _pen_gate_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-1.22, 1.22]:
		parts.append(_p("cylinder", Vector3(0.16, 1.7, 0.16),
			Vector3(sx, 0.85, 0), "3f6212"))
	parts.append(_run(Vector3(-1.22, 1.62, 0),
		Vector3(1.22, 1.62, 0), 0.05, "65a30d"))
	for side: int in [-1, 1]:
		var flag := "iris_l"
		if side > 0:
			flag = "iris_r"
		for i in range(4):
			var x := float(side) * (0.18 + float(i) * 0.3)
			parts.append(_p("cone",
				Vector3(0.11, 1.25, 0.11),
				Vector3(x, 0.63, 0), "84cc16",
				Basis.IDENTITY, 1.0, flag))
		parts.append(_p("box", Vector3(1.16, 0.09, 0.06),
			Vector3(float(side) * 0.6, 1.05, 0.04),
			"65a30d", Basis.IDENTITY, 1.0, flag))
	return parts


static func _heart_tile_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(_p("box", Vector3(BUILD_CELL, 0.1, BUILD_CELL),
		Vector3(0, 0.05, 0), "5b4632"))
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


## Primitive fallback / ghost dress for the chitin wall:
## the full 2.5x2.5 panel (the keeper GLB in
## model_library.gd is the standing dress).
static func _chitin_wall_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-1.17, 1.17]:
		parts.append(_p("cylinder",
			Vector3(0.17, STORY_HEIGHT, 0.17),
			Vector3(sx, STORY_HEIGHT * 0.5, 0), "8a5a1e"))
		for p in range(1, 7):
			parts.append(_p("torus", _torus(0.095, 0.03),
				Vector3(sx, STORY_HEIGHT * float(p) / 7.0, 0),
				"6b4215" if p % 2 == 0 else "8a5a1e",
				Basis(Vector3.RIGHT, PI / 2.0)))
		for k in range(3):
			var a := -0.5 + float(k) * 0.5
			parts.append(_p("cone", Vector3(0.1, 0.34, 0.1),
				Vector3(sx + sin(a) * 0.06, 0.1, cos(a) * 0.16),
				"6b4215",
				Basis(Vector3(cos(a) * 0.7, 0, -sin(a) * 0.7)
					.normalized(), 0.7)))
	parts.append(_p("box", Vector3(2.34, 2.34, 0.1),
		Vector3(0, STORY_HEIGHT * 0.5, 0), "38bdf8",
		Basis.IDENTITY, 0.65))
	return parts


static func _iris_door_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	parts.append(_p("torus", Vector3(2.5, 0.96, 0.7),
		Vector3(0, STORY_HEIGHT * 0.5, 0), "f3f4f6"))
	# Leaves read as one pink disc split by the view's slide:
	# two half-width discs flagged for the proximity pass.
	for side: Array in [["iris_l", -0.475], ["iris_r", 0.475]]:
		parts.append(_p("disc", Vector3(0.95, 1.9, 0.08),
			Vector3(float(side[1]), STORY_HEIGHT * 0.5, 0),
			"ec4899",
			Basis(Vector3.RIGHT, PI / 2.0), 1.0, String(side[0]),
			"ec4899", 0.85))
	return parts


static func _vine_ladder_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-0.7, 0.7]:
		parts.append(_p("box",
			Vector3(0.07, STORY_HEIGHT, 0.07),
			Vector3(sx, STORY_HEIGHT * 0.5, 0), "4d7c0f"))
	for i in range(6):
		parts.append(_p("cylinder", Vector3(0.06, 1.4, 0.06),
			Vector3(0, 0.32 + float(i) * 0.38, 0), "84cc16",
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


## Cave nine-point rebuild (Buffy/Marlowe agreed sheet
## v3 + both-pleased settled list, Adam fix-it word
## 2026-12-28 Common Room). Layered on component
## identification so every layer is named and countable
## in tests: terrain_stamp (world/terrain.gd, derived
## hill, sill protected), mouth_sill, diagonal_stones,
## mouth_stones, path_apron, light_purple, light_cyan,
## light_warm, growth_gaps, turf_growth. Build order
## per point 9: stones first, path curve second, lights
## after. The mouth is a natural hole in a rocky turf
## rise, gently coerced: stones as found, order only
## where a body meets it, work stopping a metre past
## the mouth, growth in the gaps. No built courses, no
## twins, no repeated arch template, no sigil, no
## bookending, no stripe, no spore trail, no purple
## cracks, no floating rocks. Seeded irregularity from
## the mouth id, so caves differ and old saves render
## the new look with no migration. Numbers DRAFT.
static func _cp(
	component: String, shape: String, extents: Vector3,
	pos: Vector3, color_hex: String,
	basis: Basis = Basis.IDENTITY, alpha: float = 1.0,
	flag: String = "dressing", emissive_hex: String = "",
	emissive_intensity: float = 0.0
) -> Dictionary:
	var part := _p(shape, extents, pos, color_hex, basis,
		alpha, flag, emissive_hex, emissive_intensity)
	part["component"] = component
	return part


## Both cave variants (Adam 2026-12-29: "There's no
## reason we can't have both"). The ornamental archway
## stones of the first arch build and the natural
## nine-point mouth now carry meaning instead of
## competing: a TENDED cave is one residents used —
## ornamental arch stones (jamb stacks, lintel arc,
## buttresses, overhang, seeded so no two arches are
## the same template) plus the warm lantern flower.
## A WILD cave keeps the natural hole, irregular
## mouth stones, and the cave's own cyan fungus.
## One assignment law for both signs of residents:
## the home mouth always tended, other mouths seeded
## under 45% (DRAFT) — the same roll that already
## dealt the lantern flower, so arch and flower can
## never disagree about whether somebody lived here.
## The eye is rare and hand-placed — deliberately NOT
## built here, and never on every cave.
static func cave_tended(structure: Dictionary) -> bool:
	var id := String(structure.get("id", ""))
	if id == "cave_0_0_0":
		return true
	return BioForgeWorldGen.hash_text("cave-lantern:" + id) % 100 < 45


static func cave_variant(structure: Dictionary) -> String:
	return "tended" if cave_tended(structure) else "wild"


## Back-compat name: the lantern flower rides the
## same tended assignment as the arch.
static func cave_lantern_tended(structure: Dictionary) -> bool:
	return cave_tended(structure)


## Lantern-flower anchor beside the mouth, warm side
## only (side +), opposite the fungus wall (side -).
## Kept under its old name: the enticing slot Adam
## sketched is now the tended clump's bed.
static func cave_enticing_slot(
	structure: Dictionary
) -> Dictionary:
	var anchor: Vector2 = structure["local_position"]
	var facing := float(structure["rotation"])
	var out := Vector2(cos(facing), sin(facing))
	var side := Vector2(-out.y, out.x)
	return {
		"local_position": anchor + out * 1.7 + side * 3.15,
		"facing": facing,
	}


static func _cave_ninepoint_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var facing := float(structure["rotation"])
	var out := Vector2(cos(facing), sin(facing))
	var side_vec := Vector2(-out.y, out.x)
	# Local frame: X across (side), Y up, Z inward.
	var frame := Basis(
		Vector3(side_vec.x, 0.0, side_vec.y), Vector3.UP,
		Vector3(-out.x, 0.0, -out.y))
	var rng := BioForgeWorldGen.WebRng.new(
		BioForgeWorldGen.hash_text(
			"cave-ninepoint:" + String(structure.get("id", ""))))
	var at := func(forward: float, side: float, y: float) -> Vector3:
		var p := out * forward + side_vec * side
		return Vector3(p.x, y, p.y)
	var jitter := func(amount: float) -> float:
		return (rng.next_float() * 2.0 - 1.0) * amount

	# --- mouth_sill: black throat, proud lip, sill wins.
	# Opening recessed, top at the 2.5 m story line,
	# back properly dark (emissive near zero). The lip
	# stands proud by a shadow line, never a porch: a
	# dark shadow band behind a thin stone lip at the
	# top and fungus-side cheek only (asymmetric, as
	# found). Sill slab top sits at sill height and is
	# never lowered (terrain stamp protects it too).
	parts.append(_cp("mouth_sill", "sphere",
		Vector3(4.3, 3.2, 1.1),
		at.call(-1.2, 0.0, 1.22), "010103",
		frame, 1.0, "dressing", "000000", 0.01))
	parts.append(_cp("mouth_sill", "box",
		Vector3(2.2, 0.12, 1.6),
		at.call(-0.35, 0.0, -0.04), "241c14",
		frame * Basis(Vector3.RIGHT, -0.03)))
	# Shadow line: dark band tucked behind the lip.
	parts.append(_cp("mouth_sill", "box",
		Vector3(3.1, 0.5, 0.18),
		at.call(0.02, -0.25, 2.42), "14100d",
		frame * Basis(Vector3.BACK, 0.06)))
	# Proud lip stones, top only, unequal, forward of
	# the mouth face by a hand's breadth.
	for lip: Array in [[-1.15, 2.62, 1.15], [0.05, 2.78, 1.45],
			[1.2, 2.55, 0.95]]:
		var ls := float(lip[2]) * (0.9 + rng.next_float() * 0.25)
		parts.append(_cp("mouth_sill", "rock",
			Vector3(ls * 1.15, ls * 0.9, ls * 0.95),
			at.call(0.3 + jitter.call(0.05),
				float(lip[0]) + jitter.call(0.08),
				float(lip[1]) + jitter.call(0.05)),
			"554e45",
			frame * Basis(Vector3.BACK, jitter.call(0.22))
				* Basis(Vector3.UP, jitter.call(0.4))))

	# --- ornamental_arch (tended variant only, Adam
	# 2026-12-29 both): the first arch build's doorway
	# stones, returned where residents used the door.
	# Jamb stacks, lintel arc, buttresses, overhang
	# slabs and stalactite teeth — every count, size,
	# lean and depth seeded from the mouth id, sides
	# unequal, so the arch is a family resemblance,
	# never a repeated template and never bookend
	# twins. No sigil and no depth rings return: the
	# purple arcs own the mouth (points 5+6), and a
	# closed ring would break arcs-never-close.
	var tended := cave_tended(structure)
	if tended:
		var arch_rng := BioForgeWorldGen.WebRng.new(
			BioForgeWorldGen.hash_text(
				"cave-arch:" + String(structure.get("id", ""))))
		var ajitter := func(amount: float) -> float:
			return (arch_rng.next_float() * 2.0 - 1.0) * amount
		for side_sign: float in [-1.0, 1.0]:
			var rows := 3 + int(arch_rng.next_float() * 2.0)
			var jamb_side: float = side_sign * (2.08
				+ arch_rng.next_float() * 0.22)
			var lean: float = 0.05 + arch_rng.next_float() * 0.09
			for row in range(rows):
				var stone := 1.05 + arch_rng.next_float() * 0.5
				parts.append(_cp("ornamental_arch", "rock",
					Vector3(stone * (0.9 + arch_rng.next_float() * 0.3),
						stone * (1.0 + arch_rng.next_float() * 0.3),
						stone * (1.1 + arch_rng.next_float() * 0.35)),
					at.call(-0.32 + ajitter.call(0.12),
						jamb_side - side_sign * float(row) * lean
							+ ajitter.call(0.07),
						0.48 + float(row) * (2.05 / float(rows))
							+ ajitter.call(0.05)),
					"4e4740" if arch_rng.next_float() < 0.6 else "5a5249",
					frame * Basis(Vector3.UP, ajitter.call(0.55))
						* Basis(Vector3.BACK,
							side_sign * lean + ajitter.call(0.09)),
					1.0, "dressing", "2e2822", 0.05))
			# Buttress shoulder where arch meets hill,
			# unequal by side in size and depth.
			var butt := 1.35 + arch_rng.next_float() * 0.45
			parts.append(_cp("ornamental_arch", "rock",
				Vector3(butt, butt * (1.35 + arch_rng.next_float() * 0.4),
					butt * 1.25),
				at.call(-0.8 + ajitter.call(0.15),
					side_sign * (2.45 + arch_rng.next_float() * 0.3),
					0.75 + ajitter.call(0.1)),
				"6f675e",
				frame * Basis(Vector3.UP, ajitter.call(0.45))
					* Basis(Vector3.BACK,
						side_sign * (0.08 + arch_rng.next_float() * 0.1)),
				1.0, "dressing_ground", "4a4238", 0.3))
		# Lintel arc over the story line: seeded count,
		# radius and crown height.
		var lintel_n := 6 + int(arch_rng.next_float() * 3.0)
		var arc_rx := 2.0 + arch_rng.next_float() * 0.28
		var arc_ry := 0.88 + arch_rng.next_float() * 0.26
		var arc_base := 2.12 + arch_rng.next_float() * 0.16
		for i in range(lintel_n):
			var a := lerpf(0.12, PI - 0.12,
				float(i) / float(lintel_n - 1))
			var stone := 0.88 + arch_rng.next_float() * 0.45
			parts.append(_cp("ornamental_arch", "rock",
				Vector3(stone * 1.2, stone * 0.9, stone * 1.25),
				at.call(-0.34 + ajitter.call(0.09),
					cos(a) * arc_rx + ajitter.call(0.05),
					arc_base + sin(a) * arc_ry + ajitter.call(0.05)),
				"5a5249" if arch_rng.next_float() < 0.6 else "453f37",
				frame * Basis(Vector3.BACK, a - PI / 2.0
					+ ajitter.call(0.12))
					* Basis(Vector3.UP, ajitter.call(0.25)),
				1.0, "dressing", "2e2822", 0.05))
		# Overhang slabs: dirt-over-the-arch read,
		# seeded count and offsets, never a porch roof.
		# Buffy third read: two slabs, not a row, unequal
		# heights, sunk to broken tops, no pale band.
		for slab_spec: Array in [[-0.95, 2.98], [0.85, 3.28]]:
			parts.append(_cp("ornamental_arch", "rock",
				Vector3(1.35 + arch_rng.next_float() * 0.3,
					0.46 + arch_rng.next_float() * 0.12,
					1.3 + arch_rng.next_float() * 0.25),
				at.call(-0.72 + ajitter.call(0.1),
					float(slab_spec[0]) + ajitter.call(0.15),
					float(slab_spec[1]) + ajitter.call(0.06)),
				"453e35",
				frame * Basis(Vector3.RIGHT,
						0.08 + ajitter.call(0.07))
					* Basis(Vector3.UP, ajitter.call(0.35)),
				1.0, "dressing", "2e2822", 0.08))
		# Stalactite teeth under the lintel, tips above
		# head height, seeded count and spacing.
		var teeth := 3 + int(arch_rng.next_float() * 3.0)
		for i in range(teeth):
			var tooth := 0.36 + arch_rng.next_float() * 0.3
			parts.append(_cp("ornamental_arch", "cone",
				Vector3(0.3, tooth, 0.3),
				at.call(-0.3 + ajitter.call(0.06),
					lerpf(-1.05, 1.05,
						float(i) / float(maxi(teeth - 1, 1)))
						+ ajitter.call(0.14),
					2.78 - tooth * 0.5),
				"4c4741",
				frame * Basis(Vector3.RIGHT, PI)
					* Basis(Vector3.BACK, ajitter.call(0.12)),
				1.0, "dressing"))

	# --- diagonal_stones (point 2, built first): exactly
	# three, unequal height/depth/angle, never tidied
	# onto the crest. Crown alone on the skyline left of
	# the high point; tilted stone down the near slope
	# off centre; fallen chunky half-buried at the edge
	# of the outcrop, broken face to the path. Each
	# seats on its own stamped ground.
	# Buffy crest verdict 2026-12-29: plan is not
	# silhouette — stones descend the near (behind)
	# slope at separated top heights, sunk to side
	# faces, duller weathered blocks, no lit strip.
	# Buffy fix 2026-12-28: diagonal must read from
	# BEHIND (stranger test), not only approach. All
	# three stand on the behind slope descending across
	# it, chunky enough to break the cone line; no thin
	# slab, no signpost crown, no crest pair.
	# Buffy third read 2026-12-29, descent or it did
	# not happen: left shoulder stone down the near
	# behind slope until its top sits two-three of its
	# own heights below the crest and its silhouette
	# cuts the cone edge, two smaller below it in the
	# same fall line toward the camera-left. No new
	# stones; count law stays (three + broken face).
	parts.append(_cp("diagonal_stones", "rock",
		Vector3(1.55, 1.02 + rng.next_float() * 0.12, 1.35),
		at.call(-7.6 + jitter.call(0.15), -3.6 + jitter.call(0.15),
			0.02),
		"6e6457",
		frame * Basis(Vector3.BACK, 0.18 + jitter.call(0.05))
			* Basis(Vector3.UP, jitter.call(0.25)),
		1.0, "dressing_ground", "332c24", 0.1))
	parts.append(_cp("diagonal_stones", "rock",
		Vector3(1.25, 0.8 + rng.next_float() * 0.1, 1.1),
		at.call(-8.9 + jitter.call(0.15), -4.6 + jitter.call(0.15),
			0.0),
		"544c42",
		frame * Basis(Vector3.BACK, -0.34 + jitter.call(0.06))
			* Basis(Vector3.RIGHT, 0.14)
			* Basis(Vector3.UP, jitter.call(0.25)),
		1.0, "dressing_ground", "332c24", 0.1))
	parts.append(_cp("diagonal_stones", "rock",
		Vector3(1.0, 0.6 + rng.next_float() * 0.08, 0.9),
		at.call(-10.2 + jitter.call(0.15), -5.6 + jitter.call(0.15),
			-0.02),
		"4c443b",
		frame * Basis(Vector3.BACK, 0.42 + jitter.call(0.08))
			* Basis(Vector3.UP, jitter.call(0.3)),
		1.0, "dressing_ground", "2e2822", 0.1))
	# Broken face on the lead stone, turned to the path.
	parts.append(_cp("diagonal_stones", "box",
		Vector3(0.85, 0.58, 0.34),
		at.call(-7.1, -2.95, 0.05), "776c5e",
		frame * Basis(Vector3.BACK, 0.4)
			* Basis(Vector3.UP, -0.4),
		1.0, "dressing_ground"))
	# --- mouth_stones: as found around the hole, order
	# only where a body meets it. Irregular sizes and
	# depths, gaps left for growth, nothing built in
	# courses, no twin pair, work stops a metre past
	# the mouth (forward >= -1.0 for every stone).
	# Wild variant only: tended mouths wear the
	# ornamental arch above instead of as-found
	# stones — both, with meaning (Adam 2026-12-29).
	if not tended:
		var ring_angles := [0.35, 0.85, 1.3, 1.75, 2.15, 2.6,
			3.05, 3.55, 4.05, 4.6, 5.15, 5.7]
		for a_value: float in ring_angles:
			var a: float = a_value + jitter.call(0.13)
			# Skip the bottom arc: the sill is the floor.
			if sin(a) < -0.55:
				continue
			var stone := 0.62 + rng.next_float() * 0.55
			var rx: float = 2.05 + jitter.call(0.22)
			var ry: float = 1.55 + jitter.call(0.18)
			parts.append(_cp("mouth_stones", "rock",
				Vector3(stone * (0.9 + rng.next_float() * 0.5),
					stone * (0.85 + rng.next_float() * 0.45),
					stone * (0.9 + rng.next_float() * 0.4)),
				at.call(-0.25 + jitter.call(0.35),
					cos(a) * rx, 1.28 + sin(a) * ry),
				"3d3831" if rng.next_float() < 0.5 else "47413a",
				frame * Basis(Vector3.BACK, jitter.call(0.6))
					* Basis(Vector3.UP, jitter.call(0.7))
					* Basis(Vector3.RIGHT, jitter.call(0.3))))
		# Two shoulder rocks where hill meets mouth, unequal
		# and at unequal depths — not bookends.
		parts.append(_cp("mouth_stones", "rock",
			Vector3(1.7, 2.0, 1.8),
			at.call(-0.85, -2.75 + jitter.call(0.2), 0.7),
			"4a443c",
			frame * Basis(Vector3.UP, jitter.call(0.5))
				* Basis(Vector3.BACK, -0.1),
			1.0, "dressing_ground"))
		parts.append(_cp("mouth_stones", "rock",
			Vector3(1.35, 1.45, 1.5),
			at.call(-0.45, 2.85 + jitter.call(0.2), 0.5),
			"524b42",
			frame * Basis(Vector3.UP, jitter.call(0.5))
				* Basis(Vector3.BACK, 0.16),
			1.0, "dressing_ground"))

	# --- path_apron (point 3, built second): the path
	# goes round the hill. Worn stones curve from the
	# approach, around the warm side, to behind the
	# crest — the stones say here, the road says this
	# way round. Sparse, jittered, no stripe: gaps of
	# plain turf between worn patches.
	# Buffy fix: ONE worn line only — discs close
	# enough to read as a road at a walk, sunk into
	# turf so no disc floats as a plank on the crest,
	# no scattered side rocks, none off the curve.
	var path_steps := 56
	for i in range(path_steps):
		var t := float(i) / float(path_steps - 1)
		var ang := lerpf(-0.12, PI * 1.03, t)
		var radius: float = 4.9 + sin(t * PI) * 1.25 \
			+ smoothstep(0.75, 1.0, t) * 2.6 + jitter.call(0.1)
		var fwd: float = cos(ang) * radius + 1.2
		var sd: float = sin(ang) * radius * 0.94
		var worn := 0.88 + rng.next_float() * 0.14
		parts.append(_cp("path_apron", "disc",
			Vector3(worn * 1.3, 0.04, worn),
			at.call(fwd, sd, -0.03), "3a2c1e",
			frame * Basis(Vector3.UP, jitter.call(0.35)),
			0.78, "dressing_ground"))
	# --- light_purple (points 5+6): brightest, owns the
	# mouth. Floor pool carrying the purple, two open
	# arcs dying up the fungus-side wall, never closing
	# into a ring; throat dark at the back. Arc beads
	# fade in intensity as they rise.
	# Pool: smaller, darker, sunk — a stain of light
	# on the sill, not a plate in daylight (Buffy 4th).
	parts.append(_cp("light_purple", "disc",
		Vector3(1.55, 0.04, 2.05),
		at.call(0.45, -0.15, -0.025), "1c1410",
		frame, 0.55, "dressing_ground"))
	parts.append(_cp("light_purple", "disc",
		Vector3(0.95, 0.04, 1.35),
		at.call(0.45, -0.15, -0.01), "2a0a5e",
		frame, 0.66, "dressing_ground", "7c3aed", 0.95))
	# Two wide STROKES dying up the fungus-side wall,
	# never closing, clean space between, no dots:
	# cylinder runs between arc points, diameter and
	# emissive fading as each stroke climbs.
	for arc in range(2):
		var arc_r := 1.48 - float(arc) * 0.38
		var segs := 7
		var prev := Vector3.ZERO
		for i in range(segs + 1):
			var t := float(i) / float(segs)
			var a: float = lerpf(PI * 1.08, PI * 0.42, t)
			var pt: Vector3 = at.call(
				0.55 - float(arc) * 0.24,
				cos(a) * arc_r,
				1.02 + sin(a) * arc_r * 0.82)
			if i > 0:
				var stroke := _run(prev, pt,
					lerpf(0.3, 0.12, t), "7e22ce")
				stroke["component"] = "light_purple"
				stroke["flag"] = "dressing"
				stroke["emissive"] = Color.html("a855f7")
				stroke["emissive_intensity"] = \
					lerpf(0.85, 0.22, t) \
					* (1.0 - float(arc) * 0.25)
				parts.append(stroke)
			prev = pt
	# --- light_cyan (points 5+7): the cave's fungus,
	# dimmest, low, one wall patch going in, off the
	# path, never a collar. Opposite the lantern side,
	# more than a pace from purple pool edge and warm.
	for i in range(7):
		var fr := rng.next_float()
		parts.append(_cp("light_cyan", "sphere",
			Vector3.ONE * (0.14 + fr * 0.16),
			at.call(0.55 - fr * 1.15,
				-1.78 - rng.next_float() * 0.3,
				0.22 + rng.next_float() * 0.55),
			"155e6b", frame, 1.0, "dressing",
			"22d3ee", 0.22))

	# --- light_warm bed (points 5+7): tended soil and
	# edging stones on the warm side only; the flower
	# itself is a dealt forge_bloom flora entity (world
	# species, pooled warm light second to purple).
	# Only where residents used the door.
	if cave_lantern_tended(structure):
		parts.append(_cp("light_warm", "disc",
			Vector3(1.7, 0.05, 1.7),
			at.call(1.7, 3.15, 0.04), "4a3826",
			frame, 1.0, "dressing_ground"))
		# Flower heads authored after forge_bloom so
		# parked old-save zones (old flora snapshot)
		# still show the tended clump; fresh zones
		# deal the species itself into the same bed.
		for i in range(5):
			var fx: float = 1.7 + jitter.call(0.42)
			var fz: float = 3.15 + jitter.call(0.42)
			var fh: float = 0.42 + rng.next_float() * 0.25
			parts.append(_cp("light_warm", "cylinder",
				Vector3(0.05, fh, 0.05),
				at.call(fx, fz, fh * 0.5), "3d621f",
				frame, 1.0, "dressing_ground"))
			parts.append(_cp("light_warm", "cone",
				Vector3(0.26, 0.24, 0.26),
				at.call(fx, fz, fh + 0.1), "92400e",
				frame * Basis(Vector3.RIGHT, PI),
				1.0, "dressing_ground", "d97706", 0.3))
			parts.append(_cp("light_warm", "sphere",
				Vector3.ONE * 0.12,
				at.call(fx, fz, fh + 0.17), "f59e0b",
				frame, 1.0, "dressing_ground",
				"d97706", 0.38))
		for i in range(5):
			var a: float = float(i) / 5.0 * TAU + jitter.call(0.3)
			parts.append(_cp("light_warm", "rock",
				Vector3.ONE * (0.3 + rng.next_float() * 0.16),
				at.call(1.7 + cos(a) * 0.82,
					3.15 + sin(a) * 0.82, 0.1),
				"7a7268",
				frame * Basis(Vector3.UP, jitter.call(0.8)),
				1.0, "dressing_ground"))

	# --- backyard_garden (Adam 2026-12-29: behind is
	# difficult unless something else indicates the
	# entrance; think backyard, residents kept a garden
	# or analogous birdbath — and nature would have had
	# its way with it over time). Tended caves only:
	# once-kept, now reclaimed. Garden beds gone feral
	# and uneven, plants escaped the rows, birdbath
	# basin tilted, cracked and leaf-filled, moss at
	# its foot. Not neat suburb. Wild caves: no yard
	# at all, diagonal and path only. No bookending,
	# no stripe, no trail: beds arc and break.
	if tended:
		# Feral beds: three broken soil arcs, unequal.
		for bed: Array in [[-8.6, 1.4, 2.4], [-9.9, 3.2, 1.9],
				[-11.0, 1.2, 1.6]]:
			parts.append(_cp("backyard_garden", "disc",
				Vector3(float(bed[2]), 0.07, float(bed[2]) * 0.62),
				at.call(float(bed[0]) + jitter.call(0.2),
					float(bed[1]) + jitter.call(0.2), 0.0),
				"3d2c1e",
				frame * Basis(Vector3.UP, jitter.call(0.7)),
				0.9, "dressing_ground"))
		# Escaped plants: uneven heights, some fallen,
		# several outside any bed line.
		for i in range(14):
			var pf: float = -8.0 - rng.next_float() * 4.0
			var ps: float = 0.2 + rng.next_float() * 4.6
			var ph: float = 0.35 + rng.next_float() * 0.55
			var fallen := rng.next_float() < 0.25
			parts.append(_cp("backyard_garden", "rock",
				Vector3(0.62, ph, 0.62),
				at.call(pf, ps, ph * 0.32 if fallen else ph * 0.42),
				"243d1c" if rng.next_float() < 0.6 else "334f24",
				frame * Basis(Vector3.BACK,
						(1.15 if fallen else jitter.call(0.35)))
					* Basis(Vector3.UP, jitter.call(0.8)),
				1.0, "dressing_ground"))
			if rng.next_float() < 0.4:
				parts.append(_cp("backyard_garden", "sphere",
					Vector3.ONE * 0.13,
					at.call(pf + jitter.call(0.2), ps + jitter.call(0.2),
						ph * 0.85),
					"b45309", frame, 1.0, "dressing_ground",
					"d97706", 0.14))
		# Birdbath, reclaimed: tilted pedestal, cracked
		# basin leaf-filled, mossy foot. The residents'
		# analogous thing, readable from behind.
		parts.append(_cp("backyard_garden", "cylinder",
			Vector3(0.3, 0.78, 0.3),
			at.call(-9.6, 2.8, 0.34), "6b6257",
			frame * Basis(Vector3.BACK, 0.13)
				* Basis(Vector3.RIGHT, 0.07),
			1.0, "dressing_ground", "2e2822", 0.05))
		parts.append(_cp("backyard_garden", "rock",
			Vector3(1.25, 0.34, 1.25),
			at.call(-9.52, 2.72, 0.78), "776c5e",
			frame * Basis(Vector3.BACK, 0.16)
				* Basis(Vector3.RIGHT, 0.09),
			1.0, "dressing_ground", "2e2822", 0.05))
		parts.append(_cp("backyard_garden", "disc",
			Vector3(0.92, 0.05, 0.92),
			at.call(-9.5, 2.7, 0.87), "4a5426",
			frame * Basis(Vector3.BACK, 0.16)
				* Basis(Vector3.RIGHT, 0.09),
			0.95, "dressing_ground"))
		# Crack: dark seam across the basin rim.
		parts.append(_cp("backyard_garden", "box",
			Vector3(0.07, 0.05, 1.0),
			at.call(-9.5, 2.7, 0.91), "1c1712",
			frame * Basis(Vector3.UP, 0.5)
				* Basis(Vector3.BACK, 0.16),
			1.0, "dressing_ground"))
		for i in range(5):
			parts.append(_cp("backyard_garden", "rock",
				Vector3(0.46, 0.3 + rng.next_float() * 0.2, 0.46),
				at.call(-9.6 + jitter.call(0.55),
					2.8 + jitter.call(0.55), 0.12),
				"425e28",
				frame * Basis(Vector3.BACK, jitter.call(0.4)),
				1.0, "dressing_ground"))

	# --- growth_gaps + turf_growth (point 1): growth in
	# the gaps between mouth stones, and sparse turf
	# tufts on the rocky rise. Never a stripe, never a
	# trail: seeded scatter, denser near the mouth.
	# Buffy third read: nothing green on bare stone or
	# arch top — growth at the foot, ground-level gaps
	# and terrace only, soil at the base.
	for i in range(7):
		var gside: float = (-1.0 if i % 2 == 0 else 1.0) \
			* (2.35 + rng.next_float() * 0.55)
		parts.append(_cp("growth_gaps", "cone",
			Vector3(0.34, 0.42 + rng.next_float() * 0.28, 0.34),
			at.call(0.55 + jitter.call(0.5), gside, 0.18),
			"4d7c0f",
			frame * Basis(Vector3.BACK, jitter.call(0.3)),
			1.0, "dressing_ground", "3f6212", 0.08))
	for i in range(8):
		var ang := rng.next_float() * TAU
		var rad := 5.6 + rng.next_float() * 3.4
		var fwd: float = cos(ang) * rad
		var sd: float = sin(ang) * rad
		# Keep the approach corridor and path side clear
		# of tuft clutter where feet go.
		if fwd > 1.5 and absf(sd) < 2.2:
			continue
		parts.append(_cp("turf_growth", "cone",
			Vector3(0.42, 0.45 + rng.next_float() * 0.3, 0.42),
			at.call(fwd, sd, 0.24),
			"36491f" if rng.next_float() < 0.6 else "425e28",
			frame * Basis(Vector3.BACK, jitter.call(0.35))
				* Basis(Vector3.UP, jitter.call(0.8)),
			1.0, "dressing_ground"))
	return parts


## Cave dressing: the nine-point package at the anchor
## only. Dealt dressing records (boulders, rubble, rock
## lips, path stones, biome accents, glow clusters)
## are retired from rendering — they bookended the
## mouth, collared it with cyan, and striped the slope
## (points 7+8). Records stay in saves untouched; old
## saves render the package with no migration.
static func _cave_dressing_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	return _cave_ninepoint_parts(structure)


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


# ---------------------------------------------------------------------
# Player-grown part authoring (batch 5)
#
# Silhouettes authored from structureBuilders.ts intent +
# item copy: grown husks and organs, never machines. Sizes
# are DRAFT until Adam's pin pass; collision radii and
# story height are web truth. Dynamic flags the view
# animates: hearth / husk / vat breathing, chime sway,
# planter tenant growth.
# ---------------------------------------------------------------------

static func _forge_parts() -> Array[Dictionary]:
	return [
		_p("cylinder", Vector3(2.0, 0.6, 2.0),
			Vector3(0, 0.3, 0), "f3f4f6"),
		_p("sphere", Vector3(0.7, 0.7, 0.7),
			Vector3(0, 1.1, 0), "06b6d4",
			Basis.IDENTITY, 1.0, "", "06b6d4", 0.9),
	]


static func _mound_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(2.0, 0.22, 2.0),
			Vector3(0, 0.11, 0), "1e3a34"),
		_p("sphere", Vector3(1.5, 0.34, 1.5),
			Vector3(0, 0.16, 0), "2d4a32"),
	]
	var stock := int(structure.get("mound", {}).get("stock", 0))
	for i in range(mini(stock, 6)):
		var a := float(i) / 6.0 * TAU + 0.4
		parts.append(_p("sphere", Vector3(0.2, 0.14, 0.2),
			Vector3(cos(a) * 0.55, 0.3, sin(a) * 0.55),
			"84cc16", Basis.IDENTITY, 1.0, "", "65a30d", 0.35))
	return parts


static func _cave_mouth_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	# No base mound: it buried the black opening
	# whole (audit 2026-12-27). The hill is terrain
	# now (BioForgeTerrain cave stamp), the arch and
	# throat stand in it, and the dressing seats on
	# its own stamped ground in the view.
	return _cave_dressing_parts(structure)


static func _ruin_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(5.2, 0.28, 5.2),
			Vector3(0, 0.12, 0), "78716c"),
	]
	parts.append_array(_ruin_dressing_parts(structure))
	return parts


## Rootweave: root slats laced with fiber withies — the
## budget wall, opaque and sturdy.
static func _rootweave_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-1.17, 1.17]:
		parts.append(_p("cylinder",
			Vector3(0.16, STORY_HEIGHT, 0.16),
			Vector3(sx, STORY_HEIGHT * 0.5, 0), "6b4a1f"))
	for row in range(6):
		var y := 0.3 + float(row) * 0.4
		var tilt := 0.035
		if row % 2 == 1:
			tilt = -0.035
		parts.append(_p("box", Vector3(2.4, 0.3, 0.09),
			Vector3(0, y, 0), "a16207",
			Basis(Vector3.BACK, tilt)))
	for x: float in [-0.78, 0.0, 0.78]:
		parts.append(_p("cylinder", Vector3(0.07, 2.4, 0.07),
			Vector3(x, STORY_HEIGHT * 0.5, 0.07), "854d0e"))
	return parts


## Saltglass: root-framed window, mullioned, see-through.
static func _saltglass_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-1.17, 1.17]:
		parts.append(_p("cylinder",
			Vector3(0.15, STORY_HEIGHT, 0.15),
			Vector3(sx, STORY_HEIGHT * 0.5, 0), "57534e"))
	parts.append(_p("box", Vector3(2.44, 0.14, 0.12),
		Vector3(0, STORY_HEIGHT - 0.09, 0), "57534e"))
	parts.append(_p("box", Vector3(2.44, 0.14, 0.12),
		Vector3(0, 0.12, 0), "57534e"))
	parts.append(_p("box", Vector3(2.22, 2.2, 0.05),
		Vector3(0, STORY_HEIGHT * 0.5, 0), "a7f3d0",
		Basis.IDENTITY, 0.42, "", "6ee7b7", 0.22))
	for x: float in [-0.55, 0.0, 0.55]:
		parts.append(_p("box", Vector3(0.06, 2.2, 0.08),
			Vector3(x, STORY_HEIGHT * 0.5, 0), "44403c"))
	parts.append(_p("box", Vector3(2.22, 0.06, 0.08),
		Vector3(0, STORY_HEIGHT * 0.5, 0), "44403c"))
	return parts


static func _canopy_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cone", Vector3(2.3, 0.55, 2.3),
			Vector3(0, 2.28, 0), "8b5cf6",
			Basis.IDENTITY, 0.9, "", "7c3aed", 0.3),
		_p("sphere", Vector3(0.42, 0.3, 0.42),
			Vector3(0, 2.62, 0), "a78bfa",
			Basis.IDENTITY, 1.0, "", "8b5cf6", 0.55),
	]
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		parts.append(_run(
			Vector3(cos(a) * 0.18, 2.48, sin(a) * 0.18),
			Vector3(cos(a) * 1.08, 2.06, sin(a) * 1.08),
			0.07, "6d28d9"))
	return parts


static func _rug_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("box", Vector3(1.9, 0.05, 1.9),
			Vector3(0, 0.035, 0), "65a30d"),
		_p("box", Vector3(1.45, 0.055, 1.45),
			Vector3(0, 0.04, 0), "84cc16"),
	]
	for i in range(7):
		var x := -0.84 + float(i) * 0.28
		parts.append(_p("box", Vector3(0.07, 0.03, 0.24),
			Vector3(x, 0.025, 1.05), "4d7c0f"))
		parts.append(_p("box", Vector3(0.07, 0.03, 0.24),
			Vector3(x, 0.025, -1.05), "4d7c0f"))
	return parts


static func _lantern_post_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(0.16, 2.1, 0.16),
			Vector3(0, 1.05, 0), "365314"),
		_p("sphere", Vector3(0.62, 0.5, 0.62),
			Vector3(0, 2.25, 0), "22d3ee",
			Basis.IDENTITY, 1.0, "", "06b6d4", 1.15),
	]
	for i in range(7):
		var a := float(i) / 7.0 * TAU
		parts.append(_p("sphere", Vector3(0.72, 0.1, 0.24),
			Vector3(cos(a) * 0.42, 2.02, sin(a) * 0.42),
			"166534", Basis(Vector3.UP, -a)
				* Basis(Vector3.BACK, 0.45),
			1.0, "", "22c55e", 0.3))
	return parts


static func _turret_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(0.95, 0.5, 0.95),
			Vector3(0, 0.25, 0), "7f1d1d"),
		_p("sphere", Vector3(0.85, 0.75, 0.85),
			Vector3(0, 0.85, 0), "ef4444",
			Basis.IDENTITY, 1.0, "", "b91c1c", 0.3),
		_p("cone", Vector3(0.5, 0.85, 0.5),
			Vector3(0, 1.15, 0.42), "fca5a5",
			Basis(Vector3.RIGHT, PI / 2.0)),
	]
	for sx: float in [-0.34, 0.34]:
		parts.append(_p("cone", Vector3(0.16, 0.55, 0.16),
			Vector3(sx, 1.28, 0.2), "fecaca",
			Basis(Vector3.RIGHT, 0.7)))
	return parts


static func _table_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("box", Vector3(1.7, 0.14, 1.05),
			Vector3(0, 0.92, 0), "b45309"),
		_p("box", Vector3(1.35, 0.05, 0.72),
			Vector3(0, 1.01, 0), "d97706",
			Basis.IDENTITY, 1.0, "", "f59e0b", 0.18),
	]
	for sx: float in [-0.72, 0.72]:
		for sz: float in [-0.4, 0.4]:
			parts.append(_p("cylinder",
				Vector3(0.14, 0.9, 0.14),
				Vector3(sx, 0.45, sz), "92400e"))
	return parts


static func _stool_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(0.72, 0.16, 0.72),
			Vector3(0, 0.58, 0), "92400e"),
	]
	for i in range(3):
		var a := float(i) / 3.0 * TAU + 0.5
		parts.append(_run(
			Vector3(cos(a) * 0.2, 0.52, sin(a) * 0.2),
			Vector3(cos(a) * 0.34, 0.02, sin(a) * 0.34),
			0.1, "78350f"))
	return parts


static func _shelf_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-0.8, 0.8]:
		parts.append(_p("box", Vector3(0.12, 2.05, 0.5),
			Vector3(sx, 1.02, 0), "854d0e"))
	for row in range(4):
		var y := 0.32 + float(row) * 0.52
		parts.append(_p("box", Vector3(1.72, 0.09, 0.56),
			Vector3(0, y, 0), "a16207"))
		for i in range(3):
			var x := -0.52 + float(i) * 0.52 \
				+ float(row % 2) * 0.12
			parts.append(_p("sphere",
				Vector3(0.24, 0.3, 0.24),
				Vector3(x, y + 0.2, 0),
				["65a30d", "d97706", "0d9488"][(row + i) % 3]))
	return parts


static func _bed_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("box", Vector3(1.15, 0.32, 2.05),
			Vector3(0, 0.3, 0), "92400e"),
		_p("box", Vector3(1.02, 0.24, 1.9),
			Vector3(0, 0.55, 0), "f472b6"),
		_p("box", Vector3(0.72, 0.18, 0.45),
			Vector3(0, 0.72, -0.68), "fbcfe8"),
		_p("box", Vector3(1.15, 0.95, 0.14),
			Vector3(0, 0.72, -1.02), "78350f"),
	]
	return parts


## Hearthpod: a grown hearth-organ, warmth without flame.
static func _hearthpod_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(1.05, 0.34, 1.05),
			Vector3(0, 0.17, 0), "78350f"),
		_p("sphere", Vector3(0.92, 0.82, 0.92),
			Vector3(0, 0.72, 0), "b45309",
			Basis.IDENTITY, 1.0, "hearth", "f59e0b", 0.65),
		_p("sphere", Vector3(0.48, 0.44, 0.48),
			Vector3(0, 0.86, 0), "f59e0b",
			Basis.IDENTITY, 1.0, "hearth", "fbbf24", 1.25),
	]
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		parts.append(_run(
			Vector3(cos(a) * 0.42, 0.22, sin(a) * 0.42),
			Vector3(cos(a) * 0.2, 1.18, sin(a) * 0.2),
			0.09, "92400e"))
	return parts


static func _banner_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var banner: Dictionary = structure.get("banner", {})
	var tint := String(banner.get("tint_color", "c2b49a"))
	return [
		_p("cylinder", Vector3(0.13, 2.9, 0.13),
			Vector3(0, 1.45, 0), "78716c"),
		_p("cylinder", Vector3(0.07, 1.05, 0.07),
			Vector3(0.48, 2.68, 0), "57534e",
			Basis(Vector3.BACK, PI / 2.0)),
		_p("box", Vector3(0.92, 1.25, 0.045),
			Vector3(0.5, 2.0, 0), tint,
			Basis.IDENTITY, 1.0, "banner_cloth"),
		_p("sphere", Vector3(0.2, 0.2, 0.2),
			Vector3(0, 2.98, 0), "d6d3d1"),
	]


## Bone Chime Sentinel: bone frame, worn skull, hollow
## chime straw on silk — it warns, it never fights.
static func _sentinel_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-0.42, 0.42]:
		parts.append(_run(
			Vector3(sx, 0.0, 0), Vector3(sx * 0.55, 2.25, 0),
			0.09, "e7e0cf"))
	parts.append(_run(
		Vector3(-0.55, 2.18, 0), Vector3(0.55, 2.18, 0),
		0.08, "d6cdb4"))
	parts.append(_p("sphere", Vector3(0.42, 0.48, 0.46),
		Vector3(0, 2.48, 0), "f5f0e1"))
	for sx: float in [-0.11, 0.11]:
		parts.append(_p("sphere", Vector3(0.11, 0.13, 0.05),
			Vector3(sx, 2.5, 0.22), "1c1917"))
	for i in range(7):
		var x := -0.45 + float(i) * 0.15
		var length := 0.55 + float(i % 3) * 0.16
		parts.append(_p("cylinder",
			Vector3(0.035, length, 0.035),
			Vector3(x, 2.18 - length * 0.5, 0), "fde68a",
			Basis.IDENTITY, 1.0, "chime", "f59e0b", 0.22))
	return parts


## Planter: grown pot, soil, root feet, and the tenant at
## its timestamp-derived size (pot scale, dimmed light).
static func _planter_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(0.82, 0.62, 0.82),
			Vector3(0, 0.36, 0), "a3a86b"),
		_p("torus", _torus(0.42, 0.07),
			Vector3(0, 0.68, 0), "7c8a4f",
			Basis(Vector3.RIGHT, PI / 2.0)),
		_p("cylinder", Vector3(0.72, 0.1, 0.72),
			Vector3(0, 0.66, 0), "3f2d1e"),
	]
	for i in range(4):
		var a := float(i) / 4.0 * TAU + 0.4
		parts.append(_run(
			Vector3(cos(a) * 0.3, 0.18, sin(a) * 0.3),
			Vector3(cos(a) * 0.48, 0.02, sin(a) * 0.48),
			0.09, "6b7a45"))
	var planter: Dictionary = structure.get("planter", {})
	var species := String(planter.get("species", ""))
	if species.is_empty():
		return parts
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var growth := BioForgeBaseOffice.planter_growth_effective(
		planter, now_ms)
	var scale_value := BioForgeBaseOffice.PLANTER_POT_SCALE \
		* (0.3 + 0.7 * growth)
	var body := BioForgeFloraBuilder.body_for(species)
	for raw_part: Dictionary in body.get("parts", []):
		var part := raw_part.duplicate()
		part["extents"] = Vector3(part["extents"]) * scale_value
		part["pos"] = Vector3(part["pos"]) * scale_value \
			+ Vector3(0, 0.68, 0)
		part["flag"] = "tenant"
		part["emissive_intensity"] = float(
			part.get("emissive_intensity", 0.0)) \
			* BioForgeBaseOffice.PLANTER_LIGHT_SCALE
		part["tenant_build_scale"] = scale_value
		parts.append(part)
	return parts


## Mycologist's Wall: lattice, forty pegs in spirit,
## mounted caps alive on it, compost bin at its foot.
static func _wall_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-0.92, 0.92]:
		parts.append(_p("box", Vector3(0.13, 2.35, 0.16),
			Vector3(sx, 1.18, 0), "365314"))
	for row in range(5):
		var y := 0.42 + float(row) * 0.44
		parts.append(_p("box", Vector3(1.9, 0.09, 0.12),
			Vector3(0, y, 0), "4d7c0f"))
	for x: float in [-0.62, -0.31, 0.0, 0.31, 0.62]:
		parts.append(_p("box", Vector3(0.07, 2.2, 0.09),
			Vector3(x, 1.2, -0.03), "3f6212"))
	parts.append(_p("box", Vector3(1.25, 0.42, 0.55),
		Vector3(0, 0.21, 0.34), "57534e"))
	parts.append(_p("box", Vector3(1.08, 0.12, 0.42),
		Vector3(0, 0.46, 0.34), "292524"))
	var wall: Dictionary = structure.get("wall", {})
	var mounted: Array = wall.get("mounted", [])
	for index in range(mounted.size()):
		var cap_id := String(mounted[index])
		var col := index % 8
		var row := index / 8
		var x := -0.79 + float(col) * 0.225
		var y := 0.55 + float(row) * 0.42
		var def := BioForgeItemData.def_of(cap_id)
		var color: Color = def.get("color", Color.html("7fe3c8"))
		var glow := cap_id in BioForgeBaseOffice.WALL_GLOW_CAPS
		var emissive := ""
		var intensity := 0.0
		if glow:
			emissive = color.to_html(false)
			intensity = 0.95
		parts.append(_p("cone", Vector3(0.19, 0.16, 0.19),
			Vector3(x, y, 0.14), color.to_html(false),
			Basis.IDENTITY, 1.0, "", emissive, intensity))
		parts.append(_p("cylinder", Vector3(0.06, 0.14, 0.06),
			Vector3(x, y - 0.11, 0.14), "e7e5e4"))
	return parts


## Slumber Husk: gel flesh under fiber skin, breathing.
static func _husk_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("sphere", Vector3(1.55, 0.78, 1.15),
			Vector3(0, 0.42, 0), "f0a6b8",
			Basis.IDENTITY, 1.0, "husk", "ec4899", 0.28),
		_p("sphere", Vector3(1.25, 0.58, 0.9),
			Vector3(0, 0.58, 0), "f9a8d4",
			Basis.IDENTITY, 0.92, "husk", "f472b6", 0.4),
		_p("torus", Vector3(1.15, 0.28, 0.32),
			Vector3(0, 0.78, 0), "be185d",
			Basis(Vector3.RIGHT, PI / 2.0), 1.0, "husk"),
	]
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		parts.append(_p("box", Vector3(0.05, 0.16, 0.05),
			Vector3(cos(a) * 0.58, 0.8, sin(a) * 0.42),
			"fdf2f8", Basis(Vector3.UP, -a), 1.0, "husk"))
	return parts


## Storage pod by tier: the body swells as kits deepen it.
static func _storage_pod_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var contents := BioForgeStorage.contents_of(structure)
	var tier := int(contents["tier"])
	var scale_value: float = [1.0, 1.22, 1.45][tier - 1]
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(1.05, 0.28, 1.05) * scale_value,
			Vector3(0, 0.14 * scale_value, 0), "92400e"),
		_p("sphere", Vector3(1.08, 1.18, 1.08) * scale_value,
			Vector3(0, 0.78 * scale_value, 0), "f59e0b",
			Basis.IDENTITY, 1.0, "", "d97706", 0.22),
		_p("sphere", Vector3(0.72, 0.34, 0.72) * scale_value,
			Vector3(0, 1.42 * scale_value, 0), "b45309"),
		_p("torus", _torus(0.34 * scale_value, 0.045),
			Vector3(0, 1.05 * scale_value, 0.5 * scale_value),
			"fbbf24", Basis.IDENTITY, 1.0, "",
			"f59e0b", 0.7),
	]
	for i in range(5):
		var a := float(i) / 5.0 * TAU + 0.3
		parts.append(_run(
			Vector3(cos(a) * 0.48, 0.2, sin(a) * 0.48)
				* scale_value,
			Vector3(cos(a) * 0.3, 1.38, sin(a) * 0.3)
				* scale_value,
			0.08 * scale_value, "92400e"))
	return parts


static func _sample_rack_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for sx: float in [-0.78, 0.78]:
		parts.append(_p("box", Vector3(0.11, 1.85, 0.42),
			Vector3(sx, 0.93, 0), "365314"))
	for row in range(4):
		var y := 0.34 + float(row) * 0.46
		parts.append(_p("box", Vector3(1.66, 0.08, 0.48),
			Vector3(0, y, 0), "4d7c0f"))
		for i in range(6):
			var x := -0.63 + float(i) * 0.25
			parts.append(_p("cylinder",
				Vector3(0.11, 0.3, 0.11),
				Vector3(x, y + 0.19, 0), "4ade80",
				Basis.IDENTITY, 0.9, "", "22c55e", 0.75))
	return parts


## Culture Vat: translucent sac in a resin rib-frame,
## scaled by tier; gestation law is culture_vat.gd.
static func _vat_parts(
	structure: Dictionary
) -> Array[Dictionary]:
	var vat: Dictionary = structure.get("vat", {})
	var tier := clampi(int(vat.get("tier", 1)), 1, 3)
	var scale_value: float = [1.0, 1.18, 1.36][tier - 1]
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(1.2, 0.3, 1.2) * scale_value,
			Vector3(0, 0.15 * scale_value, 0), "134e4a"),
		_p("sphere", Vector3(1.05, 1.45, 1.05) * scale_value,
			Vector3(0, 1.05 * scale_value, 0), "34d399",
			Basis.IDENTITY, 0.62, "vat", "10b981", 0.55),
		_p("sphere", Vector3(0.62, 0.8, 0.62) * scale_value,
			Vector3(0, 0.92 * scale_value, 0), "a7f3d0",
			Basis.IDENTITY, 0.8, "vat", "34d399", 0.8),
	]
	for i in range(6):
		var a := float(i) / 6.0 * TAU
		parts.append(_run(
			Vector3(cos(a) * 0.58, 0.24, sin(a) * 0.58)
				* scale_value,
			Vector3(cos(a) * 0.34, 1.86, sin(a) * 0.34)
				* scale_value,
			0.09 * scale_value, "0f766e"))
	parts.append(_p("torus",
		_torus(0.38 * scale_value, 0.06),
		Vector3(0, 1.92 * scale_value, 0), "115e59",
		Basis(Vector3.RIGHT, PI / 2.0)))
	return parts


## BioTunnel mouth: ribbed throat, living membrane.
## Pairing/travel is the Departure seam; the mouth grows.
static func _tunnel_parts(
	scale_value: float
) -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("sphere", Vector3(1.9, 0.55, 1.35) * scale_value,
			Vector3(0, 0.2 * scale_value, -0.18), "365314"),
		_p("disc", Vector3(1.55, 1.85, 0.1) * scale_value,
			Vector3(0, 1.05 * scale_value, 0), "2dd4bf",
			Basis(Vector3.RIGHT, PI / 2.0), 0.78, "",
			"14b8a6", 0.85),
	]
	for ring in range(4):
		var radius := (0.88 - float(ring) * 0.1) * scale_value
		parts.append(_p("torus",
			_torus(radius, 0.09 * scale_value),
			Vector3(0, 1.05 * scale_value,
				float(ring) * 0.13 * scale_value),
			"4d7c0f", Basis.IDENTITY, 1.0, "",
			"65a30d", 0.25))
	for sx: float in [-0.82, 0.82]:
		parts.append(_run(
			Vector3(sx, 0.02, 0.1) * scale_value,
			Vector3(sx * 0.72, 1.75, 0) * scale_value,
			0.13 * scale_value, "3f6212"))
	return parts


static func _memorial_parts() -> Array[Dictionary]:
	var parts: Array[Dictionary] = [
		_p("cylinder", Vector3(0.14, 2.5, 0.14),
			Vector3(0, 1.25, 0), "65a30d",
			Basis.IDENTITY, 1.0, "", "84cc16", 0.4),
		_p("sphere", Vector3(0.42, 0.42, 0.42),
			Vector3(0, 2.65, 0), "fbbf24",
			Basis.IDENTITY, 1.0, "", "f59e0b", 1.0),
	]
	for i in range(9):
		var a := float(i) / 9.0 * TAU
		parts.append(_p("sphere", Vector3(0.42, 0.34, 0.42),
			Vector3(cos(a) * 0.95, 0.16, sin(a) * 0.95),
			"78716c"))
	return parts
