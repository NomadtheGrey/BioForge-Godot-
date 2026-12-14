class_name BioForgeCavern
extends RefCounted
## Parity P5 batch 2 — the cavern instance: generation, the
## citizen dealer, and the instance's record builders.
##
## Web truth (bioforge-verify main c84811a): world/cavern.ts
## (cellular-automata instance behind a cave mouth, settled
## design 2026-10-13), creatures/cavernFauna.ts (citizens dealt
## by depth), hooks/useInstances.ts (entry/descent/exit/vine
## flow, plantings persistence), engine/threeEngine.ts
## buildCavern + applyCavernLighting (render + permanent dark),
## hooks/useGameLoop.ts (the Heart's sanctuary).
##
## THE SEED LAW: a cavern generates from its mouth's instanceId
## ALONE — generateGameCavern(instanceId, instanceId, ...) —
## never the world seed, so every client holding the mouth
## rebuilds the identical cave. Stage streams hash
## "<instanceId>:zone:<zoneId>:<stage>"; level 1 keeps the
## bare instanceId as zoneId, deeper levels suffix "@d<level>".
## The surface anchor is bookkeeping only and never reaches a
## random stream. Citizens draw on their own
## "<instanceId>:d<depth>:cavern:fauna" stream, so the layout
## streams are never perturbed.
##
## Layout stages, web order: CA fill+smooth (0.45, 5 passes,
## birth 5 / survival 4, border wall), graph repair (chambers
## >= 24 cells kept and corridor-joined MST-style, pockets
## sealed, 2 deliberate loops), entrance = southernmost floor
## cell with a cleared alcove, BFS depth field, features by
## depth band (glow_fungus 36 / common_resource 22 /
## rare_mineral 12 / hazard 6 at level 1 near home, spacing
## 3), heart = deepest cell, descent roll (deep cell, own
## stream), vine roll (mid depths, depth >= 2, own stream),
## Stage-D validation with the bounded retry (attempt suffix
## "#r<n>", 8 tries). Size grows with the mouth's hops:
## 44 + min(12, floor(hops/2)*2) cells of 2 m. Descent chance
## base 0.55 (L1) / 0.4 (deeper) + hop bonus 0.05/hop cap
## 0.3; vine chance 0.5 at depth >= 2. Richer targets with
## depth and (level 1) with hops, web formulas verbatim.
##
## Instance space (view's office): the cavern record's node
## sits at (0, -200, 0) — its own space under the world, so
## surface zones stay loaded and untouched while the player
## is below; local meters match web cell_to_world exactly.
## Web shares the surface's numeric space and parks its lists;
## the offset is the Godot shape of the same separation.
##
## What persists (web): ONLY player plantings, per instance +
## depth (saveSystem cavePlantings). The instance itself is
## never saved — a re-entered level is a renewed one, citizens
## re-dealt identical from the seed. Planting itself rides
## tools/crafting; the parked store carries the shape now.
##
## Cavern result shape: {instance_id, zone_id, depth_level,
##   width, height, cell_meters, grid:Array[PackedByteArray]
##   (1 wall / 0 floor, row 0 north), entrance:Vector2i,
##   heart:Vector2i (-1,-1 none), descent:Vector2i,
##   vine_shaft:Vector2i, features:Array[Dictionary]
##   {id,type,cx,cy,depth}, max_depth, open_share,
##   entry_facing:Vector2, biome_tint:{color:Color,
##   strength:float} or {}, validation:Dictionary}

const GEN_VERSION := 1
const GRID_CELLS := 44
const CELL_METERS := 2.0
const CEILING_HEIGHT := 4.6
# Instance node offset: far below the surface world (view).
const INSTANCE_OFFSET := Vector3(0.0, -200.0, 0.0)
# The Heart's sanctuary (useGameLoop): inside 4.5 m, health
# +1.5/s and stamina +8/s creep back.
const HEART_RADIUS := 4.5
const HEART_HEALTH_RATE := 1.5
const HEART_STAMINA_RATE := 8.0

const _FILL_PROB := 0.45
const _SMOOTH_ITERATIONS := 5
const _BIRTH_MIN := 5
const _SURVIVAL_MIN := 4
const _MIN_CHAMBER := 24
const _CORRIDOR_WIDTH := 2
const _EXTRA_LOOPS := 2
const _FEATURE_SPACING := 3
const _FEATURE_ORDER: Array[String] = [
	"glow_fungus", "common_resource", "rare_mineral", "hazard",
]
const _FEATURE_BAND_WEIGHTS := {
	"glow_fungus": [1.6, 1.0, 0.4],
	"common_resource": [1.4, 1.0, 0.6],
	"rare_mineral": [0.3, 1.0, 1.8],
	"hazard": [0.05, 0.5, 1.5],
}
# Cave resemblance tints (biomes.ts BIOME_TINTS): the dark
# wears the surface family's color, fading with depth.
const BIOME_TINTS := {
	"meadow": "3a6b35", "wetland": "0e7a6d", "fungal": "7a2ea0",
	"ember": "c2571b", "saltglass": "d8e2dc", "frost": "cfe4f5",
	"rootwood": "4a5d23", "precursor": "a8b56b", "bone": "d8cfb8",
	"storm": "6b7c8c", "living": "4a3560",
}
const _TINT_STRENGTH_BY_DEPTH := [0.55, 0.4, 0.25, 0.12, 0.05]
const STRATUM_NAMES := {
	1: "Biolume Caverns",
	2: "The Violet Deep",
	3: "The Abyssal Dark",
	4: "The Lightless Deep",
	5: "The First Dark",
}


## Cave size listens to distance (web cavernCellsForHops).
static func cells_for_hops(hops: int) -> int:
	return GRID_CELLS + mini(12, int(maxi(0, hops) / 2) * 2)


static func stratum_name(depth_level: int) -> String:
	return String(STRATUM_NAMES.get(
		depth_level, "Depth " + str(depth_level)))


## Cell -> cavern-local meters (web cavernCellToWorld): grid
## +x east, grid +y south; entrance lands at the south edge.
static func cell_to_local(cx: int, cy: int, width: int, height: int) -> Vector2:
	return Vector2(
		(float(cx) - float(width - 1) / 2.0) * CELL_METERS,
		(float(cy) - float(height - 1) / 2.0) * CELL_METERS)


## Yaw (atan2(x, z) convention) from the entry facing.
static func entry_yaw(cavern: Dictionary) -> float:
	var facing: Vector2 = cavern["entry_facing"]
	return atan2(facing.x, facing.y)


## The in-game entry point (web generateGameCavernLevel):
## one level of one mouth's cavern, descent/vine rolls and
## richer targets included, bounded validation retry.
static func generate_level(
	instance_id: String, depth_level: int, hops: int, family: String
) -> Dictionary:
	var zone_id := instance_id
	if depth_level > 1:
		zone_id = instance_id + "@d" + str(depth_level)
	var base := 0.4
	if depth_level == 1:
		base = 0.55
	var descent_chance := base + minf(float(hops) * 0.05, 0.3)
	var vine_chance := -1.0
	if depth_level >= 2:
		vine_chance = 0.5
	var targets := _feature_targets(depth_level, hops)
	var cells := cells_for_hops(hops)
	var result: Dictionary = {}
	for attempt in range(8):
		var attempt_zone := zone_id
		if attempt > 0:
			attempt_zone = zone_id + "#r" + str(attempt)
		result = _generate(
			instance_id, attempt_zone, cells, depth_level,
			descent_chance, vine_chance, targets, family)
		if bool(result["validation"]["pass"]) or attempt == 7:
			return result
	return result


## Feature targets by depth and hops (web formulas verbatim;
## near home level 1 keeps the plain defaults).
static func _feature_targets(depth_level: int, hops: int) -> Dictionary:
	if depth_level <= 1:
		if hops < 3:
			return {
				"glow_fungus": 36, "common_resource": 22,
				"rare_mineral": 12, "hazard": 6,
			}
		var hop_rich := 1.0 + minf(0.6, float(maxi(0, hops)) * 0.075)
		var hop_rare := 1.0 + minf(0.9, float(maxi(0, hops)) * 0.11)
		return {
			"glow_fungus": roundi(36.0 * (1.0 + (hop_rich - 1.0) * 0.5)),
			"common_resource": roundi(22.0 * hop_rich),
			"rare_mineral": roundi(12.0 * hop_rare),
			"hazard": roundi(6.0 * hop_rich),
		}
	var rich := 1.0 + 0.35 * float(depth_level - 1)
	return {
		"glow_fungus": roundi(36.0 * (1.0 + 0.15 * float(depth_level - 1))),
		"common_resource": roundi(22.0 * rich),
		"rare_mineral": roundi(12.0 * rich),
		"hazard": roundi(6.0 * rich),
	}


static func _stage_rng(
	instance_id: String, zone_id: String, stage: String
) -> BioForgeWorldGen.WebRng:
	return BioForgeWorldGen.WebRng.new(BioForgeWorldGen.hash_text(
		instance_id + ":zone:" + zone_id + ":" + stage))


static func _generate(
	instance_id: String, zone_id: String, cells: int,
	depth_level: int, descent_chance: float, vine_chance: float,
	targets: Dictionary, family: String
) -> Dictionary:
	var w := cells
	var h := cells
	var grid := _make_grid(w, h, 1)
	_stage_ca(grid, w, h, _stage_rng(instance_id, zone_id, "fill"))
	var corridors := _stage_repair(
		grid, w, h, _stage_rng(instance_id, zone_id, "repair"))
	var entrance := _pick_entrance(grid, w, h)
	var depth := _bfs_depth(grid, w, h, entrance.x, entrance.y)
	var dist: Array = depth["dist"]
	var max_depth := int(depth["max"])
	var placed := _stage_features(
		_stage_rng(instance_id, zone_id, "features"),
		grid, w, h, dist, max_depth, targets)
	var features: Array = placed["features"]
	var heart: Vector2i = placed["heart"]

	var descent := Vector2i(-1, -1)
	var descent_rng := _stage_rng(instance_id, zone_id, "descent")
	if descent_rng.next_float() < descent_chance:
		descent = _place_descent(grid, w, h, dist, max_depth, heart, entrance)
		if descent.x >= 0:
			features.append({
				"id": "cf_descent", "type": "descent",
				"cx": descent.x, "cy": descent.y,
				"depth": int(dist[descent.y][descent.x]),
			})
	var vine := Vector2i(-1, -1)
	if vine_chance >= 0.0:
		var vine_rng := _stage_rng(instance_id, zone_id, "vine")
		if vine_rng.next_float() < vine_chance:
			vine = _place_vine(grid, w, h, dist, max_depth, features, entrance)
			if vine.x >= 0:
				features.append({
					"id": "cf_vine", "type": "vine_shaft",
					"cx": vine.x, "cy": vine.y,
					"depth": int(dist[vine.y][vine.x]),
				})

	# Entry facing: entrance toward the floor centroid — always
	# into the cave (web buildPortalLink).
	var floor_n := 0
	var sum := Vector2.ZERO
	for y in range(h):
		for x in range(w):
			if grid[y][x] == 0:
				floor_n += 1
				sum += Vector2(x, y)
	var facing := Vector2(0.0, -1.0)
	if floor_n > 0:
		var toward := sum / float(floor_n) - Vector2(entrance)
		if toward.length() > 0.000000001:
			facing = toward.normalized()

	var tint: Dictionary = {}
	if BIOME_TINTS.has(family):
		var strength_index := mini(maxi(depth_level, 1), 5) - 1
		tint = {
			"color": Color.html(String(BIOME_TINTS[family])),
			"strength": float(_TINT_STRENGTH_BY_DEPTH[strength_index]),
		}
	return {
		"instance_id": instance_id,
		"zone_id": zone_id,
		"depth_level": depth_level,
		"width": w,
		"height": h,
		"cell_meters": CELL_METERS,
		"grid": grid,
		"entrance": entrance,
		"heart": heart,
		"descent": descent,
		"vine_shaft": vine,
		"features": features,
		"max_depth": max_depth,
		"open_share": float(floor_n) / float(w * h),
		"entry_facing": facing,
		"biome_tint": tint,
		"validation": _validate(grid, w, h, entrance, features, corridors),
	}


# ---------------------------------------------------------------------
# Stage A — cellular automata
# ---------------------------------------------------------------------

static func _make_grid(w: int, h: int, fill: int) -> Array:
	var grid: Array = []
	for y in range(h):
		var row := PackedByteArray()
		row.resize(w)
		row.fill(fill)
		grid.append(row)
	return grid


static func _wall_neighbors(grid: Array, w: int, h: int, x: int, y: int) -> int:
	var n := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var nx := x + dx
			var ny := y + dy
			if nx < 0 or ny < 0 or nx >= w or ny >= h or grid[ny][nx] == 1:
				n += 1
	return n


static func _stage_ca(
	grid: Array, w: int, h: int, rng: BioForgeWorldGen.WebRng
) -> void:
	for y in range(h):
		for x in range(w):
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				grid[y][x] = 1
				continue
			grid[y][x] = 1 if rng.next_float() < _FILL_PROB else 0
	for iteration in range(_SMOOTH_ITERATIONS):
		var next := _make_grid(w, h, 1)
		for y in range(h):
			for x in range(w):
				if x == 0 or y == 0 or x == w - 1 or y == h - 1:
					next[y][x] = 1
					continue
				var n := _wall_neighbors(grid, w, h, x, y)
				if grid[y][x] == 1:
					next[y][x] = 1 if n >= _SURVIVAL_MIN else 0
				if grid[y][x] == 0:
					next[y][x] = 1 if n >= _BIRTH_MIN else 0
		for y in range(h):
			grid[y] = next[y]


# ---------------------------------------------------------------------
# Stage B — graph repair
# ---------------------------------------------------------------------

## 4-connected floor regions, largest first (web findRegions;
## stable order on ties, scan order preserved).
static func _find_regions(grid: Array, w: int, h: int) -> Array:
	var seen := _make_grid(w, h, 0)
	var regions: Array = []
	for y in range(h):
		for x in range(w):
			if grid[y][x] != 0 or seen[y][x] != 0:
				continue
			var region: Array[Vector2i] = []
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[y][x] = 1
			while not stack.is_empty():
				var cell: Vector2i = stack.pop_back()
				region.append(cell)
				for offset: Vector2i in [
					Vector2i(1, 0), Vector2i(-1, 0),
					Vector2i(0, 1), Vector2i(0, -1),
				]:
					var nx := cell.x + offset.x
					var ny := cell.y + offset.y
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					if grid[ny][nx] != 0 or seen[ny][nx] != 0:
						continue
					seen[ny][nx] = 1
					stack.append(Vector2i(nx, ny))
			regions.append(region)
	# Stable sort by size descending (JS sort is stable; the
	# index tiebreak keeps scan order among equals).
	var order: Array[int] = []
	for i in range(regions.size()):
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		if regions[a].size() != regions[b].size():
			return regions[a].size() > regions[b].size()
		return a < b
	)
	var sorted: Array = []
	for i in order:
		sorted.append(regions[i])
	return sorted


static func _bfs_depth(
	grid: Array, w: int, h: int, sx: int, sy: int
) -> Dictionary:
	var dist: Array = []
	for y in range(h):
		var row := PackedInt32Array()
		row.resize(w)
		row.fill(-1)
		dist.append(row)
	dist[sy][sx] = 0
	var queue: Array[Vector2i] = [Vector2i(sx, sy)]
	var max_depth := 0
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for offset: Vector2i in [
			Vector2i(1, 0), Vector2i(-1, 0),
			Vector2i(0, 1), Vector2i(0, -1),
		]:
			var nx := cell.x + offset.x
			var ny := cell.y + offset.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			if grid[ny][nx] != 0 or dist[ny][nx] != -1:
				continue
			dist[ny][nx] = dist[cell.y][cell.x] + 1
			max_depth = maxi(max_depth, dist[ny][nx])
			queue.append(Vector2i(nx, ny))
	return {"dist": dist, "max": max_depth}


## L-shaped 2-wide carve (web carveCorridor): horizontal leg
## at y1, then vertical at x2, clamped inside the border.
## Returns the walked cells as [x, y, "h"/"v"] for validation.
static func _carve_corridor(
	grid: Array, w: int, h: int,
	x1: int, y1: int, x2: int, y2: int
) -> Array:
	var cells: Array = []
	var step_x := 1 if x2 > x1 else -1
	var x := x1
	while x != x2 + step_x:
		var cx := clampi(x, 1, w - 2)
		var cy := clampi(y1, 1, h - 2)
		for dy in range(_CORRIDOR_WIDTH):
			grid[clampi(y1 + dy, 1, h - 2)][cx] = 0
		cells.append([cx, cy, "h"])
		x += step_x
	var step_y := 1 if y2 > y1 else -1
	var y := y1
	while y != y2 + step_y:
		var cy := clampi(y, 1, h - 2)
		var cx := clampi(x2, 1, w - 2)
		for dx in range(_CORRIDOR_WIDTH):
			grid[cy][clampi(x2 + dx, 1, w - 2)] = 0
		cells.append([cx, cy, "v"])
		y += step_y
	return cells


static func _closest_pair(
	rng: BioForgeWorldGen.WebRng, region_a: Array, region_b: Array
) -> Array[Vector2i]:
	var sample_a := _sample_cells(rng, region_a)
	var sample_b := _sample_cells(rng, region_b)
	var best: Array[Vector2i] = [sample_a[0], sample_b[0]]
	var best_d := INF
	for a: Vector2i in sample_a:
		for b: Vector2i in sample_b:
			var d := float((a.x - b.x) * (a.x - b.x)
				+ (a.y - b.y) * (a.y - b.y))
			if d < best_d:
				best_d = d
				best = [a, b]
	return best


static func _sample_cells(
	rng: BioForgeWorldGen.WebRng, region: Array
) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var n := mini(300, region.size())
	for i in range(n):
		out.append(region[int(rng.next_float() * float(region.size()))])
	return out


## Keep big chambers, seal pockets, corridor-join, then
## deliberate loops so no route is the only way through.
## Returns the carved corridors for Stage-D validation.
static func _stage_repair(
	grid: Array, w: int, h: int, rng: BioForgeWorldGen.WebRng
) -> Array:
	var pre_regions := _find_regions(grid, w, h)
	var corridors: Array = []
	if pre_regions.is_empty():
		return corridors
	var connected: Array = [pre_regions[0]]
	for region_index in range(1, pre_regions.size()):
		var region: Array = pre_regions[region_index]
		if region.size() < _MIN_CHAMBER:
			for cell: Vector2i in region:
				grid[cell.y][cell.x] = 1
			continue
		var best_d := INF
		var best_pair: Array[Vector2i] = []
		for other: Array in connected:
			var pair := _closest_pair(rng, region, other)
			var d := float((pair[0].x - pair[1].x) * (pair[0].x - pair[1].x)
				+ (pair[0].y - pair[1].y) * (pair[0].y - pair[1].y))
			if d < best_d:
				best_d = d
				best_pair = pair
		corridors.append(_carve_corridor(
			grid, w, h, best_pair[0].x, best_pair[0].y,
			best_pair[1].x, best_pair[1].y))
		connected.append(region)
	var floor_cells: Array[Vector2i] = []
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if grid[y][x] == 0:
				floor_cells.append(Vector2i(x, y))
	var loops_added := 0
	var loop_attempts := 0
	while loops_added < _EXTRA_LOOPS and loop_attempts < 60 \
			and floor_cells.size() > 2:
		loop_attempts += 1
		var a: Vector2i = floor_cells[
			int(rng.next_float() * float(floor_cells.size()))]
		var b: Vector2i = floor_cells[
			int(rng.next_float() * float(floor_cells.size()))]
		if Vector2(a).distance_to(Vector2(b)) < float(mini(w, h)) / 2.0:
			continue
		corridors.append(_carve_corridor(grid, w, h, a.x, a.y, b.x, b.y))
		loops_added += 1
	return corridors


## Southernmost floor cell (westmost on ties), alcove cleared
## so the player never spawns in a 1-wide crack.
static func _pick_entrance(grid: Array, w: int, h: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if grid[y][x] != 0:
				continue
			if best.x < 0 or y > best.y or (y == best.y and x < best.x):
				best = Vector2i(x, y)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var nx := best.x + dx
			var ny := best.y + dy
			if nx > 0 and ny > 0 and nx < w - 1 and ny < h - 1:
				grid[ny][nx] = 0
	return best


# ---------------------------------------------------------------------
# Stage C — features by depth band
# ---------------------------------------------------------------------

static func _depth_band(r: float) -> int:
	if r <= 0.33:
		return 0
	if r <= 0.66:
		return 1
	return 2


static func _stage_features(
	rng: BioForgeWorldGen.WebRng, grid: Array, w: int, h: int,
	dist: Array, max_depth: int, targets: Dictionary
) -> Dictionary:
	var floor_cells: Array[Vector2i] = []
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if grid[y][x] == 0:
				floor_cells.append(Vector2i(x, y))
	var features: Array = []
	for type: String in _FEATURE_ORDER:
		var target := int(targets[type])
		var weights: Array = _FEATURE_BAND_WEIGHTS[type]
		var max_w := maxf(float(weights[0]),
			maxf(float(weights[1]), float(weights[2])))
		var placed := 0
		var attempts := 0
		while placed < target and attempts < target * 200:
			attempts += 1
			var cell: Vector2i = floor_cells[
				int(rng.next_float() * float(floor_cells.size()))]
			var band := _depth_band(
				float(dist[cell.y][cell.x]) / float(max_depth)
				if max_depth > 0 else 0.0)
			if rng.next_float() > float(weights[band]) / max_w:
				continue
			var ok := true
			for f: Dictionary in features:
				var dx := int(f["cx"]) - cell.x
				var dy := int(f["cy"]) - cell.y
				if dx * dx + dy * dy < _FEATURE_SPACING * _FEATURE_SPACING:
					ok = false
					break
			if not ok:
				continue
			features.append({
				"id": "cf_" + str(features.size()), "type": type,
				"cx": cell.x, "cy": cell.y,
				"depth": int(dist[cell.y][cell.x]),
			})
			placed += 1
	# The heart: deepest floor cell, first in scan order.
	var heart := Vector2i(-1, -1)
	for y in range(1, h - 1):
		if heart.x >= 0:
			break
		for x in range(1, w - 1):
			if grid[y][x] == 0 and int(dist[y][x]) == max_depth:
				heart = Vector2i(x, y)
				break
	if heart.x >= 0:
		features.append({
			"id": "cf_heart", "type": "heart",
			"cx": heart.x, "cy": heart.y, "depth": max_depth,
		})
	return {"features": features, "heart": heart}


## The descent (web placeDescent): deepest reachable cell at
## >= 75% max depth, heart keeps its chamber, entrance kept
## clear. Pure scan — existence was the only roll.
static func _place_descent(
	grid: Array, w: int, h: int, dist: Array, max_depth: int,
	heart: Vector2i, entrance: Vector2i
) -> Vector2i:
	var min_d := int(ceil(float(max_depth) * 0.75))
	for heart_gap: int in [2, 1]:
		var best := Vector2i(-1, -1)
		var best_d := -1
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				if grid[y][x] != 0:
					continue
				var d := int(dist[y][x])
				if d < min_d or d <= best_d:
					continue
				if heart.x >= 0 and absi(x - heart.x) \
						+ absi(y - heart.y) < heart_gap:
					continue
				if absi(x - entrance.x) + absi(y - entrance.y) < 5:
					continue
				best = Vector2i(x, y)
				best_d = d
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## The vine shaft (web placeVineShaft): mid depths 30-70%,
## clear of entrance and other features. Pure scan.
static func _place_vine(
	grid: Array, w: int, h: int, dist: Array, max_depth: int,
	features: Array, entrance: Vector2i
) -> Vector2i:
	var lo := int(ceil(float(max_depth) * 0.3))
	var hi := int(floor(float(max_depth) * 0.7))
	var best := Vector2i(-1, -1)
	var best_d := -1
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if grid[y][x] != 0:
				continue
			var d := int(dist[y][x])
			if d < lo or d > hi or d <= best_d:
				continue
			if absi(x - entrance.x) + absi(y - entrance.y) < 5:
				continue
			var clear := true
			for f: Dictionary in features:
				if absi(int(f["cx"]) - x) + absi(int(f["cy"]) - y) < 2:
					clear = false
					break
			if not clear:
				continue
			best = Vector2i(x, y)
			best_d = d
	return best


# ---------------------------------------------------------------------
# Stage D — validation
# ---------------------------------------------------------------------

static func _validate(
	grid: Array, w: int, h: int, entrance: Vector2i,
	features: Array, corridors: Array
) -> Dictionary:
	var depth := _bfs_depth(grid, w, h, entrance.x, entrance.y)
	var dist: Array = depth["dist"]
	var features_reachable := true
	for f: Dictionary in features:
		if int(dist[int(f["cy"])][int(f["cx"])]) == -1:
			features_reachable = false
	var single_region := _find_regions(grid, w, h).size() == 1
	var floor_count := 0
	for y in range(h):
		for x in range(w):
			if grid[y][x] == 0:
				floor_count += 1
	var open_share := float(floor_count) / float(w * h)
	var open_ok := open_share >= 0.25 and open_share <= 0.75
	var checked := 0
	var good := 0
	for corridor: Array in corridors:
		for cell: Array in corridor:
			checked += 1
			var ok := true
			for k in range(_CORRIDOR_WIDTH):
				var nx := int(cell[0]) + (k if String(cell[2]) == "v" else 0)
				var ny := int(cell[1]) + (k if String(cell[2]) == "h" else 0)
				if nx < 0 or ny < 0 or nx >= w or ny >= h \
						or grid[ny][nx] != 0:
					ok = false
					break
			if ok:
				good += 1
	var width_share := 1.0
	if checked > 0:
		width_share = float(good) / float(checked)
	var corridors_wide := width_share >= 0.95
	return {
		"features_reachable": features_reachable,
		"single_floor_region": single_region,
		"open_share": open_share,
		"open_band_ok": open_ok,
		"corridor_width_share": width_share,
		"corridors_wide": corridors_wide,
		"pass": features_reachable and single_region and open_ok
			and corridors_wide,
	}


## Is a cavern-local point inside rock? (web
## isCollidingWithCavernWalls: center + axis extremes at the
## player radius; outside the grid is wall.) The placement
## law's cavern half — teleports are asked against this
## before they are written.
static func point_blocked(cavern: Dictionary, local: Vector2) -> bool:
	var grid: Array = cavern["grid"]
	var w := int(cavern["width"])
	var h := int(cavern["height"])
	var radius := BioForgeStructures.PLAYER_RADIUS
	for sample: Vector2 in [
		local,
		local + Vector2(radius, 0.0),
		local - Vector2(radius, 0.0),
		local + Vector2(0.0, radius),
		local - Vector2(0.0, radius),
	]:
		# JS Math.round (half up), not roundi (half away).
		var cx := floori(sample.x / CELL_METERS + float(w - 1) / 2.0 + 0.5)
		var cy := floori(sample.y / CELL_METERS + float(h - 1) / 2.0 + 0.5)
		if cx < 0 or cy < 0 or cx >= w or cy >= h:
			return true
		if grid[cy][cx] == 1:
			return true
	return false


## Nearest standable cavern-local point (the placement law
## inside rock): identity when clear, then a fixed spiral of
## cell centers by BFS distance from the asked cell. Returns
## Vector2(9999, 9999) only when the cave has no floor at
## all, which validation already refuses.
static func find_clear_local(cavern: Dictionary, local: Vector2) -> Vector2:
	if not point_blocked(cavern, local):
		return local
	var grid: Array = cavern["grid"]
	var w := int(cavern["width"])
	var h := int(cavern["height"])
	var start := Vector2i(
		clampi(floori(local.x / CELL_METERS + float(w - 1) / 2.0 + 0.5), 0, w - 1),
		clampi(floori(local.y / CELL_METERS + float(h - 1) / 2.0 + 0.5), 0, h - 1))
	var seen := _make_grid(w, h, 0)
	var queue: Array[Vector2i] = [start]
	seen[start.y][start.x] = 1
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		if grid[cell.y][cell.x] == 0:
			var center := cell_to_local(cell.x, cell.y, w, h)
			if not point_blocked(cavern, center):
				return center
		for offset: Vector2i in [
			Vector2i(1, 0), Vector2i(-1, 0),
			Vector2i(0, 1), Vector2i(0, -1),
		]:
			var nx := cell.x + offset.x
			var ny := cell.y + offset.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			if seen[ny][nx] != 0:
				continue
			seen[ny][nx] = 1
			queue.append(Vector2i(nx, ny))
	return Vector2(9999.0, 9999.0)


# ---------------------------------------------------------------------
# The citizen dealer (creatures/cavernFauna.ts)
# ---------------------------------------------------------------------

## Depth bands: [species, min, max, speed, health]. The
## Biolume shallows are skitter country; the Violet Deep
## evens out; from the Abyssal Dark down the L3 band holds.
static func _band_for_depth(depth: int) -> Array:
	if depth <= 1:
		return [
			["gloom_skitter", 3, 5, 2.6, 18.0],
			["spore_husk", 0, 2, 0.0, 30.0],
		]
	if depth == 2:
		return [
			["gloom_skitter", 2, 4, 2.6, 18.0],
			["spore_husk", 1, 3, 0.0, 30.0],
		]
	return [
		["gloom_skitter", 2, 3, 2.6, 18.0],
		["spore_husk", 2, 3, 0.0, 30.0],
	]


## Is the straight line between two cells all floor? Walked
## in half-cell steps (web legIsFloor): a roam leg stamped
## here has been walked first, so the sim — which cannot see
## the grid — is never handed a target through a wall.
static func _leg_is_floor(
	grid: Array, a: Vector2i, b: Vector2i
) -> bool:
	var dist := Vector2(a).distance_to(Vector2(b))
	var steps := maxi(1, int(ceil(dist * 2.0)))
	for i in range(steps + 1):
		var cx := roundi(float(a.x) + float(b.x - a.x) * float(i) / float(steps))
		var cy := roundi(float(a.y) + float(b.y - a.y) * float(i) / float(steps))
		if cy < 0 or cy >= grid.size() or cx < 0 \
				or cx >= (grid[cy] as PackedByteArray).size() \
				or grid[cy][cx] != 0:
			return false
	return true


## Deal one level's citizens (web dealCavernFauna). Pure in
## (cavern, instance_id, depth): re-entered levels renew
## identical. Entities ride the surface fauna record shape;
## cavern_roam carries the pre-walked roam points as [x, z]
## pairs for the social engines.
static func deal_citizens(cavern: Dictionary, depth: int) -> Array:
	var instance_id := String(cavern["instance_id"])
	var rng := BioForgeWorldGen.WebRng.new(BioForgeWorldGen.hash_text(
		instance_id + ":d" + str(depth) + ":cavern:fauna"))
	var grid: Array = cavern["grid"]
	var w := int(cavern["width"])
	var h := int(cavern["height"])
	var entrance: Vector2i = cavern["entrance"]
	var heart: Vector2i = cavern["heart"]
	var floor_cells: Array[Vector2i] = []
	for cy in range(h):
		for cx in range(w):
			if grid[cy][cx] != 0:
				continue
			if absi(cx - entrance.x) <= 2 and absi(cy - entrance.y) <= 2:
				continue
			if heart.x >= 0 and absi(cx - heart.x) <= 1 \
					and absi(cy - heart.y) <= 1:
				continue
			floor_cells.append(Vector2i(cx, cy))
	var fauna: Array = []
	if floor_cells.is_empty():
		return fauna
	var taken: Array[Vector2] = []
	var n := 0
	for row: Array in _band_for_depth(depth):
		var count := int(row[1]) + int(rng.next_float()
			* float(int(row[2]) - int(row[1]) + 1))
		for k in range(count):
			var home := Vector2i(-1, -1)
			for attempt in range(40):
				if home.x >= 0:
					break
				var cand: Vector2i = floor_cells[
					int(rng.next_float() * float(floor_cells.size()))]
				var cand_world := cell_to_local(cand.x, cand.y, w, h)
				var crowded := false
				for p: Vector2 in taken:
					if p.distance_to(cand_world) < 4.0:
						crowded = true
						break
				if not crowded:
					home = cand
			if home.x < 0:
				continue
			var home_world := cell_to_local(home.x, home.y, w, h)
			taken.append(home_world)
			var roam: Array = [[home_world.x, home_world.y]]
			if float(row[3]) > 0.0:
				for attempt in range(12):
					if roam.size() >= 3:
						break
					var cand: Vector2i = floor_cells[
						int(rng.next_float() * float(floor_cells.size()))]
					if Vector2(cand).distance_to(Vector2(home)) \
							* CELL_METERS > 12.0:
						continue
					if not _leg_is_floor(grid, home, cand):
						continue
					var cand_world := cell_to_local(cand.x, cand.y, w, h)
					var near := false
					for point: Array in roam:
						if Vector2(float(point[0]), float(point[1])) \
								.distance_to(cand_world) < 3.0:
							near = true
							break
					if near:
						continue
					roam.append([cand_world.x, cand_world.y])
			n += 1
			fauna.append(BioForgeWorldGen.hydrate_fauna({
				"id": "cavefauna_" + instance_id + "_d" + str(depth)
					+ "_" + str(n),
				"species": String(row[0]),
				"local_position": home_world,
				"target": home_world,
				"rotation": rng.next_float() * TAU,
				"scale": 1.0,
				"speed": float(row[3]),
				"health": float(row[4]),
				"max_health": float(row[4]),
				"state": "wandering",
				"is_tamed": false,
				"cavern_roam": roam,
			}, {"family": "fungal"}))
	return fauna


## The level's living flora (useInstances enterCavernLevel):
## glow fungus + both crystal kinds become real flora
## records; hazards and the heart stay scenery. Features
## hugging the entrance are skipped — the doorway stays
## clear. Growth stage 5 in web; Godot flora scale carries
## the growth factor in the view, so scale is web's own.
static func deal_flora(cavern: Dictionary, depth: int) -> Array:
	var instance_id := String(cavern["instance_id"])
	var suffix := ""
	if depth > 1:
		suffix = "_d" + str(depth)
	var entrance: Vector2i = cavern["entrance"]
	var flora: Array = []
	for f: Dictionary in cavern["features"]:
		var species := ""
		match String(f["type"]):
			"glow_fungus":
				species = "glow_fungus"
			"common_resource":
				species = "sunshard_cluster"
			"rare_mineral":
				species = "prism_cluster"
		if species.is_empty():
			continue
		if absi(int(f["cx"]) - entrance.x) <= 1 \
				and absi(int(f["cy"]) - entrance.y) <= 1:
			continue
		flora.append({
			"id": "caveflora_" + instance_id + suffix + "_"
				+ String(f["id"]),
			"species": species,
			"local_position": cell_to_local(
				int(f["cx"]), int(f["cy"]),
				int(cavern["width"]), int(cavern["height"])),
			"rotation": float((int(f["cx"]) * 37 + int(f["cy"]) * 91) % 628)
				/ 100.0,
			"scale": 0.9 + float((int(f["cx"]) * 13 + int(f["cy"]) * 7) % 40)
				/ 100.0,
			"def": BioForgeSpeciesData.flora_def(species),
			"is_player_planted": false,
		})
	return flora


## The level's doorway structures (useInstances): exit
## portal at the entrance, descent shaft and vine shaft
## where the level grew them. Portal kinds never block
## (collision table), so the doorway is always walkable.
static func deal_doorways(cavern: Dictionary, depth: int) -> Array:
	var instance_id := String(cavern["instance_id"])
	var suffix := ""
	if depth > 1:
		suffix = "_d" + str(depth)
	var w := int(cavern["width"])
	var h := int(cavern["height"])
	var entrance: Vector2i = cavern["entrance"]
	var structures: Array = [{
		"id": "cave_exit_" + instance_id + suffix,
		"type": "cave_exit",
		"local_position": cell_to_local(entrance.x, entrance.y, w, h),
		"rotation": entry_yaw(cavern),
		"level": 0, "health": 999, "max_health": 999,
		"door_open": 0.0,
		"grid": Vector2i(
			roundi(cell_to_local(entrance.x, entrance.y, w, h).x / 2.0),
			roundi(cell_to_local(entrance.x, entrance.y, w, h).y / 2.0)),
	}]
	var descent: Vector2i = cavern["descent"]
	if descent.x >= 0:
		structures.append({
			"id": "cave_descent_" + instance_id + "_" + str(depth),
			"type": "cave_descent",
			"local_position": cell_to_local(descent.x, descent.y, w, h),
			"rotation": 0.0,
			"level": 0, "health": 999, "max_health": 999,
			"door_open": 0.0,
			"grid": Vector2i(
				roundi(cell_to_local(descent.x, descent.y, w, h).x / 2.0),
				roundi(cell_to_local(descent.x, descent.y, w, h).y / 2.0)),
		})
	var vine: Vector2i = cavern["vine_shaft"]
	if vine.x >= 0:
		structures.append({
			"id": "vine_shaft_" + instance_id + "_" + str(depth),
			"type": "vine_shaft",
			"local_position": cell_to_local(vine.x, vine.y, w, h),
			"rotation": 0.0,
			"level": 0, "health": 999, "max_health": 999,
			"door_open": 0.0,
			"grid": Vector2i(
				roundi(cell_to_local(vine.x, vine.y, w, h).x / 2.0),
				roundi(cell_to_local(vine.x, vine.y, w, h).y / 2.0)),
		})
	return structures


## Scenery parts for the instance shell (threeEngine
## buildCavern): floor-touching wall boxes with the
## deterministic per-cell shade, hazard spikes, the Heart
## crystal, and the three floor rings. Part dictionaries in
## the body-builder shape, cavern-local, yaw-free (flag
## "dressing" so the view does not rotate them). The heart
## part carries flag "heart" for the pulse pass.
static func scenery_parts(cavern: Dictionary) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var grid: Array = cavern["grid"]
	var w := int(cavern["width"])
	var h := int(cavern["height"])
	var rock_base := Color.html("403a52")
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
			var local := cell_to_local(cx, cy, w, h)
			var shade := 0.8 + float((cx * 31 + cy * 17) % 10) / 10.0 * 0.45
			var part := BioForgeStructures.part(
				"box", Vector3(2.04, CEILING_HEIGHT, 2.04),
				Vector3(local.x, CEILING_HEIGHT / 2.0, local.y),
				"ffffff", Basis.IDENTITY, 1.0, "dressing")
			part["color"] = rock_base * shade
			parts.append(part)
	for f: Dictionary in cavern["features"]:
		if String(f["type"]) != "hazard":
			continue
		var local := cell_to_local(int(f["cx"]), int(f["cy"]), w, h)
		var spin := fposmod(float(local.x) * 13.0 + float(local.y) * 7.0, 6.28)
		parts.append(BioForgeStructures.part(
			"cone", Vector3(0.84, 1.15, 0.84),
			Vector3(local.x, 0.57, local.y), "7f1d1d",
			Basis(Vector3.UP, spin), 1.0, "dressing",
			"ef4444", 0.6))
	var heart: Vector2i = cavern["heart"]
	if heart.x >= 0:
		var local := cell_to_local(heart.x, heart.y, w, h)
		# Octahedron r0.85 reads as a sphere part (representative,
		# slice-5 shape vocabulary); emissive web-exact.
		parts.append(BioForgeStructures.part(
			"sphere", Vector3(1.7, 1.7, 1.7),
			Vector3(local.x, 1.15, local.y), "831843",
			Basis.IDENTITY, 1.0, "heart", "ec4899", 1.8))
	# Floor rings: home cyan, descent violet, vine emerald —
	# MeshBasic in web; emissive parts here so bloom carries
	# them in the dark (intensity DRAFT).
	var entrance: Vector2i = cavern["entrance"]
	parts.append(_ring_part(
		cell_to_local(entrance.x, entrance.y, w, h), "22d3ee"))
	var descent: Vector2i = cavern["descent"]
	if descent.x >= 0:
		parts.append(_ring_part(
			cell_to_local(descent.x, descent.y, w, h), "8b5cf6"))
	var vine: Vector2i = cavern["vine_shaft"]
	if vine.x >= 0:
		parts.append(_ring_part(
			cell_to_local(vine.x, vine.y, w, h), "34d399"))
	return parts


static func _ring_part(local: Vector2, color_hex: String) -> Dictionary:
	# Torus r1.25 tube 0.05 flat on the floor: web ring lies in
	# XZ after rotation.x = PI/2; the part basis pre-rotates
	# into the builder's torus convention (extents via _torus
	# shape: diameter, diameter, tube diameter).
	return BioForgeStructures.part(
		"torus", Vector3(2.6, 2.6, 0.1),
		Vector3(local.x, 0.06, local.y), color_hex,
		Basis(Vector3.RIGHT, PI * 0.5), 1.0, "dressing",
		color_hex, 1.2)
