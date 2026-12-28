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
	tint_strength: float, pads: Array = []
) -> ArrayMesh:
	var grid := flattened_grid(world_seed, coords, pads)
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
	pads: Array = []
) -> HeightMapShape3D:
	var shape := HeightMapShape3D.new()
	shape.map_width = VERTS
	shape.map_depth = VERTS
	shape.map_data = flattened_grid(world_seed, coords, pads)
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
static func flattened_grid(
	world_seed: String, coords: Vector2i, pads: Array
) -> PackedFloat32Array:
	var grid := height_grid(world_seed, coords).duplicate()
	if pads.is_empty():
		return grid
	var half := BioForgeWorldGen.ZONE_SIZE * 0.5
	var step := BioForgeWorldGen.ZONE_SIZE / float(SEGMENTS)
	var center := BioForgeWorldGen.zone_center(coords)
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
