class_name BioForgeBiomePatterns
extends RefCounted
## Layered biome ground patterns (Adam, 2026-12-23),
## whole-fleck litter revision (Adam + Buffy, same day).
##
## Adam's read after the terrain-paint landing: biome
## separations are abrupt, single colours are the problem,
## one tiled pattern reads repetitious, and a third litter
## layer belongs on the floor (alien leaves where trees
## stand, seeds/spores/ash elsewhere). This office is the
## shader that answers all four without touching dealing,
## saves, or the dice: paint stays a pure function of
## (zone info, world xz), like height already is.
##
## Layer stack, per family:
## - L0 the web paint law itself (dark quadrant sectors
##   leaned toward the biome tint at family strength, path
##   tint last), quadrant cross softened over 6 m instead
##   of stepped. Vertex colours in the mesh still carry
##   the unsoftened web formula as the fallback/oracle.
## - L1 fine grain, a distinct procedural pattern per
##   family (meadow speckle, wetland mud-crack, fungal
##   mycelium web, ember basalt plates, saltglass
##   polygons, frost ice cracks, rootwood root grain,
##   precursor worn tile grid, bone parchment cracks,
##   storm dune ripples, living membrane veins).
## - L2 the same grain at a second scale/rotation plus
##   macro mottle, so repetition never reads as wallpaper.
## - L3 litter, its OWN layer above the grain blend.
##   Adam: "Litter and flecks don't have to fade, they
##   just need to be less -> none for border distance
##   (some kind of 1/r^2 or 1/r^3 thing likely)." Buffy
##   counted the previous build and found count thinning
##   PLUS flecks dimming PLUS the largest flecks going
##   first, an empty litter band at the four-corner, and
##   ember ash with no contrast of its own. So now:
##   * A fleck lands WHOLE or not at all. Alpha and size
##     never scale with density, source distance, or
##     border distance; only the COUNT thins, by a hash
##     threshold against density. Size rank is hashed
##     independently and large flecks survive slightly
##     longer, so the last flecks near a border are
##     large and few — Buffy's whole-fleck check.
##   * Litter is sampled from all nine zones around the
##     point (diagonals included), each contribution
##     keyed to distance OUTSIDE that zone's rect, so
##     litter crosses borders and corners instead of
##     dissolving with the tint. No empty band: at a
##     line both families are present at full fleck
##     strength, thinning by count away from home.
##   * Density follows TRANSPORT — how the stuff got
##     there (Adam's dropping/drifting question, audit
##     2026-12-23): dropping gathers under implied
##     source nodes and falls off softened-power-law;
##     drifting rides one seeded prevailing wind far
##     downwind, near-nothing upwind; weathering stops
##     at its material with a short kicked tail that
##     lengthens downhill (hills are sources too —
##     shards slide into grass); washing crosses only
##     downhill and pools in low macro ground; creeping
##     advances as a fingered front, and fungus wins
##     some borders and loses others, seeded per border
##     pair. Carried (animal-borne) stays parked with
##     shed-sign, behind parity.
## - Border blend for tint+grain: cross-fade to each
##   neighbour over the same 9 m the landform heights
##   use, bilinear at corners (diagonal sampled, so the
##   four-corner centre stops going muddy), continuous
##   from both sides. Hybrid margin zones blend their
##   two family grains through the whole zone and drop
##   both families' litter. Variants keep the family
##   pattern; tint/strength arrive through zone_info.
##
## Buffy counted the whole-fleck build and found a
## tide line of seeds: seed count doubling in the
## columns touching the border, seam back through
## density instead of absence. Cause: dropping source
## nodes were a global field, so a node sitting just
## across the border in neighbour country gathered
## home litter toward the line and density peaked AT
## the border. Fix: dropping sources live in home
## country — nodes outside the home rect do not shed.
## A border-hugging tree inside home still throws
## across; a tree that is not there does not gather.
## Large-fleck survival also strengthened (Buffy's
## far seeds were slightly small): last flecks large
## and few, more so.
##
## Grove alignment (Adam, 2026-12-23, after grove
## clustering landed on WIP): dropping litter no longer
## gathers under an implied node field. Each zone's
## dealt-grove acceptance — the same cluster field the
## flora scatter rolls against
## (BioForgeWorldGen.grove_acceptance_at) — is baked
## into a 64x64 tile, nine tiles composed into one
## atlas per ground material, and the shader samples
## it where the implied nodes used to be. Leaves now
## gather where trees/bushes actually dealt and thin
## in the clearings the dealing left clear. Creeping
## and washing litter are modulated by the same field
## (mycelium/reed-bits thick where their flora dealt);
## drifting and weathering are not — ash and shards
## have no canopy. The implied node field remains as
## the shader's fallback when no atlas is bound
## (bench proofs), selected by grove_mix.
##
## Numbers are DRAFT until Adam's eye on his laptop.
## Slope stretch on steep faces is the known cost of
## world-xz sampling; triplanar is a later knob if his
## eye objects. No motion at rest: patterns are still.

## Family order is the shader's pattern index. It matches
## BioForgeBiomeData.FAMILIES order; the test pins that.
const FAMILY_ORDER: Array[String] = [
	"meadow", "wetland", "fungal", "ember", "saltglass",
	"frost", "rootwood", "precursor", "bone", "storm",
	"living",
]

## Litter transport categories (audit 2026-12-23). The
## shader branches on these ids; rows carry the name.
const TRANSPORT_IDS: Dictionary = {
	"dropping": 0,
	"drifting": 1,
	"weathering": 2,
	"washing": 3,
	"creeping": 4,
}

## Per-family pattern rows (data rows, Law 7):
## intensity scales how far the grain multiplier strays
## from 1; litter is the L3 fleck colour and its alpha
## is the CONSTANT fleck strength; density/scale/size
## are the fleck population (cells per metre, fleck
## radius in cells); source_reach is the implied source
## field's scale in metres; tail_reach/power shape the
## count falloff outside the home zone; floor is the
## sparse density floor inside home country (drift
## high, dropping low, creeping zero ahead of front).
const PATTERN_ROWS: Dictionary = {
	"meadow": {"intensity": 0.72,
		"litter": Color(0.84, 0.77, 0.55, 0.46),
		"transport": "dropping", "density": 0.48,
		"scale": 2.2, "size": 0.30, "source_reach": 11.0,
		"tail_reach": 3.8, "power": 2.5, "floor": 0.12},
	"wetland": {"intensity": 0.75,
		"litter": Color(0.40, 0.52, 0.36, 0.40),
		"transport": "washing", "density": 0.40,
		"scale": 1.8, "size": 0.28, "source_reach": 9.0,
		"tail_reach": 9.0, "power": 2.0, "floor": 0.10},
	"fungal": {"intensity": 0.72,
		"litter": Color(0.38, 0.62, 0.66, 0.38),
		"transport": "creeping", "density": 0.58,
		"scale": 2.6, "size": 0.21, "source_reach": 12.0,
		"tail_reach": 16.0, "power": 2.0, "floor": 0.0},
	"ember": {"intensity": 0.72,
		"litter": Color(0.66, 0.60, 0.54, 0.60),
		"transport": "drifting", "density": 0.46,
		"scale": 2.4, "size": 0.23, "source_reach": 9.0,
		"tail_reach": 22.0, "power": 1.35, "floor": 0.35},
	"saltglass": {"intensity": 0.8,
		"litter": Color(0.92, 0.96, 0.95, 0.42),
		"transport": "weathering", "density": 0.36,
		"scale": 2.8, "size": 0.18, "source_reach": 8.0,
		"tail_reach": 1.7, "power": 3.0, "floor": 0.55},
	"frost": {"intensity": 0.8,
		"litter": Color(0.95, 0.98, 1.0, 0.44),
		"transport": "drifting", "density": 0.52,
		"scale": 2.0, "size": 0.24, "source_reach": 10.0,
		"tail_reach": 20.0, "power": 1.35, "floor": 0.32},
	"rootwood": {"intensity": 0.8,
		"litter": Color(0.46, 0.56, 0.28, 0.62),
		"transport": "dropping", "density": 0.78,
		"scale": 1.35, "size": 0.47, "source_reach": 14.0,
		"tail_reach": 4.2, "power": 2.5, "floor": 0.10},
	"precursor": {"intensity": 0.72,
		"litter": Color(0.74, 0.70, 0.48, 0.38),
		"transport": "weathering", "density": 0.32,
		"scale": 2.6, "size": 0.19, "source_reach": 8.0,
		"tail_reach": 1.6, "power": 3.0, "floor": 0.50},
	"bone": {"intensity": 0.72,
		"litter": Color(0.90, 0.85, 0.72, 0.44),
		"transport": "weathering", "density": 0.44,
		"scale": 1.9, "size": 0.27, "source_reach": 10.0,
		"tail_reach": 1.9, "power": 3.0, "floor": 0.50},
	"storm": {"intensity": 0.75,
		"litter": Color(0.66, 0.62, 0.52, 0.42),
		"transport": "drifting", "density": 0.44,
		"scale": 2.4, "size": 0.21, "source_reach": 9.0,
		"tail_reach": 24.0, "power": 1.35, "floor": 0.34},
	"living": {"intensity": 0.8,
		"litter": Color(0.64, 0.42, 0.58, 0.42),
		"transport": "creeping", "density": 0.40,
		"scale": 2.0, "size": 0.25, "source_reach": 11.0,
		"tail_reach": 14.0, "power": 2.0, "floor": 0.0},
}

## Border cross-fade width, metres. The landform field
## blends family shaping over 9 m; paint uses the same
## law so shape and colour agree at the line.
const BORDER_BLEND := 9.0

## Zone half-extent in metres (100 m zones).
const ZONE_HALF := 50.0

## Grove-acceptance bake resolution per zone tile.
## 64 texels over 100 m = 1.5625 m/texel; the flora
## cluster field's detail octave features are ~6.6 m,
## so bilinear sampling loses nothing the eye can see.
const GROVE_TILE := 64


## How dealt-grove acceptance shapes litter density,
## mirrored in the shader's grove_litter_field().
## Acceptance saturates near 1 in fertile country
## (density > 1), so the gather contrast lives in
## the smoothstep shoulder: clearings (acceptance
## near 0) shed almost nothing, grove hearts shed
## full. DRAFT numbers for Adam's eye.
static func grove_litter_field(acceptance: float) -> float:
	return smoothstep(0.20, 0.95, clampf(acceptance, 0.0, 1.0))


# Baked grove tiles by "seed|coords". A 3x3
# neighbourhood's materials share tiles; each new
# zone bakes once (4096 acceptance samples).
static var _grove_tiles: Dictionary = {}


## One zone's dealt-grove acceptance, baked. Texel
## (i, j) holds grove_acceptance_at at that texel's
## centre in zone-local metres — the bonus/stand grove
## field most canopy dealt against (grove sweep), not a
## lookalike. Census keeps the web field; litter follows
## the majority canopy or dark ground lies.
static func grove_tile(world_seed: String,
		coords: Vector2i, info: Dictionary) -> Image:
	var key := "%s|%d,%d|bonus_flora" % [world_seed, coords.x, coords.y]
	if _grove_tiles.has(key):
		return _grove_tiles[key] as Image
	if _grove_tiles.size() >= 32:
		_grove_tiles.clear()
	var values := BioForgeWorldGen.grove_acceptance_grid(
		world_seed, coords, info, "bonus_flora", GROVE_TILE)
	var bytes := PackedByteArray()
	bytes.resize(GROVE_TILE * GROVE_TILE)
	for k in range(values.size()):
		bytes[k] = int(roundf(
			clampf(values[k], 0.0, 1.0) * 255.0))
	var tile := Image.create_from_data(GROVE_TILE,
		GROVE_TILE, false, Image.FORMAT_R8, bytes)
	_grove_tiles[key] = tile
	return tile


## The 3x3 grove atlas for one zone's ground
## material: centre tile plus all eight neighbours,
## so litter carryover samples the neighbour's real
## groves at the border. side_infos maps offset ->
## zone_info, as material_for already gathered them.
static func grove_atlas(world_seed: String,
		coords: Vector2i,
		side_infos: Dictionary) -> ImageTexture:
	var atlas := Image.create(GROVE_TILE * 3,
		GROVE_TILE * 3, false, Image.FORMAT_R8)
	for offset: Vector2i in side_infos:
		var tile := grove_tile(world_seed,
			coords + offset, side_infos[offset])
		atlas.blit_rect(tile,
			Rect2i(0, 0, GROVE_TILE, GROVE_TILE),
			Vector2i((offset.x + 1) * GROVE_TILE,
				(offset.y + 1) * GROVE_TILE))
	return ImageTexture.create_from_image(atlas)


## Whole-fleck survival score, mirrored in the shader's
## litter_flecks(): a fleck lands when score < density.
## Large flecks score lower at the same gate hash, so
## as density thins the survivors skew large — the last
## flecks are large and few, never a residue of dots.
static func fleck_survival_score(gate_hash: float,
		size_rank: float) -> float:
	return gate_hash * (1.45 - 0.9 * clampf(size_rank, 0.0, 1.0))


## Fleck radius from its size rank alone. Density and
## border distance are NOT inputs — that is the point.
static func fleck_size(base_size: float,
		size_rank: float) -> float:
	return base_size * lerpf(0.72, 1.35,
		clampf(size_rank, 0.0, 1.0))


## Count falloff outside a litter family's home zone,
## mirrored in the shader's transport_falloff() (the
## shader adds creeping-front finger noise on top).
## distance is metres outside the home rect; downwind
## and downhill are alignments in -1..1 of the outward
## direction with wind / slope; win is the seeded
## border contest for creeping families, 0..1.
static func transport_falloff(transport: String,
		distance: float, tail_reach: float, power: float,
		win: float = 0.5, downwind: float = 0.0,
		downhill: float = 0.0) -> float:
	if distance <= 0.0:
		return 1.0
	match transport:
		"drifting":
			var lambda := tail_reach
			if downwind >= 0.0:
				lambda = lerpf(4.0, tail_reach, downwind)
			else:
				lambda = lerpf(4.0, 1.2, -downwind)
			return exp(-pow(distance / maxf(lambda, 0.1), power))
		"creeping":
			var reach := lerpf(1.5, tail_reach,
				clampf(win, 0.0, 1.0))
			return 1.0 - smoothstep(reach * 0.55,
				reach * 1.15, distance)
		"washing":
			var tail := lerpf(0.7, tail_reach,
				clampf(downhill, 0.0, 1.0))
			return 1.0 / (1.0 + pow(distance / tail, power))
		"weathering":
			# Kicked tail, lengthened downhill: shards
			# slide into the grass below a saltglass slope.
			var tail := lerpf(tail_reach, 7.0,
				clampf(downhill, 0.0, 1.0))
			return 1.0 / (1.0 + pow(distance / tail, power))
		_: # dropping
			return 1.0 / (1.0 + pow(
				distance / maxf(tail_reach, 0.1), power))


## Seeded border contest for creeping litter: does the
## fungus win this crossing? Same value from both
## sides (sorted pair), pure function of seed + coords.
static func border_win(world_seed: String,
		coords: Vector2i, other: Vector2i,
		family_id: String) -> float:
	var a := coords
	var b := other
	if b.x < a.x or (b.x == a.x and b.y < a.y):
		a = other
		b = coords
	var key := "%s:creep:%s:%d,%d:%d,%d" % [
		world_seed, family_id, a.x, a.y, b.x, b.y]
	return float(BioForgeWorldGen.hash_text(key) % 1000) / 999.0


## One prevailing wind per world, seeded. No weather
## wind existed to reuse (checked 2026-12-23); drifting
## litter and any future drift should share this.
static func prevailing_wind(world_seed: String) -> Vector2:
	var angle := float(BioForgeWorldGen.hash_text(
		world_seed + ":litter-wind") % 3600) / 3600.0 * TAU
	return Vector2(cos(angle), sin(angle))


static var _shader: Shader = null


static func pattern_index(family_id: String) -> int:
	var idx := FAMILY_ORDER.find(family_id)
	return idx if idx >= 0 else 0


static func _row(family_id: String) -> Dictionary:
	return PATTERN_ROWS.get(family_id, PATTERN_ROWS["meadow"])


## One zone's pattern descriptor from its zone_info:
## primary/secondary family indices, secondary weight
## (0.5 for hybrid margins, else 0), intensity, and
## both families' litter rows. Variant zones keep the
## family pattern — only tint/strength differ.
static func descriptor(info: Dictionary) -> Dictionary:
	var family_id := String(info.get("family", "meadow"))
	var row := _row(family_id)
	var secondary_id := family_id
	var secondary_weight := 0.0
	var hybrid: Dictionary = info.get("hybrid", {})
	if not hybrid.is_empty():
		secondary_id = String(hybrid.get("secondary", family_id))
		secondary_weight = 0.5
	return {
		"family_id": family_id,
		"secondary_id": secondary_id,
		"primary": pattern_index(family_id),
		"secondary": pattern_index(secondary_id),
		"secondary_weight": secondary_weight,
		"intensity": float(row["intensity"]),
		"row": row,
		"row2": _row(secondary_id),
		"transport": String(row["transport"]),
		"tint": info.get("tint", Color.WHITE),
		"tint_strength": float(info.get("tint_strength", 0.25)),
	}


static func _family_uniform(desc: Dictionary) -> Vector4:
	return Vector4(
		float(desc["primary"]), float(desc["secondary"]),
		float(desc["secondary_weight"]),
		float(desc["intensity"]))


static func _tint_uniform(desc: Dictionary) -> Vector4:
	var tint: Color = Color(desc["tint"]).srgb_to_linear()
	return Vector4(tint.r, tint.g, tint.b,
		float(desc["tint_strength"]))


static func _litter_uniform(row: Dictionary) -> Vector4:
	var litter: Color = Color(row["litter"]).srgb_to_linear()
	return Vector4(litter.r, litter.g, litter.b, litter.a)


## Transport uniform: (source reach m, tail reach m,
## falloff power, transport category id).
static func _source_uniform(row: Dictionary) -> Vector4:
	return Vector4(
		float(row["source_reach"]), float(row["tail_reach"]),
		float(row["power"]),
		float(TRANSPORT_IDS[String(row["transport"])]))


## Fleck population uniform: (base density, cells per
## metre, fleck radius in cells, sparse floor).
static func _shape_uniform(row: Dictionary) -> Vector4:
	return Vector4(
		float(row["density"]), float(row["scale"]),
		float(row["size"]), float(row["floor"]))


## The ground material for one zone: shared shader,
## per-zone uniforms carrying this zone and all eight
## neighbours so grain blends and litter carryover are
## continuous from every side, corners included. Nine
## loaded zones = nine cheap instances.
static func material_for(
		world_seed: String, coords: Vector2i,
		info: Dictionary) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = shader_code()
	var material := ShaderMaterial.new()
	material.shader = _shader
	var center := BioForgeWorldGen.zone_center(coords)
	material.set_shader_parameter(
		"zone_center", Vector2(center.x, center.z))
	material.set_shader_parameter(
		"wind_dir", prevailing_wind(world_seed))
	var sides := {
		"center": Vector2i(0, 0),
		"pos_x": Vector2i(1, 0),
		"neg_x": Vector2i(-1, 0),
		"pos_z": Vector2i(0, 1),
		"neg_z": Vector2i(0, -1),
		"pos_x_pos_z": Vector2i(1, 1),
		"pos_x_neg_z": Vector2i(1, -1),
		"neg_x_pos_z": Vector2i(-1, 1),
		"neg_x_neg_z": Vector2i(-1, -1),
	}
	var side_infos: Dictionary = {}
	for side: String in sides:
		var offset: Vector2i = sides[side]
		var side_coords := coords + offset
		var side_info: Dictionary = info if side == "center" \
			else BioForgeWorldGen.zone_info(
				world_seed, side_coords)
		side_infos[offset] = side_info
		var desc := descriptor(side_info)
		material.set_shader_parameter(
			side + "_family", _family_uniform(desc))
		material.set_shader_parameter(
			side + "_tint", _tint_uniform(desc))
		material.set_shader_parameter(
			side + "_litter", _litter_uniform(desc["row"]))
		material.set_shader_parameter(
			side + "_source", _source_uniform(desc["row"]))
		material.set_shader_parameter(
			side + "_shape", _shape_uniform(desc["row"]))
		material.set_shader_parameter(
			side + "_litter2", _litter_uniform(desc["row2"]))
		material.set_shader_parameter(
			side + "_source2", _source_uniform(desc["row2"]))
		material.set_shader_parameter(
			side + "_shape2", _shape_uniform(desc["row2"]))
		# Rect uniform: neighbour centre offset in metres
		# plus the creeping border contest for this side.
		material.set_shader_parameter(side + "_rect", Vector4(
			float(offset.x) * ZONE_HALF * 2.0,
			float(offset.y) * ZONE_HALF * 2.0,
			border_win(world_seed, coords, side_coords,
				String(desc["family_id"])), 0.0))
	# Dealt-grove atlas over the same 3x3: litter
	# gathers where flora actually dealt. Origin is
	# the atlas's world-xz min corner, span its width.
	material.set_shader_parameter("grove_map",
		grove_atlas(world_seed, coords, side_infos))
	material.set_shader_parameter("grove_origin",
		Vector2(center.x, center.z)
			- Vector2.ONE * ZONE_HALF * 3.0)
	material.set_shader_parameter("grove_span",
		ZONE_HALF * 6.0)
	material.set_shader_parameter("grove_mix", 1.0)
	return material


static func shader_code() -> String:
	return SHADER_CODE


const SHADER_CODE := """
shader_type spatial;
render_mode cull_back;

uniform vec2 zone_center = vec2(0.0);
uniform vec2 wind_dir = vec2(1.0, 0.0);
// Dealt-grove acceptance atlas (3x3 zones). grove_mix
// 0 = implied node field fallback (bench proofs with
// no atlas bound); material_for sets it to 1.
uniform sampler2D grove_map : filter_linear, repeat_disable;
uniform vec2 grove_origin = vec2(-150.0);
uniform float grove_span = 300.0;
uniform float grove_mix = 0.0;
// Per side (centre + 8 neighbours): family (primary,
// secondary, secondary weight, grain intensity), tint
// (rgb linear, strength), litter colour+constant alpha,
// source (source reach, tail reach, power, transport),
// shape (density, cells/m, fleck radius, floor), the
// same litter trio for the hybrid secondary, and rect
// (centre offset m, creeping border win, unused).
uniform vec4 center_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 pos_x_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 neg_x_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 pos_z_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 neg_z_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 pos_x_pos_z_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 pos_x_neg_z_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 neg_x_pos_z_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 neg_x_neg_z_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 center_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 pos_x_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 neg_x_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 pos_z_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 neg_z_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 pos_x_pos_z_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 pos_x_neg_z_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 neg_x_pos_z_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 neg_x_neg_z_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 center_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_x_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_x_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_z_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_z_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_x_pos_z_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_x_neg_z_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_x_pos_z_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_x_neg_z_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 center_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 pos_x_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 neg_x_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 pos_z_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 neg_z_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 pos_x_pos_z_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 pos_x_neg_z_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 neg_x_pos_z_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 neg_x_neg_z_source = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 center_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 pos_x_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 neg_x_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 pos_z_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 neg_z_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 pos_x_pos_z_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 pos_x_neg_z_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 neg_x_pos_z_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 neg_x_neg_z_shape = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 center_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_x_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_x_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_z_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_z_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_x_pos_z_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_x_neg_z_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_x_pos_z_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_x_neg_z_litter2 = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 center_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 pos_x_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 neg_x_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 pos_z_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 neg_z_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 pos_x_pos_z_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 pos_x_neg_z_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 neg_x_pos_z_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 neg_x_neg_z_source2 = vec4(11.0, 3.8, 2.5, 0.0);
uniform vec4 center_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 pos_x_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 neg_x_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 pos_z_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 neg_z_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 pos_x_pos_z_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 pos_x_neg_z_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 neg_x_pos_z_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 neg_x_neg_z_shape2 = vec4(0.55, 2.2, 0.30, 0.12);
uniform vec4 center_rect = vec4(0.0, 0.0, 0.5, 0.0);
uniform vec4 pos_x_rect = vec4(100.0, 0.0, 0.5, 0.0);
uniform vec4 neg_x_rect = vec4(-100.0, 0.0, 0.5, 0.0);
uniform vec4 pos_z_rect = vec4(0.0, 100.0, 0.5, 0.0);
uniform vec4 neg_z_rect = vec4(0.0, -100.0, 0.5, 0.0);
uniform vec4 pos_x_pos_z_rect = vec4(100.0, 100.0, 0.5, 0.0);
uniform vec4 pos_x_neg_z_rect = vec4(100.0, -100.0, 0.5, 0.0);
uniform vec4 neg_x_pos_z_rect = vec4(-100.0, 100.0, 0.5, 0.0);
uniform vec4 neg_x_neg_z_rect = vec4(-100.0, -100.0, 0.5, 0.0);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX
		* vec4(NORMAL, 0.0)).xyz);
}

float hash21(vec2 p) {
	p = mod(p, 1024.0);
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		total += amp * vnoise(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 11.7;
		amp *= 0.55;
	}
	return total;
}

float ridge(vec2 p) {
	return 1.0 - abs(2.0 * fbm(p) - 1.0);
}

// Voronoi edge distance + cell id hash, for basalt plates
// and salt polygons. Returns (edge, id, centre distance).
vec3 voronoi(vec2 p) {
	vec2 cell = floor(p);
	float f1 = 8.0;
	float f2 = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = cell + vec2(float(i), float(j));
			vec2 o = vec2(hash21(g), hash21(g + 19.19));
			float d = length(g + o - p);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				id = hash21(g + 7.7);
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec3(f2 - f1, id, f1);
}

// One family's fine grain multiplier at world xz p.
// Grain only — litter is its own layer below and never
// rides this blend (that was the ghost fade).
float pattern_raw(int family, vec2 p) {
	float mult = 0.85;
	if (family == 0) {
		// Meadow: speckle + blade flecks.
		float fine = fbm(p * 1.4);
		float speckle = step(0.82, vnoise(p * 7.0));
		float blades = smoothstep(0.75, 1.0,
			sin((p.x + fbm(p * 0.8) * 3.0) * 9.0) * 0.5 + 0.5);
		mult = 0.74 + 0.44 * fine + 0.16 * speckle
			+ 0.10 * blades;
	} else if (family == 1) {
		// Wetland: mud cracks + reed streaks.
		float crack = pow(ridge(p * 0.55), 8.0);
		float reeds = smoothstep(0.8, 1.0,
			sin((p.x + fbm(p * 0.5) * 4.0) * 7.0) * 0.5 + 0.5);
		mult = 0.70 + 0.40 * fbm(p * 1.1) - 0.30 * crack
			+ 0.08 * reeds;
	} else if (family == 2) {
		// Fungal: mycelium web.
		float web = pow(ridge(p * 0.45), 6.0);
		mult = 0.64 + 0.34 * fbm(p * 1.2) + 0.58 * web;
	} else if (family == 3) {
		// Ember: basalt plates.
		vec3 plates = voronoi(p * 0.55);
		float edge = smoothstep(0.0, 0.10, plates.x);
		mult = 0.58 + 0.42 * plates.y + 0.22 * fbm(p * 2.0);
		mult *= 0.55 + 0.45 * edge;
	} else if (family == 4) {
		// Saltglass: salt polygons + glass sparkle.
		vec3 polys = voronoi(p * 0.8);
		float edge = 1.0 - smoothstep(0.0, 0.08, polys.x);
		float sparkle = step(0.93, vnoise(p * 11.0));
		mult = 0.76 + 0.30 * fbm(p * 1.6) + 0.34 * edge
			+ 0.28 * sparkle;
	} else if (family == 5) {
		// Frost: ice cracks + snow sparkle.
		float crack = pow(ridge(p * 0.7), 10.0);
		float sparkle = step(0.90, vnoise(p * 12.0));
		mult = 0.78 + 0.30 * fbm(p * 1.3) - 0.24 * crack
			+ 0.30 * sparkle;
	} else if (family == 6) {
		// Rootwood: warped root grain.
		float warp = fbm(p * 0.35) * 5.0;
		float grain = sin((p.x + warp) * 2.2) * 0.5 + 0.5;
		mult = 0.66 + 0.38 * fbm(p * 1.0) + 0.20 * grain;
	} else if (family == 7) {
		// Precursor: worn terrace tile grid.
		vec2 g = abs(fract(p * 0.5) - 0.5);
		float line = smoothstep(0.44, 0.5, max(g.x, g.y));
		mult = 0.74 + 0.36 * fbm(p * 1.5) - 0.28 * line;
	} else if (family == 8) {
		// Bone: parchment cracks + fossil arcs.
		float crack = pow(ridge(p * 0.6), 9.0);
		vec3 cells = voronoi(p * 0.4);
		float arcs = smoothstep(0.75, 1.0,
			sin(cells.z * 22.0) * 0.5 + 0.5);
		mult = 0.72 + 0.34 * fbm(p * 1.2) - 0.26 * crack
			+ 0.14 * arcs;
	} else if (family == 9) {
		// Storm: dune ripple bands + grit.
		float warp = fbm(p * 0.3) * 6.0;
		float ripple = sin((p.x * 0.7 + p.y * 0.7 + warp)
			* 2.6) * 0.5 + 0.5;
		float grit = step(0.86, vnoise(p * 9.0));
		mult = 0.68 + 0.30 * fbm(p * 1.1) + 0.24 * ripple
			+ 0.10 * grit;
	} else {
		// Living: membrane veins under the surface, still.
		float veins = pow(ridge(p * 0.38), 5.0);
		mult = 0.62 + 0.34 * fbm(p * 1.0) + 0.46 * veins;
	}
	return clamp(mult, 0.42, 1.5);
}

// L1+L2 for one family: fine grain, the same pattern at
// a second rotated scale, macro mottle over both.
float pattern_layered(int family, vec2 p) {
	float fine = pattern_raw(family, p);
	vec2 turned = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 0.37
		+ vec2(37.0, 91.0);
	float second = pattern_raw(family, turned);
	float macro = fbm(p * 0.045 + float(family) * 17.0);
	return mix(fine, second, 0.28) * (0.84 + 0.32 * macro);
}

// A zone descriptor's grain: hybrid margins blend both
// families through the whole zone.
float descriptor_pattern(vec4 fam, vec2 p) {
	float primary = pattern_layered(int(fam.x + 0.5), p);
	if (fam.z <= 0.001) {
		return primary;
	}
	float secondary = pattern_layered(int(fam.y + 0.5), p);
	return mix(primary, secondary, fam.z);
}

// L0 web paint law with the quadrant cross softened.
// local is metres from that zone's centre.
vec3 paint_base(vec4 tint, vec2 local) {
	vec3 nw = vec3(0.0130, 0.0060, 0.0242);
	vec3 ne = vec3(0.0044, 0.0252, 0.0252);
	vec3 sw = vec3(0.0232, 0.0103, 0.0024);
	vec3 se = vec3(0.0097, 0.0091, 0.0395);
	float tx = smoothstep(-3.0, 3.0, local.x);
	float tz = smoothstep(-3.0, 3.0, local.y);
	vec3 base = mix(mix(nw, ne, tx), mix(sw, se, tx), tz);
	vec3 color = mix(base, tint.rgb, tint.a);
	float dist = length(local);
	if (dist < 12.0) {
		color = mix(color, vec3(0.0203, 0.0356, 0.0666),
			((12.0 - dist) / 12.0) * 0.4);
	}
	return color;
}

// One descriptor's ground: paint + grain. No litter —
// litter composites above the finished ground blend.
vec3 dressed_ground(vec4 fam, vec4 tint, vec2 local, vec2 p) {
	vec3 color = paint_base(tint, local);
	float mult = 1.0 + (descriptor_pattern(fam, p) - 1.0)
		* fam.w * 1.3;
	return color * mult;
}

// Dropping source nodes: jittered shed points. This
// is the FALLBACK gather, used only when no dealt-
// grove atlas is bound (grove_mix 0, bench proofs);
// in game, dropping litter gathers on the grove
// atlas — where flora actually dealt. Density is a
// softened power law in distance from the nearest
// strong node — a gather with a shape, not an even
// scatter with holes.
float node_density(vec2 p, float reach, float power,
		float seed, vec2 rect_center) {
	float spacing = max(reach * 1.7, 8.0);
	float core = max(reach * 0.52, 2.5);
	vec2 cell = floor(p / spacing);
	float best = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = cell + vec2(float(i), float(j));
			vec2 node = (g + vec2(hash21(g + seed),
				hash21(g + seed + 19.19))) * spacing;
			// Dropping sources live in home country. A
			// node across the border gathering home
			// litter toward the line is Buffy's tide
			// line of seeds — density peaking AT the
			// border, seam through density. Skip it:
			// a tree that is not there does not gather.
			if (node.x < rect_center.x - 50.0
					|| node.x > rect_center.x + 50.0
					|| node.y < rect_center.y - 50.0
					|| node.y > rect_center.y + 50.0) {
				continue;
			}
			float strength = mix(0.30, 1.0,
				smoothstep(0.15, 0.9,
					hash21(g + seed + 7.7)));
			float d = length(p - node);
			float contrib = strength
				/ (1.0 + pow(d / core, power));
			best = max(best, contrib);
		}
	}
	return clamp(best, 0.0, 1.0);
}

// Dealt-grove acceptance at a point in home country,
// from the baked atlas. The sample point is inset
// from the rect edge by just over a texel so bilinear
// filtering never bleeds the neighbour zone's groves
// into this family's source density — that coupling
// is the tide line wearing a new coat.
float grove_acceptance(vec2 p, vec2 rect_center) {
	vec2 q = clamp(p, rect_center - 48.4,
		rect_center + 48.4);
	return texture(grove_map,
		(q - grove_origin) / grove_span).r;
}

// Acceptance -> litter gather shape. Mirrors
// grove_litter_field() in GDScript.
float grove_litter_field(float acceptance) {
	return smoothstep(0.20, 0.95,
		clamp(acceptance, 0.0, 1.0));
}

// How much litter a family sheds at a point inside its
// home country, by transport kind. Evaluated at the
// point clamped into the home rect, so a border-hugging
// source throws across and a deep source does not.
float source_density(vec2 p, int family, vec4 source,
		vec4 shape, float slope_factor,
		vec2 rect_center) {
	int transport = int(source.w + 0.5);
	float seed = float(family) * 23.7;
	float field = 0.0;
	// Where the dealt groves are, in home country.
	// Dropping gathers there outright; creeping and
	// washing thicken there; drifting/weathering
	// ignore it (ash and shards have no canopy).
	float grove = grove_litter_field(
		grove_acceptance(p, rect_center));
	if (transport == 0) {
		// Dropping: gather under the dealt groves.
		// Implied nodes only when no atlas is bound.
		field = mix(
			node_density(p, source.x, source.z, seed,
				rect_center),
			grove, grove_mix);
	} else if (transport == 1) {
		// Drifting: streaks elongated along the wind.
		vec2 perp = vec2(-wind_dir.y, wind_dir.x);
		vec2 streak = vec2(dot(p, wind_dir) * 0.018,
			dot(p, perp) * 0.075);
		field = mix(0.45, 1.0,
			smoothstep(0.30, 0.70, fbm(streak + seed)));
	} else if (transport == 2) {
		// Weathering: the material itself, everywhere.
		field = 0.78 + 0.22 * fbm(p * 0.08 + seed);
	} else if (transport == 3) {
		// Washing: pools in low macro ground, thins on
		// steep faces where water does not linger.
		float low = fbm(p * 0.035 + seed);
		field = mix(0.25, 1.0,
			1.0 - smoothstep(0.32, 0.68, low));
		field *= 1.0 - 0.45 * slope_factor;
		// Reed bits gather where the reeds dealt.
		field *= mix(1.0, mix(0.60, 1.0, grove),
			grove_mix);
	} else {
		// Creeping: a fingered front with a shared edge;
		// islands ahead of it, full behind it.
		float front = fbm(p * 0.055 + seed)
			+ 0.22 * fbm(p * 0.22 + seed + 4.4);
		field = smoothstep(0.48, 0.60, front);
		// Mycelium thick where fungal flora dealt.
		field *= mix(1.0, mix(0.55, 1.0, grove),
			grove_mix);
	}
	return mix(shape.w, 1.0, clamp(field, 0.0, 1.0));
}

// Count falloff outside the home rect, by transport.
// Mirrors transport_falloff() in GDScript; creeping
// adds finger noise so the front frays honestly.
float transport_falloff(vec2 p, int family, vec4 source,
		float dist_out, vec2 dir_out, float win,
		float downhill) {
	if (dist_out <= 0.0) {
		return 1.0;
	}
	int transport = int(source.w + 0.5);
	if (transport == 1) {
		// Drifting: far downwind, near-nothing upwind.
		float downwind = dot(dir_out, wind_dir);
		float lambda = downwind >= 0.0
			? mix(4.0, source.y, downwind)
			: mix(4.0, 1.2, -downwind);
		return exp(-pow(dist_out / max(lambda, 0.1),
			source.z));
	}
	if (transport == 4) {
		// Creeping: reach is the border contest — the
		// fungus wins some crossings, loses others.
		float reach = mix(1.5, source.y, clamp(win, 0.0, 1.0));
		float finger = (fbm(p * 0.16
			+ float(family) * 23.7) - 0.5) * reach * 0.9;
		return 1.0 - smoothstep(reach * 0.55, reach * 1.15,
			dist_out - finger);
	}
	float tail = source.y;
	if (transport == 3) {
		// Washing crosses only downhill.
		tail = mix(0.7, source.y, clamp(downhill, 0.0, 1.0));
	} else if (transport == 2) {
		// Weathering kicked tail, lengthened downhill:
		// shards slide into the grass below the slope.
		tail = mix(source.y, 7.0, clamp(downhill, 0.0, 1.0));
	}
	return 1.0 / (1.0 + pow(dist_out / max(tail, 0.1),
		source.z));
}

// Whole flecks: jittered rotated ellipse per cell,
// hash-thresholded by density. Size and alpha NEVER
// scale with density or distance; large flecks score
// lower and survive thinning longest. Returns
// (mask, shade, priority). Mask edge is antialiasing
// only — a leaf is a leaf at any border distance.
vec3 litter_flecks(vec2 p, float scale, float density,
		float base_size, float seed) {
	vec2 q = p * scale + seed;
	vec2 cell = floor(q);
	float gate = hash21(cell + seed);
	float size_rank = hash21(cell + seed + 31.31);
	float score = gate * (1.45 - 0.9 * size_rank);
	if (score >= density) {
		return vec3(0.0, 0.5, 0.0);
	}
	vec2 centre = vec2(hash21(cell + 3.1),
		hash21(cell + 5.7)) * 0.7 + 0.15;
	vec2 d = fract(q) - centre;
	float angle = hash21(cell + 9.3) * 6.28318;
	float ca = cos(angle);
	float sa = sin(angle);
	d = mat2(vec2(ca, sa), vec2(-sa, ca)) * d;
	d.y *= 1.7;
	float size = base_size * mix(0.72, 1.35, size_rank);
	float mask = 1.0 - smoothstep(size * 0.82, size,
		length(d));
	float shade = hash21(cell + 13.7);
	return vec3(mask, shade, hash21(cell + 17.9));
}

// One family's litter contribution at p from its home
// rect. Winner-take-all compositing: overlapping flecks
// read as one leaf on top of another, never a dissolve.
void litter_contribution(vec2 p, vec2 rect_center,
		int family, vec4 litter, vec4 source, vec4 shape,
		float weight, float win, float slope_factor,
		vec2 downhill_dir, inout vec3 best_color,
		inout float best_alpha, inout float best_score) {
	vec2 clamped = clamp(p, rect_center - 50.0,
		rect_center + 50.0);
	vec2 delta = p - clamped;
	float dist_out = length(delta);
	if (dist_out > 90.0) {
		return;
	}
	vec2 dir_out = dist_out > 0.001
		? delta / dist_out : vec2(0.0);
	float downhill = dot(dir_out, downhill_dir)
		* slope_factor;
	float density = shape.x
		* source_density(clamped, family, source, shape,
			slope_factor, rect_center)
		* transport_falloff(p, family, source, dist_out,
			dir_out, win, downhill)
		* weight;
	if (density <= 0.001) {
		return;
	}
	vec3 fleck = litter_flecks(p, shape.y, density,
		shape.z, float(family) * 13.7);
	if (fleck.x <= 0.001) {
		return;
	}
	float score = fleck.x * litter.a + fleck.z * 0.01;
	if (score > best_score) {
		best_score = score;
		best_color = litter.rgb * (0.90 + 0.20 * fleck.y);
		best_alpha = litter.a * fleck.x;
	}
}

// One zone side's litter: primary family, plus the
// hybrid secondary at shared weight when present.
void side_litter(vec2 p, vec4 rect, vec4 fam,
		vec4 litter, vec4 source, vec4 shape,
		vec4 litter2, vec4 source2, vec4 shape2,
		float slope_factor, vec2 downhill_dir,
		inout vec3 best_color, inout float best_alpha,
		inout float best_score) {
	vec2 rect_center = zone_center + rect.xy;
	float weight = fam.z > 0.001 ? 0.78 : 1.0;
	litter_contribution(p, rect_center, int(fam.x + 0.5),
		litter, source, shape, weight, rect.z,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	if (fam.z > 0.001) {
		litter_contribution(p, rect_center,
			int(fam.y + 0.5), litter2, source2, shape2,
			0.78, rect.z, slope_factor, downhill_dir,
			best_color, best_alpha, best_score);
	}
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 local = p - zone_center;
	// Ground: tint+grain bilinear over the 9 m border
	// law, diagonal sampled at corners.
	float sign_x = local.x >= 0.0 ? 1.0 : -1.0;
	float sign_z = local.y >= 0.0 ? 1.0 : -1.0;
	vec4 x_family = sign_x > 0.0 ? pos_x_family : neg_x_family;
	vec4 x_tint = sign_x > 0.0 ? pos_x_tint : neg_x_tint;
	vec4 z_family = sign_z > 0.0 ? pos_z_family : neg_z_family;
	vec4 z_tint = sign_z > 0.0 ? pos_z_tint : neg_z_tint;
	vec4 diag_family = sign_x > 0.0
		? (sign_z > 0.0 ? pos_x_pos_z_family
			: pos_x_neg_z_family)
		: (sign_z > 0.0 ? neg_x_pos_z_family
			: neg_x_neg_z_family);
	vec4 diag_tint = sign_x > 0.0
		? (sign_z > 0.0 ? pos_x_pos_z_tint
			: pos_x_neg_z_tint)
		: (sign_z > 0.0 ? neg_x_pos_z_tint
			: neg_x_neg_z_tint);
	float wx = smoothstep(41.0, 50.0, abs(local.x)) * 0.5;
	float wz = smoothstep(41.0, 50.0, abs(local.y)) * 0.5;
	vec3 color = dressed_ground(center_family, center_tint,
		local, p);
	if (wx > 0.001 || wz > 0.001) {
		vec3 color_x = dressed_ground(x_family, x_tint,
			local - vec2(sign_x * 100.0, 0.0), p);
		vec3 color_z = dressed_ground(z_family, z_tint,
			local - vec2(0.0, sign_z * 100.0), p);
		vec3 color_diag = dressed_ground(diag_family,
			diag_tint,
			local - vec2(sign_x * 100.0, sign_z * 100.0), p);
		color = mix(mix(color, color_x, wx),
			mix(color_z, color_diag, wx), wz);
	}
	// Litter: own layer, all nine home rects, whole
	// flecks thinning by count across every border.
	vec3 normal = normalize(world_normal);
	float slope_factor = clamp((1.0 - normal.y) * 4.0,
		0.0, 1.0);
	vec2 downhill_dir = length(normal.xz) > 0.001
		? normalize(normal.xz) : vec2(0.0);
	vec3 best_color = vec3(0.0);
	float best_alpha = 0.0;
	float best_score = 0.0;
	side_litter(p, center_rect, center_family,
		center_litter, center_source, center_shape,
		center_litter2, center_source2, center_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	side_litter(p, pos_x_rect, pos_x_family,
		pos_x_litter, pos_x_source, pos_x_shape,
		pos_x_litter2, pos_x_source2, pos_x_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	side_litter(p, neg_x_rect, neg_x_family,
		neg_x_litter, neg_x_source, neg_x_shape,
		neg_x_litter2, neg_x_source2, neg_x_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	side_litter(p, pos_z_rect, pos_z_family,
		pos_z_litter, pos_z_source, pos_z_shape,
		pos_z_litter2, pos_z_source2, pos_z_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	side_litter(p, neg_z_rect, neg_z_family,
		neg_z_litter, neg_z_source, neg_z_shape,
		neg_z_litter2, neg_z_source2, neg_z_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	side_litter(p, pos_x_pos_z_rect, pos_x_pos_z_family,
		pos_x_pos_z_litter, pos_x_pos_z_source,
		pos_x_pos_z_shape, pos_x_pos_z_litter2,
		pos_x_pos_z_source2, pos_x_pos_z_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	side_litter(p, pos_x_neg_z_rect, pos_x_neg_z_family,
		pos_x_neg_z_litter, pos_x_neg_z_source,
		pos_x_neg_z_shape, pos_x_neg_z_litter2,
		pos_x_neg_z_source2, pos_x_neg_z_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	side_litter(p, neg_x_pos_z_rect, neg_x_pos_z_family,
		neg_x_pos_z_litter, neg_x_pos_z_source,
		neg_x_pos_z_shape, neg_x_pos_z_litter2,
		neg_x_pos_z_source2, neg_x_pos_z_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	side_litter(p, neg_x_neg_z_rect, neg_x_neg_z_family,
		neg_x_neg_z_litter, neg_x_neg_z_source,
		neg_x_neg_z_shape, neg_x_neg_z_litter2,
		neg_x_neg_z_source2, neg_x_neg_z_shape2,
		slope_factor, downhill_dir,
		best_color, best_alpha, best_score);
	color = mix(color, best_color, clamp(best_alpha, 0.0, 0.85));
	ALBEDO = color;
	ROUGHNESS = 0.85;
}
"""
