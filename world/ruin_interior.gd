class_name BioForgeRuinInterior
extends RefCounted
## Parity P5 batch 3 — the ruin interior instance: generation,
## feature dealing, scenery parts, and placement checks.
##
## Web truth (bioforge-verify main c84811a):
## game/world/ruinInterior.ts (the generator), game/world/ruins.ts
## (fate -> variant/tint), game/quests/finale.ts (fate family),
## hooks/useInstances.ts (entry/exit + feature structures),
## engine/threeEngine.ts buildRuin/setRuinMode (render + dim
## daylight-leak), structures/structureBuilders.ts (feature
## silhouettes), structures/lightSpecs.ts (feature lights).
##
## THE SEED LAW, as actually wired in useInstances: the
## landmark's instanceId is BOTH the seed string and the zoneId
## — generateGameRuin(link.instanceId, {instanceId, fate,
## variant, tier}) — so every client holding the landmark
## rebuilds the identical ruin. The world seed reaches the
## interior only through the fate it chose. Layout and damage
## draw on independent streams
## "<instanceId>:zone:<zoneId>:ruin-layout|ruin-damage";
## attempt 0 keeps the bare instanceId as zoneId, validation
## retries append "#r<n>" (8 bounded attempts). 'traces'
## landmarks have no interior at all.
##
## Layout variants by fate: roomGraph grows root-like from the
## entrance room, bsp subdivides one snug room per leaf,
## placedRooms scatters and joins by Kruskal MST. Tier sizes
## small 32 / medium 40 / grand 44 cells of 2 m. Damage runs
## the centuries: collapse rubble only on non-bridge corridor
## spines, one room shrink, fate-weighted overgrowth — every
## step re-proved at grid level (BFS from the entrance cell;
## a step that seals a room reverts whole). Features deal by
## graph depth: shallow clues near the door, cache/clue_deep
## alternating deeper, the artifact heart in the deepest room,
## and in grand ruins one family monument in the grand hall —
## portal_ring for Follow fates, the_scar for Confront
## (taken_out); Answer/Honor grand ruins deal neither.
## Citizens/hazards: web ruins hold NONE — no fauna, no flora
## list; overgrowth blobs and rubble are scenery, the scar's
## heat and the ring's repair are Departure quest seams.
##
## What persists (web): NOTHING of the instance. Caches and
## the heart are one-shot within an entry and the interior
## regenerates pristine on re-entry, like wild cave flora;
## glyphs are repeatable reads. Loot rolls, lore lines,
## fragments, and quest signals ride items/quests (tools
## slice) — feature structures carry ruin_feature
## {fate, band, tier} as the named seam, and no parked-store
## shape is invented for state web never saves.
##
## Ruin result shape: {seed_str, zone_id, instance_id,
##   variant, tier, fate, width, height, cell_meters,
##   grid:Array[PackedByteArray] (char codes, row 0 north),
##   rooms:Array[Dictionary], edges:Array[Dictionary],
##   entrance:Vector2i, entrance_room:String, heart:Vector2i,
##   heart_room:String, secret:Dictionary, features:Array,
##   max_depth:int, damage_stats:Dictionary,
##   entry_facing:Vector2, validation:Dictionary}
## Room shape: {id,x,y,w,h,depth,tags:Array[String],
##   doors:Array[Vector2i]}. Edge shape: {a,b,bridge,
##   collapsed,loop,spine:Array[Vector3i]} (spine z: 0 h, 1 v).

const GEN_VERSION := 1
const CELL_METERS := 2.0
const WALL_HEIGHT := 3.2
const MAX_ATTEMPTS := 8
# Same instance space as the cavern (view's office): far below
# the surface world, surface zones loaded and untouched.
const INSTANCE_OFFSET := Vector3(0.0, -200.0, 0.0)

const _WALL := 35 # '#'
const _FLOOR := 46 # '.'
const _GROWN := 111 # 'o'
const _RUBBLE := 120 # 'x'
const _ENTRANCE := 69 # 'E'
const _SECRET := 83 # 'S'
const _HEART := 42 # '*'

# Fate -> layout style (ruinInterior.ts RUIN_LAYOUT_STYLES):
# [room_min, room_max, squareness, collapse, overgrowth,
# collapse_width].
const LAYOUT_STYLES := {
	"gardeners": [3, 9, 0.3, 1, 6, 2],
	"crash": [4, 6, 0.85, 4, 1, 3],
	"long_experiment": [4, 7, 0.6, 2, 2, 2],
	"evacuation": [4, 6, 0.8, 3, 1, 2],
	"becoming": [3, 8, 0.35, 1, 5, 2],
	"war": [4, 6, 0.7, 6, 0, 3],
	"sickness": [3, 6, 0.5, 2, 4, 2],
	"taken_out": [4, 7, 0.6, 3, 1, 3],
	"uplift": [3, 8, 0.4, 1, 4, 2],
	"departure": [5, 6, 0.9, 1, 1, 2],
	"return_to_water": [3, 7, 0.45, 2, 5, 2],
}
# Tier -> [width, height, rooms_min, rooms_max, extra_loops,
# loop_max_dist] (ruinInterior.ts TIER_CONFIG).
const TIER_CONFIG := {
	"small": [32, 32, 4, 6, 0, 14],
	"medium": [40, 40, 8, 11, 1, 20],
	"grand": [44, 44, 12, 16, 2, 24],
}
const _CORRIDOR_WIDTH := 2
const _ROOM_GAP := 2
const _OPEN_MIN := 0.08
const _OPEN_MAX := 0.6


## The game entry (web generateGameRuin): one interior from
## its landmark link record, or {} when the ruin cannot be
## generated ('traces', or validation failed every attempt).
static func generate_game(link: Dictionary) -> Dictionary:
	var tier := String(link.get("tier", ""))
	if tier == "traces" or not TIER_CONFIG.has(tier):
		return {}
	var instance_id := String(link["instance_id"])
	for attempt in range(MAX_ATTEMPTS):
		var zone_id := instance_id
		if attempt > 0:
			zone_id = instance_id + "#r" + str(attempt)
		var ruin := generate(
			instance_id, zone_id, String(link["variant"]),
			tier, String(link["fate"]))
		if bool(ruin["validation"]["pass"]):
			ruin["instance_id"] = instance_id
			return ruin
	return {}


## One generation attempt (web generateRuin): layout, damage,
## features, markers, validation — stage order is web's.
static func generate(
	seed_str: String, zone_id: String, variant: String,
	tier: String, fate: String
) -> Dictionary:
	var cfg: Array = TIER_CONFIG[tier]
	var style: Array = LAYOUT_STYLES[fate]
	var w := int(cfg[0])
	var h := int(cfg[1])
	var layout_rng := _stage_rng(seed_str, zone_id, "layout")
	var damage_rng := _stage_rng(seed_str, zone_id, "damage")
	var grid := _make_grid(w, h)
	var layout := _build_layout(
		layout_rng, grid, w, h, variant, style, cfg)
	var damage_stats := _stage_damage(
		damage_rng, grid, w, h, layout, style)
	var dealt := _stage_features(layout, fate, tier)
	var features: Array = dealt["features"]

	var entrance_room: Dictionary = layout["entrance_room"]
	var heart_room: Dictionary = layout["heart"]
	var ecx := _room_center(entrance_room)
	var entrance := Vector2i(
		ecx.x, mini(h - 2,
			int(entrance_room["y"]) + int(entrance_room["h"]) - 1))
	grid[entrance.y][entrance.x] = _ENTRANCE
	var heart := _room_center(heart_room)
	if grid[heart.y][heart.x] != _ENTRANCE:
		grid[heart.y][heart.x] = _HEART
	var secret: Dictionary = {}
	var secret_room: Dictionary = layout["secret"]
	if not secret_room.is_empty():
		var sc := _room_center(secret_room)
		if grid[sc.y][sc.x] == _FLOOR or grid[sc.y][sc.x] == _GROWN:
			grid[sc.y][sc.x] = _SECRET
		secret = {"cell": sc, "room_id": String(secret_room["id"])}

	var validation := _validate(grid, w, h, layout, features)
	var facing := Vector2(0.0, -1.0)
	var toward := Vector2(ecx - entrance)
	if toward.length() > 0.000000001:
		facing = toward.normalized()
	return {
		"seed_str": seed_str, "zone_id": zone_id,
		"instance_id": zone_id, "variant": variant,
		"tier": tier, "fate": fate, "width": w, "height": h,
		"cell_meters": CELL_METERS, "grid": grid,
		"rooms": layout["rooms"], "edges": layout["edges"],
		"entrance": entrance,
		"entrance_room": String(entrance_room["id"]),
		"heart": heart, "heart_room": String(heart_room["id"]),
		"secret": secret, "features": features,
		"max_depth": int(dealt["max_depth"]),
		"damage_stats": damage_stats,
		"entry_facing": facing, "validation": validation,
	}


static func _stage_rng(
	seed_str: String, zone_id: String, stage: String
) -> BioForgeWorldGen.WebRng:
	return BioForgeWorldGen.WebRng.new(BioForgeWorldGen.hash_text(
		seed_str + ":zone:" + zone_id + ":ruin-" + stage))


## Cell -> ruin-local meters (web cavernCellToWorld, shared
## 2 m convention): grid +x east, grid +y south.
static func cell_to_local(
	cx: int, cy: int, width: int, height: int
) -> Vector2:
	return BioForgeCavern.cell_to_local(cx, cy, width, height)


static func grid_rows(ruin: Dictionary) -> Array[String]:
	var rows: Array[String] = []
	for row: PackedByteArray in ruin["grid"]:
		rows.append(row.get_string_from_ascii())
	return rows


## The collision alphabet (web ruinCollisionGrid): walkable
## chars '.', all other chars '#'.
static func collision_rows(ruin: Dictionary) -> Array[String]:
	var rows: Array[String] = []
	for row: PackedByteArray in ruin["grid"]:
		var out := PackedByteArray()
		out.resize(row.size())
		for i in range(row.size()):
			out[i] = _WALL
			if _is_floor(row[i]):
				out[i] = _FLOOR
		rows.append(out.get_string_from_ascii())
	return rows


static func _is_floor(ch: int) -> bool:
	return ch == _FLOOR or ch == _GROWN or ch == _ENTRANCE \
		or ch == _SECRET or ch == _HEART


## Is this ruin-local point blocked for a standing player?
## Web collision samples the circle center + axis extremes at
## PLAYER_RADIUS against the collision grid.
static func point_blocked(ruin: Dictionary, local: Vector2) -> bool:
	var w := int(ruin["width"])
	var h := int(ruin["height"])
	var grid: Array = ruin["grid"]
	for sample: Vector2 in [
		local,
		local + Vector2(BioForgeStructures.PLAYER_RADIUS, 0.0),
		local - Vector2(BioForgeStructures.PLAYER_RADIUS, 0.0),
		local + Vector2(0.0, BioForgeStructures.PLAYER_RADIUS),
		local - Vector2(0.0, BioForgeStructures.PLAYER_RADIUS),
	]:
		var cx := roundi(sample.x / CELL_METERS
			+ float(w - 1) / 2.0)
		var cy := roundi(sample.y / CELL_METERS
			+ float(h - 1) / 2.0)
		if cx < 0 or cy < 0 or cx >= w or cy >= h:
			return true
		if not _is_floor(grid[cy][cx]):
			return true
	return false


## Nearest standable cell center to a local point, BFS over
## cells (the placement law inside the instance): every
## teleport destination is asked before it is written.
## Vector2(9999,9999) when the grid holds no standable cell.
static func find_clear_local(
	ruin: Dictionary, local: Vector2
) -> Vector2:
	if not point_blocked(ruin, local):
		return local
	var w := int(ruin["width"])
	var h := int(ruin["height"])
	var start := Vector2i(
		clampi(floori(local.x / CELL_METERS
			+ float(w - 1) / 2.0 + 0.5), 0, w - 1),
		clampi(floori(local.y / CELL_METERS
			+ float(h - 1) / 2.0 + 0.5), 0, h - 1))
	var seen := _make_grid(w, h, 0)
	var queue: Array[Vector2i] = [start]
	seen[start.y][start.x] = 1
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		if _is_floor(ruin["grid"][cell.y][cell.x]):
			var center := cell_to_local(cell.x, cell.y, w, h)
			if not point_blocked(ruin, center):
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


## Room ids whose centers BFS reaches from the entrance cell
## (web bfsReachedRooms) — the exit-reachable proof's core.
static func reached_room_ids(ruin: Dictionary) -> Array[String]:
	var entrance: Vector2i = ruin["entrance"]
	var reached := _bfs_reached_rooms(
		ruin["grid"], int(ruin["width"]), int(ruin["height"]),
		ruin["rooms"], entrance.x, entrance.y)
	var out: Array[String] = []
	for room: Dictionary in ruin["rooms"]:
		if reached.has(String(room["id"])):
			out.append(String(room["id"]))
	return out


# ---------------------------------------------------------------------
# Small helpers (lab ports, web order and draws)
# ---------------------------------------------------------------------

static func _make_grid(w: int, h: int, fill: int = _WALL) -> Array:
	var grid: Array = []
	for y in range(h):
		var row := PackedByteArray()
		row.resize(w)
		row.fill(fill)
		grid.append(row)
	return grid


static func _set_floor(
	grid: Array, w: int, h: int, x: int, y: int,
	ch: int = _FLOOR
) -> Vector2i:
	var cx := clampi(x, 1, w - 2)
	var cy := clampi(y, 1, h - 2)
	grid[cy][cx] = ch
	return Vector2i(cx, cy)


static func _rects_overlap(
	a: Dictionary, b: Dictionary, gap: int = 0
) -> bool:
	return int(a["x"]) - gap < int(b["x"]) + int(b["w"]) \
		and int(a["x"]) + int(a["w"]) + gap > int(b["x"]) \
		and int(a["y"]) - gap < int(b["y"]) + int(b["h"]) \
		and int(a["y"]) + int(a["h"]) + gap > int(b["y"])


static func _roll_room_size(
	rng: BioForgeWorldGen.WebRng, style: Array
) -> Vector2i:
	var room_min := int(style[0])
	var span := int(style[1]) - room_min
	var w := room_min + int(rng.next_float() * float(span + 1))
	var h := room_min + int(rng.next_float() * float(span + 1))
	if rng.next_float() < float(style[2]):
		var step := 1
		if rng.next_float() < 0.5:
			step = -1
		h = clampi(w + step, room_min, int(style[1]))
	return Vector2i(w, h)


static func _room_center(room: Dictionary) -> Vector2i:
	return Vector2i(
		int(room["x"]) + int(int(room["w"]) / 2),
		int(room["y"]) + int(int(room["h"]) / 2))


static func _new_room(
	id: String, x: int, y: int, w: int, h: int,
	tags: Array[String] = []
) -> Dictionary:
	tags = tags.duplicate()
	return {
		"id": id, "x": x, "y": y, "w": w, "h": h,
		"depth": 0, "tags": tags, "doors": [],
	}


static func _new_edge(a: String, b: String) -> Dictionary:
	return {
		"a": a, "b": b, "bridge": false, "collapsed": false,
		"loop": false, "spine": [],
	}


static func _pick(
	rng: BioForgeWorldGen.WebRng, items: Array
) -> Variant:
	return items[int(rng.next_float() * float(items.size()))]


# ---------------------------------------------------------------------
# Corridor carving (L-shaped, in the cavern spirit)
# ---------------------------------------------------------------------

static func _carve_corridor(
	grid: Array, w: int, h: int,
	room_a: Dictionary, room_b: Dictionary, cw: int
) -> Dictionary:
	var a := _room_center(room_a)
	var b := _room_center(room_b)
	var spine: Array[Vector3i] = []
	var sx := 0
	if a.x != b.x:
		sx = -1
		if a.x < b.x:
			sx = 1
	var sy := 0
	if a.y != b.y:
		sy = -1
		if a.y < b.y:
			sy = 1
	var x := a.x
	while true:
		for dy in range(cw):
			_set_floor(grid, w, h, x, a.y + dy)
		spine.append(Vector3i(x, a.y, 0))
		if x == b.x:
			break
		x += sx
	var y := a.y
	while true:
		for dx in range(cw):
			_set_floor(grid, w, h, b.x + dx, y)
		spine.append(Vector3i(b.x, y, 1))
		if y == b.y:
			break
		y += sy
	var doors: Array = []
	for i in range(spine.size()):
		if not _in_rect(room_a, spine[i].x, spine[i].y):
			doors.append([spine[i].x, spine[i].y,
				String(room_a["id"])])
			break
	for i in range(spine.size() - 1, -1, -1):
		if not _in_rect(room_b, spine[i].x, spine[i].y):
			doors.append([spine[i].x, spine[i].y,
				String(room_b["id"])])
			break
	return {"spine": spine, "doors": doors}


static func _in_rect(room: Dictionary, x: int, y: int) -> bool:
	return x >= int(room["x"]) \
		and x < int(room["x"]) + int(room["w"]) \
		and y >= int(room["y"]) \
		and y < int(room["y"]) + int(room["h"])


static func _stamp_room(
	grid: Array, w: int, h: int, room: Dictionary
) -> void:
	for y in range(int(room["y"]), int(room["y"]) + int(room["h"])):
		for x in range(int(room["x"]),
				int(room["x"]) + int(room["w"])):
			_set_floor(grid, w, h, x, y)


# ---------------------------------------------------------------------
# Room graph utilities (shared by all three variants)
# ---------------------------------------------------------------------

static func _room_depths(
	rooms: Array, edges: Array, entrance_id: String
) -> Dictionary:
	var adj: Dictionary = {}
	for room: Dictionary in rooms:
		adj[String(room["id"])] = []
	for edge: Dictionary in edges:
		(adj[String(edge["a"])] as Array).append(String(edge["b"]))
		(adj[String(edge["b"])] as Array).append(String(edge["a"]))
	var depth: Dictionary = {entrance_id: 0}
	var queue: Array[String] = [entrance_id]
	var head := 0
	while head < queue.size():
		var id := queue[head]
		head += 1
		for nb: String in adj[id]:
			if depth.has(nb):
				continue
			depth[nb] = int(depth[id]) + 1
			queue.append(nb)
	return depth


static func _degree_of(edges: Array, id: String) -> int:
	var degree := 0
	for edge: Dictionary in edges:
		if String(edge["a"]) == id or String(edge["b"]) == id:
			degree += 1
	return degree


## Bridge edges: removing one disconnects the graph. Damage
## may never touch these — the critical-path rule.
static func _find_bridges(rooms: Array, edges: Array) -> Dictionary:
	var adj: Dictionary = {}
	for room: Dictionary in rooms:
		adj[String(room["id"])] = []
	for i in range(edges.size()):
		var edge: Dictionary = edges[i]
		(adj[String(edge["a"])] as Array).append(
			[String(edge["b"]), i])
		(adj[String(edge["b"])] as Array).append(
			[String(edge["a"]), i])
	var state := {
		"adj": adj, "disc": {}, "low": {}, "bridges": {},
		"time": 0,
	}
	for room: Dictionary in rooms:
		if not state["disc"].has(String(room["id"])):
			_bridge_dfs(state, String(room["id"]), -1)
	return state["bridges"]


static func _bridge_dfs(
	state: Dictionary, u: String, parent_edge: int
) -> void:
	state["disc"][u] = int(state["time"])
	state["low"][u] = int(state["time"])
	state["time"] = int(state["time"]) + 1
	for entry: Array in state["adj"][u]:
		var v := String(entry[0])
		var ei := int(entry[1])
		if ei == parent_edge:
			continue
		if not state["disc"].has(v):
			_bridge_dfs(state, v, ei)
			state["low"][u] = mini(
				int(state["low"][u]), int(state["low"][v]))
			if int(state["low"][v]) > int(state["disc"][u]):
				state["bridges"][ei] = true
			continue
		state["low"][u] = mini(
			int(state["low"][u]), int(state["disc"][v]))


# ---------------------------------------------------------------------
# Variant A — roomGraph (grows root-like from the entrance room)
# ---------------------------------------------------------------------

static func _layout_room_graph(
	rng: BioForgeWorldGen.WebRng, w: int, h: int,
	style: Array, cfg: Array
) -> Dictionary:
	var rooms: Array = []
	var edges: Array = []
	var target := int(cfg[2]) + int(rng.next_float()
		* float(int(cfg[3]) - int(cfg[2]) + 1))
	var s0 := _roll_room_size(rng, style)
	var ex := 2 + int(rng.next_float() * float(w - s0.x - 4))
	var ey := h - s0.y - 2
	rooms.append(_new_room("r0", ex, ey, s0.x, s0.y, ["entrance"]))
	var tries := 0
	while rooms.size() < target and tries < 600:
		tries += 1
		var parent: Dictionary = _pick(rng, rooms)
		var dir := int(rng.next_float() * 4.0)
		var s := _roll_room_size(rng, style)
		var gap := 1 + int(rng.next_float() * 3.0)
		var nx := 0
		var ny := 0
		match dir:
			0:
				ny = int(parent["y"]) - gap - s.y
				nx = int(parent["x"]) + int(rng.next_float()
					* float(int(parent["w"]) + s.x)) - int(s.x / 2)
			1:
				nx = int(parent["x"]) + int(parent["w"]) + gap
				ny = int(parent["y"]) + int(rng.next_float()
					* float(int(parent["h"]) + s.y)) - int(s.y / 2)
			2:
				ny = int(parent["y"]) + int(parent["h"]) + gap
				nx = int(parent["x"]) + int(rng.next_float()
					* float(int(parent["w"]) + s.x)) - int(s.x / 2)
			3:
				nx = int(parent["x"]) - gap - s.x
				ny = int(parent["y"]) + int(rng.next_float()
					* float(int(parent["h"]) + s.y)) - int(s.y / 2)
		nx = clampi(nx, 1, w - s.x - 1)
		ny = clampi(ny, 1, h - s.y - 1)
		var cand := _new_room(
			"r" + str(rooms.size()), nx, ny, s.x, s.y)
		var overlaps := false
		for room: Dictionary in rooms:
			if _rects_overlap(room, cand, 1):
				overlaps = true
		if overlaps:
			continue
		rooms.append(cand)
		edges.append(_new_edge(
			String(parent["id"]), String(cand["id"])))
	_add_loops(rng, rooms, edges, int(cfg[4]), int(cfg[5]))
	return {"rooms": rooms, "edges": edges}


# ---------------------------------------------------------------------
# Variant B — bsp (binary space partition; one snug room per leaf)
# ---------------------------------------------------------------------

static func _layout_bsp(
	rng: BioForgeWorldGen.WebRng, w: int, h: int,
	style: Array, cfg: Array
) -> Dictionary:
	var target := int(cfg[2]) + int(rng.next_float()
		* float(int(cfg[3]) - int(cfg[2]) + 1))
	var min_leaf := 9
	var leaves: Array = [{
		"x": 2, "y": 2, "w": w - 4, "h": h - 4, "order": 0,
	}]
	var splits: Array = []
	# A leaf that fails a split is UNSPLITTABLE, not deleted —
	# deleting it would lose a room. (Lab note, kept.)
	var unsplittable: Dictionary = {}
	var next_order := 1
	while leaves.size() < target:
		var splittable: Array = []
		for idx in range(leaves.size()):
			var candidate: Dictionary = leaves[idx]
			if unsplittable.has(int(candidate["order"])):
				continue
			if int(candidate["w"]) >= min_leaf * 2 \
					or int(candidate["h"]) >= min_leaf * 2:
				splittable.append([candidate, idx])
		if splittable.is_empty():
			break
		# Web sorts by area alone; JS sort is stable, so ties
		# keep leaf-array order (not creation order).
		splittable.sort_custom(func(a: Array, b: Array) -> bool:
			var area_a := int(a[0]["w"]) * int(a[0]["h"])
			var area_b := int(b[0]["w"]) * int(b[0]["h"])
			if area_a != area_b:
				return area_a > area_b
			return int(a[1]) < int(b[1]))
		var leaf: Dictionary = splittable[0][0]
		var vertical := false
		if int(leaf["w"]) >= int(leaf["h"]):
			vertical = rng.next_float() < 0.7
		if int(leaf["w"]) < int(leaf["h"]):
			vertical = rng.next_float() < 0.3
		var ratio := 0.35 + rng.next_float() * 0.3
		var a: Dictionary = {}
		var b: Dictionary = {}
		if vertical:
			var sx := int(float(int(leaf["w"])) * ratio)
			if sx < min_leaf or int(leaf["w"]) - sx < min_leaf:
				unsplittable[int(leaf["order"])] = true
				continue
			a = {"x": int(leaf["x"]), "y": int(leaf["y"]),
				"w": sx, "h": int(leaf["h"]),
				"order": next_order}
			b = {"x": int(leaf["x"]) + sx, "y": int(leaf["y"]),
				"w": int(leaf["w"]) - sx, "h": int(leaf["h"]),
				"order": next_order + 1}
		if not vertical:
			var sy := int(float(int(leaf["h"])) * ratio)
			if sy < min_leaf or int(leaf["h"]) - sy < min_leaf:
				unsplittable[int(leaf["order"])] = true
				continue
			a = {"x": int(leaf["x"]), "y": int(leaf["y"]),
				"w": int(leaf["w"]), "h": sy,
				"order": next_order}
			b = {"x": int(leaf["x"]), "y": int(leaf["y"]) + sy,
				"w": int(leaf["w"]), "h": int(leaf["h"]) - sy,
				"order": next_order + 1}
		next_order += 2
		splits.append({"left": a, "right": b})
		var at := leaves.find(leaf)
		leaves.remove_at(at)
		leaves.insert(at, b)
		leaves.insert(at, a)

	var rooms: Array = []
	for i in range(leaves.size()):
		var leaf: Dictionary = leaves[i]
		var s := _roll_room_size(rng, style)
		var rw := clampi(s.x, 3, int(leaf["w"]) - 2)
		var rh := clampi(s.y, 3, int(leaf["h"]) - 2)
		var x := int(leaf["x"]) + 1 + int(rng.next_float()
			* float(maxi(1, int(leaf["w"]) - rw - 1)))
		var y := int(leaf["y"]) + 1 + int(rng.next_float()
			* float(maxi(1, int(leaf["h"]) - rh - 1)))
		rooms.append(_new_room("r" + str(i), x, y, rw, rh))

	var edges: Array = []
	var seen: Dictionary = {}
	for split: Dictionary in splits:
		var left: Dictionary = split["left"]
		var right: Dictionary = split["right"]
		var in_l: Array = []
		var in_r: Array = []
		for i in range(rooms.size()):
			var leaf: Dictionary = leaves[i]
			if _rects_overlap(leaf, left, 0) \
					and int(leaf["x"]) == int(left["x"]) \
					and int(leaf["y"]) == int(left["y"]):
				in_l.append(rooms[i])
			if _rects_overlap(leaf, right, 0) \
					and int(leaf["x"]) == int(right["x"]) \
					and int(leaf["y"]) == int(right["y"]):
				in_r.append(rooms[i])
		if in_l.is_empty() or in_r.is_empty():
			continue
		var ra: Dictionary = _pick(rng, in_l)
		var rb: Dictionary = _pick(rng, in_r)
		var key := String(ra["id"]) + "|" + String(rb["id"])
		if seen.has(key):
			continue
		seen[key] = true
		edges.append(_new_edge(String(ra["id"]), String(rb["id"])))
	_add_loops(rng, rooms, edges, int(cfg[4]), int(cfg[5]))
	_mark_entrance(rooms, w)
	return {"rooms": rooms, "edges": edges}


# ---------------------------------------------------------------------
# Variant C — placedRooms (scatter + Kruskal MST + loops)
# ---------------------------------------------------------------------

static func _layout_placed_rooms(
	rng: BioForgeWorldGen.WebRng, w: int, h: int,
	style: Array, cfg: Array
) -> Dictionary:
	var target := int(cfg[2]) + int(rng.next_float()
		* float(int(cfg[3]) - int(cfg[2]) + 1))
	var rooms: Array = []
	var tries := 0
	while rooms.size() < target and tries < 800:
		tries += 1
		var s := _roll_room_size(rng, style)
		var cand := _new_room(
			"r" + str(rooms.size()),
			1 + int(rng.next_float() * float(w - s.x - 2)),
			1 + int(rng.next_float() * float(h - s.y - 2)),
			s.x, s.y)
		var overlaps := false
		for room: Dictionary in rooms:
			if _rects_overlap(room, cand, _ROOM_GAP):
				overlaps = true
		if overlaps:
			continue
		rooms.append(cand)

	# Kruskal MST over room centers (deterministic tie-break
	# by id, web's pair sort).
	var parent: Dictionary = {}
	for room: Dictionary in rooms:
		parent[String(room["id"])] = String(room["id"])
	var pairs: Array = []
	for i in range(rooms.size()):
		for j in range(i + 1, rooms.size()):
			var a := _room_center(rooms[i])
			var b := _room_center(rooms[j])
			pairs.append({
				"a": String(rooms[i]["id"]),
				"b": String(rooms[j]["id"]),
				"d": (a.x - b.x) * (a.x - b.x)
					+ (a.y - b.y) * (a.y - b.y),
				"idx": pairs.size(),
			})
	# Web comparator: d, then a — its b tie-break is
	# unreachable when a ties (returns 1 both ways), and V8's
	# stable sort keeps generation order there. Port that,
	# not the intended lexicographic b (r11 < r9 would flip
	# real MST edges).
	pairs.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		if int(p["d"]) != int(q["d"]):
			return int(p["d"]) < int(q["d"])
		if String(p["a"]) != String(q["a"]):
			return String(p["a"]) < String(q["a"])
		return int(p["idx"]) < int(q["idx"]))
	var edges: Array = []
	for pair: Dictionary in pairs:
		var ra := _find_root(parent, String(pair["a"]))
		var rb := _find_root(parent, String(pair["b"]))
		if ra == rb:
			continue
		parent[ra] = rb
		edges.append(_new_edge(String(pair["a"]), String(pair["b"])))
	_add_loops(rng, rooms, edges, int(cfg[4]), int(cfg[5]))
	_mark_entrance(rooms, w)
	return {"rooms": rooms, "edges": edges}


static func _find_root(parent: Dictionary, id: String) -> String:
	var root := id
	while String(parent[root]) != root:
		root = String(parent[root])
	var at := id
	while String(parent[at]) != root:
		var next := String(parent[at])
		parent[at] = root
		at = next
	return root


## Entrance = room closest to the south edge, centered ties
## (bsp/placedRooms; roomGraph grows from its entrance).
static func _mark_entrance(rooms: Array, w: int) -> void:
	# Web sorts south-edge then center distance; JS stability
	# keeps room order on full ties.
	var ordered: Array = []
	for idx in range(rooms.size()):
		ordered.append([rooms[idx], idx])
	ordered.sort_custom(func(p: Array, q: Array) -> bool:
		var a: Dictionary = p[0]
		var b: Dictionary = q[0]
		var south_a := int(a["y"]) + int(a["h"])
		var south_b := int(b["y"]) + int(b["h"])
		if south_a != south_b:
			return south_a > south_b
		var dist_a := absf(float(int(a["x"]))
			+ float(int(a["w"])) / 2.0 - float(w) / 2.0)
		var dist_b := absf(float(int(b["x"]))
			+ float(int(b["w"])) / 2.0 - float(w) / 2.0)
		if dist_a != dist_b:
			return dist_a < dist_b
		return int(p[1]) < int(q[1]))
	(ordered[0][0]["tags"] as Array).append("entrance")


## Extra loop edges between non-adjacent rooms within a max
## center distance. Escape routes, not shortcuts.
static func _add_loops(
	rng: BioForgeWorldGen.WebRng, rooms: Array, edges: Array,
	count: int, max_dist: int
) -> int:
	var connected: Dictionary = {}
	for edge: Dictionary in edges:
		connected[String(edge["a"]) + "|" + String(edge["b"])] = true
		connected[String(edge["b"]) + "|" + String(edge["a"])] = true
	var added := 0
	var tries := 0
	while added < count and tries < 100:
		tries += 1
		var a: Dictionary = _pick(rng, rooms)
		var b: Dictionary = _pick(rng, rooms)
		if String(a["id"]) == String(b["id"]):
			continue
		if connected.has(String(a["id"]) + "|" + String(b["id"])):
			continue
		var ca := _room_center(a)
		var cb := _room_center(b)
		if (ca.x - cb.x) * (ca.x - cb.x) \
				+ (ca.y - cb.y) * (ca.y - cb.y) \
				> max_dist * max_dist:
			continue
		var edge := _new_edge(String(a["id"]), String(b["id"]))
		edge["loop"] = true
		edges.append(edge)
		connected[String(a["id"]) + "|" + String(b["id"])] = true
		connected[String(b["id"]) + "|" + String(a["id"])] = true
		added += 1
	return added


# ---------------------------------------------------------------------
# Stage: carve layout onto the grid + designate secret/heart
# ---------------------------------------------------------------------

static func _build_layout(
	rng: BioForgeWorldGen.WebRng, grid: Array, w: int, h: int,
	variant: String, style: Array, cfg: Array
) -> Dictionary:
	var layout: Dictionary = {}
	match variant:
		"roomGraph":
			layout = _layout_room_graph(rng, w, h, style, cfg)
		"bsp":
			layout = _layout_bsp(rng, w, h, style, cfg)
		_:
			layout = _layout_placed_rooms(rng, w, h, style, cfg)
	var rooms: Array = layout["rooms"]
	var edges: Array = layout["edges"]
	for room: Dictionary in rooms:
		_stamp_room(grid, w, h, room)
	var room_by_id: Dictionary = {}
	for room: Dictionary in rooms:
		room_by_id[String(room["id"])] = room
	for edge: Dictionary in edges:
		var carved := _carve_corridor(
			grid, w, h, room_by_id[String(edge["a"])],
			room_by_id[String(edge["b"])], _CORRIDOR_WIDTH)
		edge["spine"] = carved["spine"]
		for door: Array in carved["doors"]:
			(room_by_id[String(door[2])]["doors"] as Array).append(
				Vector2i(int(door[0]), int(door[1])))

	var entrance_room: Dictionary = {}
	for room: Dictionary in rooms:
		if (room["tags"] as Array).has("entrance"):
			entrance_room = room
	var depth := _room_depths(
		rooms, edges, String(entrance_room["id"]))
	for room: Dictionary in rooms:
		room["depth"] = int(depth.get(String(room["id"]), -1))

	# Secret: deepest leaf room — reachable, just tucked away.
	var leaves: Array = []
	for room: Dictionary in rooms:
		if _degree_of(edges, String(room["id"])) == 1 \
				and String(room["id"]) \
					!= String(entrance_room["id"]):
			leaves.append(room)
	leaves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["depth"]) != int(b["depth"]):
			return int(a["depth"]) > int(b["depth"])
		return String(a["id"]) < String(b["id"]))
	var secret: Dictionary = {}
	if not leaves.is_empty():
		secret = leaves[0]
		(secret["tags"] as Array).append("secret")

	# Heart: deepest room overall (not the secret unless it
	# IS the deepest).
	var by_depth := rooms.duplicate()
	by_depth.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["depth"]) != int(b["depth"]):
			return int(a["depth"]) > int(b["depth"])
		return String(a["id"]) < String(b["id"]))
	var heart: Dictionary = by_depth[0]
	for room: Dictionary in by_depth:
		if secret.is_empty() \
				or String(room["id"]) != String(secret["id"]):
			heart = room
			break
	(heart["tags"] as Array).append("heart")
	return {
		"rooms": rooms, "edges": edges,
		"entrance_room": entrance_room,
		"secret": secret, "heart": heart,
	}


# ---------------------------------------------------------------------
# Stage: damage pass ("run the centuries")
# ---------------------------------------------------------------------
# Fate-parameterized. Collapse — rubble across corridor
# cross-sections, ONLY on non-bridge edges. Overgrowth — room
# cells reclaimed by flora, still walkable. The lab's hard
# rule ("damage can never seal a room") is enforced at GRID
# level: any step that strands a room center reverts, and
# final validation re-proves it.

static func _bfs_reached_rooms(
	grid: Array, w: int, h: int, rooms: Array, sx: int, sy: int
) -> Dictionary:
	var seen := _make_grid(w, h, 0)
	var queue: Array[Vector2i] = [Vector2i(sx, sy)]
	seen[sy][sx] = 1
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
			if seen[ny][nx] != 0:
				continue
			if not _is_floor(grid[ny][nx]):
				continue
			seen[ny][nx] = 1
			queue.append(Vector2i(nx, ny))
	var reached: Dictionary = {}
	for room: Dictionary in rooms:
		var center := _room_center(room)
		if seen[center.y][center.x] != 0:
			reached[String(room["id"])] = true
	return reached


static func _all_rooms_reached(
	grid: Array, w: int, h: int, layout: Dictionary
) -> bool:
	var entrance_room: Dictionary = layout["entrance_room"]
	var center := _room_center(entrance_room)
	return _bfs_reached_rooms(
		grid, w, h, layout["rooms"], center.x, center.y
	).size() == (layout["rooms"] as Array).size()


static func _stage_damage(
	rng: BioForgeWorldGen.WebRng, grid: Array, w: int, h: int,
	layout: Dictionary, style: Array
) -> Dictionary:
	var rooms: Array = layout["rooms"]
	var edges: Array = layout["edges"]
	var collapse_cells := 0
	var overgrowth_cells := 0
	var shrunken_rooms := 0

	var bridges := _find_bridges(rooms, edges)
	for i in range(edges.size()):
		edges[i]["bridge"] = bridges.has(i)

	# Collapse candidates: non-bridge spines with cells
	# outside every room rect (rubble in a room's middle could
	# land on a feature site).
	var candidates: Array = []
	for edge: Dictionary in edges:
		if bool(edge["bridge"]):
			continue
		var spine: Array = edge["spine"]
		if spine.size() <= 4:
			continue
		var corridor_spine: Array = []
		for cell: Vector3i in spine:
			var in_room := false
			for room: Dictionary in rooms:
				if _in_rect(room, cell.x, cell.y):
					in_room = true
			if not in_room:
				corridor_spine.append(cell)
		if corridor_spine.size() > 2:
			candidates.append({
				"edge": edge, "spine": corridor_spine,
			})
	candidates = rng.shuffled(candidates)
	var n_collapse := mini(int(style[3]), candidates.size())
	for k in range(n_collapse):
		var edge: Dictionary = candidates[k]["edge"]
		var corridor_spine: Array = candidates[k]["spine"]
		var mid: Vector3i = corridor_spine[
			int(corridor_spine.size() / 2)]
		# Write the rubble block, then PROVE no room was
		# sealed; a severing block reverts whole.
		var written: Array = []
		for d in range(int(style[5])):
			var raw_x := mid.x
			var raw_y := mid.y + d
			if mid.z == 1:
				raw_x = mid.x + d
				raw_y = mid.y
			var bx := clampi(raw_x, 1, w - 2)
			var by := clampi(raw_y, 1, h - 2)
			written.append([bx, by, grid[by][bx]])
			grid[by][bx] = _RUBBLE
		if _all_rooms_reached(grid, w, h, layout):
			collapse_cells += written.size()
			edge["collapsed"] = true
			continue
		for cell: Array in written:
			grid[int(cell[1])][int(cell[0])] = int(cell[2])

	# Room shrink: one multi-door room (never entrance/heart/
	# secret) loses a 1-cell strip holding no corridor spine,
	# every door keeping a room-floor neighbor, grid-proved.
	var spine_cells: Dictionary = {}
	for edge: Dictionary in edges:
		for cell: Vector3i in edge["spine"]:
			spine_cells[str(cell.x) + "," + str(cell.y)] = true
	var shrinkables: Array = []
	for room: Dictionary in rooms:
		var tags: Array = room["tags"]
		if tags.has("entrance") or tags.has("heart") \
				or tags.has("secret"):
			continue
		var door_keys: Dictionary = {}
		for door: Vector2i in room["doors"]:
			door_keys[str(door.x) + "," + str(door.y)] = true
		if door_keys.size() < 2:
			continue
		if int(room["w"]) <= 4 or int(room["h"]) <= 4:
			continue
		shrinkables.append(room)
	if not shrinkables.is_empty() and rng.next_float() < 0.7:
		var room: Dictionary = _pick(rng, shrinkables)
		var side_order: Array = rng.shuffled([0, 1, 2, 3])
		for side_value: Variant in side_order:
			var side := int(side_value)
			var strip: Array[Vector2i] = []
			match side:
				0:
					for x in range(int(room["x"]),
							int(room["x"]) + int(room["w"])):
						strip.append(Vector2i(x, int(room["y"])))
				1:
					for y in range(int(room["y"]),
							int(room["y"]) + int(room["h"])):
						strip.append(Vector2i(
							int(room["x"]) + int(room["w"]) - 1, y))
				2:
					for x in range(int(room["x"]),
							int(room["x"]) + int(room["w"])):
						strip.append(Vector2i(x,
							int(room["y"]) + int(room["h"]) - 1))
				3:
					for y in range(int(room["y"]),
							int(room["y"]) + int(room["h"])):
						strip.append(Vector2i(int(room["x"]), y))
			var strip_has_spine := false
			for cell: Vector2i in strip:
				if spine_cells.has(str(cell.x) + "," + str(cell.y)):
					strip_has_spine = true
			if strip_has_spine:
				continue
			var saved: Array[int] = []
			for cell: Vector2i in strip:
				saved.append(grid[cell.y][cell.x])
				grid[cell.y][cell.x] = _WALL
			var doors_ok := true
			for door: Vector2i in room["doors"]:
				var keeps_floor := false
				for offset: Vector2i in [
					Vector2i(1, 0), Vector2i(-1, 0),
					Vector2i(0, 1), Vector2i(0, -1),
				]:
					var nx := door.x + offset.x
					var ny := door.y + offset.y
					if nx >= int(room["x"]) \
							and nx < int(room["x"]) + int(room["w"]) \
							and ny >= int(room["y"]) \
							and ny < int(room["y"]) + int(room["h"]) \
							and _is_floor(grid[ny][nx]):
						keeps_floor = true
				if not keeps_floor:
					doors_ok = false
			if doors_ok:
				var orig := {
					"x": int(room["x"]), "y": int(room["y"]),
					"w": int(room["w"]), "h": int(room["h"]),
				}
				match side:
					0:
						room["y"] = int(room["y"]) + 1
						room["h"] = int(room["h"]) - 1
					1:
						room["w"] = int(room["w"]) - 1
					2:
						room["h"] = int(room["h"]) - 1
					3:
						room["x"] = int(room["x"]) + 1
						room["w"] = int(room["w"]) - 1
				if _all_rooms_reached(grid, w, h, layout):
					(room["tags"] as Array).append("shrunken")
					shrunken_rooms += 1
				if not (room["tags"] as Array).has("shrunken"):
					room["x"] = orig["x"]
					room["y"] = orig["y"]
					room["w"] = orig["w"]
					room["h"] = orig["h"]
					for i in range(strip.size()):
						grid[strip[i].y][strip[i].x] = saved[i]
			if not doors_ok:
				for i in range(strip.size()):
					grid[strip[i].y][strip[i].x] = saved[i]
			break # one shrink attempt per ruin

	# Overgrowth: fate-weighted room count; 30-60% of each
	# room's cells, still walkable.
	var og_pool: Array = []
	for room: Dictionary in rooms:
		if not (room["tags"] as Array).has("entrance"):
			og_pool.append(room)
	var og_targets: Array = rng.shuffled(og_pool).slice(
		0, int(style[4]))
	for room: Dictionary in og_targets:
		var cells: Array = []
		for y in range(int(room["y"]),
				int(room["y"]) + int(room["h"])):
			for x in range(int(room["x"]),
					int(room["x"]) + int(room["w"])):
				cells.append(Vector2i(x, y))
		cells = rng.shuffled(cells)
		var n := int(float(cells.size())
			* (0.3 + rng.next_float() * 0.3))
		for i in range(n):
			var cell: Vector2i = cells[i]
			if grid[cell.y][cell.x] == _FLOOR:
				grid[cell.y][cell.x] = _GROWN
				overgrowth_cells += 1
		(room["tags"] as Array).append("overgrown")

	return {
		"collapse_cells": collapse_cells,
		"overgrowth_cells": overgrowth_cells,
		"shrunken_rooms": shrunken_rooms,
	}


# ---------------------------------------------------------------------
# Stage: features by graph depth
# ---------------------------------------------------------------------
# Clues arrive in layers with distance from the door: mundane
# evidence shallow, the story's heart deepest. The game maps
# these to content: clue_* -> glyph stones (lore), cache ->
# precursor caches (loot), artifact_heart -> the heart prize.

static func _stage_features(
	layout: Dictionary, fate: String, tier: String
) -> Dictionary:
	var rooms: Array = layout["rooms"]
	var entrance_room: Dictionary = layout["entrance_room"]
	var heart: Dictionary = layout["heart"]
	var features: Array = []
	var max_depth := 0
	for room: Dictionary in rooms:
		max_depth = maxi(max_depth, int(room["depth"]))
	_add_feature(features, "clue_shallow", entrance_room, "shallow")
	for room: Dictionary in rooms:
		if String(room["id"]) == String(entrance_room["id"]) \
				or String(room["id"]) == String(heart["id"]):
			continue
		var depth := int(room["depth"])
		if depth <= 1:
			_add_feature(features, "clue_shallow", room, "shallow")
			continue
		var band := "mid"
		if depth >= maxi(2, max_depth - 1):
			band = "deep"
		var kind := "cache"
		if depth % 2 == 0:
			kind = "clue_deep"
		_add_feature(features, kind, room, band)
	_add_feature(features, "artifact_heart", heart, "deep")

	# The family monument (Departure D2/D5): grand ruins only,
	# in the grand hall — the largest non-entrance room, min
	# dimension >= 5. Follow fates deal the station ring,
	# Confront the scar; a fate deals exactly one family's
	# monument, never both. Interaction is the quest seam.
	var family := String(
		BioForgeStructures.FATE_FAMILY.get(fate, ""))
	if tier == "grand" and (family == "follow"
			or family == "confront"):
		var hall: Dictionary = {}
		for room: Dictionary in rooms:
			if String(room["id"]) == String(entrance_room["id"]):
				continue
			if hall.is_empty():
				hall = room
				continue
			var area := int(room["w"]) * int(room["h"])
			var hall_area := int(hall["w"]) * int(hall["h"])
			if area > hall_area or (area == hall_area
					and int(room["depth"]) > int(hall["depth"])):
				hall = room
		if not hall.is_empty() and mini(
				int(hall["w"]), int(hall["h"])) >= 5:
			var kind := "portal_ring"
			if family == "confront":
				kind = "the_scar"
			_add_feature(features, kind, hall, "deep")
	return {"features": features, "max_depth": max_depth}


static func _add_feature(
	features: Array, kind: String, room: Dictionary, band: String
) -> void:
	var center := _room_center(room)
	features.append({
		"id": "rf_" + str(features.size()), "type": kind,
		"cx": center.x, "cy": center.y,
		"room_id": String(room["id"]),
		"depth": int(room["depth"]), "band": band,
	})


# ---------------------------------------------------------------------
# Stage: validation — a shipped ruin must PROVE every room
# reachable after damage, every feature on floor, no overlap.
# ---------------------------------------------------------------------

static func _validate(
	grid: Array, w: int, h: int,
	layout: Dictionary, features: Array
) -> Dictionary:
	var rooms: Array = layout["rooms"]
	var edges: Array = layout["edges"]
	var entrance_room: Dictionary = layout["entrance_room"]
	var depth := _room_depths(
		rooms, edges, String(entrance_room["id"]))
	var rooms_reachable := true
	for room: Dictionary in rooms:
		if not depth.has(String(room["id"])):
			rooms_reachable = false
	var center := _room_center(entrance_room)
	var ent_cell := Vector2i(center.x, mini(h - 2,
		int(entrance_room["y"]) + int(entrance_room["h"]) - 1))
	var grid_reachable := _bfs_reached_rooms(
		grid, w, h, rooms, ent_cell.x, ent_cell.y
	).size() == rooms.size()
	var features_on_floor := true
	for feature: Dictionary in features:
		if not _is_floor(grid[int(feature["cy"])][int(feature["cx"])]):
			features_on_floor = false
	var no_overlap := true
	for i in range(rooms.size()):
		for j in range(i + 1, rooms.size()):
			if _rects_overlap(rooms[i], rooms[j], 0):
				no_overlap = false
	var open_cells := 0
	for y in range(h):
		for x in range(w):
			if _is_floor(grid[y][x]):
				open_cells += 1
	var open_share := float(open_cells) / float(w * h)
	var open_band_ok := open_share >= _OPEN_MIN \
		and open_share <= _OPEN_MAX
	var dead_ends := 0
	for room: Dictionary in rooms:
		if _degree_of(edges, String(room["id"])) == 1:
			dead_ends += 1
	var loops := edges.size() - rooms.size() + 1
	return {
		"rooms_reachable": rooms_reachable,
		"grid_reachable": grid_reachable,
		"features_on_floor": features_on_floor,
		"no_overlap": no_overlap,
		"open_band_ok": open_band_ok,
		"dead_ends": dead_ends, "loops": loops,
		"pass": rooms_reachable and grid_reachable
			and features_on_floor and no_overlap and open_band_ok,
	}


# ---------------------------------------------------------------------
# Feature structures (useInstances handleEnterRuin)
# ---------------------------------------------------------------------

## The interior's structures: the threshold exit at the
## entrance cell plus the generator's features turned into
## structures. A feature on the entrance cell is skipped —
## the player materializes there. Ids deterministic per
## instance + feature. ruin_feature carries the loot/lore
## seam {fate, band, tier}; interaction rides tools/quests.
static func deal_structures(ruin: Dictionary) -> Array:
	var instance_id := String(ruin["instance_id"])
	var fate := String(ruin["fate"])
	var w := int(ruin["width"])
	var h := int(ruin["height"])
	var entrance: Vector2i = ruin["entrance"]
	var entry_local := cell_to_local(entrance.x, entrance.y, w, h)
	var facing: Vector2 = ruin["entry_facing"]
	var structures: Array = [{
		"id": "ruin_exit_" + instance_id,
		"type": "ruin_exit",
		"local_position": entry_local,
		"rotation": atan2(facing.x, facing.y),
		"level": 0, "health": 999, "max_health": 999,
		"door_open": 0.0,
		"grid": Vector2i(roundi(entry_local.x / 2.0),
			roundi(entry_local.y / 2.0)),
	}]
	for feature: Dictionary in ruin["features"]:
		var cx := int(feature["cx"])
		var cy := int(feature["cy"])
		if cx == entrance.x and cy == entrance.y:
			continue
		var local := cell_to_local(cx, cy, w, h)
		var base := {
			"local_position": local,
			"rotation": float((cx * 37 + cy * 91) % 628) / 100.0,
			"level": 0, "health": 999, "max_health": 999,
			"door_open": 0.0,
			"grid": Vector2i(roundi(local.x / 2.0),
				roundi(local.y / 2.0)),
		}
		match String(feature["type"]):
			"cache":
				base["id"] = "ruincache_" + instance_id \
					+ "_" + String(feature["id"])
				base["type"] = "precursor_cache"
				base["ruin_feature"] = {
					"fate": fate, "band": String(feature["band"]),
				}
			"artifact_heart":
				base["id"] = "ruinheart_" + instance_id \
					+ "_" + String(feature["id"])
				base["type"] = "artifact_heart"
				base["ruin_feature"] = {
					"fate": fate, "band": "deep",
					"tier": String(ruin["tier"]),
				}
			"portal_ring":
				base["id"] = "ruinportal_" + instance_id \
					+ "_" + String(feature["id"])
				base["type"] = "portal_ring"
				base["ruin_feature"] = {
					"fate": fate, "band": "deep",
				}
			"the_scar":
				base["id"] = "ruinscar_" + instance_id \
					+ "_" + String(feature["id"])
				base["type"] = "the_scar"
				base["ruin_feature"] = {
					"fate": fate, "band": "deep",
				}
			_:
				base["id"] = "ruinglyph_" + instance_id \
					+ "_" + String(feature["id"])
				base["type"] = "ruin_glyph"
				var band := "shallow"
				if String(feature["type"]) == "clue_deep":
					band = "deep"
				base["ruin_feature"] = {
					"fate": fate, "band": band,
				}
		structures.append(base)
	return structures


# ---------------------------------------------------------------------
# Scenery parts (threeEngine buildRuin)
# ---------------------------------------------------------------------
# Instanced floor tiles (per-cell fate tint + overgrowth),
# one wall box per wall cell touching open floor (3.2 m —
# rooms, not caves), two rubble rocks per collapsed cell,
# overgrowth blobs on most grown cells, entrance/heart rings
# in the fate tint. NO ceiling: the roofs fell in long ago.
# Dodecahedra/icosahedra read as spheres (representative,
# slice-5 shape vocabulary); colors/shades web-exact.

static func scenery_parts(ruin: Dictionary) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var grid: Array = ruin["grid"]
	var w := int(ruin["width"])
	var h := int(ruin["height"])
	var tint := Color.html(String(
		BioForgeStructures.FATE_STYLES[String(ruin["fate"])][1]))
	var stone_floor := Color.html("6f6a63")
	var grown_floor := Color.html("556b2f")
	var wall_base := Color.html("7a756e").lerp(tint, 0.3)
	for cy in range(h):
		for cx in range(w):
			var ch: int = grid[cy][cx]
			var local := cell_to_local(cx, cy, w, h)
			var shade := 0.8 + float((cx * 31 + cy * 17) % 10) \
				/ 10.0 * 0.45
			if ch == _WALL:
				if not _touches_open(grid, w, h, cx, cy):
					continue
				var wall := BioForgeStructures.part(
					"box", Vector3(2.04, WALL_HEIGHT, 2.04),
					Vector3(local.x, WALL_HEIGHT / 2.0, local.y),
					"ffffff", Basis.IDENTITY, 1.0, "dressing")
				wall["color"] = wall_base * shade
				wall["color"].a = 1.0
				parts.append(wall)
				continue
			if ch == _RUBBLE:
				for k in range(2):
					var jx := (float((cx * 13 + cy * 7 + k * 29)
						% 10) / 10.0 - 0.5) * 0.9
					var jz := (float((cx * 7 + cy * 19 + k * 11)
						% 10) / 10.0 - 0.5) * 0.9
					var s := 0.7 + float((cx * 17 + cy * 5
						+ k * 7) % 10) / 10.0 * 0.6
					parts.append(BioForgeStructures.part(
						"sphere",
						Vector3(1.1 * s, 0.715 * s, 1.1 * s),
						Vector3(local.x + jx, 0.28, local.y + jz),
						"5d5851",
						Basis(Vector3.UP,
							float((cx * 3 + k) % 6) * 1.05),
						1.0, "dressing"))
				continue
			var base := stone_floor.lerp(tint, 0.18)
			if ch == _GROWN:
				base = grown_floor
			if ch == _ENTRANCE:
				base = base * 1.3
			if ch == _HEART:
				base = base.lerp(tint, 0.45)
			# Extents are world-axis (Basis.scaled is global):
			# a flat tile is thin in Y, not in its local Z.
			var floor_part := BioForgeStructures.part(
				"plane", Vector3(2.04, 0.02, 2.04),
				Vector3(local.x, 0.01, local.y), "ffffff",
				Basis(Vector3.RIGHT, -PI * 0.5),
				1.0, "dressing")
			floor_part["color"] = base * shade
			floor_part["color"].a = 1.0
			parts.append(floor_part)
			if ch == _GROWN and (cx * 31 + cy * 17) % 5 != 0:
				var s := 1.1 + float((cx * 11 + cy * 23) % 10) \
					/ 10.0 * 0.8
				parts.append(BioForgeStructures.part(
					"sphere", Vector3(s, s * 0.42, s),
					Vector3(local.x, 0.16, local.y), "4d7c0f",
					Basis(Vector3.UP,
						float((cx + cy) % 6) * 1.05),
					1.0, "dressing", "1a2e05", 0.5))
	var entrance: Vector2i = ruin["entrance"]
	parts.append(_ring_part(
		cell_to_local(entrance.x, entrance.y, w, h), tint, 1.25))
	var heart: Vector2i = ruin["heart"]
	parts.append(_ring_part(
		cell_to_local(heart.x, heart.y, w, h), tint, 1.45))
	return parts


static func _touches_open(
	grid: Array, w: int, h: int, cx: int, cy: int
) -> bool:
	if cx > 0 and grid[cy][cx - 1] != _WALL \
			and grid[cy][cx - 1] != _RUBBLE:
		return true
	if cx < w - 1 and grid[cy][cx + 1] != _WALL \
			and grid[cy][cx + 1] != _RUBBLE:
		return true
	if cy > 0 and grid[cy - 1][cx] != _WALL \
			and grid[cy - 1][cx] != _RUBBLE:
		return true
	if cy < h - 1 and grid[cy + 1][cx] != _WALL \
			and grid[cy + 1][cx] != _RUBBLE:
		return true
	return false


static func _ring_part(
	local: Vector2, tint: Color, radius: float
) -> Dictionary:
	# Torus flat on the floor, fate tint; MeshBasic in web,
	# emissive here so bloom carries it in the gloom
	# (intensity DRAFT, cavern ring precedent).
	var diameter := 2.0 * (radius + 0.05)
	var part := BioForgeStructures.part(
		"torus", Vector3(diameter, diameter, 0.1),
		Vector3(local.x, 0.06, local.y), "ffffff",
		Basis(Vector3.RIGHT, PI * 0.5), 1.0, "dressing",
		"ffffff", 1.2)
	part["color"] = tint
	part["emissive"] = tint
	return part
