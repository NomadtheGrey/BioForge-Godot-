class_name BioForgeTerrain
extends RefCounted
## The landform, standing up (parity fidelity, 2026-12-20).
##
## BioForgeWaterField already ports web terrain.ts whole —
## seeded fbm, family shaping, border blending, pond/river
## carving — but until now it was math only: zones rendered
## flat at y=0 and the field only decided where water stood.
## This office turns that field into ground: a displaced
## heightfield mesh + HeightMapShape3D collision per zone,
## and the one ground-height query every seating decision
## (flora, fauna, structures, water, teleports) asks.
##
## Why this does not break the standing laws:
## - Dealing is untouched. World gen deals XZ exactly as
##   before; terrain only answers "how high is the ground
##   under this dealt point", a pure function of
##   (seed, world x, world z) — border blending in the field
##   makes neighboring zones agree on the seam.
## - Water was already carved-field truth: pond/river
##   water_y is an absolute landform height, so discs and
##   ribbons now sit at water_y in the bowls the field cut,
##   instead of the flat-phase surface_y suggestion.
## - Saves store no terrain (it re-derives from the seed)
##   and no entity Y that terrain owns; a pre-terrain save's
##   player Y is lifted to the ground on load, never buried.
##
## Honest limits, named: the mesh/collision grid is 2.5 m
## (41x41 per zone) while the query is exact, so a seated
## piece can sit a few centimeters proud or sunk against
## the drawn slope between grid points. Connected builds
## share one vertical datum (Adam 2026-12-27): placed
## floors/walls derive height from their story index
## only (BioForgeStructures.seat_y), assigned once at
## placement, so a floor run does not step with the
## land; dealt
## landmarks still seat on their own ground. Instances
## (cavern/ruin) stay flat-floored:
## seating asks ground only on the surface.

## Grid cells per zone edge. 40 cells = 2.5 m spacing:
## fine enough for the field's 8 m detail octave, coarse
## enough that 9 zones of mesh+collision stay cheap.
const SEGMENTS := 40
const VERTS := SEGMENTS + 1
## Web slope budget: rise/run <= 0.5 reads buildable
## (terrain.ts header; >=90% of home country qualifies).
const BUILDABLE_SLOPE := 0.5
## Cave stamp (Adam sketch 2026-12-27; nine-point
## rebuild 2026-12-28; clay work 2026-12-29): a cave
## mouth staples to the terrain
## the way a floor pad does — derived from its record
## every build, nothing stored. The hill rises behind
## and beside a 2.5 m arched mouth, the approach cuts
## a walkable throat in front, and the sill (natural
## ground at the anchor) never moves, so entry, prompt
## and exit spawn keep their heights. Numbers DRAFT:
## crest over run 3.5/7.5 stays inside the buildable
## slope budget, so the hill is climbable country.
const CAVE_STAMP_RADIUS := 15.0
const CAVE_STAMP_CREST := 3.75
## Crest centre sits this far behind the mouth; the
## cone falls linearly from it, so outer slope is
## crest/run everywhere instead of steepening at
## the rim the way a quadratic fall does.
const CAVE_STAMP_CREST_BEHIND := 3.0
const CAVE_STAMP_CONE_RADIUS := 8.5
## Approach cut: cap the throat at sill + this slope
## out from the mouth, and never plane more than the
## cap depth off a cliff face (no quarry bench).
const CAVE_APPROACH_SLOPE := 0.22
const CAVE_APPROACH_CUT_CAP := 2.0

static var _grid_cache: Dictionary = {}


## Exact carved ground height at a world point — the one
## query. Pure in (seed, wx, wz); same answer in every
## zone, every session, forever (the field's own law).
static func height_at(world_seed: String, wx: float, wz: float) -> float:
	return BioForgeWaterField.landform_height_at(world_seed, wx, wz)


## Ground slope (rise/run magnitude) at a world point,
## central differences over 1 m — the buildable read.
static func slope_at(world_seed: String, wx: float, wz: float) -> float:
	var e := 0.5
	var gx := (height_at(world_seed, wx + e, wz)
		- height_at(world_seed, wx - e, wz)) / (2.0 * e)
	var gz := (height_at(world_seed, wx, wz + e)
		- height_at(world_seed, wx, wz - e)) / (2.0 * e)
	return Vector2(gx, gz).length()


static func is_buildable(world_seed: String, wx: float, wz: float) -> bool:
	return slope_at(world_seed, wx, wz) <= BUILDABLE_SLOPE


## Cave stamps for one zone's structures, in world
## space: {x, z, facing, sill}. Derived from the dealt
## mouth records every build — saves store nothing,
## old saves render hills where boulder piles stood.
## The view gathers neighbour mouths too (a 7.5 m
## stamp can cross the seam the 5.2 m footprint
## cannot), so both sides raise the same vertices.
static func cave_stamps_for(
	world_seed: String, coords: Vector2i, structures: Array
) -> Array:
	var stamps: Array = []
	var center := BioForgeWorldGen.zone_center(coords)
	for structure: Dictionary in structures:
		if String(structure.get("type", "")) != "cave_mouth":
			continue
		var local: Vector2 = structure["local_position"]
		var wx := center.x + local.x
		var wz := center.z + local.y
		# Seeded variation: crest height and crest
		# side-shift derive from the mouth id, so no
		# two cave hills share a silhouette.
		var mouth_id := String(structure.get("id", ""))
		var phase := float(BioForgeWorldGen.hash_text(
			"cave-stamp:" + mouth_id)) / 4294967295.0
		# Clay work (Adam 2026-12-29: "Think the hill
		# needs more clay work?"): seeded ridge tail,
		# unequal shoulders and a directional slope, so
		# the behind silhouette is a shaped rise with a
		# direction, not a smooth cone. Independent hash
		# streams so crest, ridge and shoulders do not
		# march in lockstep across caves.
		var clay_a := float(BioForgeWorldGen.hash_text(
			"cave-clay-ridge:" + mouth_id)) / 4294967295.0
		var clay_b := float(BioForgeWorldGen.hash_text(
			"cave-clay-shoulder:" + mouth_id)) / 4294967295.0
		var clay_c := float(BioForgeWorldGen.hash_text(
			"cave-clay-slope:" + mouth_id)) / 4294967295.0
		var strong_side := 0.62 + clay_b * 0.12
		var weak_side := 0.38 + clay_c * 0.1
		stamps.append({
			"x": wx, "z": wz,
			"facing": float(structure["rotation"]),
			"sill": height_at(world_seed, wx, wz),
			"id": mouth_id,
			"crest": CAVE_STAMP_CREST * (0.88 + phase * 0.26),
			"shift": (phase - 0.5) * 2.4,
			"clay": {
				"crest_behind": 2.4 + clay_a * 1.2,
				"ridge_angle": (clay_a - 0.5) * 1.3,
				"ridge_len": 1.18 + clay_b * 0.2,
				"shoulder_neg": strong_side if clay_c < 0.5
					else weak_side,
				"shoulder_pos": weak_side if clay_c < 0.5
					else strong_side,
				"slope_power": 0.88 + clay_c * 0.3,
			},
		})
	return stamps


## How high the stamp wants the ground above the sill
## at a point in the mouth's facing frame (forward =
## out of the mouth, side = across it), or -INF where
## the stamp does not raise: the throat corridor in
## front of and just behind the opening stays clear
## so the black mouth is never buried the way the old
## base mound buried it, and the approach wedge is
## cut, never raised. Behind the arch the profile
## crests; beside it shoulders fall away; the mask
## eases across the corridor edge so no cliff seam
## stands where hill meets throat.
static func cave_stamp_profile(
	forward: float, side: float,
	crest: float = CAVE_STAMP_CREST, shift: float = 0.0,
	clay: Dictionary = {}
) -> float:
	var dist := Vector2(forward, side).length()
	# Clay-shaped fall (Adam 2026-12-29): an elliptical
	# ridge running off behind the mouth at a seeded
	# angle, longer and gentler down its tail, steeper
	# across and toward the mouth — a directional
	# slope, not a cone. Bare calls (tests, old stamps)
	# keep the plain cone numbers.
	var crest_behind := float(clay.get(
		"crest_behind", CAVE_STAMP_CREST_BEHIND))
	var ridge_angle := float(clay.get("ridge_angle", 0.0))
	var ridge_len := float(clay.get("ridge_len", 1.0))
	var slope_power := float(clay.get("slope_power", 1.0))
	var rel := Vector2(forward + crest_behind, side - shift)
	var ridge_dir := Vector2(-cos(ridge_angle), sin(ridge_angle))
	var ridge_side := Vector2(-ridge_dir.y, ridge_dir.x)
	var u := rel.dot(ridge_dir)
	var v := rel.dot(ridge_side)
	var radius_u := CAVE_STAMP_CONE_RADIUS \
		* (ridge_len if u > 0.0 else 0.92)
	var radius_v := CAVE_STAMP_CONE_RADIUS * 0.94
	if clay.is_empty():
		radius_u = CAVE_STAMP_CONE_RADIUS
		radius_v = CAVE_STAMP_CONE_RADIUS
	var ellip := sqrt((u / radius_u) * (u / radius_u)
		+ (v / radius_v) * (v / radius_v))
	if ellip > 1.0:
		return -INF
	var fall := pow(1.0 - ellip, slope_power)
	# Angular weight: full behind, unequal shoulders
	# beside (clay: one shoulder carries, the other
	# eases away), nothing in the approach wedge.
	var behindness := 0.0
	if dist > 0.001:
		behindness = clampf(-forward / dist, -1.0, 1.0)
	var shoulder := float(clay.get(
		"shoulder_neg" if side < 0.0 else "shoulder_pos",
		0.55))
	var angular := lerpf(shoulder, 1.0, maxf(behindness, 0.0))
	if behindness < 0.0:
		angular = lerpf(shoulder, 0.0, -behindness)
	# Throat corridor mask: clear within the opening's
	# width from the approach back to just behind the
	# arch; deeper behind, the hill closes over.
	var corridor := smoothstep(1.3, 2.8, absf(side))
	if forward < -1.8:
		corridor = maxf(corridor,
			smoothstep(-1.8, -3.4, forward))
	if forward > 0.0:
		# Approach wedge widens as it leaves the mouth;
		# inside it the cut rules, not the raise.
		var wedge := 2.0 + forward * 0.35
		corridor *= smoothstep(wedge, wedge + 2.2, absf(side))
	if corridor <= 0.001:
		return -INF
	return crest * fall * angular * corridor


## Stamped ground height at a world point: the natural
## field with nearby cave stamps applied — max behind
## and beside (country that already rises is simply
## the hillside; country that falls away gets its
## shoulder built; the hill never towers above its
## own sill), capped approach cut in front. This is
## what dressing, glow flora, creatures and exit
## spawn ask inside stamp radius. Dealing, floor
## snap, story index and liquid reads stay on the
## NATURAL field (height_at) — no feedback loops,
## the same law floor pads already keep.
static func stamped_height_at(
	world_seed: String, wx: float, wz: float, stamps: Array
) -> float:
	var natural := height_at(world_seed, wx, wz)
	if stamps.is_empty():
		return natural
	var result := natural
	for stamp: Dictionary in stamps:
		var rel := Vector2(
			wx - float(stamp["x"]), wz - float(stamp["z"]))
		if rel.length() > CAVE_STAMP_RADIUS:
			continue
		var facing := float(stamp["facing"])
		var out := Vector2(cos(facing), sin(facing))
		var side_vec := Vector2(-out.y, out.x)
		var forward := rel.dot(out)
		var side := rel.dot(side_vec)
		var sill := float(stamp["sill"])
		var profile := cave_stamp_profile(forward, side,
			float(stamp.get("crest", CAVE_STAMP_CREST)),
			float(stamp.get("shift", 0.0)),
			stamp.get("clay", {}))
		if profile > -INF:
			result = maxf(result, sill + profile)
		# Approach cut: notch a walkable throat where
		# country rises in front of the mouth, capped
		# so a cliff is not planed into a bench.
		if forward > 0.0 and forward <= 7.5:
			var wedge := 2.0 + forward * 0.35
			if absf(side) < wedge:
				var cap := sill + CAVE_APPROACH_SLOPE * forward
				var cut := minf(result, cap)
				result = maxf(cut,
					natural - CAVE_APPROACH_CUT_CAP)
		# Sill wins, protected, never lowered (point 4):
		# in the mouth corridor the ground never drops
		# below sill height, whatever the cut or the
		# natural field does beside it.
		if forward > -1.6 and forward < 1.6 \
				and absf(side) < 1.45:
			result = maxf(result, sill)
	return result


## One zone's height grid, row-major (z rows, x across),
## local -50..50 both axes. Cached per (seed, coords):
## mesh, collision, and seating share the one sampling.
## The cache is a speed memo only — eviction never
## changes an answer, the field re-derives it.
static func height_grid(world_seed: String, coords: Vector2i) -> PackedFloat32Array:
	var key := world_seed + "|" + str(coords.x) + "," + str(coords.y)
	if _grid_cache.has(key):
		return _grid_cache[key]
	if _grid_cache.size() > 64:
		_grid_cache.clear()
	var center := BioForgeWorldGen.zone_center(coords)
	var half := BioForgeWorldGen.ZONE_SIZE * 0.5
	var step := BioForgeWorldGen.ZONE_SIZE / float(SEGMENTS)
	var grid := PackedFloat32Array()
	grid.resize(VERTS * VERTS)
	for iz in range(VERTS):
		for ix in range(VERTS):
			var lx := -half + float(ix) * step
			var lz := -half + float(iz) * step
			grid[iz * VERTS + ix] = height_at(
				world_seed, center.x + lx, center.z + lz)
	_grid_cache[key] = grid
	return grid


## Bilinear height from a zone grid at a local point —
## what the drawn mesh actually shows there. Seating uses
## the exact query; tests use this to prove mesh and
## query agree within the grid's honesty bound.
static func grid_height_at(grid: PackedFloat32Array, local: Vector2) -> float:
	var half := BioForgeWorldGen.ZONE_SIZE * 0.5
	var step := BioForgeWorldGen.ZONE_SIZE / float(SEGMENTS)
	var fx := clampf((local.x + half) / step, 0.0, float(SEGMENTS))
	var fz := clampf((local.y + half) / step, 0.0, float(SEGMENTS))
	var ix := mini(int(floor(fx)), SEGMENTS - 1)
	var iz := mini(int(floor(fz)), SEGMENTS - 1)
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var a := grid[iz * VERTS + ix]
	var b := grid[iz * VERTS + ix + 1]
	var c := grid[(iz + 1) * VERTS + ix]
	var d := grid[(iz + 1) * VERTS + ix + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)


## The displaced ground mesh for one zone: grid vertices
## at field heights, quadrant paint under the biome tint
## (web paintTerrainColors shape, carried from the flat
## phase), normals from the grid so slopes shade.
static func ground_mesh(
	world_seed: String, coords: Vector2i, tint: Color,
	tint_strength: float, pads: Array = [],
	stamps: Array = []
) -> ArrayMesh:
	var grid := flattened_grid(world_seed, coords, pads, stamps)
	var half := BioForgeWorldGen.ZONE_SIZE * 0.5
	var step := BioForgeWorldGen.ZONE_SIZE / float(SEGMENTS)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	vertices.resize(VERTS * VERTS)
	normals.resize(VERTS * VERTS)
	colors.resize(VERTS * VERTS)
	# Web quadrant bases (paintTerrainColors, verbatim):
	# four dark sectors, biome tint leaned over them at
	# the family's own strength (meadow 0.25 — home
	# ground mostly feels like itself). Terrain painting
	# proper (Adam 2026-12-23): the old 0.85 lerp toward
	# a pre-brightened invented ground colour washed the
	# sectors out to flat bright green; web never did that.
	var quadrants := {
		"nw": Color.html("1e122b"), "ne": Color.html("0e2c2c"),
		"sw": Color.html("2a1a08"), "se": Color.html("191838"),
	}
	var path_color := Color.html("273549")
	for iz in range(VERTS):
		for ix in range(VERTS):
			var lx := -half + float(ix) * step
			var lz := -half + float(iz) * step
			var idx := iz * VERTS + ix
			vertices[idx] = Vector3(lx, grid[idx], lz)
			# Normal from grid neighbors (clamped at edges):
			# the seam vertices shade from this zone's side;
			# heights agree across the seam, normals nearly.
			var xl := grid[iz * VERTS + maxi(ix - 1, 0)]
			var xr := grid[iz * VERTS + mini(ix + 1, SEGMENTS)]
			var zu := grid[maxi(iz - 1, 0) * VERTS + ix]
			var zd := grid[mini(iz + 1, SEGMENTS) * VERTS + ix]
			normals[idx] = Vector3(
				xl - xr, 2.0 * step, zu - zd).normalized()
			var base: Color = quadrants["se"]
			if lx <= 0.0 and lz <= 0.0:
				base = quadrants["nw"]
			if lx > 0.0 and lz <= 0.0:
				base = quadrants["ne"]
			if lx <= 0.0 and lz > 0.0:
				base = quadrants["sw"]
			var color := base.lerp(tint, tint_strength)
			var dist := Vector2(lx, lz).length()
			if dist < 12.0:
				color = color.lerp(
					path_color, ((12.0 - dist) / 12.0) * 0.4)
			colors[idx] = color
	var indices := PackedInt32Array()
	indices.resize(SEGMENTS * SEGMENTS * 6)
	var cursor := 0
	for iz in range(SEGMENTS):
		for ix in range(SEGMENTS):
			var a := iz * VERTS + ix
			var b := a + 1
			var c := a + VERTS
			var d := c + 1
			# Winding: Godot front faces wind clockwise
			# in screen space; for an up-facing ground
			# that is a,b,c / b,d,c in grid order
			# (screenshot-verified — the reverse culls
			# the whole landform).
			indices[cursor] = a
			indices[cursor + 1] = b
			indices[cursor + 2] = c
			indices[cursor + 3] = b
			indices[cursor + 4] = d
			indices[cursor + 5] = c
			cursor += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Collision for the same grid. HeightMapShape3D spans
## (width-1) units centered on its node, so the caller
## scales the collision node x/z by ZONE_SIZE/SEGMENTS
## and leaves y at 1 — heights stay true meters.
static func ground_shape(
	world_seed: String, coords: Vector2i,
	pads: Array = [], stamps: Array = []
) -> HeightMapShape3D:
	var shape := HeightMapShape3D.new()
	shape.map_width = VERTS
	shape.map_depth = VERTS
	shape.map_data = flattened_grid(
		world_seed, coords, pads, stamps)
	return shape


## Floor pads flatten the terrain (Adam 2026-12-27):
## each level-0 floor claims its centre vertex — the
## grid spacing IS the 2.5 m building module — and
## pulls it to the floor's snapped datum, so the
## country under a build terraces to the increment
## instead of poking through the slab or falling away
## under it. Contiguous floors share vertices' worth
## of flat pad; the ring of natural vertices around
## the build is a one-cell apron sloping back to the
## landform. Pads are {local: Vector2, y: float},
## derived from structure records every build, so
## saves store nothing new and dissolving a floor
## lets the landform stand back up. Seating queries
## stay on the NATURAL field (height_at): flattening
## is presentation + collision, never an input to
## the snap, so there is no feedback loop. The
## cached natural grid is duplicated, never mutated.
## One cap (Adam 2026-12-27, water/lava edge cases):
## a pad whose natural vertex stands UNDER a liquid
## surface but whose datum seats above it would poke
## a dirt island through the pond disc. That vertex
## caps at the surface instead — the deck is the dry
## surface, the disc laps the slab edge. Shore pads
## (natural ground already above the surface) and
## submerged pads (datum under the surface, deck and
## terrain agree below it) terrace exactly as before.
## The liquid lookup runs only for a pad pulling its
## vertex UP, so dry-country pads pay nothing.
## Order law where cave hill and player floors write
## the same vertices: stamp first (country), pads
## second (player). A floor built against the mound
## terraces through it — flatten-the-mountain, the
## cave is not exempt from the player's shovel — and
## dissolving lets the stamp stand back up. The
## reverse would poke stamped dirt through slabs.
static func flattened_grid(
	world_seed: String, coords: Vector2i, pads: Array,
	stamps: Array = []
) -> PackedFloat32Array:
	var grid := height_grid(world_seed, coords).duplicate()
	var half := BioForgeWorldGen.ZONE_SIZE * 0.5
	var step := BioForgeWorldGen.ZONE_SIZE / float(SEGMENTS)
	var center := BioForgeWorldGen.zone_center(coords)
	if not stamps.is_empty():
		for iz in range(VERTS):
			for ix in range(VERTS):
				var wx := center.x - half + float(ix) * step
				var wz := center.z - half + float(iz) * step
				# Cheap reject: only vertices near a
				# stamp pay the profile math.
				var near := false
				for stamp: Dictionary in stamps:
					if Vector2(wx - float(stamp["x"]),
							wz - float(stamp["z"])).length() \
							<= CAVE_STAMP_RADIUS:
						near = true
						break
				if near:
					grid[iz * VERTS + ix] = stamped_height_at(
						world_seed, wx, wz, stamps)
	if pads.is_empty():
		return grid
	for pad: Dictionary in pads:
		var local: Vector2 = pad["local"]
		var ix := clampi(
			roundi((local.x + half) / step), 0, SEGMENTS)
		var iz := clampi(
			roundi((local.y + half) / step), 0, SEGMENTS)
		var idx := iz * VERTS + ix
		var y := float(pad["y"])
		var natural := grid[idx]
		if y > natural:
			var liquid := BioForgeWaterField.liquid_at(
				world_seed, Vector2(
					center.x - half + float(ix) * step,
					center.z - half + float(iz) * step))
			if not liquid.is_empty() \
					and natural < float(liquid["water_y"]) \
					and y > float(liquid["water_y"]):
				y = float(liquid["water_y"])
		grid[idx] = y
	return grid


static func ground_collision_scale() -> float:
	return BioForgeWorldGen.ZONE_SIZE / float(SEGMENTS)
