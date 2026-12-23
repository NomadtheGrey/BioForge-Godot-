class_name BioForgeBiomePatterns
extends RefCounted
## Layered biome ground patterns (Adam, 2026-12-23).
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
## - L2 the same pattern at a second scale/rotation plus
##   macro mottle, so repetition never reads as wallpaper.
## - L3 litter flecks in a family colour (leaf/seed/spore/
##   ash/shard), scattered with source thinning: density
##   is full near a family's litter sources (the grove /
##   cluster centres implied by a low-frequency source
##   field) and thins to a sparse floor away from them,
##   so fallen things gather where they fell from instead
##   of salting the whole zone evenly. The groves slice
##   can deal canopy onto this same field later; until
##   then the field is the source map, named not hidden.
## - Border blend: tint AND pattern cross-fade to each
##   neighbour over the same 9 m the landform heights use,
##   50/50 at the line, continuous from both sides. Hybrid
##   margin zones blend their two family patterns through
##   the whole zone, so the margin finally shows in paint.
##   Variants keep the family pattern; their tint/strength
##   already arrive through zone_info.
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

## Per-family pattern rows: intensity scales how far the
## pattern multiplier strays from 1; litter is the L3
## fleck colour and its alpha is fleck strength;
## source_reach is the litter source field's scale in
## metres — how far fallen things scatter from their
## source before thinning to the sparse floor.
const PATTERN_ROWS: Dictionary = {
	"meadow": {"intensity": 0.72,
		"litter": Color(0.84, 0.77, 0.55, 0.42),
		"source_reach": 11.0},
	"wetland": {"intensity": 0.75,
		"litter": Color(0.36, 0.48, 0.34, 0.34),
		"source_reach": 9.0},
	"fungal": {"intensity": 0.72,
		"litter": Color(0.55, 0.88, 0.92, 0.50),
		"source_reach": 12.0},
	"ember": {"intensity": 0.72,
		"litter": Color(0.16, 0.13, 0.12, 0.44),
		"source_reach": 9.0},
	"saltglass": {"intensity": 0.8,
		"litter": Color(0.92, 0.96, 0.95, 0.38),
		"source_reach": 8.0},
	"frost": {"intensity": 0.8,
		"litter": Color(0.95, 0.98, 1.0, 0.40),
		"source_reach": 10.0},
	"rootwood": {"intensity": 0.8,
		"litter": Color(0.42, 0.52, 0.26, 0.58),
		"source_reach": 14.0},
	"precursor": {"intensity": 0.72,
		"litter": Color(0.72, 0.68, 0.46, 0.32),
		"source_reach": 8.0},
	"bone": {"intensity": 0.72,
		"litter": Color(0.90, 0.85, 0.72, 0.40),
		"source_reach": 10.0},
	"storm": {"intensity": 0.75,
		"litter": Color(0.62, 0.58, 0.48, 0.34),
		"source_reach": 9.0},
	"living": {"intensity": 0.8,
		"litter": Color(0.62, 0.38, 0.55, 0.36),
		"source_reach": 11.0},
}

## Border cross-fade width, metres. The landform field
## blends family shaping over 9 m; paint now uses the
## same law so shape and colour agree at the line.
const BORDER_BLEND := 9.0

## Litter source thinning (DRAFT numbers): at a source,
## scatter density is full; far from any source it thins
## to this fraction of full — a sparse floor, never zero,
## because wind and feet carry some litter everywhere.
const LITTER_FLOOR := 0.12

## How sharply density falls with source distance.
## Above 1 the gather hugs the source; below 1 it
## spreads a long thin tail.
const LITTER_THINNING_POWER := 1.5


## The thinning curve, mirrored in the shader's
## source_thinning(): proximity 1 at a source, 0 far
## away; returns the density multiplier for scatter.
static func litter_thinning(proximity: float) -> float:
	var clamped := clampf(proximity, 0.0, 1.0)
	return lerpf(LITTER_FLOOR, 1.0,
		pow(clamped, LITTER_THINNING_POWER))

static var _shader: Shader = null


static func pattern_index(family_id: String) -> int:
	var idx := FAMILY_ORDER.find(family_id)
	return idx if idx >= 0 else 0


## One zone's pattern descriptor from its zone_info:
## primary/secondary family indices, secondary weight
## (0.5 for hybrid margins, else 0), intensity, litter.
## Variant zones keep the family pattern — only their
## tint/strength differ, and those ride zone_info.
static func descriptor(info: Dictionary) -> Dictionary:
	var family_id := String(info.get("family", "meadow"))
	var row: Dictionary = PATTERN_ROWS.get(
		family_id, PATTERN_ROWS["meadow"])
	var secondary_id := family_id
	var secondary_weight := 0.0
	var hybrid: Dictionary = info.get("hybrid", {})
	if not hybrid.is_empty():
		secondary_id = String(hybrid.get("secondary", family_id))
		secondary_weight = 0.5
	return {
		"primary": pattern_index(family_id),
		"secondary": pattern_index(secondary_id),
		"secondary_weight": secondary_weight,
		"intensity": float(row["intensity"]),
		"litter": row["litter"],
		"source_reach": float(row.get("source_reach", 10.0)),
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


## Litter source uniform: reach in metres, sparse floor,
## thinning power, family index (the field's seed offset,
## so each family's sources gather in their own places).
static func _source_uniform(desc: Dictionary) -> Vector4:
	return Vector4(
		float(desc["source_reach"]), LITTER_FLOOR,
		LITTER_THINNING_POWER, float(desc["primary"]))


static func _litter_uniform(desc: Dictionary) -> Vector4:
	var litter: Color = Color(desc["litter"]).srgb_to_linear()
	return Vector4(litter.r, litter.g, litter.b, litter.a)


## The ground material for one zone: shared shader,
## per-zone uniforms carrying this zone and its four
## neighbours so the border blend is continuous from
## both sides. Nine loaded zones = nine cheap instances.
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
	var sides := {
		"center": coords,
		"pos_x": coords + Vector2i(1, 0),
		"neg_x": coords + Vector2i(-1, 0),
		"pos_z": coords + Vector2i(0, 1),
		"neg_z": coords + Vector2i(0, -1),
	}
	for side: String in sides:
		var side_coords: Vector2i = sides[side]
		var side_info: Dictionary = info if side == "center" \
			else BioForgeWorldGen.zone_info(
				world_seed, side_coords)
		var desc := descriptor(side_info)
		material.set_shader_parameter(
			side + "_family", _family_uniform(desc))
		material.set_shader_parameter(
			side + "_tint", _tint_uniform(desc))
		material.set_shader_parameter(
			side + "_litter", _litter_uniform(desc))
		material.set_shader_parameter(
			side + "_source", _source_uniform(desc))
	return material


static func shader_code() -> String:
	return SHADER_CODE


const SHADER_CODE := """
shader_type spatial;
render_mode cull_back;

uniform vec2 zone_center = vec2(0.0);
uniform vec4 center_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 pos_x_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 neg_x_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 pos_z_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 neg_z_family = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 center_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 pos_x_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 neg_x_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 pos_z_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 neg_z_tint = vec4(0.2, 0.4, 0.2, 0.25);
uniform vec4 center_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_x_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_x_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 pos_z_litter = vec4(0.8, 0.75, 0.5, 0.5);
uniform vec4 neg_z_litter = vec4(0.8, 0.75, 0.5, 0.5);
// Litter source thinning per side: (reach m, sparse
// floor, thinning power, family seed offset).
uniform vec4 center_source = vec4(10.0, 0.12, 1.5, 0.0);
uniform vec4 pos_x_source = vec4(10.0, 0.12, 1.5, 0.0);
uniform vec4 neg_x_source = vec4(10.0, 0.12, 1.5, 0.0);
uniform vec4 pos_z_source = vec4(10.0, 0.12, 1.5, 0.0);
uniform vec4 neg_z_source = vec4(10.0, 0.12, 1.5, 0.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

// Litter source field: low-frequency clusters standing
// for the groves / colonies / drifts litter falls from.
// Proximity is 1 at a source centre, 0 far away. Pure
// function of world xz, so scatter thins continuously
// across zone borders and never pops on reload. The
// groves slice can deal canopy onto this same field.
float source_proximity(vec2 p, vec4 source) {
	float field = fbm(p / max(source.x, 1.0)
		+ source.w * 23.7);
	return smoothstep(0.38, 0.62, field);
}

// Source thinning curve (mirrors litter_thinning() in
// GDScript): full density at a source, sparse floor far
// away — wind and feet carry some litter everywhere.
float source_thinning(vec2 p, vec4 source) {
	float proximity = source_proximity(p, source);
	return mix(source.y, 1.0, pow(proximity, source.z));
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

// L3 litter flecks: jittered cell shapes, density-gated.
// Returns (mask, shade). Ellipse-ish so leaves/seeds read
// as fallen things, not confetti squares.
vec2 litter_flecks(vec2 p, float scale, float density,
		float size, float seed) {
	vec2 q = p * scale + seed;
	vec2 cell = floor(q);
	float h = hash21(cell + seed);
	if (h > density) {
		return vec2(0.0, h);
	}
	vec2 centre = vec2(hash21(cell + 3.1),
		hash21(cell + 5.7)) * 0.7 + 0.15;
	vec2 d = (fract(q) - centre) * vec2(1.0, 1.7);
	float mask = smoothstep(size, size * 0.45, length(d));
	return vec2(mask, h);
}

// One family's fine grain + litter at world xz p (metres).
// Returns (multiplier, litter mask, litter shade). The
// family index selects the pattern shape; colour stays
// owned by the tint law and the litter row.
vec3 pattern_raw(int family, vec2 p, float thinning) {
	float mult = 0.85;
	vec2 litter = vec2(0.0, 0.5);
	if (family == 0) {
		// Meadow: speckle + blade flecks, seed litter.
		float fine = fbm(p * 1.4);
		float speckle = step(0.82, vnoise(p * 7.0));
		float blades = smoothstep(0.75, 1.0,
			sin((p.x + fbm(p * 0.8) * 3.0) * 9.0) * 0.5 + 0.5);
		mult = 0.74 + 0.44 * fine + 0.16 * speckle
			+ 0.10 * blades;
		litter = litter_flecks(p, 2.2, min(0.55 * thinning * 1.6, 0.95), 0.216 * mix(0.85, 1.3, thinning), 1.0);
	} else if (family == 1) {
		// Wetland: mud cracks + reed streaks.
		float crack = pow(ridge(p * 0.55), 8.0);
		float reeds = smoothstep(0.8, 1.0,
			sin((p.x + fbm(p * 0.5) * 4.0) * 7.0) * 0.5 + 0.5);
		mult = 0.70 + 0.40 * fbm(p * 1.1) - 0.30 * crack
			+ 0.08 * reeds;
		litter = litter_flecks(p, 1.8, min(0.35 * thinning * 1.6, 0.95), 0.243 * mix(0.85, 1.3, thinning), 2.0);
	} else if (family == 2) {
		// Fungal: mycelium web, spore litter.
		float web = pow(ridge(p * 0.45), 6.0);
		mult = 0.64 + 0.34 * fbm(p * 1.2) + 0.58 * web;
		litter = litter_flecks(p, 2.6, min(0.7 * thinning * 1.6, 0.95), 0.176 * mix(0.85, 1.3, thinning), 3.0);
	} else if (family == 3) {
		// Ember: basalt plates, ash litter.
		vec3 plates = voronoi(p * 0.55);
		float edge = smoothstep(0.0, 0.10, plates.x);
		mult = 0.58 + 0.42 * plates.y + 0.22 * fbm(p * 2.0);
		mult *= 0.55 + 0.45 * edge;
		litter = litter_flecks(p, 2.4, min(0.45 * thinning * 1.6, 0.95), 0.189 * mix(0.85, 1.3, thinning), 4.0);
	} else if (family == 4) {
		// Saltglass: salt polygons + glass sparkle.
		vec3 polys = voronoi(p * 0.8);
		float edge = 1.0 - smoothstep(0.0, 0.08, polys.x);
		float sparkle = step(0.93, vnoise(p * 11.0));
		mult = 0.76 + 0.30 * fbm(p * 1.6) + 0.34 * edge
			+ 0.28 * sparkle;
		litter = litter_flecks(p, 2.8, min(0.3 * thinning * 1.6, 0.95), 0.149 * mix(0.85, 1.3, thinning), 5.0);
	} else if (family == 5) {
		// Frost: ice cracks + snow sparkle.
		float crack = pow(ridge(p * 0.7), 10.0);
		float sparkle = step(0.90, vnoise(p * 12.0));
		mult = 0.78 + 0.30 * fbm(p * 1.3) - 0.24 * crack
			+ 0.30 * sparkle;
		litter = litter_flecks(p, 2.0, min(0.5 * thinning * 1.6, 0.95), 0.203 * mix(0.85, 1.3, thinning), 6.0);
	} else if (family == 6) {
		// Rootwood: warped root grain, alien-leaf litter.
		float warp = fbm(p * 0.35) * 5.0;
		float grain = sin((p.x + warp) * 2.2) * 0.5 + 0.5;
		mult = 0.66 + 0.38 * fbm(p * 1.0) + 0.20 * grain;
		litter = litter_flecks(p, 1.35, min(0.85 * thinning * 1.6, 0.95), 0.405 * mix(0.85, 1.3, thinning), 7.0);
	} else if (family == 7) {
		// Precursor: worn terrace tile grid.
		vec2 g = abs(fract(p * 0.5) - 0.5);
		float line = smoothstep(0.44, 0.5, max(g.x, g.y));
		mult = 0.74 + 0.36 * fbm(p * 1.5) - 0.28 * line;
		litter = litter_flecks(p, 2.6, min(0.25 * thinning * 1.6, 0.95), 0.162 * mix(0.85, 1.3, thinning), 8.0);
	} else if (family == 8) {
		// Bone: parchment cracks + fossil arcs.
		float crack = pow(ridge(p * 0.6), 9.0);
		vec3 cells = voronoi(p * 0.4);
		float arcs = smoothstep(0.75, 1.0,
			sin(cells.z * 22.0) * 0.5 + 0.5);
		mult = 0.72 + 0.34 * fbm(p * 1.2) - 0.26 * crack
			+ 0.14 * arcs;
		litter = litter_flecks(p, 1.9, min(0.4 * thinning * 1.6, 0.95), 0.230 * mix(0.85, 1.3, thinning), 9.0);
	} else if (family == 9) {
		// Storm: dune ripple bands + grit.
		float warp = fbm(p * 0.3) * 6.0;
		float ripple = sin((p.x * 0.7 + p.y * 0.7 + warp)
			* 2.6) * 0.5 + 0.5;
		float grit = step(0.86, vnoise(p * 9.0));
		mult = 0.68 + 0.30 * fbm(p * 1.1) + 0.24 * ripple
			+ 0.10 * grit;
		litter = litter_flecks(p, 2.4, min(0.35 * thinning * 1.6, 0.95), 0.176 * mix(0.85, 1.3, thinning), 10.0);
	} else {
		// Living: membrane veins under the surface, still.
		float veins = pow(ridge(p * 0.38), 5.0);
		mult = 0.62 + 0.34 * fbm(p * 1.0) + 0.46 * veins;
		litter = litter_flecks(p, 2.0, min(0.3 * thinning * 1.6, 0.95), 0.216 * mix(0.85, 1.3, thinning), 11.0);
	}
	return vec3(clamp(mult, 0.42, 1.5), litter.x, litter.y);
}

// L1+L2+L3 for one family: fine grain, the same pattern
// at a second rotated scale, macro mottle over both.
vec3 pattern_layered(int family, vec2 p, float thinning) {
	vec3 fine = pattern_raw(family, p, thinning);
	vec2 turned = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 0.37
		+ vec2(37.0, 91.0);
	// Second scale thins by the same source field at the
	// real position, so both scales gather together.
	vec3 second = pattern_raw(family, turned, thinning);
	float macro = fbm(p * 0.045 + float(family) * 17.0);
	float mult = mix(fine.x, second.x, 0.28)
		* (0.84 + 0.32 * macro);
	float mask = max(fine.y, second.y * 0.55);
	float shade = mix(fine.z, second.z, 0.35);
	return vec3(mult, mask, shade);
}

// A zone descriptor's pattern: hybrid margins blend both
// families through the whole zone.
vec3 descriptor_pattern(vec4 fam, vec4 source, vec2 p) {
	float thinning = source_thinning(p, source);
	vec3 primary = pattern_layered(
		int(fam.x + 0.5), p, thinning);
	if (fam.z <= 0.001) {
		return primary;
	}
	vec3 secondary = pattern_layered(
		int(fam.y + 0.5), p, thinning);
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

// One descriptor fully dressed: paint, pattern layers,
// litter flecks in the family colour.
vec3 dressed(vec4 fam, vec4 tint, vec4 litter,
		vec4 source, vec2 local, vec2 p) {
	vec3 color = paint_base(tint, local);
	vec3 pattern = descriptor_pattern(fam, source, p);
	float mult = 1.0 + (pattern.x - 1.0) * fam.w * 1.3;
	color *= mult;
	vec3 fleck = litter.rgb * (0.72 + 0.55 * pattern.z);
	color = mix(color, fleck,
		clamp(pattern.y * litter.a, 0.0, 0.85));
	return color;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 local = p - zone_center;
	vec3 color = dressed(center_family, center_tint,
		center_litter, center_source, local, p);
	// Border blend over 9 m, 50/50 at the line — the
	// same law the landform heights use. Neighbour
	// patterns are sampled in world space, so grain and
	// litter carry across while tint cross-fades.
	if (local.x > 50.0 - 9.0) {
		float w = smoothstep(50.0 - 9.0, 50.0, local.x) * 0.5;
		vec3 other = dressed(pos_x_family, pos_x_tint,
			pos_x_litter, pos_x_source, local - vec2(100.0, 0.0), p);
		color = mix(color, other, w);
	}
	if (local.x < -50.0 + 9.0) {
		float w = smoothstep(-50.0 + 9.0, -50.0, local.x) * 0.5;
		vec3 other = dressed(neg_x_family, neg_x_tint,
			neg_x_litter, neg_x_source, local + vec2(100.0, 0.0), p);
		color = mix(color, other, w);
	}
	if (local.y > 50.0 - 9.0) {
		float w = smoothstep(50.0 - 9.0, 50.0, local.y) * 0.5;
		vec3 other = dressed(pos_z_family, pos_z_tint,
			pos_z_litter, pos_z_source, local - vec2(0.0, 100.0), p);
		color = mix(color, other, w);
	}
	if (local.y < -50.0 + 9.0) {
		float w = smoothstep(-50.0 + 9.0, -50.0, local.y) * 0.5;
		vec3 other = dressed(neg_z_family, neg_z_tint,
			neg_z_litter, neg_z_source, local + vec2(0.0, 100.0), p);
		color = mix(color, other, w);
	}
	ALBEDO = color;
	ROUGHNESS = 0.85;
}
"""
