class_name BioForgeBaseOffice
extends RefCounted
## Player-grown structures + storage verbs — slice 8
## batch 5 (storage / base building).
##
## Split from world_view.gd and main.gd by separation of
## concerns: the world owns records/rendering/solids, main
## owns pouch spends that leave the world (drops, sky,
## stamina), this office owns placement law, storage
## transfers, and the buildables' own verbs. Every number
## and refusal line is web-verbatim where web states one
## (placement.ts, useToolInteractions.ts, pouch.ts,
## planter.ts, fungusWall.ts, slumber.ts, chimeWatch.ts).
##
## THE LINES THIS BATCH DRAWS, named plainly:
## - Pens LANDED 2026-12-14 (Clarissa's slice, behind
##   parity as ruled): holding_pen + briar fence/gate
##   ride the blueprint cycle; pen law itself lives in
##   world/pen_office.gd, this office only places,
##   panels, and dissolves them.
## - Player's Hand LANDED 2026-12-14 (Adam's amendment,
##   after the pens): calling_bloom + bitterthorn_ward
##   ride the blueprint cycle; dial law lives in
##   world/hand_office.gd + world/one_law.gd, this
##   office only places (one dial per zone — the
##   refusal teaches), panels, and dissolves them.
## - Culture Vat: placement/carry/dissolve here; soup,
##   gestation, broth, hatching, and tier growth are
##   world/culture_vat.gd (batch 6), panelled below.
## - BioTunnel: mouth placement + the one-pair/two-mouth
##   rule land here (pure placement). Pairing and travel
##   are Departure-adjacent and stay a named seam.
## - Slumber Husk: sleep-to-dawn lands here. The shower
##   and hermit dawn gift it skips are unbuilt systems;
##   the skip is structural in the phase jump itself.
##
## Coordinate law: structures store zone-local position
## (the Godot record shape since P5) plus the global grid
## cell. Occupancy reads local position, so a base can
## straddle a zone seam and each record keeps its own
## pieces; storage clusters read world position and pool
## across the seam live.

## The placement grid IS the building module: one home
## in BioForgeStructures.BUILD_CELL (2.5 m, Adam
## 2026-12-21), read here under the placement name.
const CELL_SIZE := BioForgeStructures.BUILD_CELL
const EDGE_PANELS: Array[String] = [
	"chitin_glass_wall", "iris_slit_door", "rootweave_wall",
	"saltglass_pane", "pen_fence", "pen_gate",
]
const GROUND_LAYER: Array[String] = [
	"root_tile_floor", "cultivation_mound", "heart_tile",
]
const NON_BUILDABLE: Array[String] = [
	"cave_mouth", "cave_exit", "cave_descent", "vine_shaft",
	"ruin_landmark", "ruin_exit", "precursor_cache",
	"artifact_heart", "ruin_glyph", "heart_tile",
	# Departure pieces are dealt by the world, never
	# grown from the blueprint cycle (and the dissolve
	# guard keys off this list, so the ring/scar/
	# Presence cannot be solvented away either).
	"portal_ring", "the_scar", "the_presence",
]
const HAND_PLACEABLE: Array[String] = [
	"storage_pod", "biotunnel_mouth", "sample_rack",
]
const MOVABLE: Array[String] = [
	"storage_pod", "sample_rack", "culture_vat",
]
const TUNNEL_MAX_MOUTHS := 2
const DYE_CLOTHS: Array[String] = [
	"veil_cloth", "rib_silk", "deck_silk", "kite_ribbon",
	"mother_wool", "dusk_wool", "lambswool", "banner_fiber",
]
# Planter (planter.ts): one Sol-cycle to mature, pot scale
# 0.45, light dimmed 0.6 — timestamps, never tickers.
const PLANTER_MATURATION_SECONDS := 500.0
const PLANTER_POT_SCALE := 0.45
const PLANTER_LIGHT_SCALE := 0.6
# Mycologist's Wall (fungusWall.ts).
const WALL_BIN_MAX := 10
const WALL_BIN_HARVEST_COST := 6
const WALL_DIGEST_SECONDS := 180.0
const WALL_BIN_FEED: Array[String] = [
	"soft_fiber", "clean_bone", "carapace_scale",
]
const WALL_GLOW_CAPS: Array[String] = [
	"glass_cap", "gloom_cap", "static_cap", "dark_cap",
	"sump_cap",
]
const WALL_DECOMPOSER_CAPS: Array[String] = [
	"compost_cap", "dust_cap", "marrow_cap", "rib_cap",
	"tomb_cap", "husk_cap", "gloom_cap", "dark_cap",
	"sump_cap",
]
# Cultivation mound (itemKinds.ts + fungusWall feed).
const MOUND_KINDS: Array[String] = ["cap", "gel", "greenery"]
const MOUND_FEED_MAX := 12
const MOUND_HARVEST_COST := 5
const MOUND_DECOMPOSER_FEED: Array[String] = [
	"clean_bone", "carapace_scale",
]
# Bone Chime Sentinel (chimeWatch.ts).
const CHIME_WARN_RADIUS := 25.0
const CHIME_WARN_COOLDOWN := 60.0
# Slumber Husk (slumber.ts): dawn just inside the day band.
const SLUMBER_DAWN_PHASE := 0.26

var world: BioForgeWorldView
var selected_blueprint := "root_tile_floor"
## Movable-vault carry: {entity, origin_coords} or {}.
## Session-only, never persisted (web law); the parked
## store gets a projection at park time so a quit
## mid-haul cannot eat the vault.
var carry: Dictionary = {}


# ---------------------------------------------------------------------
# Blueprints
# ---------------------------------------------------------------------

## The blueprint cycle (web useGameInput structureCycle):
## structure-category items in roster order minus the
## non-buildables. Clarissa's pens joined the cycle
## 2026-12-14, parity complete.
static func blueprint_cycle() -> Array[String]:
	var out: Array[String] = []
	for row: String in BioForgeItemData.ITEM_ROWS:
		var fields := row.split("|")
		if fields.size() < 3 or fields[2] != "structure":
			continue
		if fields[0] in NON_BUILDABLE:
			continue
		out.append(fields[0])
	return out


func select_blueprint(item_id: String) -> bool:
	if item_id not in blueprint_cycle():
		return false
	selected_blueprint = item_id
	return true


func cycle_blueprint(direction: int) -> String:
	var cycle := blueprint_cycle()
	if cycle.size() < 2:
		return selected_blueprint
	var index := cycle.find(selected_blueprint)
	index = wrapi(index + direction, 0, cycle.size())
	selected_blueprint = cycle[index]
	return selected_blueprint


func is_hand_placeable(item_id: String) -> bool:
	return item_id in HAND_PLACEABLE


func carrying() -> bool:
	return not carry.is_empty()


func to_dict() -> Dictionary:
	return {"selected_blueprint": selected_blueprint}


func from_dict(state: Dictionary) -> void:
	select_blueprint(String(
		state.get("selected_blueprint", "root_tile_floor")))


# ---------------------------------------------------------------------
# Placement law (placement.ts)
# ---------------------------------------------------------------------

static func is_edge_panel(type: String) -> bool:
	return type in EDGE_PANELS


static func is_ladder(type: String) -> bool:
	return type == "vine_ladder"


## Snap a facing (x, z) to its cardinal (web
## getPlacementRotation snaps yaw to 90° steps). One
## helper feeds every grid-bound placement decision —
## edge axis, panel/ladder yaw, ceiling step — so the
## axis a wall seats on and the yaw it wears can never
## disagree. Before Adam's diagonal report
## (2026-12-27) the axis thresholded the facing but
## the yaw used it raw: facing 30° off north seated
## the wall on the north edge yet skewed it 30° off
## that edge, corners gapping at the joins.
static func cardinal_facing(facing: Vector2) -> Vector2:
	if facing.length() < 0.001:
		return Vector2(0, -1)
	var flat := facing.normalized()
	if absf(flat.x) > absf(flat.y):
		return Vector2(signf(flat.x), 0)
	return Vector2(0, signf(flat.y))


## Snap a camera forward to its cardinal (Godot
## forward is -Z, so the cardinal is read off the
## camera direction directly).
static func snapped_facing(forward: Vector3) -> Vector2:
	return cardinal_facing(Vector2(forward.x, forward.z))


## Structure yaw for a placement: panels and ladders
## are grid-bound, so they run across the SNAPPED
## facing (face roughly east, wall runs north-south
## flush on its edge, diagonal or not); uprights are
## not grid-bound rotationally and face the way the
## player faces, exactly. One getter feeds ghost and
## click alike, so the ghost cannot lie.
static func placement_rotation(
	type: String, facing: Vector2
) -> float:
	if is_edge_panel(type) or is_ladder(type):
		var snapped := cardinal_facing(facing)
		var axis := Vector2(-snapped.y, snapped.x)
		return atan2(-axis.y, axis.x)
	return atan2(facing.x, facing.y)


## The story index a standing piece occupies: stored
## level for indexed records, derived from ground +
## level for legacy ones (BioForgeStructures law).
func _story_of(structure: Dictionary, center: Vector3) -> int:
	var pos: Vector2 = structure["local_position"]
	return BioForgeStructures.story_index_of(structure,
		world.ground_height_at_world(
			center + Vector3(pos.x, 0.0, pos.y)))


## Resolve a ground placement (web placementFor): cell
## pieces at cell centers, panels on the cell edge nearest
## the aim along the snapped facing. Returns a spot:
## {record, local_position, world_position, grid, level,
## rotation, valid, reason}.
func ground_spot(
	type: String, aim_world: Vector3, facing: Vector2
) -> Dictionary:
	var rotation := placement_rotation(type, facing)
	var grid := Vector2i(
		roundi(aim_world.x / CELL_SIZE),
		roundi(aim_world.z / CELL_SIZE))
	var center := Vector2(
		float(grid.x) * CELL_SIZE, float(grid.y) * CELL_SIZE)
	var world_xz := center
	if is_edge_panel(type):
		# Same cardinal the yaw snaps to (see
		# cardinal_facing): facing roughly north or
		# south, the panel runs east-west on that
		# cell's north or south edge, flush.
		var runs_east_west := \
			absf(cardinal_facing(facing).x) < 0.5
		if runs_east_west:
			var side := CELL_SIZE * 0.5
			if aim_world.z < center.y:
				side = -side
			world_xz = Vector2(center.x, center.y + side)
		if not runs_east_west:
			var side := CELL_SIZE * 0.5
			if aim_world.x < center.x:
				side = -side
			world_xz = Vector2(center.x + side, center.y)
	# Ground placement assigns the story index once,
	# here: the index closest to the ground at the
	# spot. From birth on, height derives from that
	# index only. One exception, and it is the point
	# of building a floor run: a floor extending an
	# existing ground floor inherits that floor's
	# story, so the run stays one datum across the
	# contour where the ground index would step.
	var story := BioForgeStructures.story_index_for_height(
		world.ground_height_at_world(
			Vector3(world_xz.x, 0.0, world_xz.y)))
	if type == "root_tile_floor":
		var inherited := _floor_extension_story(
			world_xz, story)
		if inherited > -9000:
			story = inherited
	var spot := _spot_at_world(
		type, world_xz, grid, story, rotation)
	spot["ground_story"] = type == "root_tile_floor"
	return spot


## Floor extends floor inherits story (Adam
## 2026-12-27): the story index of an edge-adjacent
## ground floor, or -9999 when no neighbour floor
## donates one. A neighbour donates only when it is
## itself a ground floor — stamped ground_story at
## birth, the starter pad, or a legacy floor standing
## on its own ground story. An overhead ceiling
## floor never donates: extending beside a house
## must not float the new floor at ceiling height.
## The ground_story stamp is what lets inheritance
## chain cell after cell across a slope instead of
## dying after the first inherited tile. When two
## pads of different stories meet at the aim cell,
## the story closest to the ground index wins.
func _floor_extension_story(
	world_xz: Vector2, ground_story: int
) -> int:
	var best := -9999
	var best_gap := 9999
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for structure: Dictionary in record["data"].get(
				"structures", []):
			if String(structure["type"]) not in [
					"root_tile_floor", "heart_tile"]:
				continue
			var pos: Vector2 = structure["local_position"]
			var neighbour := Vector2(
				center.x + pos.x, center.z + pos.y)
			var delta := neighbour - world_xz
			var edge_adjacent := (
				absf(absf(delta.x) - CELL_SIZE) < 0.01
				and absf(delta.y) < 0.01) or (
				absf(absf(delta.y) - CELL_SIZE) < 0.01
				and absf(delta.x) < 0.01)
			if not edge_adjacent:
				continue
			var story := _story_of(structure, center)
			var donates := bool(
				structure.get("ground_story", false)) \
				or String(structure.get("id", "")) \
					.begins_with("struct_start_") \
				or story == BioForgeStructures \
					.story_index_for_height(
						world.ground_height_at_world(
							Vector3(neighbour.x, 0.0,
								neighbour.y)))
			if not donates:
				continue
			var gap := absi(story - ground_story)
			if gap < best_gap \
					or (gap == best_gap and story < best):
				best = story
				best_gap = gap
	return best


## A spot from a world XZ: finds the loaded record that
## owns it and validates zone bounds. Cell centers keep
## to the world boundary (48 m; outermost 2.5 m centre
## 47.5); edge panels may sit half a module past it, on
## the 48.75 m line their cell touches.
func _spot_at_world(
	type: String, world_xz: Vector2, grid: Vector2i,
	level: int, rotation: float
) -> Dictionary:
	var spot := {
		"type": type, "grid": grid, "level": level,
		"ground_story": false,
		"rotation": rotation, "valid": false, "reason": "",
		"record": {}, "local_position": Vector2.ZERO,
		# Ghost seats where the piece will land: height
		# from the spot's story index only (Adam
		# 2026-12-27), so the ghost cannot promise a
		# height the build will not keep.
		"world_position": Vector3(world_xz.x,
			BioForgeStructures.seat_y_for_placement(
				0.0, level),
			world_xz.y),
	}
	if world.in_instance():
		spot["reason"] = "instance"
		return spot
	var record := _record_owning(world_xz)
	if record.is_empty():
		spot["reason"] = "unloaded"
		return spot
	var center: Vector3 = (record["node"] as Node3D).position
	var local := Vector2(
		world_xz.x - center.x, world_xz.y - center.z)
	spot["record"] = record
	spot["local_position"] = local
	var bound := BioForgeStructures.WORLD_BOUNDARY
	if is_edge_panel(type) or is_ladder(type):
		bound += CELL_SIZE * 0.5
	if absf(local.x) > bound or absf(local.y) > bound:
		spot["reason"] = "bounds"
		return spot
	spot["valid"] = true
	return spot


func _record_owning(world_xz: Vector2) -> Dictionary:
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		if absf(world_xz.x - center.x) <= 50.0 \
				and absf(world_xz.y - center.z) <= 50.0:
			return record
	return {}


func _record_at_coords(coords: Vector2i) -> Dictionary:
	for record: Dictionary in world.active_records():
		if record["data"]["coords"] == coords:
			return record
	return {}


## Occupancy (web occupancyConflict): one panel per edge
## per story, one ladder per edge per story, rug only
## against rug, cell pieces one ground layer + one
## upright per cell per story. Panels/ladders/rugs never
## consume cell layers. Returns the blocker or {}.
func occupancy_conflict(
	type: String, spot: Dictionary
) -> Dictionary:
	var record: Dictionary = spot.get("record", {})
	if record.is_empty():
		return {}
	var local: Vector2 = spot["local_position"]
	var level := int(spot["level"])
	var center: Vector3 = (record["node"] as Node3D).position
	var cell := Vector2i(
		roundi(local.x / CELL_SIZE),
		roundi(local.y / CELL_SIZE))
	for structure: Dictionary in record["data"].get(
			"structures", []):
		if _story_of(structure, center) != level:
			continue
		var other_type := String(structure["type"])
		var other_pos: Vector2 = structure["local_position"]
		if is_ladder(type):
			if is_ladder(other_type) \
					and other_pos.distance_to(local) < 0.01:
				return structure
			continue
		if is_edge_panel(type):
			if is_edge_panel(other_type) \
					and other_pos.distance_to(local) < 0.01:
				return structure
			continue
		if type == "woven_rug":
			if other_type == "woven_rug" and Vector2i(
					roundi(other_pos.x / CELL_SIZE),
					roundi(other_pos.y / CELL_SIZE)) == cell:
				return structure
			continue
		if is_edge_panel(other_type) or is_ladder(other_type):
			continue
		if other_type == "woven_rug":
			continue
		var other_cell := Vector2i(
			roundi(other_pos.x / CELL_SIZE),
			roundi(other_pos.y / CELL_SIZE))
		if other_cell != cell:
			continue
		if (other_type in GROUND_LAYER) \
				== (type in GROUND_LAYER):
			return structure
	return {}


## Full ghost verdict for a ground aim: spot + occupancy
## + pouch. The click reads the same verdict.
func ground_verdict(
	type: String, aim_world: Vector3, facing: Vector2,
	inventory: BioForgeInventory
) -> Dictionary:
	var spot := ground_spot(type, aim_world, facing)
	var conflict := occupancy_conflict(type, spot)
	var valid := bool(spot["valid"]) and conflict.is_empty()
	if is_edge_panel(type) and not conflict.is_empty() \
			and is_edge_panel(String(conflict["type"])):
		# A panel aimed at a walled edge stacks (web): the
		# ghost previews the story above, not a refusal.
		var stacked := _panel_stack_spot(conflict, spot)
		if bool(stacked["valid"]) and occupancy_conflict(
				type, stacked).is_empty():
			spot = stacked
			conflict = {}
			valid = true
	if type == "biotunnel_mouth" \
			and world.count_structures_everywhere(type) \
				>= TUNNEL_MAX_MOUTHS:
		valid = false
		spot["reason"] = "tunnel_full"
	if BioForgeHandOffice.is_dial_type(type) \
			and not dial_conflict(type, spot).is_empty():
		# One dial per zone: the ghost goes red and
		# the click's refusal teaches why.
		valid = false
		spot["reason"] = "dial_standing"
	if inventory != null and not inventory.has(type):
		valid = false
		spot["reason"] = "empty_pouch"
	spot["conflict"] = conflict
	spot["ghost_valid"] = valid
	return spot


## The dial already standing in the spot's zone, as
## {type} — or {} when the zone is neutral. Reads
## the loaded record whole (player pieces merged in
## at zone build), so the verdict and the click agree.
func dial_conflict(type: String, spot: Dictionary) -> Dictionary:
	var record: Dictionary = spot.get("record", {})
	if record.is_empty():
		return {}
	for structure: Dictionary in record["data"].get(
			"structures", []):
		var standing := String(structure["type"])
		if BioForgeHandOffice.is_dial_type(standing):
			return {"type": standing}
	return {}


func _panel_stack_spot(
	panel: Dictionary, ground: Dictionary
) -> Dictionary:
	var record: Dictionary = ground["record"]
	var center: Vector3 = (record["node"] as Node3D).position
	var local: Vector2 = panel["local_position"]
	var world_xz := Vector2(
		center.x + local.x, center.z + local.y)
	return _spot_at_world(
		selected_blueprint, world_xz,
		Vector2i(roundi(world_xz.x / CELL_SIZE),
			roundi(world_xz.y / CELL_SIZE)),
		_story_of(panel, center) + 1,
		float(panel["rotation"]))


## Builder-on-structure target (web handleBuilderOnPanel /
## handleBuilderOnBaseBlock / handleGrowCeiling /
## handlePlaceLadder / handleExtendLadder): the structure
## the camera ray actually addresses, when the selected
## blueprint has a vertical verb on it. Returns
## {record, structure, spot, verb, label, ghost_valid}
## or {} when the click is a ground placement.
func builder_target(
	player_pos: Vector3, ray_origin: Vector3,
	ray_dir: Vector3, facing: Vector2,
	inventory: BioForgeInventory
) -> Dictionary:
	if world.in_instance():
		return {}
	var type := selected_blueprint
	var best: Dictionary = {}
	var best_along := 7.5
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for structure: Dictionary in record["data"].get(
				"structures", []):
			var verb := _builder_verb(type, structure, center)
			if verb.is_empty():
				continue
			var pos: Vector2 = structure["local_position"]
			var level := int(structure.get("level", 0))
			var height := 1.1
			if String(structure["type"]) == "root_tile_floor":
				height = 0.15
			var target_at := center + Vector3(pos.x,
				BioForgeStructures.seat_y(structure,
					world.ground_height_at_world(
						center + Vector3(pos.x, 0.0, pos.y)))
					+ height, pos.y)
			if target_at.distance_to(player_pos) > 5.5:
				continue
			var to_target := target_at - ray_origin
			var along := to_target.dot(ray_dir)
			if along < 0.0 or along > best_along:
				continue
			var closest := ray_origin + ray_dir * along
			if closest.distance_to(target_at) > 1.35:
				continue
			best_along = along
			best = {
				"record": record, "structure": structure,
				"verb": verb, "position": target_at,
			}
	if best.is_empty():
		return {}
	var spot := _special_spot(
		type, best, player_pos, facing)
	if spot.is_empty():
		return {}
	best["spot"] = spot
	best["ghost_valid"] = bool(spot["valid"]) \
		and occupancy_conflict(type, spot).is_empty() \
		and inventory.has(type)
	var name := String(BioForgeItemData.def_of(type).get(
		"name", type))
	var labels := {
		"stack": "E — Stack " + name + " above",
		"ceiling": "E — Lay " + name + " overhead",
		"base_panel": "E — Grow " + name + " from this base",
		"base_ceiling": "E — Roof this base with " + name,
		"grow_ceiling": "E — Grow ceiling toward facing",
		"place_ladder": "E — Grow vine ladder on this wall",
		"extend_ladder": "E — Extend vine ladder upward",
	}
	best["label"] = String(labels.get(
		String(best["verb"]), "E — Build"))
	return best


func _builder_verb(
	type: String, structure: Dictionary, center: Vector3
) -> String:
	var other := String(structure["type"])
	if is_ladder(type):
		if is_edge_panel(other):
			return "place_ladder"
		if is_ladder(other):
			return "extend_ladder"
		return ""
	if type == "root_tile_floor" and other == "root_tile_floor":
		# A floor grows a ceiling only when it already
		# stands above its ground story — it is itself
		# a ceiling. A hillside ground floor at index 2
		# is still a ground floor.
		var pos: Vector2 = structure["local_position"]
		var ground_story := BioForgeStructures \
			.story_index_for_height(
				world.ground_height_at_world(
					center + Vector3(pos.x, 0.0, pos.y)))
		var ground_floor := bool(
			structure.get("ground_story", false)) \
			or String(structure.get("id", "")) \
				.begins_with("struct_start_")
		if not ground_floor \
				and _story_of(structure, center) > ground_story:
			return "grow_ceiling"
	if is_edge_panel(other):
		if is_edge_panel(type):
			return "stack"
		if type == "root_tile_floor":
			return "ceiling"
		return ""
	if not is_edge_panel(type) and type != "root_tile_floor":
		return ""
	if other in ["vine_ladder", "root_tile_floor",
			"cultivation_mound", "woven_rug"]:
		return ""
	if is_edge_panel(type):
		return "base_panel"
	return "base_ceiling"


func _special_spot(
	type: String, target: Dictionary,
	player_pos: Vector3, facing: Vector2
) -> Dictionary:
	var record: Dictionary = target["record"]
	var structure: Dictionary = target["structure"]
	var center: Vector3 = (record["node"] as Node3D).position
	var local: Vector2 = structure["local_position"]
	var world_xz := Vector2(
		center.x + local.x, center.z + local.y)
	var level := _story_of(structure, center)
	var verb := String(target["verb"])
	if verb == "stack":
		return _spot_at_world(type, world_xz, Vector2i(
			roundi(world_xz.x / CELL_SIZE),
			roundi(world_xz.y / CELL_SIZE)), level + 1,
			float(structure["rotation"]))
	if verb == "ceiling":
		# Roof the cell on the player's side of the panel.
		var runs_east_west := absf(sin(
			float(structure["rotation"]))) < 0.7
		var cell_center := world_xz
		if runs_east_west:
			var side := CELL_SIZE * 0.5
			if player_pos.z < world_xz.y:
				side = -side
			cell_center = Vector2(
				world_xz.x, world_xz.y + side)
		if not runs_east_west:
			var side := CELL_SIZE * 0.5
			if player_pos.x < world_xz.x:
				side = -side
			cell_center = Vector2(
				world_xz.x + side, world_xz.y)
		return _spot_at_world(type, cell_center, Vector2i(
			roundi(cell_center.x / CELL_SIZE),
			roundi(cell_center.y / CELL_SIZE)), level + 1, 0.0)
	if verb == "base_panel":
		var rotation := placement_rotation(type, facing)
		var spot := ground_spot(type, Vector3(
			world_xz.x, 0.0, world_xz.y), facing)
		spot["level"] = level
		spot["world_position"] = Vector3(
			spot["world_position"].x,
			BioForgeStructures.seat_y_for_placement(
				0.0, level),
			spot["world_position"].z)
		spot["rotation"] = rotation
		return spot
	if verb == "base_ceiling":
		var cell_center := Vector2(
			roundi(world_xz.x / CELL_SIZE) * CELL_SIZE,
			roundi(world_xz.y / CELL_SIZE) * CELL_SIZE)
		return _spot_at_world(type, cell_center, Vector2i(
			roundi(cell_center.x / CELL_SIZE),
			roundi(cell_center.y / CELL_SIZE)), level + 1, 0.0)
	if verb == "grow_ceiling":
		# Sibling of the diagonal wall: the ceiling
		# steps one whole module toward the SNAPPED
		# facing, so a diagonal look grows the next
		# cell centre, not a floor floating off-grid
		# between four centres.
		var next_center := world_xz \
			+ cardinal_facing(facing) * CELL_SIZE
		return _spot_at_world(type, next_center, Vector2i(
			roundi(next_center.x / CELL_SIZE),
			roundi(next_center.y / CELL_SIZE)), level, 0.0)
	if verb == "place_ladder":
		return _spot_at_world(type, world_xz, Vector2i(
			roundi(world_xz.x / CELL_SIZE),
			roundi(world_xz.y / CELL_SIZE)), level,
			float(structure["rotation"]))
	if verb == "extend_ladder":
		var wall_above := false
		for other: Dictionary in record["data"].get(
				"structures", []):
			if is_edge_panel(String(other["type"])) \
					and _story_of(other, center) == level + 1 \
					and Vector2(other["local_position"]) \
						.distance_to(local) < 0.01:
				wall_above = true
		if not wall_above:
			return {"valid": false, "reason": "no_wall_above",
				"record": record, "local_position": local,
				"level": level + 1, "rotation": 0.0,
				"grid": Vector2i.ZERO,
				"world_position": Vector3.ZERO, "type": type}
		return _spot_at_world(type, world_xz, Vector2i(
			roundi(world_xz.x / CELL_SIZE),
			roundi(world_xz.y / CELL_SIZE)), level + 1,
			float(structure["rotation"]))
	return {}


## Place the selected blueprint: special target when the
## ray addresses one, else the ground aim. Costs consume
## only after validity succeeds (web order). Returns
## {ok, title, body, structure, record, position}.
func place_selected(
	inventory: BioForgeInventory, aim_world: Vector3,
	player_pos: Vector3, facing: Vector2,
	special: Dictionary = {}
) -> Dictionary:
	var type := selected_blueprint
	var name := String(BioForgeItemData.def_of(type).get(
		"name", type))
	if world.in_instance():
		var kind := world.instance_kind_name()
		var body := "The cavern rejects construction — " \
			+ "for now. What you build belongs on the surface."
		if kind == "ruin":
			body = "The ruin rejects construction — for now. " \
				+ "What you build belongs on the surface."
		return _refusal("Unstable Ground", body)
	if not inventory.has(type):
		return _refusal("Insufficient Seed-Nodes",
			"No " + name + " remaining in pouch. " \
			+ "Synthesize more at Bio-Forge [B].")
	var spot: Dictionary
	var verb := "ground"
	if not special.is_empty():
		spot = special["spot"]
		verb = String(special["verb"])
	if special.is_empty():
		spot = ground_verdict(type, aim_world, facing, inventory)
	if not bool(spot.get("valid", false)):
		if String(spot.get("reason", "")) == "no_wall_above":
			return _refusal("Nothing to Grow Onto",
				"Ladders climb walls — stack a wall above " \
				+ "this one first.")
		return _refusal("No Footing Here",
			"That spot stands outside the country you can " \
			+ "build in — step closer to open ground.")
	var conflict := occupancy_conflict(type, spot)
	if not conflict.is_empty():
		return _conflict_refusal(type, verb)
	if BioForgeHandOffice.is_dial_type(type):
		var standing := dial_conflict(type, spot)
		if not standing.is_empty():
			return BioForgeHandOffice.conflict_refusal(
				type, String(standing["type"]))
	if type == "biotunnel_mouth" \
			and world.count_structures_everywhere(type) \
				>= TUNNEL_MAX_MOUTHS:
		return _refusal("The Tunnel Is Already Whole",
			"One organism, two mouths — that is all a " \
			+ "BioTunnel can be. Dissolve an end to move it.")
	if not inventory.deduct(type, 1):
		return _refusal("Insufficient Seed-Nodes",
			"No " + name + " remaining in pouch. " \
			+ "Synthesize more at Bio-Forge [B].")
	var structure := _born_record(type, spot)
	var record: Dictionary = spot["record"]
	record["data"]["structures"].append(structure)
	world.rebuild_structures(record)
	world.park_record_now(record)
	var titles := {
		"ground": "Living Composite Placed",
		"stack": "Story Stacked",
		"ceiling": "Ceiling Laid",
		"base_panel": "Built on Base",
		"base_ceiling": "Ceiling Laid",
		"grow_ceiling": "Ceiling Grown",
		"place_ladder": "Ladder Grown",
		"extend_ladder": "Ladder Extended",
	}
	var bodies := {
		"ground": "Grown " + name \
			+ ". Fully recyclable via Solvent Sprayer [4].",
		"stack": name + " grown on top — story " \
			+ str(int(spot["level"]) + 1) + " rises.",
		"ceiling": name + " laid overhead — a ceiling " \
			+ "below, the floor of story " \
			+ str(int(spot["level"]) + 1) + " above.",
		"base_panel": name \
			+ " grown from the base block — base blocks " \
			+ "anchor building.",
		"base_ceiling": name + " laid overhead — a ceiling " \
			+ "below, the floor of story " \
			+ str(int(spot["level"]) + 1) + " above.",
		"grow_ceiling": name + " extended overhead — story " \
			+ str(int(spot["level"]) + 1) \
			+ "'s floor grows toward your facing.",
		"place_ladder": "A vine ladder climbs this wall. " \
			+ "Click it to climb up.",
		"extend_ladder": "The vine ladder now reaches story " \
			+ str(int(spot["level"]) + 1) + ".",
	}
	var body := String(bodies.get(verb, "Grown " + name + "."))
	if BioForgeHandOffice.is_dial_type(type):
		body = BioForgeHandOffice.placed_body(type)
	if type == "holding_pen":
		body = world.pen_office.preview_text(Vector2(
			spot["world_position"].x,
			spot["world_position"].z)) \
			+ " Walk two tamed adults of a kind inside, " \
			+ "order them to stay, and stock the trough " \
			+ "with Bio-Pellets."
	return {
		"ok": true,
		"title": String(titles.get(verb, "Living Composite Placed")),
		"body": body,
		"structure": structure, "record": record,
		"position": spot["world_position"],
	}


func _conflict_refusal(type: String, verb: String) -> Dictionary:
	if verb == "place_ladder":
		return _refusal("Ladder Already Grown",
			"A vine ladder already climbs this wall at " \
			+ "this height.")
	if verb == "extend_ladder":
		return _refusal("Ladder Already Grown",
			"The ladder already reaches that story here.")
	if verb != "ground":
		return _refusal("Story Occupied",
			"Something is already built at that height " \
			+ "there. Dissolve it with the Solvent " \
			+ "Sprayer [4] to rebuild.")
	if is_edge_panel(type):
		return _refusal("Edge Occupied",
			"A wall or door already stands on that edge. " \
			+ "Dissolve it with the Solvent Sprayer [4] " \
			+ "to rebuild.")
	if type in GROUND_LAYER:
		return _refusal("Tile Already Floored",
			"That tile already has a floor or a mound — " \
			+ "one ground layer per tile.")
	return _refusal("Tile Occupied",
		"Something is already built on that tile. " \
		+ "Dissolve it with the Solvent Sprayer [4] " \
		+ "to rebuild.")


func _refusal(title: String, body: String) -> Dictionary:
	return {"ok": false, "title": title, "body": body}


## A player-grown record at birth (web handleBuildPlacement
## spreads): health 120, per-piece state stamped whole.
func _born_record(type: String, spot: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var structure := {
		"id": "struct_" + str(world.now_ms()) + "_" \
			+ str(rng.randi_range(100000, 999999)),
		"type": type,
		"local_position": spot["local_position"],
		"rotation": float(spot["rotation"]),
		"level": int(spot["level"]),
		"story_indexed": true,
		"ground_story": bool(spot.get("ground_story", false)),
		"health": 120, "max_health": 120,
		"door_open": 0.0,
		"grid": spot["grid"],
		"player_placed": true,
		"placed_at_ms": world.now_ms(),
	}
	var born := {
		"storage_pod": func() -> void:
			structure["storage"] = BioForgeStorage.empty_contents(),
		"sample_rack": func() -> void:
			structure["storage"] = BioForgeStorage.empty_contents(),
		"culture_vat": func() -> void:
			structure["vat"] = {"tier": 1},
		"biotunnel_mouth": func() -> void:
			structure["tunnel"] = {"paired": false},
		"banner_post": func() -> void:
			structure["banner"] = {},
		"bone_chime_sentinel": func() -> void:
			structure["chime"] = {"last_warn_at": 0.0},
		"mycologist_wall": func() -> void:
			structure["wall"] = {
				"mounted": [], "bin_stock": 0, "bin_done": 0,
				"bin_clock": 0.0, "bin_anchor_ms": world.now_ms(),
			},
		"planter": func() -> void:
			structure["planter"] = {
				"species": "", "planted_at": 0, "growth": 0.0,
			},
		"cultivation_mound": func() -> void:
			structure["mound"] = {"stock": 0},
		"holding_pen": func() -> void:
			structure["pen"] = {"trough": 0, "cycles": {}},
	}
	var stamper: Callable = born.get(type, Callable())
	if stamper.is_valid():
		stamper.call()
	return structure


# ---------------------------------------------------------------------
# Structure interaction targets
# ---------------------------------------------------------------------

## Nearest buildable the active tool addresses as itself
## (web handleStructureInteract grammar): storage/rack/
## planter/wall open panels, husk sleeps, banner dyes,
## mound feeds, ladder climbs, vat/tunnel name their
## seam, hearth/sentinel describe. Builder, solvent, and
## scanner keep their own verbs and never land here.
func nearest_interactable(
	player_pos: Vector3, tool_id: String
) -> Dictionary:
	if tool_id in ["builder", "solvent_sprayer",
			"bio_scanner", "striker"]:
		return {}
	var verbs := {
		"storage_pod": "Open", "sample_rack": "Open",
		"planter": "Open", "mycologist_wall": "Open",
		"culture_vat": "Open", "holding_pen": "Open",
		"calling_bloom": "Read", "bitterthorn_ward": "Read",
		"biotunnel_mouth": "Address",
		# Departure + ruin work (Asks/Departure landing):
		# the ring, scar, Presence, memorial, and deep
		# mouth are addressed; hearts/caches open with
		# the glove (main checks the tool); glyphs read.
		"portal_ring": "Address", "the_scar": "Address",
		"the_presence": "Address", "memorial": "Address",
		"deep_biotunnel_mouth": "Address",
		"artifact_heart": "Open", "precursor_cache": "Open",
		"ruin_glyph": "Read",
		"slumber_husk": "Sleep in", "banner_post": "Dye",
		"cultivation_mound": "Tend", "vine_ladder": "Climb",
		"hearthpod": "Warm hands at",
		"bone_chime_sentinel": "Listen to",
	}
	# Main dispatches on this verb; the label alone
	# never worked the structure (pen slice caught it).
	var dispatch := {
		"storage_pod": "open_panel",
		"sample_rack": "open_panel",
		"planter": "open_panel",
		"mycologist_wall": "open_panel",
		"culture_vat": "open_panel",
		"holding_pen": "open_panel",
		"calling_bloom": "open_panel",
		"bitterthorn_ward": "open_panel",
		"biotunnel_mouth": "tunnel",
		"portal_ring": "departure", "the_scar": "departure",
		"the_presence": "departure", "memorial": "departure",
		"deep_biotunnel_mouth": "departure",
		"artifact_heart": "ruin_loot",
		"precursor_cache": "ruin_loot",
		"ruin_glyph": "glyph",
		"slumber_husk": "sleep", "banner_post": "dye",
		"cultivation_mound": "tend_mound",
		"vine_ladder": "climb", "hearthpod": "warm",
		"bone_chime_sentinel": "listen",
	}
	if tool_id == "planter_trowel":
		verbs.erase("cultivation_mound")
	var best: Dictionary = {}
	var best_dist := BioForgeWorldView.INTERACT_RANGE
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for structure: Dictionary in record["data"].get(
				"structures", []):
			var type := String(structure["type"])
			if not verbs.has(type):
				continue
			var pos: Vector2 = structure["local_position"]
			var at := center + Vector3(pos.x,
				BioForgeStructures.seat_y(structure,
					world.ground_height_at_world(
						center + Vector3(pos.x, 0.0, pos.y))),
				pos.y)
			var dist := Vector2(player_pos.x, player_pos.z) \
				.distance_to(Vector2(at.x, at.z))
			if dist > best_dist:
				continue
			best_dist = dist
			var name := String(BioForgeItemData.def_of(type).get(
				"name", type))
			best = {
				"kind": "structure", "record": record,
				"structure": structure, "position": at,
				"verb": String(dispatch[type]),
				"distance": dist,
				"label": "E — " + String(verbs[type]) + " " + name,
			}
	return best


func structure_world_position(
	record: Dictionary, structure: Dictionary
) -> Vector3:
	var center: Vector3 = (record["node"] as Node3D).position
	var pos: Vector2 = structure["local_position"]
	return center + Vector3(pos.x,
		BioForgeStructures.seat_y(structure,
			world.ground_height_at_world(
				center + Vector3(pos.x, 0.0, pos.y))),
		pos.y)


# ---------------------------------------------------------------------
# Storage transfers (useStorage.ts)
# ---------------------------------------------------------------------

func _storage_members() -> Array:
	var members: Array = []
	for record: Dictionary in world.active_records():
		for structure: Dictionary in record["data"].get(
				"structures", []):
			if String(structure["type"]) not in [
					"storage_pod", "sample_rack"]:
				continue
			members.append({
				"record": record, "structure": structure,
				"world_position": structure_world_position(
					record, structure),
			})
	return members


func cluster_for(target: Dictionary) -> Array:
	var root := {
		"record": target["record"],
		"structure": target["structure"],
		"world_position": structure_world_position(
			target["record"], target["structure"]),
	}
	return BioForgeStorage.cluster_of(_storage_members(), root)


func deposit(
	target: Dictionary, item_id: String,
	inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	if BioForgeStorage.is_slotted_upgrade(item_id):
		return _refusal("Slotted Into Your Gear",
			"That upgrade is grown into your equipment — " \
			+ "it can't be stashed.")
	if String(structure["type"]) == "sample_rack" \
			and not BioForgeStorage.is_sample_item(item_id):
		return _refusal("Samples Only",
			"The rack's shelves hold sample vials and " \
			+ "nothing else.")
	var held := inventory.count_of(item_id)
	var remaining := held
	var moved := 0
	var writes: Array = []
	for member: Dictionary in cluster_for(target):
		if remaining <= 0:
			break
		var member_structure: Dictionary = member["structure"]
		var contents := BioForgeStorage.contents_of(
			member_structure)
		var caps := BioForgeStorage.caps_for(
			String(member_structure["type"]),
			int(contents["tier"]))
		var take := mini(remaining, BioForgeStorage.room_for(
			contents, item_id, caps))
		if take > 0:
			writes.append([member, contents, take])
			remaining -= take
			moved += take
	if moved <= 0:
		return _refusal("Storage Is Full",
			"No room in this storage for that — grow it, " \
			+ "or set another pod beside it.")
	inventory.deduct(item_id, moved)
	for write: Array in writes:
		var member: Dictionary = write[0]
		var contents: Dictionary = write[1]
		var items: Dictionary = contents["items"]
		items[item_id] = int(items.get(item_id, 0)) \
			+ int(write[2])
		contents["items"] = items
		member["structure"]["storage"] = contents
		world.park_record_now(member["record"])
	var name := String(BioForgeItemData.def_of(item_id).get(
		"name", item_id))
	return {"ok": true, "moved": moved,
		"title": "Stashed",
		"body": str(moved) + "× " + name + " put away."}


func withdraw(
	target: Dictionary, item_id: String,
	inventory: BioForgeInventory
) -> Dictionary:
	var members := cluster_for(target)
	var stored := int(BioForgeStorage.merged_items(
		members).get(item_id, 0))
	var cap := inventory.stack_cap(item_id)
	var move := mini(stored,
		maxi(0, cap - inventory.count_of(item_id)))
	if move <= 0:
		var name := String(BioForgeItemData.def_of(item_id).get(
			"name", item_id))
		return _refusal("Pouch Is Full",
			"No room for more " + name \
			+ " — your stacks hold " + str(cap) + ".")
	inventory.add(item_id, move)
	var remaining := move
	for member: Dictionary in members:
		if remaining <= 0:
			break
		var contents := BioForgeStorage.contents_of(
			member["structure"])
		var items: Dictionary = contents["items"]
		var here := int(items.get(item_id, 0))
		var take := mini(here, remaining)
		if take > 0:
			remaining -= take
			items[item_id] = here - take
			if int(items[item_id]) <= 0:
				items.erase(item_id)
			contents["items"] = items
			member["structure"]["storage"] = contents
			world.park_record_now(member["record"])
	var name := String(BioForgeItemData.def_of(item_id).get(
		"name", item_id))
	return {"ok": true, "moved": move,
		"title": "Taken",
		"body": str(move) + "× " + name + " back in hand."}


func upgrade_storage(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	if String(structure["type"]) == "sample_rack":
		return _refusal("Grown to Size",
			"The rack's shelves never deepen.")
	var contents := BioForgeStorage.contents_of(structure)
	var kit := BioForgeStorage.kit_for(int(contents["tier"]))
	if kit.is_empty():
		return _refusal("Fully Grown",
			"This vault can grow no deeper.")
	if not inventory.deduct(kit, 1):
		var kit_name := String(BioForgeItemData.def_of(kit).get(
			"name", kit))
		return _refusal("No Kit in Pouch",
			"Growing deeper takes a " + kit_name + ".")
	contents["tier"] = int(contents["tier"]) + 1
	structure["storage"] = contents
	world.rebuild_structures(target["record"])
	world.park_record_now(target["record"])
	return {"ok": true, "title": "Storage Grew",
		"body": "The pod drinks the graft and swells — " \
			+ "a bigger home for your things now (tier " \
			+ str(int(contents["tier"])) + ")."}


# ---------------------------------------------------------------------
# Movable vaults (movableVaults.ts + useCarryVault.ts)
# ---------------------------------------------------------------------

func lift_carry(target: Dictionary) -> Dictionary:
	if carrying():
		return _refusal("Already Carrying",
			"Set the carried vault down before lifting " \
			+ "another — one haul at a time.")
	var structure: Dictionary = target["structure"]
	if String(structure["type"]) not in MOVABLE:
		return _refusal("Rooted Fast",
			"Only storage pods, sample racks, and culture " \
			+ "vats lift whole.")
	var record: Dictionary = target["record"]
	record["data"]["structures"].erase(structure)
	carry = {
		"entity": structure.duplicate(true),
		"origin_coords": record["data"]["coords"],
	}
	world.rebuild_structures(record)
	world.park_record_now(record)
	var name := String(BioForgeItemData.def_of(
		String(structure["type"])).get("name", "Vault"))
	return {"ok": true, "title": "Vault Lifted",
		"body": name + " rides with you — tool-less and " \
			+ "defenseless for the haul. E / USE sets it " \
			+ "down; Esc or the banner sets it back where " \
			+ "it stood."}


func carry_verdict(
	aim_world: Vector3, facing: Vector2
) -> Dictionary:
	if not carrying():
		return {}
	var type := String(carry["entity"]["type"])
	var spot := ground_spot(type, aim_world, facing)
	spot["ghost_valid"] = bool(spot["valid"]) \
		and occupancy_conflict(type, spot).is_empty()
	spot["conflict"] = occupancy_conflict(type, spot)
	return spot


func put_down_carry(
	aim_world: Vector3, facing: Vector2
) -> Dictionary:
	if not carrying():
		return _refusal("Hands Empty", "Nothing rides with you.")
	if world.in_instance():
		return _refusal("No Footing Here",
			"A vault can only be set down on open surface " \
			+ "ground — carry it back out first.")
	var spot := carry_verdict(aim_world, facing)
	if not bool(spot.get("ghost_valid", false)):
		return _refusal("Spot Refused",
			"Something already stands there — the haul " \
			+ "continues.")
	var entity: Dictionary = carry["entity"].duplicate(true)
	entity["local_position"] = spot["local_position"]
	entity["grid"] = spot["grid"]
	entity["level"] = int(spot["level"])
	entity["story_indexed"] = true
	entity["rotation"] = float(spot["rotation"])
	entity["player_placed"] = true
	var record: Dictionary = spot["record"]
	record["data"]["structures"].append(entity)
	carry = {}
	world.rebuild_structures(record)
	world.park_record_now(record)
	var name := String(BioForgeItemData.def_of(
		String(entity["type"])).get("name", "Vault"))
	return {"ok": true, "title": "Vault Set Down",
		"body": name + " settles — whole, contents and " \
			+ "all, exactly as it was lifted.",
		"structure": entity, "record": record}


func cancel_carry() -> Dictionary:
	if not carrying():
		return _refusal("Hands Empty", "Nothing rides with you.")
	var entity: Dictionary = carry["entity"].duplicate(true)
	var origin: Vector2i = carry["origin_coords"]
	carry = {}
	var record := _record_at_coords(origin)
	if not record.is_empty():
		var present := false
		for structure: Dictionary in record["data"].get(
				"structures", []):
			if String(structure["id"]) == String(entity["id"]):
				present = true
		if not present:
			record["data"]["structures"].append(entity)
			world.rebuild_structures(record)
			world.park_record_now(record)
	if record.is_empty():
		world.append_parked_player_structure(origin, entity)
	return {"ok": true, "title": "Carry Cancelled",
		"body": "The vault settles back exactly where you " \
			+ "lifted it — whole, nothing lost."}


## Save-time projection (web projectCarryForSave): the
## carried entity as it would stand at the player's feet,
## for the parked snapshot only. The carry itself is
## never persisted.
func carry_projection(player_pos: Vector3) -> Dictionary:
	if not carrying():
		return {}
	var entity: Dictionary = carry["entity"].duplicate(true)
	var record := _record_owning(
		Vector2(player_pos.x, player_pos.z))
	if record.is_empty():
		return {}
	var center: Vector3 = (record["node"] as Node3D).position
	entity["local_position"] = Vector2(
		player_pos.x - center.x, player_pos.z - center.z)
	entity["grid"] = Vector2i(
		roundi(player_pos.x / CELL_SIZE),
		roundi(player_pos.z / CELL_SIZE))
	entity["level"] = BioForgeStructures \
		.story_index_for_height(
			world.ground_height_at_world(player_pos))
	entity["story_indexed"] = true
	entity["player_placed"] = true
	return {"record": record, "entity": entity}


# ---------------------------------------------------------------------
# Dissolve reclaim (handleSolventSprayer)
# ---------------------------------------------------------------------

## Dissolve one structure whole: the kit itself, absorbed
## tier kits, stored contents, planter tenant, gestating
## sample, and mounted caps all return through the
## ordinary pouch gain (overflow drops at the player's
## feet in main). Mounted caps return here even though
## web's generic path forgets them — whole pickup is
## Adam's law, and a mounted cap is stored property.
func dissolve_structure(target: Dictionary) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var type := String(structure["type"])
	var name := String(BioForgeItemData.def_of(type).get(
		"name", type))
	if type == "heart_tile":
		return _refusal("The Land Keeps Its Heart",
			"The heart tile does not dissolve. It is where " \
			+ "the land wakes you.")
	var world_grown := {
		"cave_mouth": "Ancient stone shrugs off the solvent " \
			+ "— cave mouths are part of the world, not " \
			+ "your building.",
		"ruin_landmark": "Ancient stone shrugs off the " \
			+ "solvent — precursor ruins are part of the " \
			+ "world, not your building.",
		"cave_exit": "The way home is part of the cave " \
			+ "itself — the solvent cannot take it.",
		"cave_descent": "The shaft is the cave's own throat " \
			+ "— the solvent cannot take it.",
		"vine_shaft": "The vine is alive, and rooted deeper " \
			+ "than the solvent can reach.",
		"ruin_exit": "The threshold is part of the ruin " \
			+ "itself — the solvent cannot take it.",
		"ruin_glyph": "The glyph has outlasted centuries " \
			+ "and worse than solvent.",
		"artifact_heart": "Precursor work shrugs off the " \
			+ "solvent. Open it with the glove, or leave " \
			+ "it beating.",
		"precursor_cache": "Precursor work shrugs off " \
			+ "the solvent. Open it with the glove.",
		"portal_ring": "The station's ring was here " \
			+ "before you. The solvent cannot unmake " \
			+ "their road.",
		"the_scar": "The tear does not dissolve. It is " \
			+ "not made of anything solvent knows.",
		"the_presence": "It regards the sprayer the way " \
			+ "weather regards a fence. No.",
	}
	if world_grown.has(type):
		return _refusal("Undissolvable",
			String(world_grown[type]))
	if type not in blueprint_cycle() \
			and not bool(structure.get("player_placed", false)):
		return _refusal("Undissolvable",
			"The " + name + " was grown by the world, not " \
			+ "by hand — the solvent leaves it standing.")
	var collected: Dictionary = {}
	var returned_contents := false
	var vat: Dictionary = structure.get("vat", {})
	var gestating: Dictionary = vat.get("gestating", {})
	if type == "culture_vat" and not gestating.is_empty():
		var sample := "sample_" + String(
			gestating.get("species", ""))
		if BioForgeItemData.has_item(sample):
			_add_collected(collected, sample, 1)
			returned_contents = true
	var broth: Dictionary = vat.get("broth", {})
	if type == "culture_vat" and not broth.is_empty():
		# Whole pickup: the loaded gel returns; only its
		# fermentation warmth is lost (broth law).
		_add_collected(collected, String(broth["gel_id"]), 1)
		returned_contents = true
	var planter: Dictionary = structure.get("planter", {})
	if type == "planter" \
			and not String(planter.get("species", "")).is_empty():
		var tenant_back := BioForgeHarvest.propagule_item_of(
			String(planter["species"]))
		if not tenant_back.is_empty():
			_add_collected(collected, tenant_back, 1)
			returned_contents = true
	if type in ["storage_pod", "sample_rack"]:
		var contents := BioForgeStorage.contents_of(structure)
		var items: Dictionary = contents["items"]
		for item_id: String in items.keys():
			_add_collected(collected, item_id, int(items[item_id]))
			returned_contents = true
	var pen: Dictionary = structure.get("pen", {})
	if type == "holding_pen" \
			and int(pen.get("trough", 0)) > 0:
		# Whole pickup: the trough's pellets return;
		# residents simply stand in open country again
		# (a split yard pauses, never culls).
		_add_collected(collected, "bio_pellet",
			int(pen["trough"]))
		returned_contents = true
	var wall: Dictionary = structure.get("wall", {})
	for cap_id: String in wall.get("mounted", []):
		_add_collected(collected, cap_id, 1)
		returned_contents = true
	var returned_kits: Array[String] = []
	var storage: Dictionary = structure.get("storage", {})
	for step in range(1, int(storage.get("tier", 1))):
		var kit := BioForgeStorage.kit_for(step)
		if not kit.is_empty():
			_add_collected(collected, kit, 1)
			returned_kits.append(String(
				BioForgeItemData.def_of(kit).get("name", kit)))
	if type == "culture_vat":
		var vat_kits := {1: "vat_kit_rich", 2: "vat_kit_deep"}
		for step in range(1, int(vat.get("tier", 1))):
			var kit := String(vat_kits.get(step, ""))
			if not kit.is_empty():
				_add_collected(collected, kit, 1)
				returned_kits.append(String(
					BioForgeItemData.def_of(kit).get(
						"name", kit)))
	_add_collected(collected, type, 1)
	var record: Dictionary = target["record"]
	record["data"]["structures"].erase(structure)
	if not bool(structure.get("player_placed", false)):
		world.mark_structure_removed(record, structure)
	world.rebuild_structures(record)
	world.park_record_now(record)
	var lines: Array = []
	for item_id: String in collected.keys():
		lines.append([item_id, int(collected[item_id])])
	var body := "Gentle enzyme returned 100% of " + name \
		+ " to your pouch."
	if not returned_kits.is_empty():
		body += " Tier kits back: " \
			+ ", ".join(returned_kits) + "."
	if returned_contents:
		body += " Contents returned with it."
	return {"ok": true, "title": "Bio-Structure Dissolved",
		"body": body, "collected": lines, "lines": lines,
		"name": name, "position": target["position"]}


func _add_collected(
	collected: Dictionary, item_id: String, count: int
) -> void:
	collected[item_id] = int(collected.get(item_id, 0)) + count


# ---------------------------------------------------------------------
# Buildable verbs: planter, wall, mound, banner, ladder
# ---------------------------------------------------------------------

## Planter tenant growth, effective now (planter.ts
## timestamp law): base banked at the anchor plus honest
## elapsed over one Sol-cycle. Pure read, writes nothing.
static func planter_growth_effective(
	planter: Dictionary, now_ms: int
) -> float:
	var anchor := int(planter.get("anchor_ms", now_ms))
	var elapsed := maxf(0.0, float(now_ms - anchor) / 1000.0)
	return minf(1.0, float(planter.get("growth", 0.0)) \
		+ elapsed / PLANTER_MATURATION_SECONDS)


static func planter_growth_label(growth: float) -> String:
	if growth <= 0.0:
		return "A seedling, all promise"
	if growth < 0.34:
		return "Young, reaching"
	if growth < 0.67:
		return "Growing well"
	if growth < 1.0:
		return "Nearly settled"
	return "Full and settled"


## Planting stock that names a species (web
## plantablePropagules): distinct pouch items the
## propagation table answers for, glow_spore excluded
## because a pot cannot stand in two places.
func plantable_propagules(
	inventory: BioForgeInventory
) -> Array[String]:
	var out: Array[String] = []
	for line: Array in inventory.lines():
		var item_id := String(line[0])
		if item_id == "glow_spore":
			continue
		var species := BioForgeTools.species_for_seed(
			item_id, "surface")
		if species.is_empty():
			continue
		if BioForgeHarvest.propagule_item_of(species) != item_id:
			continue
		out.append(item_id)
	out.sort_custom(func(a: String, b: String) -> bool:
		return String(BioForgeItemData.def_of(a).get(
				"name", a)) \
			< String(BioForgeItemData.def_of(b).get(
				"name", b))
	)
	return out


func plant_in_planter(
	target: Dictionary, item_id: String,
	inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var planter: Dictionary = structure.get("planter", {})
	if not String(planter.get("species", "")).is_empty():
		return _refusal("Already Planted",
			"One plant per pot — take the tenant back first.")
	var species := BioForgeTools.species_for_seed(
		item_id, "surface")
	if species.is_empty() or item_id == "glow_spore":
		return _refusal("Nothing to Plant",
			"That isn't planting stock the pot can name.")
	if not inventory.deduct(item_id, 1):
		return _refusal("Nothing to Plant",
			"Your pouch holds none of that.")
	structure["planter"] = {
		"species": species, "planted_at": 0, "growth": 0.0,
		"anchor_ms": world.now_ms(),
	}
	world.rebuild_structures(target["record"])
	world.park_record_now(target["record"])
	var name := String(BioForgeSpeciesData.flora_def(
		species).get("name", species))
	return {"ok": true, "title": "Planted",
		"body": "The " + name \
			+ " settles into its pot — a plant with an address."}


func take_from_planter(
	target: Dictionary
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var planter: Dictionary = structure.get("planter", {})
	var species := String(planter.get("species", ""))
	if species.is_empty():
		return _refusal("Empty Pot", "Nothing grows here yet.")
	var back := BioForgeHarvest.propagule_item_of(species)
	structure["planter"] = {
		"species": "", "planted_at": 0, "growth": 0.0,
	}
	world.rebuild_structures(target["record"])
	world.park_record_now(target["record"])
	var name := String(BioForgeSpeciesData.flora_def(
		species).get("name", species))
	var lines: Array = []
	var body := "The " + name \
		+ " comes out of its pot whole. The pot stands empty."
	if not back.is_empty():
		lines.append([back, 1])
		body = "The " + name + " comes out of its pot " \
			+ "whole — its " + String(BioForgeItemData \
				.def_of(back).get("name", back)) \
			+ " back in your pouch."
	return {"ok": true, "title": "Plant Taken", "body": body,
		"collected": lines, "lines": lines,
		"position": target["position"]}


## Wall bin catch-up (fungusWall.ts timestamp law): run
## digestion over honest elapsed time, re-anchor now.
## Mounting changes the crew, so every touch catches up
## under the OLD crew first.
func wall_catchup(structure: Dictionary) -> Dictionary:
	var raw: Dictionary = structure.get("wall", {})
	var wall := {
		"mounted": raw.get("mounted", []).duplicate(),
		"bin_stock": int(raw.get("bin_stock", 0)),
		"bin_done": int(raw.get("bin_done", 0)),
		"bin_clock": float(raw.get("bin_clock", 0.0)),
		"bin_anchor_ms": int(raw.get(
			"bin_anchor_ms", world.now_ms())),
	}
	var elapsed := maxf(0.0,
		float(world.now_ms() - int(wall["bin_anchor_ms"])) \
			/ 1000.0)
	var digesters := 0
	for cap_id: String in wall["mounted"]:
		if cap_id in WALL_DECOMPOSER_CAPS:
			digesters += 1
	if digesters > 0 and elapsed > 0.0 \
			and int(wall["bin_stock"]) > 0:
		var accrued := float(wall["bin_clock"]) \
			+ float(digesters) * elapsed
		var units := int(floor(accrued / WALL_DIGEST_SECONDS))
		var take := maxi(0, mini(units,
			mini(int(wall["bin_stock"]),
				WALL_BIN_MAX - int(wall["bin_done"]))))
		wall["bin_stock"] = int(wall["bin_stock"]) - take
		wall["bin_done"] = int(wall["bin_done"]) + take
		wall["bin_clock"] = minf(
			accrued - float(take) * WALL_DIGEST_SECONDS,
			WALL_DIGEST_SECONDS)
	wall["bin_anchor_ms"] = world.now_ms()
	structure["wall"] = wall
	return wall


func cap_kind_members() -> Array:
	return BioForgeRecipeData.kinds().get(
		"cap", {}).get("members", [])


func mount_cap(
	target: Dictionary, item_id: String,
	inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var wall := wall_catchup(structure)
	if item_id not in cap_kind_members():
		return _refusal("Not a Cap",
			"The lattice holds fungus caps, one of each kind.")
	if item_id in wall["mounted"]:
		return _refusal("Already Mounted",
			"That kind already lives on this wall.")
	if not inventory.deduct(item_id, 1):
		return _refusal("No Cap in Pouch",
			"Your pouch holds none of that.")
	wall["mounted"].append(item_id)
	structure["wall"] = wall
	world.rebuild_structures(target["record"])
	world.park_record_now(target["record"])
	var name := String(BioForgeItemData.def_of(item_id).get(
		"name", item_id))
	return {"ok": true, "title": "Cap Mounted",
		"body": "The " + name \
			+ " takes to the lattice — alive, and already at work."}


func unmount_cap(
	target: Dictionary, item_id: String
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var wall := wall_catchup(structure)
	if item_id not in wall["mounted"]:
		return _refusal("Not Mounted",
			"That kind does not live on this wall.")
	wall["mounted"].erase(item_id)
	structure["wall"] = wall
	world.rebuild_structures(target["record"])
	world.park_record_now(target["record"])
	var name := String(BioForgeItemData.def_of(item_id).get(
		"name", item_id))
	return {"ok": true, "title": "Cutting Returned",
		"body": "The " + name + " comes off the lattice " \
			+ "as a living cutting — unharmed.",
		"collected": [[item_id, 1]],
		"position": target["position"]}


func feed_wall_bin(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var wall := wall_catchup(structure)
	var room := WALL_BIN_MAX - int(wall["bin_stock"])
	if room <= 0:
		return _refusal("Bin Full",
			"The bin holds all it can — let the crew work.")
	var fed := 0
	for item_id: String in WALL_BIN_FEED:
		while fed < room and inventory.deduct(item_id, 1):
			fed += 1
	if fed <= 0:
		return _refusal("Nothing to Feed",
			"The crew eats fiber, bone, and chitin scrap — " \
			+ "your pouch holds none.")
	wall["bin_stock"] = int(wall["bin_stock"]) + fed
	structure["wall"] = wall
	world.park_record_now(target["record"])
	return {"ok": true, "title": "The Bin Is Fed",
		"body": "The rot crew takes " + str(fed) \
			+ " scraps — fiber, bone, chitin, all of it " \
			+ "digestible now."}


func harvest_wall_bin(target: Dictionary) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var wall := wall_catchup(structure)
	if int(wall["bin_done"]) < WALL_BIN_HARVEST_COST:
		return _refusal("Not Ready",
			"The crew is still digesting — each compost " \
			+ "costs " + str(WALL_BIN_HARVEST_COST) \
			+ " stock and a little patience.")
	var paid := int(wall["bin_done"]) / WALL_BIN_HARVEST_COST
	wall["bin_done"] = int(wall["bin_done"]) \
		- paid * WALL_BIN_HARVEST_COST
	structure["wall"] = wall
	world.park_record_now(target["record"])
	return {"ok": true, "title": "Compost Gathered",
		"body": "The wall's rot crew gives up " + str(paid) \
			+ " compost — digested slow and honest.",
		"collected": [["basic_compost", paid]],
		"position": target["position"]}


## The mound eats (web handleStructureInteract mound
## branch): kind-matter first (caps, gels, greenery),
## bone/chitin after, into one room budget; holding none
## with stock banked pays compost out.
func tend_mound(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var mound: Dictionary = structure.get("mound", {})
	var stock := int(mound.get("stock", 0))
	var working := inventory.counts()
	var fed_lines: Array = []
	var room := MOUND_FEED_MAX
	for kind: String in MOUND_KINDS:
		if room <= 0:
			break
		var plan := _kind_plan(working, kind, room)
		for line: Array in plan:
			fed_lines.append(line)
			working[line[0]] = int(working[line[0]]) \
				- int(line[1])
			room -= int(line[1])
	if room > 0:
		for item_id: String in MOUND_DECOMPOSER_FEED:
			if room <= 0:
				break
			var held := int(working.get(item_id, 0))
			if held <= 0:
				continue
			var take := mini(held, room)
			fed_lines.append([item_id, take])
			working[item_id] = held - take
			room -= take
	var fed := 0
	for line: Array in fed_lines:
		fed += int(line[1])
	if fed > 0:
		for line: Array in fed_lines:
			inventory.deduct(String(line[0]), int(line[1]))
		structure["mound"] = {"stock": stock + fed}
		world.park_record_now(target["record"])
		var bone := false
		for line: Array in fed_lines:
			if String(line[0]) in MOUND_DECOMPOSER_FEED:
				bone = true
		var body := "Banked " + str(fed) + " scraps — the " \
			+ "mound holds " + str(stock + fed) + ". Every " \
			+ str(MOUND_HARVEST_COST) \
			+ " pays out a compost."
		if bone:
			body = "The mound's fungus takes the bone apart " \
				+ "— banked " + str(fed) \
				+ " scraps, the mound holds " \
				+ str(stock + fed) + ". Every " \
				+ str(MOUND_HARVEST_COST) \
				+ " pays out a compost."
		return {"ok": true, "title": "The Mound Eats",
			"body": body}
	if stock >= MOUND_HARVEST_COST:
		structure["mound"] = {
			"stock": stock - MOUND_HARVEST_COST}
		world.park_record_now(target["record"])
		return {"ok": true, "title": "Compost Gathered",
			"body": "The mound gives up a compost. " \
				+ str(stock - MOUND_HARVEST_COST) \
				+ " scraps still banked.",
			"collected": [["basic_compost", 1]],
			"position": target["position"]}
	return {"ok": true, "title": "The Cultivation Mound",
		"body": "Plant any seed here with the trowel — or " \
			+ "feed it caps, gels, and greenery (bone and " \
			+ "chitin scrap too — its fungus takes them " \
			+ "apart) and it will pay compost back. Banked: " \
			+ str(stock) + " of " + str(MOUND_HARVEST_COST) \
			+ " toward one."}


func _kind_plan(
	counts: Dictionary, kind: String, count: int
) -> Array:
	var members: Array = BioForgeRecipeData.kinds().get(
		kind, {}).get("members", [])
	var candidates: Array = []
	for index in range(members.size()):
		var member := String(members[index])
		var held := int(counts.get(member, 0))
		if held > 0:
			candidates.append([member, index, held])
	candidates.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[2]) != int(b[2]):
			return int(a[2]) > int(b[2])
		return int(a[1]) < int(b[1])
	)
	var lines: Array = []
	var remaining := count
	for candidate: Array in candidates:
		if remaining <= 0:
			break
		var take := mini(int(candidate[2]), remaining)
		lines.append([String(candidate[0]), take])
		remaining -= take
	return lines


func dye_banner(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var dye := ""
	for item_id: String in DYE_CLOTHS:
		if inventory.has(item_id):
			dye = item_id
			break
	if dye.is_empty():
		return {"ok": true, "title": "Bare Cloth",
			"body": "This banner flies undyed. Carry cloth, " \
				+ "silk, or wool and click it to give it " \
				+ "a color."}
	inventory.deduct(dye, 1)
	var def := BioForgeItemData.def_of(dye)
	var color: Color = def.get("color", Color.html("b3a284"))
	target["structure"]["banner"] = {
		"tint": dye, "tint_color": color.to_html(false),
	}
	world.rebuild_structures(target["record"])
	world.park_record_now(target["record"])
	return {"ok": true, "title": "Banner Dyed",
		"body": "The cloth drinks the " \
			+ String(def.get("name", dye)) \
			+ " and flies its color."}


## Ladder climb (web handleClimbLadder): stand in a cell
## the ladder's edge touches, footing on the far side.
## Main writes the story change onto the player.
func climb_ladder(
	target: Dictionary, player_pos: Vector3,
	player_level: int
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var at: Vector3 = target["position"]
	var cell := Vector2i(
		roundi(player_pos.x / CELL_SIZE),
		roundi(player_pos.z / CELL_SIZE))
	var runs_east_west := absf(sin(
		float(structure["rotation"]))) < 0.7
	var adjacent := false
	if runs_east_west:
		adjacent = absf(float(cell.x) * CELL_SIZE - at.x) \
				< CELL_SIZE * 0.5 \
			and absf(absf(float(cell.y) * CELL_SIZE - at.z) \
				- CELL_SIZE * 0.5) < CELL_SIZE * 0.5
	if not runs_east_west:
		adjacent = absf(float(cell.y) * CELL_SIZE - at.z) \
				< CELL_SIZE * 0.5 \
			and absf(absf(float(cell.x) * CELL_SIZE - at.x) \
				- CELL_SIZE * 0.5) < CELL_SIZE * 0.5
	if not adjacent:
		return _refusal("Too Far to Climb",
			"Stand right beside the ladder, in a cell its " \
			+ "wall touches.")
	var record: Dictionary = target["record"]
	var center: Vector3 = (record["node"] as Node3D).position
	var ladder_level := _story_of(structure, center)
	var local_cell := Vector2(
		float(cell.x) * CELL_SIZE - center.x,
		float(cell.y) * CELL_SIZE - center.z)
	var ground_story := BioForgeStructures \
		.story_index_for_height(
			world.ground_height_at_world(Vector3(
				center.x + local_cell.x, 0.0,
				center.z + local_cell.y)))
	var has_footing := func(level: int) -> bool:
		if level == ground_story:
			return true
		for other: Dictionary in record["data"].get(
				"structures", []):
			if String(other["type"]) == "root_tile_floor" \
					and _story_of(other, center) == level \
					and Vector2(other["local_position"]) \
						.distance_to(local_cell) < 0.01:
				return true
		return false
	# Landing seat: the player's own XZ on the floor
	# of the new story — height from the story index
	# only — a hair above its top.
	var seat := func(level: int) -> Vector3:
		return Vector3(player_pos.x,
			BioForgeStructures.seat_y_for_placement(
				0.0, level) + 0.15,
			player_pos.z)
	if player_level == ladder_level:
		if not has_footing.call(ladder_level + 1):
			return _refusal("Nothing to Stand On",
				"Lay a ceiling floor above this side of " \
				+ "the ladder first.")
		return {"ok": true, "level": ladder_level + 1,
			"position": seat.call(ladder_level + 1),
			"title": "Climbed",
			"body": "The vine takes your weight — story " \
				+ str(ladder_level + 2) + "."}
	if player_level == ladder_level + 1:
		if not has_footing.call(ladder_level):
			return _refusal("Nothing to Stand On",
				"There is no floor below this side of the " \
				+ "ladder anymore.")
		return {"ok": true, "level": ladder_level,
			"position": seat.call(ladder_level),
			"title": "Climbed Down",
			"body": "The vine lets you down gentle."}
	return _refusal("Out of Reach",
		"This ladder does not reach the story you are " \
		+ "standing on.")


static func is_sleep_hour(phase: float) -> bool:
	return phase <= 0.25 or phase >= 0.75


## Chime watch (chimeWatch.ts): once per sim second the
## world asks; a wild hunt-profile creature within 25 m
## of a quiet chime trips one warning. Sound itself is
## the sound slice; the telling lands here.
func step_chimes(record: Dictionary, now_seconds: float) -> void:
	for structure: Dictionary in record["data"].get(
			"structures", []):
		if String(structure["type"]) != "bone_chime_sentinel":
			continue
		var chime: Dictionary = structure.get("chime", {})
		var last := float(chime.get("last_warn_at", 0.0))
		if last > 0.0 \
				and now_seconds - last < CHIME_WARN_COOLDOWN:
			continue
		var at: Vector2 = structure["local_position"]
		var tripped := false
		for creature: Dictionary in record.get("creatures", []):
			var entity: Dictionary = creature["entity"]
			if bool(entity.get("is_tamed", false)):
				continue
			if BioForgeSpeciesData.hunt_kind(
					String(entity["species"])).is_empty():
				continue
			var pos: Vector2 = creature["local_position"]
			if pos.distance_to(at) <= CHIME_WARN_RADIUS:
				tripped = true
				break
		if tripped:
			structure["chime"] = {"last_warn_at": now_seconds}
			# P6: the warning carries the chime's key and
			# world position so main can ring its own
			# note (audio/chime.gd) at the right distance.
			var origin := (record["node"] as Node3D).position
			world.pending_chime_warnings.append({
				"title": "The chime stirs — something " \
					+ "hunts nearby.",
				"body": "A Bone Chime Sentinel at your camp " \
					+ "has caught the step of something " \
					+ "with teeth. It warns — it never fights.",
				"kind": "bone_chime",
				"key": String(structure["id"]),
				"x": origin.x + at.x,
				"z": origin.z + at.y,
			})


# ---------------------------------------------------------------------
# Culture Vat verbs (batch 6; law in world/culture_vat.gd)
# ---------------------------------------------------------------------

## Start / upgrade / broth / hatch route through the vat
## law module; every disturbance parks the record so a
## quit never eats a running culture. Hatch spawns the
## companion into the vat's own record.
func vat_start(
	target: Dictionary, sample_id: String,
	inventory: BioForgeInventory
) -> Dictionary:
	var species := sample_id.trim_prefix("sample_")
	var result := BioForgeCultureVat.start_gestation(
		target["structure"], species, inventory, world.now_ms())
	if bool(result.get("ok", false)):
		world.park_record_now(target["record"])
	return result


func vat_upgrade(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var result := BioForgeCultureVat.upgrade_vat(
		target["structure"], inventory)
	if bool(result.get("ok", false)):
		world.park_record_now(target["record"])
	return result


func vat_broth_load(
	target: Dictionary, gel_id: String,
	inventory: BioForgeInventory
) -> Dictionary:
	var result := BioForgeCultureVat.load_broth(
		target["structure"], gel_id, inventory, world.now_ms())
	if bool(result.get("ok", false)):
		world.park_record_now(target["record"])
	return result


func vat_broth_remove(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var result := BioForgeCultureVat.remove_broth(
		target["structure"], inventory, world.now_ms())
	if bool(result.get("ok", false)):
		world.park_record_now(target["record"])
	return result


func vat_hatch(target: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result := BioForgeCultureVat.hatch(
		target["structure"], world.now_ms(), rng)
	if bool(result.get("ok", false)):
		world.spawn_creature(target["record"], result["entity"])
		world.park_record_now(target["record"])
	return result


# ---------------------------------------------------------------------
# Panel views (hud/base_panel.gd renders these)
# ---------------------------------------------------------------------

## One panel shape for every buildable face: title,
## subtitle, sections of tappable lines, footer actions.
## Lines carry {text, action, item_id, disabled}; main
## routes actions back here. Touch parity is structural:
## every verb is a real Button.
func panel_view(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var type := String(target["structure"]["type"])
	var views := {
		"storage_pod": func() -> Dictionary:
			return _storage_view(target, inventory),
		"sample_rack": func() -> Dictionary:
			return _storage_view(target, inventory),
		"planter": func() -> Dictionary:
			return _planter_view(target, inventory),
		"mycologist_wall": func() -> Dictionary:
			return _wall_view(target, inventory),
		"culture_vat": func() -> Dictionary:
			return _vat_view(target, inventory),
		"holding_pen": func() -> Dictionary:
			return world.pen_office.panel_view(
				target, inventory, world.now_ms()),
		"calling_bloom": func() -> Dictionary:
			return BioForgeHandOffice.panel_view(target),
		"bitterthorn_ward": func() -> Dictionary:
			return BioForgeHandOffice.panel_view(target),
		"biotunnel_mouth": func() -> Dictionary:
			return _tunnel_view(target),
	}
	var builder: Callable = views.get(type, Callable())
	if builder.is_valid():
		return builder.call()
	return {}


func _storage_view(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var type := String(structure["type"])
	var members := cluster_for(target)
	var merged := BioForgeStorage.merged_items(members)
	var pooled := BioForgeStorage.pooled_caps(members)
	var contents := BioForgeStorage.contents_of(structure)
	var caps := BioForgeStorage.caps_for(
		type, int(contents["tier"]))
	var title := String(caps["name"])
	var subtitle := str(merged.size()) + " of " \
		+ str(int(pooled["slots"])) + " kinds · stacks to " \
		+ str(int(pooled["per_stack"]))
	if members.size() > 1:
		subtitle += " · " + str(members.size()) \
			+ " pods pooled as one store"
	if type == "sample_rack":
		subtitle += " · samples only"
	var stored_lines: Array = []
	var stored_ids: Array = merged.keys()
	stored_ids.sort()
	for item_id: String in stored_ids:
		stored_lines.append({
			"text": _item_name(item_id) + "  ×" \
				+ str(int(merged[item_id])) + "  — take",
			"action": "withdraw", "item_id": item_id,
			"disabled": false,
		})
	if stored_lines.is_empty():
		stored_lines.append({"text": "Empty shelves, waiting.",
			"action": "", "item_id": "", "disabled": true})
	var pouch_lines: Array = []
	for line: Array in inventory.lines():
		var item_id := String(line[0])
		if BioForgeStorage.is_slotted_upgrade(item_id):
			continue
		if type == "sample_rack" \
				and not BioForgeStorage.is_sample_item(item_id):
			continue
		pouch_lines.append({
			"text": _item_name(item_id) + "  ×" \
				+ str(int(line[1])) + "  — stash",
			"action": "deposit", "item_id": item_id,
			"disabled": false,
		})
	if pouch_lines.is_empty():
		pouch_lines.append({
			"text": "Nothing in the pouch this store can hold.",
			"action": "", "item_id": "", "disabled": true})
	var actions: Array = []
	var kit := BioForgeStorage.kit_for(int(contents["tier"]))
	if type == "storage_pod" and not kit.is_empty():
		actions.append({
			"id": "upgrade",
			"label": "Grow deeper (" + _item_name(kit) \
				+ " ×" + str(inventory.count_of(kit)) + ")",
			"disabled": not inventory.has(kit),
		})
	actions.append({"id": "move", "label": "Move whole",
		"disabled": false})
	return {
		"title": title, "subtitle": subtitle,
		"sections": [
			{"heading": "Stored — tap to take",
				"lines": stored_lines},
			{"heading": "Pouch — tap to stash",
				"lines": pouch_lines},
		],
		"actions": actions,
		"footer": "Transfers move only what fits; the rest " \
			+ "stays where it was. Nothing spills.",
	}


func _planter_view(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var planter: Dictionary = structure.get("planter", {})
	var species := String(planter.get("species", ""))
	if species.is_empty():
		var lines: Array = []
		for item_id: String in plantable_propagules(inventory):
			lines.append({
				"text": _item_name(item_id) + "  ×" \
					+ str(inventory.count_of(item_id)) \
					+ "  — plant",
				"action": "plant", "item_id": item_id,
				"disabled": false,
			})
		if lines.is_empty():
			lines.append({
				"text": "No planting stock in the pouch. " \
					+ "Seeds gather from the glove's " \
					+ "harvest; pieces come from the wild " \
					+ "plants that wouldn't seed.",
				"action": "", "item_id": "", "disabled": true})
		return {
			"title": "The Planter",
			"subtitle": "A plant with an address — one " \
				+ "tenant, grown where you put it.",
			"sections": [{"heading": "Plant something",
				"lines": lines}],
			"actions": [],
			"footer": "One plant per pot. It grows where " \
				+ "it stands, over about a day's turning.",
		}
	var growth := planter_growth_effective(
		planter, world.now_ms())
	var name := String(BioForgeSpeciesData.flora_def(
		species).get("name", species))
	var back := BioForgeHarvest.propagule_item_of(species)
	var take_label := "Take the plant back"
	if not back.is_empty():
		take_label += " (" + _item_name(back) + ")"
	return {
		"title": "The Planter",
		"subtitle": name + " — " + planter_growth_label(growth),
		"sections": [{"heading": "The tenant, at home",
			"lines": [{
				"text": name + " · " \
					+ str(int(round(growth * 100.0))) \
					+ "% grown",
				"action": "", "item_id": "",
				"disabled": true}]}],
		"actions": [{"id": "take", "label": take_label,
			"disabled": false}],
		"footer": "Taking it returns its propagule whole " \
			+ "— seed for seed-bearers, a living piece " \
			+ "for the rest.",
	}


func _wall_view(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var wall := wall_catchup(structure)
	var mounted: Array = wall["mounted"]
	var total := cap_kind_members().size()
	var glow := 0
	var rot := 0
	for cap_id: String in mounted:
		if cap_id in WALL_GLOW_CAPS:
			glow += 1
		if cap_id in WALL_DECOMPOSER_CAPS:
			rot += 1
	var mounted_lines: Array = []
	for cap_id: String in mounted:
		mounted_lines.append({
			"text": _item_name(cap_id) + "  — unmount",
			"action": "unmount", "item_id": cap_id,
			"disabled": false,
		})
	if mounted_lines.is_empty():
		mounted_lines.append({
			"text": "Bare lattice, waiting. Mount caps below.",
			"action": "", "item_id": "", "disabled": true})
	var mountable_lines: Array = []
	for cap_id: String in cap_kind_members():
		if cap_id in mounted:
			continue
		if not inventory.has(cap_id):
			continue
		mountable_lines.append({
			"text": _item_name(cap_id) + "  ×" \
				+ str(inventory.count_of(cap_id)) \
				+ "  — mount",
			"action": "mount", "item_id": cap_id,
			"disabled": false,
		})
	if mountable_lines.is_empty():
		mountable_lines.append({
			"text": "No caps in the pouch. Caps gather " \
				+ "from the wild country's fungi — one " \
				+ "of each kind fits this wall.",
			"action": "", "item_id": "", "disabled": true})
	var feed_held := 0
	for item_id: String in WALL_BIN_FEED:
		feed_held += inventory.count_of(item_id)
	return {
		"title": "The Mycologist's Wall",
		"subtitle": str(mounted.size()) + " of " + str(total) \
			+ " kinds mounted — they stay alive, and they " \
			+ "keep working. " + str(glow) \
			+ " glow kinds lighting the camp · " + str(rot) \
			+ " rot-eaters on the bin.",
		"sections": [
			{"heading": "Mounted", "lines": mounted_lines},
			{"heading": "Mount a cap",
				"lines": mountable_lines},
			{"heading": "The Bin", "lines": [{
				"text": "Banked: " + str(int(wall["bin_stock"])) \
					+ " of " + str(WALL_BIN_MAX) \
					+ "; ready compost: " \
					+ str(int(wall["bin_done"])) \
					+ ". Each compost costs " \
					+ str(WALL_BIN_HARVEST_COST) \
					+ " stock and a little patience.",
				"action": "", "item_id": "",
				"disabled": true}]},
		],
		"actions": [
			{"id": "feed_bin",
				"label": "Feed the bin (" + str(feed_held) \
					+ " held: Fiber · Bone · Chitin)",
				"disabled": feed_held == 0 \
					or int(wall["bin_stock"]) >= WALL_BIN_MAX},
			{"id": "harvest_bin",
				"label": "Harvest compost (" \
					+ str(int(wall["bin_done"])) + ")",
				"disabled": int(wall["bin_done"]) \
					< WALL_BIN_HARVEST_COST},
		],
		"footer": "Unmounting returns a living cutting — " \
			+ "the cap survives, unharmed.",
	}


## The vat's three faces (web VatModal): RESTING sample
## shelf with soup bills, WORKING patience read, READY
## hatch — plus the broth slot in every face. Reads are
## pure-effective from the timestamp law; main re-reads
## once a second while the panel stands open.
func _vat_view(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var vat: Dictionary = structure.get("vat", {"tier": 1})
	var tier := clampi(int(vat.get("tier", 1)), 1, 3)
	var now_ms := world.now_ms()
	var gestating: Dictionary = vat.get("gestating", {})
	var broth: Dictionary = vat.get("broth", {})
	var broth_lines: Array = []
	if not broth.is_empty():
		var fermented := BioForgeCultureVat \
			.broth_fermented_effective(broth, now_ms)
		var warmth := BioForgeCultureVat.broth_warmth(fermented)
		var stage := BioForgeCultureVat.broth_stage(warmth)
		broth_lines.append({
			"text": _item_name(String(broth["gel_id"])) + " — "
				+ String(stage["label"]) + " ("
				+ str(int(floor(warmth * 100.0))) + "% warm). "
				+ String(stage["line"]),
			"action": "", "item_id": "", "disabled": true})
		broth_lines.append({
			"text": String(BioForgeCultureVat.BROTH_PROMISE.get(
				String(broth["gel_id"]), ""))
				+ " The hatchling will drink it dry at the hatching.",
			"action": "", "item_id": "", "disabled": true})
		broth_lines.append({
			"text": "Pour out — gel returns, warmth is lost",
			"action": "vat_broth_remove", "item_id": "",
			"disabled": false})
	if broth.is_empty():
		broth_lines.append({
			"text": "The side dish stands empty. Pour a gel and it will ferment on its own warmth — no fire. It keeps working between gestations, so pour early and let it think.",
			"action": "", "item_id": "", "disabled": true})
		var any_gel := false
		for gel_id: String in BioForgeCultureVat.BROTH_GELS:
			if inventory.has(gel_id):
				any_gel = true
				broth_lines.append({
					"text": _item_name(gel_id) + "  ×"
						+ str(inventory.count_of(gel_id))
						+ "  — pour in",
					"action": "vat_broth_load",
					"item_id": gel_id, "disabled": false})
				broth_lines.append({
					"text": String(BioForgeCultureVat
						.BROTH_PROMISE.get(gel_id, "")),
					"action": "", "item_id": "",
					"disabled": true})
		if not any_gel:
			broth_lines.append({
				"text": "No gels in the pouch.",
				"action": "", "item_id": "", "disabled": true})
	var gestation_lines: Array = []
	var actions: Array = []
	if not gestating.is_empty():
		var species := String(gestating["species"])
		var species_name := String(
			BioForgeSpeciesInteractionData.def_of(species)
				.get("name", species))
		var progress := BioForgeCultureVat \
			.gestation_progress_effective(gestating, broth, now_ms)
		var total := float(gestating.get("total", 1.0))
		var ready := progress >= total
		var face := "Growing: " + species_name + " — " \
			+ str(int(floor(progress / total * 100.0))) + "%"
		if ready:
			face = species_name + " — ready"
		gestation_lines.append({"text": face, "action": "",
			"item_id": "", "disabled": true})
		if not ready:
			gestation_lines.append({
				"text": "The culture is working. The silhouette inside firms up as it grows — come back when it bobs, ready.",
				"action": "", "item_id": "", "disabled": true})
		actions.append({"id": "vat_hatch", "label": "HATCH",
			"disabled": not ready})
	if gestating.is_empty():
		var startable: Array = []
		for line: Array in inventory.lines():
			var item_id := String(line[0])
			if item_id.begins_with("sample_"):
				var species := item_id.trim_prefix("sample_")
				if not BioForgeSpeciesInteractionData \
						.def_of(species).is_empty():
					startable.append(species)
		startable.sort_custom(func(a: String, b: String) -> bool:
			var plan_a := BioForgeCultureVat.plan_for(a)
			var plan_b := BioForgeCultureVat.plan_for(b)
			if int(plan_a["vat_tier"]) != int(plan_b["vat_tier"]):
				return int(plan_a["vat_tier"]) \
					< int(plan_b["vat_tier"])
			return a < b)
		if startable.is_empty():
			gestation_lines.append({
				"text": "The vat rests, empty and breathing. It grows creatures from their Samples — something from the original creature. Tamed companions shed samples as they live beside you; the wild leave rare traces where they wander. Keep two cuttings from everything you love.",
				"action": "", "item_id": "", "disabled": true})
		for species: String in startable:
			var plan := BioForgeCultureVat.plan_for(species)
			var def := BioForgeSpeciesInteractionData.def_of(species)
			var tier_ok := tier >= int(plan["vat_tier"])
			var bill: Array[String] = []
			var missing := false
			for ing: Array in plan["ingredients"]:
				var held := inventory.count_of(String(ing[0]))
				if held < int(ing[1]):
					missing = true
				bill.append(_item_name(String(ing[0])) + " "
					+ str(held) + "/" + str(int(ing[1])))
			var note := ""
			if not tier_ok:
				var deepen := "deepened"
				if int(plan["vat_tier"]) == 2:
					deepen = "richened"
				note = " · Needs a " + deepen + " vat"
			var refusal := String(BioForgeCultureVat
				.GESTATION_REFUSALS.get(species, ""))
			if not refusal.is_empty():
				note = " · " + refusal
			gestation_lines.append({
				"text": String(def["name"]) + " — "
					+ String(BioForgeCultureVat.BAND_LABELS[
						String(plan["band"])])
					+ ", hatches in "
					+ String(BioForgeCultureVat.CYCLE_LABELS.get(
						int(plan["seconds"]), "a while"))
					+ "  — BEGIN",
				"action": "vat_start",
				"item_id": "sample_" + species,
				"disabled": not tier_ok or missing
					or not refusal.is_empty()})
			gestation_lines.append({
				"text": " · ".join(bill) + note,
				"action": "", "item_id": "",
				"disabled": true})
	var kit := BioForgeCultureVat.kit_for(tier)
	if not kit.is_empty():
		var kit_label := "NEEDS " + _item_name(kit).to_upper()
		if inventory.has(kit):
			kit_label = "APPLY " + _item_name(kit).to_upper()
		actions.append({"id": "vat_upgrade",
			"label": kit_label,
			"disabled": not inventory.has(kit)})
	actions.append({"id": "move", "label": "Move whole",
		"disabled": false})
	return {
		"title": BioForgeCultureVat.TIER_NAMES[tier - 1],
		"subtitle": BioForgeCultureVat.TIER_LINES[tier - 1],
		"sections": [
			{"heading": "The Broth", "lines": broth_lines},
			{"heading": "Gestation", "lines": gestation_lines},
		],
		"actions": actions,
		"footer": "Fauna never respawn — the vat is how a loved creature returns. One gestation, one broth; the culture grows on wall-clock time, watched or not.",
	}


func _tunnel_view(target: Dictionary) -> Dictionary:
	var count := world.count_structures_everywhere(
		"biotunnel_mouth")
	var whole := count >= TUNNEL_MAX_MOUTHS
	var line := "The pair is whole. Address the mouth " \
		+ "(E) and step through — the far end lets you " \
		+ "out beside its throat, wherever it stands."
	if not whole:
		line = "One mouth alone sleeps. Set the other end " \
			+ "down where the tunnel should lead; the pair " \
			+ "wakes the moment it lands."
	return {
		"title": "BioTunnel Mouth",
		"subtitle": "A ribbed throat of root and resin. " \
			+ "Mouths standing: " + str(count) + " of " \
			+ str(TUNNEL_MAX_MOUTHS) + ".",
		"sections": [{"heading": "The road through",
			"lines": [{
				"text": line,
				"action": "", "item_id": "",
				"disabled": true}]}],
		"actions": [],
		"footer": "Dissolve an end with the solvent to " \
			+ "move it; one organism, two mouths.",
	}


func _item_name(item_id: String) -> String:
	return String(BioForgeItemData.def_of(item_id).get(
		"name", item_id))
