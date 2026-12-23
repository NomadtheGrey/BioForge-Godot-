class_name BioForgeWorldGen
extends RefCounted
## Deterministic zone dealing for conversion slice 4: all eleven
## biome families, their variants, and hybrid margins.
##
## Web grounding (src/game/world/zones.ts, biomes.ts, worldGen.ts):
## zones are 100 m tiles centered on spawn; home is always plain
## meadow; family rolls by Manhattan hop bands; a variant sub-roll
## inside the family; a hybrid margin where a neighbor's family
## pairs and the strength roll passes (home country, 0-1 hops,
## never margins); census affinity-gated outside spawn with hybrid
## admixture through either family; bonus flora/fauna dealt from
## the species tables behind affinity/variant/hybrid/weather
## gates, never in the spawn zone. The dice are the web dice
## ported exactly (FNV-1a hashStringToSeed + mulberry32
## createSeededRandom, src/game/engine/motion.ts), with the web
## stream names, so the same seed string deals the same family,
## variant, hybrid, and name here as in the web build.
##
## Grove law (Adam, 2026-12-23): census flora/fauna port the
## web cluster-field scatter and species-by-point assignment
## exactly — points deal first into groves and clearings, then
## far specialists pick their points first. Bonus flora and
## named flora stands ride the same flora field so trees and
## bushes gather into places instead of salting the zone; pond
## flora, rings, spirals, heart points, and bonus fauna keep
## their own placement laws. Parity P3 (2026-12-13): pond/river-gated
## species deal again — BioForgeWaterField ports the web
## landform field as math only (terrain parked, grid-look), so
## the same seed deals the same ponds/rivers/liquids, and the
## web pond/river gates below read them exactly as worldGen.ts
## does (water ponds only; wet water river segments, pond
## fallback for dual-gated river species).
## This module owns facts only; the view builds meshes.
##
## Zone dictionary shape: {coords, family, family_name, variant,
##   hybrid, name, kind_label, hops, weather, tint,
##   tint_strength,
##   flora_density, fauna_density, flora, fauna}
## Entity dictionary shape: {id, species, name, local_position,
##   rotation, scale, speed, def, target, state, is_tamed, health,
##   max_health} where def is the species dealing def; bodies
##   live in the body builders' part tables. Slice 6 law fields
##   (age_days, custom_name, color_variant, wild_dmg, wild_aggro,
##   home_variant, pond_radius) ride only when present.

const ZONE_SIZE := 100.0
const ZONE_HALF_EXTENT := 50.0
const DEFAULT_WORLD_SEED := "bioforge-godot-slice-2" # DRAFT placeholder seed
const FLORA_MIN_SPACING := 1.0
const FAUNA_MIN_SPACING := 4.0
const SPAWN_CLEAR_FLORA := 2.5
const SPAWN_CLEAR_FAUNA := 3.0
const FERN_RING_MIN_RADIUS := 6.0
const FERN_RING_MAX_RADIUS := 16.0
const BONUS_LIMIT := 44.0 # web bonus scatter bound (worldGen.ts)
# Web cluster-field knobs (worldGen.ts): one grove is roughly
# the scale in metres; threshold is where acceptance starts and
# slope softens its edge. Census counts are promises, so the
# scatter gets 200 attempts per wanted point before relaxing.
const FLORA_CENSUS_COUNT := 8
const FAUNA_CENSUS_COUNT := 5
const FLORA_CLUSTER_SCALE := 14.0
const FAUNA_CLUSTER_SCALE := 22.0
const CLUSTER_THRESHOLD := 0.32
const CLUSTER_SLOPE := 0.28
const CLUSTER_MAX_ATTEMPTS_MULT := 200
# Grove sweep (Adam + Buffy, 2026-12-23): the web field
# empties clearings but groves never fill (pair counts ~1.1,
# nearest-neighbour R ~1.05). Map sweep verdict: acceptance
# alone cannot pass -- species spacing is a regularity law
# holding R near 1 however rare groves get. Bonus/stand
# flora (never census, parity untouched) therefore deals
# on a rare/wide row: 22 m scale (30 m dealt rootwood
# as one 31-of-51 chain across a 49x56 m box -- Buffy
# counted it a belt, not stands; 22 m breaks the field
# into separate stands, pass line held both zones), threshold at the zone's
# own 65th field percentile (yes-region ~1/3 in every
# zone), sharp slope, and grove-pack spacing (full spacing
# in clearings, up to 40% tighter in grove hearts so
# hearts can fill). Numbers DRAFT, Buffy counts the map.
const GROVE_ROWS := {
	"flora": {"stream": "flora", "scale": FLORA_CLUSTER_SCALE,
		"threshold": CLUSTER_THRESHOLD, "slope": CLUSTER_SLOPE,
		"quantile": 0.0, "pack_relax": 0.0,
		"density_key": "flora_density"},
	"fauna": {"stream": "fauna", "scale": FAUNA_CLUSTER_SCALE,
		"threshold": CLUSTER_THRESHOLD, "slope": CLUSTER_SLOPE,
		"quantile": 0.0, "pack_relax": 0.0,
		"density_key": "fauna_density"},
	"bonus_flora": {"stream": "flora", "scale": 22.0,
		"threshold": CLUSTER_THRESHOLD, "slope": 0.04,
		"quantile": 0.65, "pack_relax": 0.4,
		"density_key": "flora_density"},
}
const BIOME_HOME_BONUS := 1.5 # biomes.ts


## The web PRNG (mulberry32), ported bit-exact: 32-bit state,
## imul low words via masking. Same seed, same stream, forever.
class WebRng:
	extends RefCounted
	var _state: int

	func _init(seed_value: int) -> void:
		_state = seed_value & 0xffffffff

	func next_float() -> float:
		_state = (_state + 0x6d2b79f5) & 0xffffffff
		var t := _state
		t = _imul(t ^ (t >> 15), t | 1)
		t = (t ^ ((t + _imul(t ^ (t >> 7), t | 61)) & 0xffffffff)) & 0xffffffff
		return float((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0

	func range_float(low: float, high: float) -> float:
		return low + next_float() * (high - low)

	func pick_index(count: int) -> int:
		return mini(count - 1, int(next_float() * float(count)))

	# The web Dice box (quests/asksBack/rng.ts), same draws:
	# inclusive int, chance, Fisher-Yates shuffle of a copy.
	func int_range(low: int, high: int) -> int:
		return low + int(floor(next_float() * float(high - low + 1)))

	func chance(p: float) -> bool:
		return next_float() < p

	func shuffled(items: Array) -> Array:
		var out := items.duplicate()
		for i in range(out.size() - 1, 0, -1):
			var j := int(floor(next_float() * float(i + 1)))
			var held: Variant = out[i]
			out[i] = out[j]
			out[j] = held
		return out

	func _imul(a: int, b: int) -> int:
		return (a * b) & 0xffffffff


## The web cluster field (worldGen.ts createClusterField over
## motion.ts createNoise2D): two seeded value-noise lattices,
## one broad octave for grove placement and one smaller for
## ragged edges, renormalized toward [-1, 1]. The web builds
## each 65,536-value lattice up front; a zone only samples a
## few hundred lattice points, and mulberry32 state advances
## by a constant, so each point's draw is computed directly
## at its index — identical values, no lattice tax per zone.
class ClusterField:
	extends RefCounted
	var _broad_seed: int
	var _detail_seed: int
	var _broad_cache: Dictionary = {}
	var _detail_cache: Dictionary = {}

	func _init(seed_value: int) -> void:
		_broad_seed = seed_value & 0xffffffff
		_detail_seed = (seed_value ^ 0x9e3779b9) & 0xffffffff

	func sample(x: float, z: float) -> float:
		var value: float = _noise(_broad_seed, _broad_cache, x, z) \
			+ 0.5 * _noise(_detail_seed, _detail_cache, x * 2.1, z * 2.1)
		return value / 1.5

	func _noise(seed_value: int, cache: Dictionary, x: float, z: float) -> float:
		var xi: int = floori(x)
		var zi: int = floori(z)
		var fx: float = _smooth01(x - float(xi))
		var fz: float = _smooth01(z - float(zi))
		var top: float = lerpf(
			_at(seed_value, cache, xi, zi),
			_at(seed_value, cache, xi + 1, zi), fx)
		var bottom: float = lerpf(
			_at(seed_value, cache, xi, zi + 1),
			_at(seed_value, cache, xi + 1, zi + 1), fx)
		return lerpf(top, bottom, fz)

	func _at(seed_value: int, cache: Dictionary, ix: int, iz: int) -> float:
		var index: int = ((iz & 255) << 8) | (ix & 255)
		if cache.has(index):
			return float(cache[index])
		var value: float = _draw_at(seed_value, index) * 2.0 - 1.0
		cache[index] = value
		return value

	# Mulberry32 draw at an index: state before draw i is
	# seed + i * increment, then the usual increment and mix.
	func _draw_at(seed_value: int, index: int) -> float:
		var state: int = (seed_value \
			+ (index + 1) * 0x6d2b79f5) & 0xffffffff
		var t: int = state
		t = ((t ^ (t >> 15)) * (t | 1)) & 0xffffffff
		t = (t ^ ((t + (((t ^ (t >> 7)) * (t | 61)) \
			& 0xffffffff)) & 0xffffffff)) & 0xffffffff
		return float((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0

	func _smooth01(t: float) -> float:
		var c: float = clampf(t, 0.0, 1.0)
		return c * c * (3.0 - 2.0 * c)


# Small field cache: a 3x3 neighbourhood needs at most a
# handful of flora/fauna fields, each holding only the
# lattice points its zone actually sampled.
static var _cluster_cache: Dictionary = {}


static func hash_text(text: String) -> int:
	# FNV-1a, the web hashStringToSeed. ASCII seed strings hash
	# identically byte-wise and char-code-wise.
	var hash_value := 0x811c9dc5
	for i in range(text.length()):
		hash_value = (hash_value ^ text.unicode_at(i)) & 0xffffffff
		hash_value = (hash_value * 0x01000193) & 0xffffffff
	return hash_value


static func zone_coords_at(world_position: Vector3) -> Vector2i:
	return Vector2i(
		floori((world_position.x + ZONE_HALF_EXTENT) / ZONE_SIZE),
		floori((world_position.z + ZONE_HALF_EXTENT) / ZONE_SIZE)
	)


static func zone_center(coords: Vector2i) -> Vector3:
	return Vector3(float(coords.x) * ZONE_SIZE, 0.0, float(coords.y) * ZONE_SIZE)


static func display_coords(coords: Vector2i) -> Vector2i:
	# Web display convention: north reads positive on screen while
	# engine north remains -Z (zones.ts displayZ).
	return Vector2i(coords.x, -coords.y)


static func zone_hops(coords: Vector2i) -> int:
	return absi(coords.x) + absi(coords.y)


## A zone's pure family roll (zones.ts zoneBiomeAt).
static func family_at(world_seed: String, coords: Vector2i) -> String:
	var hops := zone_hops(coords)
	if hops == 0:
		return "meadow"
	var band: Dictionary = BioForgeBiomeData.BANDS[BioForgeBiomeData.BANDS.size() - 1]
	for candidate: Dictionary in BioForgeBiomeData.BANDS:
		if hops <= int(candidate["max_hops"]):
			band = candidate
			break
	var rng := _stream(world_seed, "zone-biome", coords, true)
	var table: Array = band["table"]
	var total := 0.0
	for entry: Array in table:
		total += float(entry[1])
	var roll := rng.next_float() * total
	for entry: Array in table:
		roll -= float(entry[1])
		if roll <= 0.0:
			return String(entry[0])
	return String(table[table.size() - 1][0])


## A zone's variant sub-roll (zones.ts zoneVariantAt). Plain
## family wins against weight 1; rarity weights the rest.
static func variant_at(world_seed: String, coords: Vector2i) -> Dictionary:
	var hops := zone_hops(coords)
	if hops == 0:
		return {}
	var options: Array[Dictionary] = []
	for def: Dictionary in BioForgeBiomeData.variants_for_family(family_at(world_seed, coords)):
		if hops >= int(def["min_hops"]):
			options.append(def)
	if options.is_empty():
		return {}
	var rng := _stream(world_seed, "zone-variant", coords, true)
	var total := 1.0
	for def: Dictionary in options:
		total += float(BioForgeBiomeData.RARITY_ROLL_WEIGHT[String(def["rarity"])])
	var roll := rng.next_float() * total
	if roll < 1.0:
		return {}
	roll -= 1.0
	for def: Dictionary in options:
		roll -= float(BioForgeBiomeData.RARITY_ROLL_WEIGHT[String(def["rarity"])])
		if roll <= 0.0:
			return def
	return options[options.size() - 1]


## The pair table's answer (biomes.ts hybridForPair): named,
## default blend, or {} for same-family / impossible pairs.
static func hybrid_for_pair(a: String, b: String) -> Dictionary:
	if a == b:
		return {}
	var key := a + "|" + b
	if b < a:
		key = b + "|" + a
	if BioForgeBiomeData.NO_HYBRID_PAIRS.has(key):
		return {}
	for def: Dictionary in BioForgeBiomeData.NAMED_HYBRIDS:
		if String(def["id"]) == key:
			return def
	var second := b
	if b < a:
		second = a
	return {
		"id": key,
		"name": "The " + second.capitalize() + " Marches",
		"tint_hex": "", "tint_strength": 0.0,
		"flora_mult": 1.0, "fauna_mult": 1.0,
		"strength": BioForgeBiomeData.DEFAULT_HYBRID_STRENGTH,
	}


## A zone's hybrid margin (zones.ts zoneHybridAt): neighbors'
## pure family rolls, one strength roll, strongest pair wins.
static func hybrid_at(world_seed: String, coords: Vector2i) -> Dictionary:
	if zone_hops(coords) < 2:
		return {}
	var family := family_at(world_seed, coords)
	var roll := _stream(world_seed, "zone-hybrid", coords, true).next_float()
	var best: Dictionary = {}
	for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var neighbor_family := family_at(world_seed, coords + offset)
		if neighbor_family == family:
			continue
		var def := hybrid_for_pair(family, neighbor_family)
		if def.is_empty():
			continue
		if roll >= float(def["strength"]):
			continue
		if best.is_empty() or float(def["strength"]) > float(best["def"]["strength"]):
			best = {"def": def, "primary": family, "secondary": neighbor_family}
	return best


## A zone's weather (zones.ts zoneWeatherAt), variant overrides
## first, then hybrid margins, then family defaults. Ported
## faithfully, including the web 'stillwhite' case name that
## never matches the frost_stillwhite variant id — frost family
## snow covers that zone either way. Intensities are the web's
## own (2026-12-22: they finally have a renderer to feed,
## world/weather_field.gd); weather_at keeps answering the
## mode alone for species gates and Asks Back.
const VARIANT_WEATHER := {
	"skyfall_basin": ["uprain", 1.2],
	"mirror_marsh": ["none", 0.0],
	"ashen_drift": ["ash", 1.35],
	"stillwhite": ["snow", 1.25],
	"magnetic_dunes": ["ash", 0.8],
	"charged_flats": ["rain", 0.85],
}
const HYBRID_WEATHER := {
	"ember|storm": ["rain", 0.8],
	"frost|rootwood": ["snow", 0.8],
	"frost|wetland": ["snow", 0.5],
}
const FAMILY_WEATHER := {
	"storm": ["rain", 1.0],
	"frost": ["snow", 0.9],
	"ember": ["ash", 0.7],
	"wetland": ["rain", 0.45],
}


## The zone's whole sky: {"mode": String, "intensity": float}.
static func weather_sky_at(world_seed: String,
		coords: Vector2i) -> Dictionary:
	var hybrid := hybrid_at(world_seed, coords)
	var variant: Dictionary = {}
	if hybrid.is_empty():
		variant = variant_at(world_seed, coords)
	var row: Array = []
	if not variant.is_empty():
		row = VARIANT_WEATHER.get(
			String(variant["id"]), [])
	if row.is_empty() and not hybrid.is_empty():
		row = HYBRID_WEATHER.get(
			String(hybrid["def"]["id"]), [])
	if row.is_empty():
		row = FAMILY_WEATHER.get(
			family_at(world_seed, coords), ["none", 0.0])
	return {"mode": String(row[0]),
		"intensity": float(row[1])}


static func weather_at(world_seed: String,
		coords: Vector2i) -> String:
	return String(weather_sky_at(world_seed, coords)["mode"])


## Face effects (biomes.ts variant/hybrid `effect` rows,
## batch 4): the country's standing tax on the body. A
## hybrid face suppresses the variant, so the hybrid's
## effect reads; otherwise the variant's. Only the
## equipment-answered pair (spore tax, marsh drag) is
## spent this batch; the rest are named seams for the
## variant-effects parity work (scar heat, thaw cold,
## stillcold, storm zot, living moods).
const FACE_EFFECTS := {
	"fungal_hollow": "spore_stamina",
	"mycelium_web": "spore_stamina",
	"fungal|meadow": "spore_stamina",
	"mirror_marsh": "marsh_sluggish",
	"ember_scar": "scar_heat",
	"ember|wetland": "scar_heat",
	"saltglass_thaw": "thaw_cold",
	"frost_stillwhite": "frost_stillcold",
	"charged_flats": "storm_zot",
	"magnetic_dunes": "storm_zot",
	"skyfall_basin": "storm_zot",
	"ember|storm": "storm_zot",
	"welcoming_valley": "living_welcome",
	"hungry_valley": "living_hunger",
	"twominded_valley": "living_hunger",
}


static func face_effect_at(world_seed: String, coords: Vector2i) -> String:
	var hybrid := hybrid_at(world_seed, coords)
	if not hybrid.is_empty():
		return String(FACE_EFFECTS.get(
			String(hybrid["def"]["id"]), ""))
	var variant := variant_at(world_seed, coords)
	if variant.is_empty():
		return ""
	return String(FACE_EFFECTS.get(String(variant["id"]), ""))


## Glare country (App shade read): the salt Flats, the
## Singing Ice, the Mirror Marsh — Shade Visor country.
static func glare_country_at(world_seed: String, coords: Vector2i) -> bool:
	var family := family_at(world_seed, coords)
	if family == "saltglass" or family == "frost":
		return true
	if not hybrid_at(world_seed, coords).is_empty():
		return false
	var variant := variant_at(world_seed, coords)
	return not variant.is_empty() \
		and String(variant["id"]) == "mirror_marsh"


## Everything identity-shaped about a zone, without dealing life.
static func zone_info(world_seed: String, coords: Vector2i) -> Dictionary:
	var family := family_at(world_seed, coords)
	var family_def := BioForgeBiomeData.family(family)
	var hybrid := hybrid_at(world_seed, coords)
	var variant: Dictionary = {}
	if hybrid.is_empty():
		variant = variant_at(world_seed, coords)

	var name_first: Array = family_def["name_first"]
	var name_second: Array = family_def["name_second"]
	if not variant.is_empty():
		name_first = variant["name_first"]
		name_second = variant["name_second"]
	if not hybrid.is_empty():
		var secondary_def := BioForgeBiomeData.family(String(hybrid["secondary"]))
		name_first = []
		name_second = []
		name_first.append_array(family_def["name_first"])
		name_first.append_array(secondary_def["name_first"])
		name_second.append_array(family_def["name_second"])
		name_second.append_array(secondary_def["name_second"])
	var name_rng := _stream(world_seed, "zone-name", coords, true)
	var zone_name := String(name_first[name_rng.pick_index(name_first.size())]) \
		+ " " + String(name_second[name_rng.pick_index(name_second.size())])

	var kind_label := String(family_def["name"])
	if not variant.is_empty():
		kind_label = String(variant["name"])
	if not hybrid.is_empty():
		kind_label = String(hybrid["def"]["name"])

	# Face tint: variant replaces family; hybrid blends or carries
	# its explicit tint (biomes.ts hybridTint). This tint and
	# its strength ARE the terrain paint (web paintTerrainColors:
	# dark quadrant sectors leaned toward the tint) — they reach
	# the mesh un-brightened (Adam 2026-12-23).
	var tint: Color = family_def["tint"]
	var tint_strength: float = family_def["tint_strength"]
	var flora_density: float = family_def["flora_density"]
	var fauna_density: float = family_def["fauna_density"]
	if not variant.is_empty():
		tint = variant["tint"]
		tint_strength = float(variant["tint_strength"])
		flora_density *= float(variant["flora_mult"])
		fauna_density *= float(variant["fauna_mult"])
	if not hybrid.is_empty():
		var secondary_def := BioForgeBiomeData.family(String(hybrid["secondary"]))
		var hybrid_def: Dictionary = hybrid["def"]
		if String(hybrid_def["tint_hex"]).is_empty():
			tint = (tint + Color(secondary_def["tint"])) * 0.5
			tint_strength = (tint_strength + float(secondary_def["tint_strength"])) * 0.5
		if not String(hybrid_def["tint_hex"]).is_empty():
			tint = Color.html(String(hybrid_def["tint_hex"]))
			tint_strength = float(hybrid_def["tint_strength"])
		flora_density = (flora_density + float(secondary_def["flora_density"])) * 0.5 \
			* float(hybrid_def["flora_mult"])
		fauna_density = (fauna_density + float(secondary_def["fauna_density"])) * 0.5 \
			* float(hybrid_def["fauna_mult"])

	return {
		"coords": coords,
		"family": family,
		"family_name": String(family_def["name"]),
		"variant": variant,
		"hybrid": hybrid,
		"name": zone_name,
		"kind_label": kind_label,
		"hops": zone_hops(coords),
		"weather": weather_at(world_seed, coords),
		"tint": tint,
		"tint_strength": tint_strength,
		"flora_density": flora_density,
		"fauna_density": fauna_density,
		"placeholder": false,
	}


static func generate_zone(world_seed: String, coords: Vector2i) -> Dictionary:
	var info := zone_info(world_seed, coords)
	var is_home := coords == Vector2i.ZERO
	var flora: Array[Dictionary] = []
	var fauna: Array[Dictionary] = []
	var flora_positions: Array[Vector2] = []
	var fauna_positions: Array[Vector2] = []
	var counter := [0]

	# Census deals on the web flora field, byte-for-byte.
	# Bonus flora and named stands deal on the rare/wide
	# grove-sweep field (same field seed and offsets, so
	# bonus groves grow in census country, wider and rarer).
	var flora_groves := _grove_context(world_seed, coords, info, "flora")
	info["relaxed_placements"] = _deal_census(
		world_seed, coords, info, flora_groves,
		flora, fauna, flora_positions, fauna_positions, counter)
	info["bonus_relaxed_placements"] = 0
	if not is_home:
		var bonus_groves := _grove_context(
			world_seed, coords, info, "bonus_flora")
		_deal_radar(world_seed, coords, info, bonus_groves, flora, fauna, flora_positions, fauna_positions, counter)
		_deal_variant_stands(world_seed, coords, info, bonus_groves, flora, fauna, flora_positions, fauna_positions, counter)
		_deal_bonus_fauna(world_seed, coords, info, fauna, fauna_positions, counter)
		_deal_bonus_flora(world_seed, coords, info, bonus_groves, flora, flora_positions, counter)
		_deal_family_stands(world_seed, coords, info, bonus_groves, flora, flora_positions, counter)
		info["bonus_relaxed_placements"] = int(
			bonus_groves.get("relaxed", 0))

	# Parity P5 batch 1: world-dealt structures + starter
	# homestead, dealt last over the living surface exactly as
	# worldGen.ts does (cave mouths respect flora/fauna
	# blockers; ruins respect mouths). The glow-spore ring
	# flora rides with the mouths, outside the census.
	var dealt_structures := BioForgeStructures.deal_zone(
		world_seed, coords, info, flora, fauna)
	for entity: Dictionary in dealt_structures["cave_flora"]:
		flora.append(entity)
	info["structures"] = dealt_structures["structures"]

	# No grass/flower dressing: the web build deals none — its
	# ground is vertex-colored terrain (flora fix, 2026-12-13).
	info["flora"] = flora
	info["fauna"] = fauna
	# Parity P3: the zone's water as dealt facts for the view.
	info["ponds"] = BioForgeWaterField.ponds_at(world_seed, coords)
	info["rivers"] = BioForgeWaterField.rivers_at(world_seed, coords)
	return info


static func _deal_census(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora_groves: Dictionary,
	flora: Array[Dictionary], fauna: Array[Dictionary],
	flora_positions: Array[Vector2], fauna_positions: Array[Vector2],
	counter: Array
) -> int:
	var is_home: bool = coords == Vector2i.ZERO
	# Web stream names and home legacy rule (worldGen.ts):
	# independent dice per job, so re-rolling positions never
	# reshuffles species and decoration touches neither.
	var flora_pos_rng := _web_stream(world_seed, "flora:position:hybrid", coords)
	var fauna_pos_rng := _web_stream(world_seed, "fauna:position:hybrid", coords)
	var flora_species_rng := _web_stream(world_seed, "flora:species", coords)
	var fauna_species_rng := _web_stream(world_seed, "fauna:species", coords)
	var decor_rng := _web_stream(world_seed, "decorate", coords)
	var fern_rng := _web_stream(world_seed, "flora:fern-ring", coords)

	# Lantern ferns first, on their ring (web guarantee by
	# construction); the grove scatter treats them as blockers
	# so nothing crowds the spawn light out.
	var fern_points := _fern_ring_points(fern_rng)
	var flora_census: Array[Dictionary] = []
	for census: Dictionary in BioForgeSpeciesData.FLORA_CENSUS:
		if String(census["id"]) == "lantern_fern":
			continue
		if is_home or _affinity_matches(census["biomes"], info):
			flora_census.append(census)
	var fauna_census: Array[Dictionary] = []
	for census: Dictionary in BioForgeSpeciesData.FAUNA_CENSUS:
		if is_home or _affinity_matches(census["biomes"], info):
			fauna_census.append(census)

	# Points first, species second — the web order. Targets
	# stay at the full census size even where affinity leaves
	# slots undealt, so the grove point set itself is the same
	# country the web deals on this seed.
	var fauna_groves := _grove_context(world_seed, coords, info, "fauna")
	var flora_scatter := _scatter_clustered(
		flora_pos_rng, flora_groves,
		FLORA_CENSUS_COUNT - 2, FLORA_MIN_SPACING,
		SPAWN_CLEAR_FLORA, fern_points)
	var fauna_scatter := _scatter_clustered(
		fauna_pos_rng, fauna_groves,
		FAUNA_CENSUS_COUNT, FAUNA_MIN_SPACING,
		SPAWN_CLEAR_FAUNA, [])
	var flora_points: Array[Vector2] = flora_scatter["points"]
	var fauna_points: Array[Vector2] = fauna_scatter["points"]
	var flora_dealt := _assign_census_species(
		flora_points, flora_census, flora_species_rng, info)
	var fauna_dealt := _assign_census_species(
		fauna_points, fauna_census, fauna_species_rng, info)

	for fern_pos: Vector2 in fern_points:
		flora_positions.append(fern_pos)
		flora.append(_flora_entity(
			"lantern_fern", fern_pos, decor_rng, info, counter, 1.0))
	for dealt: Dictionary in flora_dealt:
		var census: Dictionary = dealt["def"]
		var pos: Vector2 = dealt["point"]
		flora_positions.append(pos)
		flora.append(_flora_entity(
			String(census["id"]), pos, decor_rng, info, counter, 1.0))
	for dealt: Dictionary in fauna_dealt:
		var census: Dictionary = dealt["def"]
		var pos: Vector2 = dealt["point"]
		fauna_positions.append(pos)
		fauna.append(_fauna_entity(
			String(census["id"]), pos, decor_rng, info, counter,
			float(census["speed"]), float(census["jitter"])))
	return int(flora_scatter["relaxed"]) + int(fauna_scatter["relaxed"])


static func _deal_radar(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora_groves: Dictionary,
	flora: Array[Dictionary], fauna: Array[Dictionary],
	flora_positions: Array[Vector2], fauna_positions: Array[Vector2],
	counter: Array
) -> void:
	# Radar species (worldGen.ts): Echo Reed in wetland, Vesper
	# Glider in meadow/fungal, never home.
	if String(info["family"]) == "wetland":
		_deal_stand(world_seed, coords, info, "flora:echoreed",
			[{"id": "echo_reed", "count": 2, "spacing": 1.2, "min_radius": 8.0, "scale": 1.0}],
			flora_groves, flora, flora_positions, counter)
	if String(info["family"]) == "meadow" or String(info["family"]) == "fungal":
		var rng := _stream(world_seed, "fauna:vesper", coords, false)
		var pos := _place(rng, fauna_positions, 3.0, 10.0, BONUS_LIMIT)
		fauna_positions.append(pos)
		fauna.append(_fauna_entity("vesper_glider", pos, rng, info, counter, 2.6, 0.15))


static func _deal_variant_stands(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora_groves: Dictionary,
	flora: Array[Dictionary], fauna: Array[Dictionary],
	flora_positions: Array[Vector2], fauna_positions: Array[Vector2],
	counter: Array
) -> void:
	var variant: Dictionary = info["variant"]
	var hybrid: Dictionary = info["hybrid"]
	if not hybrid.is_empty():
		var signature := String(BioForgeSpeciesData.HYBRID_SIGNATURE[String(hybrid["secondary"])])
		_deal_stand(world_seed, coords, info, "flora:hybridstand",
			[{"id": signature, "count": 5, "spacing": 2.0, "min_radius": 0.0, "scale": 1.1}],
			flora_groves, flora, flora_positions, counter)
		return
	match String(variant.get("id", "")):
		"fungal_hollow":
			_deal_stand(world_seed, coords, info, "flora:hollowshrooms", [
				{"id": "antenna_shroom", "count": 5, "spacing": 2.4, "min_radius": 10.0, "scale": 2.2},
				{"id": "visor_shroom", "count": 4, "spacing": 2.4, "min_radius": 10.0, "scale": 2.2},
				{"id": "shelf_shroom", "count": 3, "spacing": 2.4, "min_radius": 10.0, "scale": 2.2},
			], flora_groves, flora, flora_positions, counter)
		"mycelium_web":
			_deal_web_ring(world_seed, coords, info, flora, flora_positions, counter)
		"glowfen":
			_deal_stand(world_seed, coords, info, "flora:glowfen",
				[{"id": "glow_fungus", "count": 6, "spacing": 1.7, "min_radius": 0.0, "scale": 1.5}],
				flora_groves, flora, flora_positions, counter)
		"mirror_marsh":
			_deal_stand(world_seed, coords, info, "flora:mirrorlily",
				[{"id": "mirror_lily", "count": 8, "spacing": 2.2, "min_radius": 8.0, "scale": 1.25}],
				flora_groves, flora, flora_positions, counter)
			var moth_rng := _stream(world_seed, "fauna:mirrormoth", coords, false)
			for index in range(3):
				var pos := _place(moth_rng, fauna_positions, 4.0, 10.0, BONUS_LIMIT)
				fauna_positions.append(pos)
				fauna.append(_fauna_entity("mirror_moth", pos, moth_rng, info, counter, 1.1, 0.1))
		"ember_scar":
			_deal_stand(world_seed, coords, info, "flora:cinderbloom",
				[{"id": "cinder_bloom", "count": 6, "spacing": 2.0, "min_radius": 8.0, "scale": 1.35}],
				flora_groves, flora, flora_positions, counter)
		"obsidian_garden":
			_deal_stand(world_seed, coords, info, "flora:obsidianbloom",
				[{"id": "obsidian_bloom", "count": 6, "spacing": 2.0, "min_radius": 8.0, "scale": 1.25}],
				flora_groves, flora, flora_positions, counter)
		"saltglass_prism":
			_deal_stand(world_seed, coords, info, "flora:prismreed",
				[{"id": "prism_reed", "count": 7, "spacing": 2.0, "min_radius": 8.0, "scale": 1.3}],
				flora_groves, flora, flora_positions, counter)
		"frost_fangs":
			_deal_stand(world_seed, coords, info, "flora:rimespire",
				[{"id": "rime_spire", "count": 6, "spacing": 2.2, "min_radius": 8.0, "scale": 1.45}],
				flora_groves, flora, flora_positions, counter)


static func _deal_family_stands(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora_groves: Dictionary,
	flora: Array[Dictionary], flora_positions: Array[Vector2],
	counter: Array
) -> void:
	var variant_id := String(info["variant"].get("id", ""))
	match String(info["family"]):
		"rootwood":
			var target := 3
			if variant_id == "rootwood_rootfall":
				target = 8
			if variant_id == "rootwood_canopy":
				target = 5
			if variant_id == "rootwood_underroot":
				target = 4
			_deal_stand(world_seed, coords, info, "flora:heartroot",
				[{"id": "heartroot", "count": target, "spacing": 2.4, "min_radius": 8.0, "scale": 1.4}],
				flora_groves, flora, flora_positions, counter)
		"precursor":
			_deal_spiral(world_seed, coords, info, flora, flora_positions, counter)
		"living":
			var dusk_count := 8
			if variant_id == "welcoming_valley":
				dusk_count = 11
			if variant_id == "twominded_valley":
				dusk_count = 9
			if variant_id == "hungry_valley":
				dusk_count = 7
			_deal_stand(world_seed, coords, info, "flora:duskgrass",
				[{"id": "dusk_grass", "count": dusk_count, "spacing": 1.3, "min_radius": 0.0, "scale": 1.2}],
				flora_groves, flora, flora_positions, counter)
			# One heartbloom at the valley's heart point, every
			# Living zone (zones.ts livingHeartAt).
			var heart_rng := _stream(world_seed, "zone-livingheart", coords, true)
			var heart := Vector2(
				heart_rng.range_float(-22.0, 22.0),
				heart_rng.range_float(-22.0, 22.0)
			)
			flora_positions.append(heart)
			flora.append(_flora_entity("heartbloom", heart, heart_rng, info, counter, 1.6))
		"storm":
			var reed_count := 4
			if variant_id == "magnetic_dunes":
				reed_count = 8
			if variant_id == "charged_flats":
				reed_count = 6
			if variant_id == "skyfall_basin":
				reed_count = 5
			_deal_stand(world_seed, coords, info, "flora:stormcatcher",
				[{"id": "stormcatcher", "count": reed_count, "spacing": 1.4, "min_radius": 0.0, "scale": 1.2}],
				flora_groves, flora, flora_positions, counter)
		"bone":
			var grave_count := 4
			if variant_id == "marrow_flats":
				grave_count = 9
			if variant_id == "leviathan_graveyard":
				grave_count = 7
			if variant_id == "bonefields":
				grave_count = 5
			_deal_stand(world_seed, coords, info, "flora:gravebloom",
				[{"id": "gravebloom", "count": grave_count, "spacing": 1.4, "min_radius": 0.0, "scale": 1.15}],
				flora_groves, flora, flora_positions, counter)


static func _deal_bonus_fauna(
	world_seed: String, coords: Vector2i, info: Dictionary,
	fauna: Array[Dictionary], fauna_positions: Array[Vector2],
	counter: Array
) -> void:
	var pressure := _wild_pressure_density(info)
	for def: Dictionary in BioForgeSpeciesData.fauna_defs():
		if int(def["count"]) <= 0:
			continue
		if not _bonus_gates_pass(def, info):
			continue
		# Pond/river gates (worldGen.ts, parity P3): pond species
		# deal only into water ponds; river species along wet
		# water segments, falling back to ponds when dual-gated.
		var ponds: Array = []
		var river_segs: Array = []
		if bool(def["pond"]) or bool(def["river"]):
			ponds = BioForgeWaterField.water_ponds_at(world_seed, coords)
		if bool(def["river"]):
			river_segs = BioForgeWaterField.wet_water_rivers_at(world_seed, coords)
		if bool(def["pond"]) and not bool(def["river"]) and ponds.is_empty():
			continue
		if bool(def["river"]) and river_segs.is_empty() \
				and (ponds.is_empty() or not bool(def["pond"])):
			continue
		var rng := _stream(world_seed, "fauna:bonus:" + String(def["id"]), coords, false)
		var want := int(def["count"])
		if bool(def["hunts"]):
			# Distance-gradient density swell, stochastic rounding
			# on the species' own stream (worldGen.ts slice 50).
			want += int(floor(float(want) * (pressure - 1.0) + rng.next_float()))
		if ponds.is_empty() and river_segs.is_empty():
			for index in range(want):
				var pos := _place(rng, fauna_positions, float(def["spacing"]), float(def["min_radius"]), BONUS_LIMIT)
				fauna_positions.append(pos)
				fauna.append(_fauna_entity(
					String(def["id"]), pos, rng, info, counter,
					float(def["speed"]), float(def["jitter"])
				))
			continue
		# Water placement, web shape: seeded point in the disc /
		# along the segment, spacing-checked, anchor stamped for
		# the wander clamp (anchor + pond_radius, web field names).
		var placed := 0
		var attempts := 40 + maxi(0, want - int(def["count"])) * 20
		for attempt in range(attempts):
			if placed >= want:
				break
			var pos := Vector2(
				rng.range_float(-BONUS_LIMIT, BONUS_LIMIT),
				rng.range_float(-BONUS_LIMIT, BONUS_LIMIT))
			var anchor := Vector2.ZERO
			var anchor_radius := 0.0
			if not river_segs.is_empty():
				var seg: Dictionary = river_segs[rng.pick_index(river_segs.size())]
				var t := rng.next_float()
				var wx := float(seg["x1"]) + (float(seg["x2"]) - float(seg["x1"])) * t
				var wz := float(seg["z1"]) + (float(seg["z2"]) - float(seg["z1"])) * t
				pos = Vector2(
					wx + rng.range_float(-1.5, 1.5) - float(coords.x) * ZONE_SIZE,
					wz + rng.range_float(-1.5, 1.5) - float(coords.y) * ZONE_SIZE)
				anchor = Vector2(wx - float(coords.x) * ZONE_SIZE,
					wz - float(coords.y) * ZONE_SIZE)
				anchor_radius = 6.0
			if river_segs.is_empty():
				var pond: Dictionary = ponds[placed % ponds.size()]
				var pond_local := Vector2(
					float(pond["cx"]) - float(coords.x) * ZONE_SIZE,
					float(pond["cz"]) - float(coords.y) * ZONE_SIZE)
				var ang := rng.next_float() * TAU
				var rr := sqrt(rng.next_float()) * float(pond["radius"]) * 0.7
				pos = pond_local + Vector2(cos(ang), sin(ang)) * rr
				anchor = pond_local
				anchor_radius = float(pond["radius"])
			var crowded := false
			for other: Vector2 in fauna_positions:
				if pos.distance_to(other) < float(def["spacing"]):
					crowded = true
			if crowded:
				continue
			fauna_positions.append(pos)
			var entity := _fauna_entity(
				String(def["id"]), pos, rng, info, counter,
				float(def["speed"]), float(def["jitter"]))
			entity["anchor_x"] = anchor.x
			entity["anchor_z"] = anchor.y
			entity["pond_radius"] = anchor_radius
			fauna.append(entity)
			placed += 1


static func _deal_bonus_flora(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora_groves: Dictionary,
	flora: Array[Dictionary], flora_positions: Array[Vector2],
	counter: Array
) -> void:
	for def: Dictionary in BioForgeSpeciesData.flora_defs():
		if int(def["count"]) <= 0:
			continue
		if not _bonus_gates_pass(def, info):
			continue
		# Pond gate, flora mirror (worldGen.ts): pond flora grows
		# only in a water pond, toward its heart.
		var ponds: Array = []
		if bool(def["pond"]):
			ponds = BioForgeWaterField.water_ponds_at(world_seed, coords)
			if ponds.is_empty():
				continue
		var rng := _stream(world_seed, "flora:bonus:" + String(def["id"]), coords, false)
		if ponds.is_empty():
			for index in range(int(def["count"])):
				var pos := _place_clustered(
					rng, flora_groves, flora_positions,
					float(def["spacing"]), float(def["min_radius"]), BONUS_LIMIT)
				flora_positions.append(pos)
				flora.append(_flora_entity(
					String(def["id"]), pos, rng, info, counter, float(def["scale"])
				))
			continue
		var planted := 0
		for attempt in range(40):
			if planted >= int(def["count"]):
				break
			var pond: Dictionary = ponds[planted % ponds.size()]
			var ang := rng.next_float() * TAU
			var rr := sqrt(rng.next_float()) * float(pond["radius"]) * 0.75
			var pos := Vector2(
				float(pond["cx"]) - float(coords.x) * ZONE_SIZE,
				float(pond["cz"]) - float(coords.y) * ZONE_SIZE) \
				+ Vector2(cos(ang), sin(ang)) * rr
			var crowded := false
			for other: Vector2 in flora_positions:
				if pos.distance_to(other) < float(def["spacing"]):
					crowded = true
			if crowded:
				continue
			flora_positions.append(pos)
			flora.append(_flora_entity(
				String(def["id"]), pos, rng, info, counter, float(def["scale"])))
			planted += 1


static func _bonus_gates_pass(def: Dictionary, info: Dictionary) -> bool:
	if not _affinity_matches(def["biomes"], info):
		return false
	var variant_gate := String(def["variant"])
	if not variant_gate.is_empty() and String(info["variant"].get("id", "")) != variant_gate:
		return false
	var hybrid_gate: Array = def["hybrid"]
	if not hybrid_gate.is_empty():
		var hybrid: Dictionary = info["hybrid"]
		if hybrid.is_empty():
			return false
		var pair: Array[String] = [String(hybrid["primary"]), String(hybrid["secondary"])]
		if not pair.has(String(hybrid_gate[0])) or not pair.has(String(hybrid_gate[1])):
			return false
	var weather_gate := String(def["weather"])
	if not weather_gate.is_empty() and String(info["weather"]) != weather_gate:
		return false
	return true


static func _affinity_matches(biomes: Array, info: Dictionary) -> bool:
	if biomes.has("*"):
		return true
	if biomes.has(String(info["family"])):
		return true
	var hybrid: Dictionary = info["hybrid"]
	if not hybrid.is_empty() and biomes.has(String(hybrid["secondary"])):
		return true
	return false


## The distance gradient whole (worldGen.ts wildPressureFor):
## damage capped +60%, aggro +50%, density doubled. Slice 6 reads
## dmg/aggro as the native stamps for animals born or arrived in
## this country; dealing reads the density axis.
static func wild_pressure(info: Dictionary) -> Dictionary:
	var family_def := BioForgeBiomeData.family(String(info["family"]))
	var tier := int(family_def["tier"])
	var tier_steps := maxi(0, tier - 1)
	var wild_steps := maxi(0, int(info["hops"]) - 5)
	var tier_base := 1.0
	if tier >= 3:
		tier_base = 1.5
	if tier == 2:
		tier_base = 1.25
	return {
		"dmg": minf(1.6, 1.0 + 0.12 * float(tier_steps) + 0.04 * float(wild_steps)),
		"aggro": minf(1.5, 1.0 + 0.1 * float(tier_steps) + 0.03 * float(wild_steps)),
		"density": minf(2.0, tier_base * (1.0 + 0.1 * float(wild_steps))),
	}


static func _wild_pressure_density(info: Dictionary) -> float:
	return float(wild_pressure(info)["density"])


static func _deal_stand(
	world_seed: String, coords: Vector2i, info: Dictionary,
	stream_name: String, stands: Array,
	flora_groves: Dictionary,
	flora: Array[Dictionary], flora_positions: Array[Vector2],
	counter: Array
) -> void:
	var rng := _stream(world_seed, stream_name, coords, false)
	for stand: Dictionary in stands:
		for index in range(int(stand["count"])):
			var pos := _place_clustered(
				rng, flora_groves, flora_positions,
				float(stand["spacing"]),
				float(stand["min_radius"]), BONUS_LIMIT)
			flora_positions.append(pos)
			flora.append(_flora_entity(
				String(stand["id"]), pos, rng, info, counter, float(stand["scale"])
			))


static func _deal_web_ring(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora: Array[Dictionary], flora_positions: Array[Vector2],
	counter: Array
) -> void:
	# The Mycelium Web plants its giants in a ring: the network
	# made visible (worldGen.ts).
	var kinds: Array[String] = [
		"antenna_shroom", "visor_shroom", "shelf_shroom", "antenna_shroom",
		"shelf_shroom", "visor_shroom", "antenna_shroom", "shelf_shroom",
		"visor_shroom", "antenna_shroom",
	]
	var rng := _stream(world_seed, "flora:webshrooms", coords, false)
	var center := Vector2(rng.range_float(-16.0, 16.0), rng.range_float(-16.0, 16.0))
	var radius := 9.0 + rng.next_float() * 5.0
	var start := rng.next_float() * TAU
	for index in range(kinds.size()):
		var angle := start + float(index) / float(kinds.size()) * TAU
		var pos := center + Vector2(cos(angle), sin(angle)) * radius
		pos += Vector2(rng.range_float(-1.1, 1.1), rng.range_float(-1.1, 1.1))
		flora_positions.append(pos)
		flora.append(_flora_entity(kinds[index], pos, rng, info, counter, 2.0))


static func _deal_spiral(
	world_seed: String, coords: Vector2i, info: Dictionary,
	flora: Array[Dictionary], flora_positions: Array[Vector2],
	counter: Array
) -> void:
	# Precursor bloom spirals: planted in visible order, feral
	# jitter in the Untended (worldGen.ts).
	var variant_id := String(info["variant"].get("id", ""))
	var count := 6
	if variant_id == "precursor_tending":
		count = 12
	if variant_id == "precursor_garden":
		count = 9
	if variant_id == "precursor_untended":
		count = 7
	var jitter := 0.25
	if variant_id == "precursor_untended":
		jitter = 1.6
	var rng := _stream(world_seed, "flora:precursorbloom", coords, false)
	var center := Vector2(rng.range_float(-18.0, 18.0), rng.range_float(-18.0, 18.0))
	var start := rng.next_float() * TAU
	for index in range(count):
		var t := float(index) / float(maxi(1, count - 1))
		var angle := start + t * PI * 3.2
		var radius := 2.5 + t * 9.0
		var pos := center + Vector2(cos(angle), sin(angle)) * radius
		pos += Vector2(rng.range_float(-jitter, jitter), rng.range_float(-jitter, jitter))
		flora_positions.append(pos)
		flora.append(_flora_entity("precursor_bloom", pos, rng, info, counter, 1.2))


static func _flora_entity(
	id: String, pos: Vector2, rng: WebRng, info: Dictionary,
	counter: Array, scale_band: float
) -> Dictionary:
	counter[0] = int(counter[0]) + 1
	var def := BioForgeSpeciesData.flora_def(id)
	# info rode along for the retired visual dress; kept in the
	# signature so dealing call sites stay uniform with fauna.
	var _zone_info := info
	return {
		"id": id + "_" + str(counter[0]),
		"species": id,
		"name": String(def.get("name", id)),
		"local_position": pos,
		"rotation": rng.next_float() * TAU,
		"scale": scale_band * rng.range_float(0.85, 1.15),
		"speed": 0.0,
		"def": def,
	}


static func _fauna_entity(
	id: String, pos: Vector2, rng: WebRng, info: Dictionary,
	counter: Array, speed: float, jitter: float
) -> Dictionary:
	counter[0] = int(counter[0]) + 1
	var def := BioForgeSpeciesData.fauna_def(id)
	var dealt_speed := speed + rng.range_float(-jitter, jitter)
	var health := float(def.get("health", 60))
	# Identity is zone-unique (slice 6): the One Law moves real
	# individuals between zones, so a dealt id names its home zone.
	var home: Vector2i = info.get("coords", Vector2i.ZERO)
	var entity := {
		"id": id + "@" + str(home.x) + "," + str(home.y) + "#" + str(counter[0]),
		"species": id,
		"name": String(def.get("name", id)),
		"local_position": pos,
		"rotation": rng.next_float() * TAU,
		"scale": rng.range_float(0.9, 1.1),
		"speed": dealt_speed,
		"def": _fauna_visual(id, def, info),
		"target": pos,
		"state": "wandering",
		"is_tamed": false,
		"health": health,
		"max_health": health,
	}
	var variant: Dictionary = info.get("variant", {})
	if not variant.is_empty():
		entity["home_variant"] = String(variant.get("id", ""))
	return entity


## The visual dress for a species in a zone's country — public
## because snapshot hydration (slice 6) rebuilds it: parked
## records store identity and law fields, never render dress.
static func fauna_visual(id: String, info: Dictionary) -> Dictionary:
	return _fauna_visual(id, BioForgeSpeciesData.fauna_def(id), info)


## Rebuild a live fauna entity from its parked record: scalar law
## fields ride the record; position/target return to Vector2 and
## the visual dress is re-derived for this zone's country.
static func hydrate_fauna(record: Dictionary, info: Dictionary) -> Dictionary:
	var entity := record.duplicate(true)
	var species := String(entity.get("species", ""))
	var def := BioForgeSpeciesData.fauna_def(species)
	entity["name"] = String(entity.get("name", def.get("name", species)))
	entity["local_position"] = _record_vector(entity.get("local_position", [0.0, 0.0]))
	entity["target"] = _record_vector(
		entity.get("target", entity["local_position"])
	)
	entity["rotation"] = float(entity.get("rotation", 0.0))
	entity["scale"] = float(entity.get("scale", 1.0))
	entity["speed"] = float(entity.get("speed", def.get("speed", 1.0)))
	entity["state"] = String(entity.get("state", "wandering"))
	entity["is_tamed"] = bool(entity.get("is_tamed", false))
	entity["max_health"] = float(
		entity.get("max_health", def.get("health", 60))
	)
	entity["health"] = float(entity.get("health", entity["max_health"]))
	entity["def"] = _fauna_visual(species, def, info)
	return entity


static func _record_vector(value: Variant) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO


static func _fauna_visual(id: String, def: Dictionary, info: Dictionary) -> Dictionary:
	for home: Dictionary in BioForgeMeadowData.HOME_FAUNA:
		if String(home["id"]) == id:
			return home
	for meadow: Dictionary in BioForgeMeadowData.MEADOW_FAUNA:
		if String(meadow["id"]) == id:
			return meadow
	var family_def := BioForgeBiomeData.family(String(info["family"]))
	var frac := float(hash_text(id) % 1000) / 1000.0
	var profile := String(def.get("profile", "grazer"))
	var body := Vector3(0.55, 0.5, 0.9)
	var legs := 4
	var feature := "crest"
	match profile:
		"grazer", "territorial":
			body = Vector3(0.68, 0.62, 1.1)
			feature = "horns"
		"predator":
			body = Vector3(0.52, 0.5, 1.25)
			feature = "spikes"
		"rodent", "hare":
			body = Vector3(0.4, 0.34, 0.68)
			feature = "ears"
		"insect":
			body = Vector3(0.42, 0.36, 0.8)
			legs = 6
			feature = "wings"
		"flyer", "glider", "bird":
			body = Vector3(0.42, 0.4, 0.85)
			legs = 2
			feature = "wings"
		"amphibian", "lizard":
			body = Vector3(0.55, 0.36, 0.95)
			feature = "crest"
		"turtle":
			body = Vector3(0.85, 0.42, 1.05)
			feature = "shell"
		"serpent":
			body = Vector3(0.3, 0.28, 1.6)
			legs = 0
			feature = "crest"
		"slug":
			body = Vector3(0.5, 0.34, 1.0)
			legs = 0
			feature = "ears"
		"drifter", "colony", "radial":
			body = Vector3(0.62, 0.58, 0.62)
			legs = 0
			feature = "puff"
	var health := float(def.get("health", 60))
	var bulk := clampf(sqrt(health / 90.0), 0.55, 2.4)
	body *= bulk * (0.85 + frac * 0.3)
	var body_color: Color = family_def["decor_a"]
	body_color = Color.from_hsv(
		fposmod(body_color.h + (frac - 0.5) * 0.3, 1.0),
		clampf(body_color.s * (0.55 + frac * 0.6), 0.05, 1.0),
		clampf(body_color.v * (0.65 + frac * 0.55), 0.08, 1.0)
	)
	var accent: Color = family_def["decor_b"]
	return {
		"id": id, "name": String(def.get("name", id)),
		"body_scale": body, "body_color": body_color,
		"accent_color": accent, "leg_count": legs,
		"feature": feature,
	}
static func _place(
	rng: WebRng, existing: Array[Vector2],
	min_spacing: float, min_radius: float, limit: float
) -> Vector2:
	var best := Vector2(limit * 0.5, 0.0)
	var best_score := -1.0
	for attempt in range(160):
		var candidate := Vector2(
			rng.range_float(-limit, limit),
			rng.range_float(-limit, limit)
		)
		if candidate.length() < min_radius:
			continue
		var nearest := 999.0
		for other: Vector2 in existing:
			nearest = minf(nearest, candidate.distance_to(other))
		if nearest >= min_spacing:
			return candidate
		if nearest > best_score:
			best_score = nearest
			best = candidate
	return best


## The guaranteed lantern ferns on a seeded ring around spawn
## (worldGen.ts placeFernRing): the second fern sits roughly
## opposite the first, so spawn has grown light on two sides.
static func _fern_ring_points(rng: WebRng) -> Array[Vector2]:
	var radius_one: float = rng.range_float(
		FERN_RING_MIN_RADIUS, FERN_RING_MAX_RADIUS)
	var angle_one: float = rng.next_float() * TAU
	var radius_two: float = rng.range_float(
		FERN_RING_MIN_RADIUS, FERN_RING_MAX_RADIUS)
	var angle_two: float = angle_one + PI \
		+ (rng.next_float() * 1.2 - 0.6)
	return [
		Vector2(cos(angle_one), sin(angle_one)) * radius_one,
		Vector2(cos(angle_two), sin(angle_two)) * radius_two,
	]


## One zone's grove field for a kind: web field seed, web
## offsets, family scale, and the zone's density (variant and
## hybrid already folded into info by zone_info, exactly as
## worldGen.ts folds them into its density factor).
static func _grove_context(
	world_seed: String, coords: Vector2i, info: Dictionary,
	kind: String
) -> Dictionary:
	var row: Dictionary = GROVE_ROWS.get(kind, GROVE_ROWS["fauna"])
	var stream_kind := String(row["stream"])
	var field_seed: int = _web_stream_seed(
		world_seed, stream_kind + ":cluster-field", coords)
	var offset := Vector2(
		float(_web_stream_seed(world_seed, stream_kind + ":ox", coords) % 200) - 100.0,
		float(_web_stream_seed(world_seed, stream_kind + ":oz", coords) % 200) - 100.0)
	var field := _cluster_field(field_seed)
	var scale: float = float(row["scale"])
	var threshold: float = float(row["threshold"])
	var quantile: float = float(row["quantile"])
	if quantile > 0.0:
		# Per-zone quantile threshold: yes-region is the
		# same share of every zone, whatever country the
		# field window landed in. 2 m grid, as swept.
		var samples: Array[float] = []
		for ix in range(50):
			for iz in range(50):
				var pos := Vector2(
					-49.0 + 2.0 * float(ix),
					-49.0 + 2.0 * float(iz))
				var noise_value: float = field.sample(
					pos.x / scale + offset.x,
					pos.y / scale + offset.y)
				samples.append((noise_value + 1.0) * 0.5)
		samples.sort()
		threshold = samples[int(quantile * float(samples.size()))]
	return {
		"field": field,
		"offset": offset,
		"scale": scale,
		"density": float(info[String(row["density_key"])]),
		"threshold": threshold,
		"slope": float(row["slope"]),
		"pack_relax": float(row["pack_relax"]),
		"relaxed": 0,
	}

static func _cluster_field(seed_value: int) -> ClusterField:
	if _cluster_cache.has(seed_value):
		return _cluster_cache[seed_value] as ClusterField
	if _cluster_cache.size() >= 8:
		_cluster_cache.clear()
	var field := ClusterField.new(seed_value)
	_cluster_cache[seed_value] = field
	return field


## How grove-worthy a point is (worldGen.ts acceptP): field
## depth through a soft threshold, multiplied by biome
## density — groves thicken in fertile country and thin on
## harsh ground, whatever the noise said.
static func _grove_acceptance(context: Dictionary, pos: Vector2) -> float:
	var field := context["field"] as ClusterField
	var offset: Vector2 = context["offset"]
	var scale: float = float(context["scale"])
	var density: float = float(context["density"])
	var noise_value: float = field.sample(
		pos.x / scale + offset.x, pos.y / scale + offset.y)
	var t: float = (noise_value + 1.0) * 0.5
	var threshold: float = float(
		context.get("threshold", CLUSTER_THRESHOLD))
	var slope: float = float(context.get("slope", CLUSTER_SLOPE))
	var grove: float = _smooth01((t - threshold) / slope)
	return clampf(grove * density, 0.0, 1.0)


## Public read of the same acceptance, for tests and for any
## later surface (litter sources) that wants to gather where
## the groves actually are instead of imagining its own.
static func grove_acceptance_at(
	world_seed: String, coords: Vector2i, info: Dictionary,
	kind: String, pos: Vector2
) -> float:
	return _grove_acceptance(
		_grove_context(world_seed, coords, info, kind), pos)


## The same acceptance over an n x n grid of texel
## centres spanning the zone, row-major (z rows).
## One context for the whole grid: the litter grove
## atlas bakes 64 x 64 per zone, and rebuilding the
## context per sample cost ~89 ms a tile.
static func grove_acceptance_grid(
	world_seed: String, coords: Vector2i, info: Dictionary,
	kind: String, n: int
) -> PackedFloat32Array:
	var context := _grove_context(
		world_seed, coords, info, kind)
	var values := PackedFloat32Array()
	values.resize(n * n)
	var texel := ZONE_SIZE / float(n)
	for j in range(n):
		for i in range(n):
			var local := Vector2(
				-ZONE_HALF_EXTENT + (float(i) + 0.5) * texel,
				-ZONE_HALF_EXTENT + (float(j) + 0.5) * texel)
			values[j * n + i] = _grove_acceptance(
				context, local)
	return values


static func _smooth01(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


## Web scatterClustered, draw order included: propose, roll
## acceptance, then spawn-clear, then spacing. The census is
## a promise, so a spacing-starved quota fills ignoring
## spacing — and counts the relaxed points, so tuning can
## see the safety valve engage.
static func _scatter_clustered(
	rng: WebRng, context: Dictionary, target: int,
	min_spacing: float, spawn_clear: float,
	blockers: Array[Vector2]
) -> Dictionary:
	var points: Array[Vector2] = []
	var attempts: int = 0
	var max_attempts: int = target * CLUSTER_MAX_ATTEMPTS_MULT
	while points.size() < target and attempts < max_attempts:
		attempts += 1
		var candidate := Vector2(
			rng.range_float(-ZONE_HALF_EXTENT, ZONE_HALF_EXTENT),
			rng.range_float(-ZONE_HALF_EXTENT, ZONE_HALF_EXTENT))
		if rng.next_float() > _grove_acceptance(context, candidate):
			continue
		if candidate.length() < spawn_clear:
			continue
		var crowded: bool = false
		for other: Vector2 in points:
			if candidate.distance_to(other) < min_spacing:
				crowded = true
		for other: Vector2 in blockers:
			if candidate.distance_to(other) < min_spacing:
				crowded = true
		if crowded:
			continue
		points.append(candidate)
	var relaxed: int = 0
	while points.size() < target:
		var candidate := Vector2(
			rng.range_float(-ZONE_HALF_EXTENT, ZONE_HALF_EXTENT),
			rng.range_float(-ZONE_HALF_EXTENT, ZONE_HALF_EXTENT))
		if candidate.length() < spawn_clear:
			continue
		points.append(candidate)
		relaxed += 1
	return {"points": points, "relaxed": relaxed}


## One bonus/stand plant into the same groves: same acceptance
## law, species spacing and min-radius kept, count promised
## by the uniform fallback if the field starves the quota.
static func _place_clustered(
	rng: WebRng, context: Dictionary, existing: Array[Vector2],
	min_spacing: float, min_radius: float, limit: float
) -> Vector2:
	var pack_relax: float = float(context.get("pack_relax", 0.0))
	var best_peak := Vector2.ZERO
	var best_peak_acceptance := -1.0
	for attempt in range(CLUSTER_MAX_ATTEMPTS_MULT):
		var candidate := Vector2(
			rng.range_float(-limit, limit),
			rng.range_float(-limit, limit))
		var roll: float = rng.next_float()
		var acceptance: float = _grove_acceptance(context, candidate)
		if candidate.length() < min_radius:
			continue
		# Grove-pack spacing: full species spacing in
		# clearings, tighter in grove hearts, so a grove
		# can fill instead of spacing itself back to
		# scatter. Census rows carry pack_relax 0.
		var effective_spacing: float = min_spacing \
			* (1.0 - pack_relax * acceptance)
		var crowded: bool = false
		for other: Vector2 in existing:
			if candidate.distance_to(other) < effective_spacing:
				crowded = true
		if crowded:
			continue
		if acceptance > best_peak_acceptance:
			best_peak_acceptance = acceptance
			best_peak = candidate
		if roll > acceptance:
			continue
		return candidate
	if pack_relax > 0.0 and best_peak_acceptance >= 0.0:
		# Starved quota fills at the best grove point seen,
		# never uniform-salted into a clearing, and counts
		# itself so tuning can see the valve engage.
		context["relaxed"] = int(context.get("relaxed", 0)) + 1
		return best_peak
	return _place(rng, existing, min_spacing, min_radius, limit)

## Species onto points (worldGen.ts assignSpecies): wild
## specialists pick first, each taking a weighted-random
## remaining point. Weight zero means cannot live here and
## is excluded while any legal point remains; the tiny floor
## applies only when no legal point is left, because the
## census is a promise.
static func _assign_census_species(
	points: Array[Vector2], census: Array[Dictionary],
	rng: WebRng, info: Dictionary
) -> Array[Dictionary]:
	var remaining: Array[Vector2] = points.duplicate()
	var ordered: Array[Dictionary] = census.duplicate()
	# Selection sort by far-near descending, stable for ties:
	# census tables are five rows, clarity beats cleverness.
	for i in range(ordered.size()):
		var best_index: int = i
		for j in range(i + 1, ordered.size()):
			var best_spread: float = float(ordered[best_index]["far"]) \
				- float(ordered[best_index]["near"])
			var spread: float = float(ordered[j]["far"]) \
				- float(ordered[j]["near"])
			if spread > best_spread:
				best_index = j
		if best_index != i:
			var held: Dictionary = ordered[i]
			ordered[i] = ordered[best_index]
			ordered[best_index] = held
	var dealt: Array[Dictionary] = []
	for def: Dictionary in ordered:
		for index in range(int(def["count"])):
			if remaining.is_empty():
				break
			var weights: Array[float] = []
			var any_legal: bool = false
			for point: Vector2 in remaining:
				var weight: float = maxf(
					_census_weight(def, point, info), 0.0)
				weights.append(weight)
				if weight > 0.0:
					any_legal = true
			var total: float = 0.0
			for i in range(weights.size()):
				if not any_legal:
					weights[i] = 0.0001
				total += weights[i]
			var roll: float = rng.next_float() * total
			var pick: int = 0
			while pick < weights.size() - 1 and roll > weights[pick]:
				roll -= weights[pick]
				pick += 1
			dealt.append({"def": def, "point": remaining[pick]})
			remaining.remove_at(pick)
	return dealt


## Distance affinity times biome fit (worldGen.ts
## distanceWeight x biomeWeightFactor, hybrid taking the
## better of its two families).
static func _census_weight(
	def: Dictionary, pos: Vector2, info: Dictionary
) -> float:
	var max_dist: float = sqrt(2.0) * ZONE_HALF_EXTENT
	var ramp: float = _smooth01(pos.length() / max_dist)
	var distance_weight: float = float(def["base_weight"]) * lerpf(
		float(def["near"]), float(def["far"]), ramp)
	var biomes: Array = def["biomes"]
	var factor: float = _biome_weight_factor(
		biomes, String(info["family"]))
	var hybrid: Dictionary = info["hybrid"]
	if not hybrid.is_empty():
		factor = maxf(factor, _biome_weight_factor(
			biomes, String(hybrid["secondary"])))
	return distance_weight * factor


static func _biome_weight_factor(biomes: Array, family: String) -> float:
	if biomes.has("*"):
		return 1.0
	if biomes.has(family):
		return BIOME_HOME_BONUS
	return 0.0


## Web stream seeding for census/grove jobs (worldGen.ts
## stream): spawn zone keeps legacy names, every other zone
## mixes its coordinates in with @. Identity and bonus
## streams below keep their established Godot forms.
static func _web_stream_seed(
	world_seed: String, stream_name: String, coords: Vector2i
) -> int:
	if coords == Vector2i.ZERO:
		return hash_text(world_seed + ":" + stream_name)
	return hash_text(
		world_seed + ":" + stream_name
		+ "@" + str(coords.x) + "," + str(coords.y))


static func _web_stream(
	world_seed: String, stream_name: String, coords: Vector2i
) -> WebRng:
	return WebRng.new(_web_stream_seed(world_seed, stream_name, coords))


## Web stream seeding: identity streams hash
## "seed:stream:zx,zz"; dealing streams hash "seed:stream@zx,zz".
static func _stream(world_seed: String, stream_name: String, coords: Vector2i, identity: bool) -> WebRng:
	if identity:
		return WebRng.new(hash_text(
			world_seed + ":" + stream_name + ":" + str(coords.x) + "," + str(coords.y)
		))
	return WebRng.new(hash_text(
		world_seed + ":" + stream_name + "@" + str(coords.x) + "," + str(coords.y)
	))
