class_name BioForgeBodyBuilder
extends RefCounted
## Creature body builder (conversion slice 5).
##
## The web reference builds bodies BESPOKE per species: 193
## switch cases in src/game/creatures/creatureMeshes.ts and
## creatureMeshesLate.ts hand-assemble Three.js primitives, and
## species defs carry no size/color fields. This builder is the
## conversion shape of that truth: each case's part list was
## extracted into data (world/bodies_<family>.gd, one file per
## family landing) and parts replay through MultiMesh buckets
## keyed by shape. The builder reads species data and owns no
## game state; wander and placement live in the world view.
##
## Fidelity: part shape/extents/position/basis/base color are
## the web numbers. Glow pass (2026-12-13): parts whose web
## material glows carry emissive color + intensity and ride
## emissive buckets that bloom (world_view glow shader).
## Capsules read as ellipsoids, tapered cylinders lose their
## taper, and the one TubeGeometry spiral reads as a flat
## torus — representative, not exact.
##
## Species dictionary shape:
## {altitude:float, bob_height:float, bob_rate:float,
##  flap_rate:float, parts:Array[Dictionary]}
## Part dictionary shape:
## {shape:String, extents:Vector3, pos:Vector3, basis:Basis,
##  color:Color, alpha:float, flag:String,
##  emissive:Color, emissive_intensity:float}
## Row format: shape|extents|pos|basis_cols|color|alpha|flag
## with an optional eighth field emissive_hex,intensity on
## glowing parts; seven-field rows parse as non-glowing.

# Family body tables landed so far; grows one entry per slice 5
# family landing, in hop order. (Static var, not const: class
# references are not constant expressions.)
static var _family_tables: Array = [
	BioForgeBodiesLiving,
	BioForgeBodiesStorm,
	BioForgeBodiesBone,
	BioForgeBodiesPrecursor,
	BioForgeBodiesFrost,
	BioForgeBodiesSaltglass,
	BioForgeBodiesEmber,
	BioForgeBodiesRootwood,
	BioForgeBodiesFungal,
	BioForgeBodiesWetland,
	BioForgeBodiesMeadow,
]

static var _cache: Dictionary = {}


static func has_body(species: String) -> bool:
	return _table().has(species)


static func body_for(species: String) -> Dictionary:
	return _table().get(species, {})


static func bodied_species() -> Array:
	return _table().keys()


## Bucket key for a part: shape, split by transparency so alpha
## parts ride a blending material and opaque parts never sort,
## and by glow so emissive parts ride the emissive shader
## bucket. Prefixed so part buckets never collide with the
## placeholder feature buckets (cone/box/torus) in the same
## zone record. Key shape: part_<shape>[_alpha][_glow].
static func bucket_key(part: Dictionary) -> String:
	var key := "part_" + String(part["shape"])
	if float(part["alpha"]) < 0.999:
		key += "_alpha"
	if float(part.get("emissive_intensity", 0.0)) > 0.0:
		key += "_glow"
	return key


## Instance transform for one part of one creature. Creature
## space is +Z forward, ground at y=0, matching the web mesh
## local space the parts were authored in. `life` carries the
## cheap-life basis (yaw, turn lean, breathing scale) composed
## by the view; `flap` is the wing rotation for this frame.
static func part_transform(
	part: Dictionary, origin: Vector3, life: Basis, flap: float
) -> Transform3D:
	var basis: Basis = life * part["basis"]
	var flag := String(part["flag"])
	if flag.begins_with("w") and flap != 0.0:
		var side := 1.0
		if flag == "wL":
			side = -1.0
		basis = basis * Basis(Vector3.BACK, side * flap)
	var extents: Vector3 = part["extents"]
	var scale_value := extents
	if String(part["shape"]) == "torus":
		# Godot's torus ring lies in XZ (axis Y); the web torus
		# ring lies in XY (axis Z). Rotate the unit mesh into
		# web orientation, then scale: local Y becomes the
		# tube axis, whose unit diameter is 0.28.
		basis = basis * Basis(Vector3.RIGHT, PI * 0.5)
		scale_value = Vector3(extents.x, extents.z / 0.28, extents.y)
	# Extents are authored in part-local axes, so the
	# scale must ride inside the basis: Basis.scaled
	# scales along global axes, which stretched every
	# rotated non-uniform part toward world X/Z — the
	# cave opening narrowed to a slit and its sigil
	# rings flattened to halos (2026-12-28 frames).
	return Transform3D(
		basis * Basis.from_scale(scale_value),
		origin + life * (part["pos"] as Vector3)
	)


## Axis-aligned bounds of a species body in creature space,
## for sanity checks against the web silhouette.
static func bounds_for(species: String) -> AABB:
	var body := body_for(species)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for part: Dictionary in body.get("parts", []):
		var half: Vector3 = (part["extents"] as Vector3) * 0.5
		var basis: Basis = part["basis"]
		var reach := Vector3(
			absf(basis.x.x) * half.x + absf(basis.y.x) * half.y + absf(basis.z.x) * half.z,
			absf(basis.x.y) * half.x + absf(basis.y.y) * half.y + absf(basis.z.y) * half.z,
			absf(basis.x.z) * half.x + absf(basis.y.z) * half.y + absf(basis.z.z) * half.z
		)
		var pos: Vector3 = part["pos"]
		lo = lo.min(pos - reach)
		hi = hi.max(pos + reach)
	return AABB(lo, hi - lo)


static func _table() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	for table in _family_tables:
		_parse_rows(table.ROWS)
	return _cache


static func _parse_rows(rows: Array) -> void:
	var current: Dictionary = {}
	for row: String in rows:
		var fields := row.split("|")
		# A species header has exactly two fields; parts have
		# seven, or eight when the part glows (emissive field).
		if fields.size() == 2:
			var flight := fields[1].split(",")
			current = {
				"altitude": float(flight[0]),
				"bob_height": float(flight[1]),
				"bob_rate": float(flight[2]),
				"flap_rate": float(flight[3]),
				"parts": [],
			}
			_cache[fields[0]] = current
			continue
		(current["parts"] as Array).append(parse_part_row(fields))


## One part row as a part dictionary. Shared with the flora
## builder: one part-row format for all life, fauna and flora.
static func parse_part_row(fields: PackedStringArray) -> Dictionary:
	var basis_values := fields[3].split(",")
	var basis := Basis(
		Vector3(float(basis_values[0]), float(basis_values[1]), float(basis_values[2])),
		Vector3(float(basis_values[3]), float(basis_values[4]), float(basis_values[5])),
		Vector3(float(basis_values[6]), float(basis_values[7]), float(basis_values[8]))
	)
	var color := Color.html(fields[4])
	color.a = float(fields[5])
	var emissive := Color.BLACK
	var emissive_intensity := 0.0
	if fields.size() >= 8:
		var glow_fields := fields[7].split(",")
		emissive = Color.html(glow_fields[0])
		emissive_intensity = float(glow_fields[1])
	return {
		"shape": fields[0],
		"extents": _vec3(fields[1]),
		"pos": _vec3(fields[2]),
		"basis": basis,
		"color": color,
		"alpha": float(fields[5]),
		"flag": fields[6],
		"emissive": emissive,
		"emissive_intensity": emissive_intensity,
	}


static func _vec3(text: String) -> Vector3:
	var p := text.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))
