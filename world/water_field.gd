class_name BioForgeWaterField
extends RefCounted
## Water, flat grid-look shape (parity P3, Adam, 2026-12-13).
##
## Adam's ruling: flat grid-look water with EXACT web dealing
## first; basin/channel carving and full terrain are later
## phases. So the web landform field (src/game/world/terrain.ts)
## is ported here as MATH ONLY — seeded value-noise fbm, family
## shaping, hop scaling, border blending, pond basin carves,
## river downhill walks — and never rendered. The same seed
## deals the same ponds, rivers, and liquid kinds (ember lava,
## saltglass brine, water elsewhere) in the same places as the
## web build, because every roll below is the web roll: same
## hash, same salts, same appetite tables, same rim tests.
## Depth at a point is the web depth (surface less carved
## floor) and drives swim state; the rendered surface height
## (surface_y) is a flat-grid adaptation, DRAFT: the pond's
## center depth clamped into a waist-deep band so discs read
## as standing liquid on flat ground instead of floating at
## web world heights. When carving lands, surface_y retires
## and water_y becomes the render height again.
##
## Pond dictionary: {cx, cz, radius, water_y, liquid, depth,
##   center_depth, surface_y} — world coords, web PondDef plus
##   the flat-render fields.
## River segment: {x1, z1, x2, z2, water_y, liquid, wet,
##   surface_y} — world coords, web RiverSeg plus wet test
##   (level above carved floor at midpoint, the renderer's
##   own test) and flat-render height.

const ZONE_SIZE := 100.0
const BORDER_BLEND := 9.0
const DRAMA := 2.2
const RIVER_STEP := 7.0
const RIVER_MAX_STEPS := 56
const CHANNEL_DEPTH := 0.9
const CHANNEL_REACH := 5.2
const CHANNEL_HALF_WIDTH := 2.0
const MASK32 := 0xffffffff

# Family shaping (terrain.ts FAMILY_SHAPING): amp, hummock, dunes.
# The shape bend itself lives in _shape_value, one case per
# family, exactly as the web table spells it.
const FAMILY_AMP := {
	"meadow": 1.2, "wetland": 0.55, "fungal": 1.9, "ember": 4.6,
	"saltglass": 0.3, "frost": 2.7, "rootwood": 1.7,
	"precursor": 3.2, "bone": 2.3, "storm": 3.5, "living": 1.5,
}
const POND_APPETITE := {
	"meadow": [2, 0.55], "wetland": [3, 0.8], "fungal": [2, 0.6],
	"ember": [2, 0.7], "saltglass": [1, 0.4], "frost": [1, 0.45],
	"rootwood": [1, 0.5], "precursor": [1, 0.35], "bone": [1, 0.4],
	"storm": [1, 0.4], "living": [2, 0.6],
}
const RIVER_SOURCE_CHANCE := {
	"meadow": 0.1, "wetland": 0.22, "fungal": 0.16, "ember": 0.06,
	"saltglass": 0.03, "frost": 0.1, "rootwood": 0.14,
	"precursor": 0.06, "bone": 0.06, "storm": 0.05, "living": 0.16,
}
# Liquid dress (waterField.ts waterMaterial): albedo, alpha,
# emissive, emissive intensity. Lava glows so it reads as
# dangerous before it deals a point of damage.
const LIQUID_DRESS := {
	"water": {"color": Color(0.18, 0.427, 0.643), "alpha": 0.78,
		"emissive": Color.BLACK, "emissive_energy": 0.0,
		"roughness": 0.15},
	"brine": {"color": Color(0.624, 0.831, 0.753), "alpha": 0.7,
		"emissive": Color.BLACK, "emissive_energy": 0.0,
		"roughness": 0.2},
	"lava": {"color": Color(0.839, 0.235, 0.031), "alpha": 0.97,
		"emissive": Color(1.0, 0.353, 0.0), "emissive_energy": 1.0, # web 1.35, DRAFT re-base
		"roughness": 0.5},
}

static var _pond_memo: Dictionary = {}
static var _river_memos: Dictionary = {}


## Which liquid a family's standing water holds (terrain.ts
## familyLiquid): ember pools lava, saltglass pools brine.
static func family_liquid(family: String) -> String:
	if family == "ember":
		return "lava"
	if family == "saltglass":
		return "brine"
	return "water"


## Player wade/swim speed ladder (useGameLoop.ts, bare feet):
## ankle 0.85, waist 0.65, chest 0.5. The webfoots ladder
## (0.95/0.9/0.8) rides the water module in tools/crafting.
## Wade/swim ladder (useGameLoop): bare feet
## 0.5/0.65/0.85, webfoots (water module tier >= 1)
## raises it toward a stroke: 0.8/0.9/0.95.
static func speed_factor(depth: float, webbed: bool = false) -> float:
	if depth > 1.0:
		return 0.8 if webbed else 0.5
	if depth > 0.35:
		return 0.9 if webbed else 0.65
	if depth > 0.05:
		return 0.95 if webbed else 0.85
	return 1.0


# ---- Layer 1: seeded value noise (terrain.ts, bit-exact) -------

static func _imul(a: int, b: int) -> int:
	return (a * b) & MASK32


static func _hash2(ix: int, iz: int, seed: int) -> float:
	var h := (ix * 374761393 + iz * 668265263 + seed * 974634211) & MASK32
	h = _imul(h ^ (h >> 13), 1274126177)
	return float((h ^ (h >> 16)) & MASK32) / 4294967295.0


static func _smooth(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


static func _value_noise(x: float, z: float, seed: int) -> float:
	var ix := floori(x)
	var iz := floori(z)
	var fx := _smooth(x - float(ix))
	var fz := _smooth(z - float(iz))
	var a := _hash2(ix, iz, seed)
	var b := _hash2(ix + 1, iz, seed)
	var c := _hash2(ix, iz + 1, seed)
	var d := _hash2(ix + 1, iz + 1, seed)
	return a + (b - a) * fx + (c - a) * fz + (a - b - c + d) * fx * fz


static func _fbm(x: float, z: float, seed: int) -> float:
	return (
		_value_noise(x / 55.0, z / 55.0, seed) * 0.55
		+ _value_noise(x / 21.0, z / 21.0, seed + 7) * 0.3
		+ _value_noise(x / 8.0, z / 8.0, seed + 13) * 0.15
	)


# ---- Layer 2: family shaping -----------------------------------

static func _shape_value(family: String, h: float) -> float:
	match family:
		"meadow":
			return pow(h, 1.15)
		"wetland":
			return 0.35 + h * 0.3
		"ember":
			return 1.0 - absf(2.0 * h - 1.0)
		"saltglass":
			return 0.5
		"frost":
			return pow(h, 1.6)
		"precursor":
			# Terraces with softened risers (web comment stands).
			var t := h * 4.0
			var base := floorf(t)
			var frac := clampf((t - base - 0.35) / 0.3, 0.0, 1.0)
			return (base + frac * frac * (3.0 - 2.0 * frac)) / 4.0
		"bone":
			return pow(absf(h - 0.5) * 2.0, 1.4)
		"living":
			return sin(clampf(h, 0.0, 1.0) * PI) * 0.7 + h * 0.3
	return h # fungal, rootwood, storm: the field as dealt


static func _hop_factor(hops: int) -> float:
	return (0.6 + 0.13 * float(mini(hops, 7))) * DRAMA


static func _shaped_height_at(
	seed_num: int, family: String, hops: int, wx: float, wz: float
) -> float:
	var sample_x := wx
	if family == "storm":
		sample_x = wx * 0.45 # dunes: stretch along x
	var h := _fbm(sample_x, wz, seed_num)
	if family == "rootwood":
		h = h * 0.8 + _value_noise(wx / 4.5, wz / 4.5, seed_num + 29) * 0.2
	return _shape_value(family, h) * float(FAMILY_AMP[family]) * _hop_factor(hops)


static func _zone_of(w: float) -> int:
	return floori((w + ZONE_SIZE / 2.0) / ZONE_SIZE)


## The shaped height at a world point, before ponds carve it
## (terrain.ts shapedFieldAt, border blending included).
static func shaped_field_at(world_seed: String, wx: float, wz: float) -> float:
	var seed_num := BioForgeWorldGen.hash_text(world_seed)
	var zx := _zone_of(wx)
	var zz := _zone_of(wz)
	var family := BioForgeWorldGen.family_at(world_seed, Vector2i(zx, zz))
	var hops := absi(zx) + absi(zz)
	var h := _shaped_height_at(seed_num, family, hops, wx, wz)
	var lx := wx - float(zx) * ZONE_SIZE
	var lz := wz - float(zz) * ZONE_SIZE
	if lx > ZONE_SIZE / 2.0 - BORDER_BLEND:
		h = _blend_axis(world_seed, seed_num, h, ZONE_SIZE / 2.0 - lx,
			Vector2i(zx + 1, zz), wx, wz)
	if lx < -ZONE_SIZE / 2.0 + BORDER_BLEND:
		h = _blend_axis(world_seed, seed_num, h, lx + ZONE_SIZE / 2.0,
			Vector2i(zx - 1, zz), wx, wz)
	if lz > ZONE_SIZE / 2.0 - BORDER_BLEND:
		h = _blend_axis(world_seed, seed_num, h, ZONE_SIZE / 2.0 - lz,
			Vector2i(zx, zz + 1), wx, wz)
	if lz < -ZONE_SIZE / 2.0 + BORDER_BLEND:
		h = _blend_axis(world_seed, seed_num, h, lz + ZONE_SIZE / 2.0,
			Vector2i(zx, zz - 1), wx, wz)
	return h


static func _blend_axis(
	world_seed: String, seed_num: int, h: float, dist_to_edge: float,
	neighbor: Vector2i, wx: float, wz: float
) -> float:
	if dist_to_edge >= BORDER_BLEND:
		return h
	var neighbor_family := BioForgeWorldGen.family_at(world_seed, neighbor)
	var neighbor_hops := absi(neighbor.x) + absi(neighbor.y)
	var hn := _shaped_height_at(seed_num, neighbor_family, neighbor_hops, wx, wz)
	var w := 0.5 * (1.0 - dist_to_edge / BORDER_BLEND)
	return h + (hn - h) * w


# ---- Layer 5: ponds ---------------------------------------------

static func _pond_roll(seed_num: int, zx: int, zz: int, i: int, salt: int) -> float:
	var h := (seed_num * 31 + zx * 374761393 + zz * 668265263
		+ i * 974634211 + salt * 1442695041) & MASK32
	h = _imul(h ^ (h >> 13), 1274126177)
	return float((h ^ (h >> 16)) & MASK32) / 4294967295.0


## One zone's ponds, as data (terrain.ts zonePondsAt). Pure in
## (seed, coords); memoized because the dip field and river
## walks ask constantly. The memo never changes the answer.
static func ponds_at(world_seed: String, coords: Vector2i) -> Array:
	var key := world_seed + "|" + str(coords.x) + "," + str(coords.y)
	if _pond_memo.has(key):
		return _pond_memo[key]
	var made := _compute_ponds(world_seed, coords)
	_pond_memo[key] = made
	return made


static func _compute_ponds(world_seed: String, coords: Vector2i) -> Array:
	var family := BioForgeWorldGen.family_at(world_seed, coords)
	var appetite: Array = POND_APPETITE[family]
	var liquid := family_liquid(family)
	var seed_num := BioForgeWorldGen.hash_text(world_seed)
	var out: Array = []
	for i in range(int(appetite[0])):
		if _pond_roll(seed_num, coords.x, coords.y, i, 1) > float(appetite[1]):
			continue
		var cx := float(coords.x) * ZONE_SIZE \
			+ (_pond_roll(seed_num, coords.x, coords.y, i, 2) * 76.0 - 38.0)
		var cz := float(coords.y) * ZONE_SIZE \
			+ (_pond_roll(seed_num, coords.x, coords.y, i, 3) * 76.0 - 38.0)
		# Nobody spawns underwater: spawn keeps its center dry.
		if coords == Vector2i.ZERO and Vector2(cx, cz).length() < 16.0:
			continue
		var radius := 4.5 + _pond_roll(seed_num, coords.x, coords.y, i, 4) * 5.0
		# Brine pans are shallow crusts; lava carves full depth.
		var depth := 1.3 + _pond_roll(seed_num, coords.x, coords.y, i, 5) * 0.8
		if liquid == "brine":
			depth *= 0.45
		var h_c := shaped_field_at(world_seed, cx, cz)
		var rim := INF
		for offset: Vector2 in [
			Vector2(radius, 0.0), Vector2(-radius, 0.0),
			Vector2(0.0, radius), Vector2(0.0, -radius),
		]:
			rim = minf(rim, shaped_field_at(world_seed, cx + offset.x, cz + offset.y))
		var carved_center := h_c - depth
		var surface := minf(
			carved_center + depth * 0.62, rim - depth * 0.363 - 0.15)
		if surface <= carved_center + 0.3:
			continue
		var center_depth := surface - carved_center
		out.append({
			"cx": cx, "cz": cz, "radius": radius, "water_y": surface,
			"liquid": liquid, "depth": depth,
			"center_depth": center_depth,
			# Flat-grid render height (DRAFT, see header).
			"surface_y": clampf(center_depth, 0.18, 0.95),
		})
	return out


## The pond carve at a world point: deepest dip in reach wins
## (MAX, not sum — web pondDipAt).
static func _pond_dip_at(world_seed: String, wx: float, wz: float) -> float:
	var zx := _zone_of(wx)
	var zz := _zone_of(wz)
	var dip := 0.0
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for pond: Dictionary in ponds_at(world_seed, Vector2i(zx + dx, zz + dz)):
				var reach := float(pond["radius"]) * 1.7
				var d := Vector2(wx - float(pond["cx"]), wz - float(pond["cz"])).length()
				if d >= reach:
					continue
				var t := d / reach
				dip = maxf(dip, float(pond["depth"]) * (cos(PI * t) + 1.0) / 2.0)
	return dip


## Shaped field with ponds carved, before rivers: river paths
## walk THIS surface so they find ponds and end in them.
static func _base_field_at(world_seed: String, wx: float, wz: float) -> float:
	return shaped_field_at(world_seed, wx, wz) - _pond_dip_at(world_seed, wx, wz)


# ---- Layer 6: rivers --------------------------------------------

static func _river_roll(seed_num: int, zx: int, zz: int, salt: int) -> float:
	var h := (seed_num * 77 + zx * 374761393 + zz * 668265263
		+ salt * 1442695041) & MASK32
	h = _imul(h ^ (h >> 13), 1274126177)
	return float((h ^ (h >> 16)) & MASK32) / 4294967295.0


static func _dist_to_seg(px: float, pz: float, seg: Dictionary) -> float:
	var vx := float(seg["x2"]) - float(seg["x1"])
	var vz := float(seg["z2"]) - float(seg["z1"])
	var denom := vx * vx + vz * vz
	var t := 0.0
	if denom > 0.0:
		t = clampf(((px - float(seg["x1"])) * vx
			+ (pz - float(seg["z1"])) * vz) / denom, 0.0, 1.0)
	return Vector2(px - (float(seg["x1"]) + vx * t),
		pz - (float(seg["z1"]) + vz * t)).length()


# Gradient as [gx, gz, magnitude] in float64: Vector2/3 are
# float32 and the river walk's path would drift ~1e-3 from web.
static func _gradient_at(world_seed: String, x: float, z: float) -> Array:
	var e := 3.0
	var gx := (_base_field_at(world_seed, x + e, z)
		- _base_field_at(world_seed, x - e, z)) / (2.0 * e)
	var gz := (_base_field_at(world_seed, x, z + e)
		- _base_field_at(world_seed, x, z - e)) / (2.0 * e)
	return [gx, gz, sqrt(gx * gx + gz * gz)]


static func _river_memo(world_seed: String) -> Dictionary:
	if not _river_memos.has(world_seed):
		_river_memos[world_seed] = {"paths": {}, "index": {}}
	return _river_memos[world_seed]


static func _river_from_source(world_seed: String, coords: Vector2i) -> Array:
	var memo := _river_memo(world_seed)
	var key := str(coords.x) + "," + str(coords.y)
	var paths: Dictionary = memo["paths"]
	if paths.has(key):
		return paths[key]
	var made := _walk_river(world_seed, coords)
	paths[key] = made
	var index: Dictionary = memo["index"]
	for seg: Dictionary in made:
		var min_zx := _zone_of(minf(float(seg["x1"]), float(seg["x2"])) - CHANNEL_REACH)
		var max_zx := _zone_of(maxf(float(seg["x1"]), float(seg["x2"])) + CHANNEL_REACH)
		var min_zz := _zone_of(minf(float(seg["z1"]), float(seg["z2"])) - CHANNEL_REACH)
		var max_zz := _zone_of(maxf(float(seg["z1"]), float(seg["z2"])) + CHANNEL_REACH)
		for iz in range(min_zz, max_zz + 1):
			for ix in range(min_zx, max_zx + 1):
				var index_key := str(ix) + "," + str(iz)
				if not index.has(index_key):
					index[index_key] = []
				index[index_key].append(seg)
	return made


static func _walk_river(world_seed: String, coords: Vector2i) -> Array:
	var source_family := BioForgeWorldGen.family_at(world_seed, coords)
	var chance := float(RIVER_SOURCE_CHANCE[source_family])
	# A river carries its source family's liquid the whole way.
	var liquid := family_liquid(source_family)
	var seed_num := BioForgeWorldGen.hash_text(world_seed)
	if chance == 0.0 or _river_roll(seed_num, coords.x, coords.y, 1) > chance:
		return []
	var x := float(coords.x) * ZONE_SIZE \
		+ (_river_roll(seed_num, coords.x, coords.y, 2) * 64.0 - 32.0)
	var z := float(coords.y) * ZONE_SIZE \
		+ (_river_roll(seed_num, coords.x, coords.y, 3) * 64.0 - 32.0)
	var g0 := _gradient_at(world_seed, x, z)
	if float(g0[2]) < 0.012:
		return [] # a source needs fall
	var dx := -float(g0[0]) / float(g0[2])
	var dz := -float(g0[1]) / float(g0[2])
	var phase := _river_roll(seed_num, coords.x, coords.y, 4) * PI * 2.0
	var pts: Array = [[x, z]] # float64 pairs, see _gradient_at
	var flat_streak := 0
	for s in range(RIVER_MAX_STEPS):
		var in_pond := false
		for pond: Dictionary in ponds_at(
				world_seed, Vector2i(_zone_of(x), _zone_of(z))):
			if Vector2(x - float(pond["cx"]), z - float(pond["cz"])).length() \
					< float(pond["radius"]) \
					and float(pond["water_y"]) > _base_field_at(world_seed, x, z) - 0.05:
				in_pond = true
		if in_pond and s > 2:
			break # rivers end in ponds when they find one
		var g := _gradient_at(world_seed, x, z)
		if float(g[2]) < 0.006:
			flat_streak += 1
			if flat_streak >= 8:
				break
		if float(g[2]) >= 0.006:
			flat_streak = 0
		if float(g[2]) > 0.004:
			dx = dx * 0.55 + (-float(g[0]) / float(g[2])) * 0.45
			dz = dz * 0.55 + (-float(g[1]) / float(g[2])) * 0.45
		var wob := sin(float(s) * 0.55 + phase) * 0.38
		var rx := dx * cos(wob) - dz * sin(wob)
		var rz := dx * sin(wob) + dz * cos(wob)
		var rl := sqrt(rx * rx + rz * rz)
		if rl == 0.0:
			rl = 1.0
		x += (rx / rl) * RIVER_STEP
		z += (rz / rl) * RIVER_STEP
		pts.append([x, z])
		dx = rx / rl
		dz = rz / rl
	if pts.size() - 1 < 4:
		return [] # a dribble, not a river
	var segs: Array = []
	for i in range(pts.size() - 1):
		segs.append({
			"x1": pts[i][0], "z1": pts[i][1],
			"x2": pts[i + 1][0], "z2": pts[i + 1][1],
			"water_y": 0.0, "liquid": liquid,
			"wet": false, "surface_y": 0.0,
		})
	for seg: Dictionary in segs:
		var mx := (float(seg["x1"]) + float(seg["x2"])) / 2.0
		var mz := (float(seg["z1"]) + float(seg["z2"])) / 2.0
		var floor_mid := _base_field_at(world_seed, mx, mz) - _own_dip(segs, mx, mz)
		var vx := float(seg["x2"]) - float(seg["x1"])
		var vz := float(seg["z2"]) - float(seg["z1"])
		var vl := sqrt(vx * vx + vz * vz)
		if vl == 0.0:
			vl = 1.0
		var px := -vz / vl
		var pz := vx / vl
		var wall := INF
		for t: float in [0.15, 0.5, 0.85]:
			var cxp := float(seg["x1"]) + vx * t
			var czp := float(seg["z1"]) + vz * t
			for side: float in [1.0, -1.0]:
				var ex := cxp + px * CHANNEL_HALF_WIDTH * side
				var ez := czp + pz * CHANNEL_HALF_WIDTH * side
				# An edge sample inside another segment's channel
				# is not a wall — skip it (web rule).
				var inside_other := false
				for other: Dictionary in segs:
					if other != seg and _dist_to_seg(ex, ez, other) < CHANNEL_HALF_WIDTH:
						inside_other = true
				if inside_other:
					continue
				wall = minf(wall, _base_field_at(world_seed, ex, ez) - _own_dip(segs, ex, ez))
		seg["water_y"] = minf(floor_mid + 0.5, wall - 0.03)
	return segs


static func _own_dip(segs: Array, px: float, pz: float) -> float:
	var dip := 0.0
	for seg: Dictionary in segs:
		var d := _dist_to_seg(px, pz, seg)
		if d < CHANNEL_REACH:
			dip = maxf(dip,
				CHANNEL_DEPTH * (cos(PI * (d / CHANNEL_REACH)) + 1.0) / 2.0)
	return dip


static func _ensure_river_sources(world_seed: String, coords: Vector2i) -> void:
	# A river can start up to ~4 zones away and still reach here.
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			_river_from_source(world_seed, coords + Vector2i(dx, dz))


static func _river_dip_at(world_seed: String, wx: float, wz: float) -> float:
	var coords := Vector2i(_zone_of(wx), _zone_of(wz))
	_ensure_river_sources(world_seed, coords)
	var segs: Array = _river_memo(world_seed)["index"].get(
		str(coords.x) + "," + str(coords.y), [])
	var dip := 0.0
	for seg: Dictionary in segs:
		var d := _dist_to_seg(wx, wz, seg)
		if d < CHANNEL_REACH:
			dip = maxf(dip,
				CHANNEL_DEPTH * (cos(PI * (d / CHANNEL_REACH)) + 1.0) / 2.0)
	return dip


## The river segments crossing one zone, as data (terrain.ts
## zoneRiversAt), each stamped with its wet test and flat
## render height. Dry segments are gullies: dealt, not drawn.
static func rivers_at(world_seed: String, coords: Vector2i) -> Array:
	_ensure_river_sources(world_seed, coords)
	var segs: Array = _river_memo(world_seed)["index"].get(
		str(coords.x) + "," + str(coords.y), [])
	for seg: Dictionary in segs:
		if bool(seg.get("stamped", false)):
			continue
		var mx := (float(seg["x1"]) + float(seg["x2"])) / 2.0
		var mz := (float(seg["z1"]) + float(seg["z2"])) / 2.0
		var floor_mid := landform_height_at(world_seed, mx, mz)
		seg["wet"] = float(seg["water_y"]) > floor_mid + 0.05
		seg["surface_y"] = clampf(
			float(seg["water_y"]) - floor_mid, 0.12, 0.55)
		seg["stamped"] = true
	return segs


## Wet water river segments only — the river-life gate's list
## (worldGen.ts riverSegsHere): lava/brine rivers never qualify.
static func wet_water_rivers_at(world_seed: String, coords: Vector2i) -> Array:
	var out: Array = []
	for seg: Dictionary in rivers_at(world_seed, coords):
		if String(seg["liquid"]) == "water" and bool(seg["wet"]):
			out.append(seg)
	return out


## Water ponds only — the pond-life gate's list (worldGen.ts
## pondsHere): lava lakes and brine pans deal no pond life.
static func water_ponds_at(world_seed: String, coords: Vector2i) -> Array:
	var out: Array = []
	for pond: Dictionary in ponds_at(world_seed, coords):
		if String(pond["liquid"]) == "water":
			out.append(pond)
	return out


## The carved landform height at a world point (terrain.ts
## landformHeightAt) — math only in this phase, never rendered.
static func landform_height_at(world_seed: String, wx: float, wz: float) -> float:
	return shaped_field_at(world_seed, wx, wz) - maxf(
		_pond_dip_at(world_seed, wx, wz), _river_dip_at(world_seed, wx, wz))


## Which liquid stands at a world point, how deep (web depth),
## its flat render surface, and whether it is pond water
## (batch 4: the stillsteps held step stands on ponds only,
## rivers never hold) — deepest body wins where two
## overlap (waterField.ts liquidFromLists). {} on dry land.
static func liquid_at(world_seed: String, world_pos: Vector2) -> Dictionary:
	var wx := world_pos.x
	var wz := world_pos.y
	var coords := Vector2i(_zone_of(wx), _zone_of(wz))
	var floor_y := landform_height_at(world_seed, wx, wz)
	var best: Dictionary = {}
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			for pond: Dictionary in ponds_at(world_seed, coords + Vector2i(dx, dz)):
				if Vector2(wx - float(pond["cx"]), wz - float(pond["cz"])).length() \
						>= float(pond["radius"]):
					continue
				var depth := float(pond["water_y"]) - floor_y
				if depth > 0.0 and (best.is_empty() or depth > float(best["depth"])):
					best = {"liquid": pond["liquid"], "depth": depth,
						"surface_y": pond["surface_y"], "water_y": pond["water_y"],
						"pond": true}
	for seg: Dictionary in rivers_at(world_seed, coords):
		if _dist_to_seg(wx, wz, seg) >= CHANNEL_HALF_WIDTH:
			continue
		var depth := float(seg["water_y"]) - floor_y
		if depth > 0.0 and (best.is_empty() or depth > float(best["depth"])):
			best = {"liquid": seg["liquid"], "depth": depth,
				"surface_y": seg["surface_y"], "water_y": seg["water_y"],
				"pond": false}
	return best


## The player's liquid read (Adam 2026-12-27: "if we're,
## say, hovering we're not wading"). liquid_at above is
## XZ-only — depth from the carved basin floor — which
## is right for creatures, flora, and dealing, but wrong
## for feet: standing on a deck over a pond, jumping
## over lava, or an upper story over water all read as
## wading/burning through a dry floor. Here depth is
## the liquid over the FEET: dry ({}) when feet are at
## or above the surface, depth over the deck when the
## deck sits submerged, and never deeper than the
## basin read (feet pressed a hair under the carved
## floor on a slope must not invent depth). Feet on
## the basin floor read exactly as liquid_at, so plain
## wading, drag, eye-sink, burn, and the held step are
## unchanged where no floor intervenes. Player origin
## is the feet (capsule centre +0.85, eye +1.6), so no
## offset fudge. Numbers DRAFT.
static func liquid_at_feet(
	world_seed: String, feet: Vector3
) -> Dictionary:
	var liquid := liquid_at(
		world_seed, Vector2(feet.x, feet.z))
	if liquid.is_empty():
		return liquid
	var over_feet := float(liquid["water_y"]) - feet.y
	# 1 mm of grace: feet exactly at the surface must
	# read dry even after Vector3 float32 rounding.
	if over_feet <= 0.001:
		return {}
	liquid["depth"] = minf(
		float(liquid["depth"]), over_feet)
	return liquid
