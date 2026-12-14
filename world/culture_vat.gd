class_name BioForgeCultureVat
extends RefCounted
## The Culture Vat — slice 8 batch 6.
##
## Fauna never respawn: a zone's cast is dealt once and
## removals persist. Renewal is a player act — grow the
## creature again from its Sample. This module is the whole
## rulebook ported from web game/structures/vat.ts +
## broths.ts + hooks/useVat.ts: soup bands by home country,
## tier gates, signature shards, broth fermentation and
## biases, and the timestamp law (Adam, 2026-10-19: "A tick
## timer is a promise the zone must stay loaded to keep; a
## timestamp is a promise the world keeps on its own.").
##
## Record shape on the structure entity (per-piece state,
## parked whole by batch 5's serializer):
## vat = {tier, gestating?: {species, progress, total,
## anchor_ms}, broth?: {gel_id, fermented, anchor_ms}}.
## Progress/fermented are BASES banked at anchor_ms; reads
## compute the effective value, touches re-anchor. A record
## with no anchor (older shape) reads its carried base with
## no jump and no loss — the first touch banks now.
##
## One honest divergence from web code, toward web's own
## comments: useVat never calls touchVat, so loading or
## pouring a bog broth mid-gestation would reprice the whole
## elapsed span at the new pace. Here load/remove touch
## first, closing the old span honestly (broths.ts says
## exactly that); numbers are unchanged.

const BAND_ORDER: Array[String] = ["common", "wild", "strange"]
const TIER_NAMES: Array[String] = [
	"Culture Vat", "Deep Culture Vat", "Genesis Vat"]
const TIER_LINES: Array[String] = [
	"A young culture — common country can grow here.",
	"A rich culture — the wild country, and anything that hunts.",
	"A deep, strange culture — even the wild country can grow here.",
]
const BAND_LABELS := {
	"common": "Common country",
	"wild": "Wild country",
	"strange": "Strange country",
}
# Gestation seconds by band (web VAT_GESTATION_SECONDS):
# half / three-quarters / a full 500 s Sol-cycle in web's
# comment; Godot's day is 600 s, the seconds stay web's.
const GESTATION_SECONDS := {
	"common": 250.0, "wild": 375.0, "strange": 500.0}
const CYCLE_LABELS := {
	250: "about half a Sol-cycle",
	375: "about three-quarters of a Sol-cycle",
	500: "a full Sol-cycle",
}
# Soup besides the sample (web VAT_SOUP).
const SOUP := {
	"common": [["basic_compost", 1], ["dew_essence", 2]],
	"wild": [["bio_pellet", 1], ["dew_essence", 2],
		["resin_sap", 1]],
	"strange": [["bio_pellet", 1], ["dew_essence", 2],
		["living_thread", 1]],
}
# The strange band's signature shard: first home family
# that has one (web VAT_SIGNATURE_SHARD).
const SIGNATURE_SHARD := {
	"saltglass": "saltglass_shard",
	"storm": "fulgurite_shard",
	"ember": "obsidian_shard",
	"frost": "nevermelt_ice",
}
# Family tiers (web biomes.ts): 0-1 common, 2 wild, 3 strange.
const FAMILY_TIER := {
	"meadow": 0, "wetland": 0, "fungal": 1, "rootwood": 1,
	"ember": 2, "saltglass": 2, "frost": 2, "precursor": 2,
	"bone": 2, "storm": 3, "living": 3,
}
const BAND_OF_TIER: Array[int] = [0, 0, 1, 2]
# Growth kits FROM a tier (web vatKitFor); tier 3 is the top.
const KIT_FOR_TIER := {1: "vat_kit_rich", 2: "vat_kit_deep"}

# Broths (web broths.ts): the GEL kind's membership, in the
# kind table's own order. No fire anywhere — the broth
# warms itself, and warmth IS the bias strength.
const BROTH_GELS: Array[String] = [
	"quiver_gel", "gloom_gel", "hush_gel", "bog_jelly",
	"salt_jelly", "thaw_jelly", "lake_jelly",
]
const BROTH_RIPE_SECONDS := 300.0
const GENTLENESS_RIPE_WARMTH := 0.8
const BROTH_PROMISE := {
	"salt_jelly": "A stronger hatchling — brine preserves, and the preserved come through hardier.",
	"thaw_jelly": "A quicker hatchling — the melt's refreshment in its feet.",
	"quiver_gel": "The quickest feet the table offers — the gel trembles, and so will the young.",
	"gloom_gel": "A freer shedder — what it sheds, it sheds sooner. (Only for creatures that shed.)",
	"lake_jelly": "A gentle hunter — IF it is a hunter, and IF the broth is ripe when it hatches. Released, it will not start what no one started.",
	"hush_gel": "A gentle hunter — IF it is a hunter, and IF the broth is ripe when it hatches. The quiet valley, in a young.",
	"bog_jelly": "A faster vat — the broth is a setting agent; the culture sets sooner as it warms.",
}
# Gel-material kinship (creatures chair's certified set):
# species made of the medium take any broth at full strength.
const GEL_MATERIAL: Array[String] = [
	"gloom_skitter", "spore_husk", "gloom_slug", "hush_hound",
	"sky_jelly", "mirror_jelly", "brine_jelly",
]
# Arrival-law refusals: the vat declines to manufacture
# what only ever arrives (web GESTATION_REFUSALS).
const GESTATION_REFUSALS := {
	"hearth_dog": "The vat will not grow a hearth dog — it arrives, or it doesn't. No sample in a jar changes that.",
	"hearth_wisp": "The vat will not grow a hearth wisp — it arrives, or it doesn't. The wisp is a visit, not a crop.",
}


## Which band a species gestates in (web vatBandFor): the
## highest home-family tier, hunters rise one band, a
## variant-gated species is always strange country.
static func band_for(species: String) -> String:
	var def := BioForgeSpeciesInteractionData.def_of(species)
	if def.is_empty():
		return "common"
	if not String(def["bonus_variant"]).is_empty():
		return "strange"
	var band := 0
	for family: String in def["bonus_biomes"]:
		var tier := int(FAMILY_TIER.get(family, 0))
		band = maxi(band, BAND_OF_TIER[tier])
	if bool(def["has_hunt"]):
		band = mini(2, band + 1)
	return BAND_ORDER[band]


## Full ingredient list, sample first (web
## vatIngredientsFor): soup plus the strange signature.
static func ingredients_for(species: String) -> Array:
	var band := band_for(species)
	var list: Array = [["sample_" + species, 1]]
	for line: Array in SOUP[band]:
		list.append([String(line[0]), int(line[1])])
	if band == "strange":
		var def := BioForgeSpeciesInteractionData.def_of(species)
		for family: String in def["bonus_biomes"]:
			var shard := String(SIGNATURE_SHARD.get(family, ""))
			if not shard.is_empty():
				list.append([shard, 1])
				break
	return list


## Everything the panel needs about one species.
static func plan_for(species: String) -> Dictionary:
	var band := band_for(species)
	return {
		"species": species,
		"band": band,
		"ingredients": ingredients_for(species),
		"seconds": float(GESTATION_SECONDS[band]),
		"vat_tier": BAND_ORDER.find(band) + 1,
	}


static func kit_for(tier: int) -> String:
	return String(KIT_FOR_TIER.get(tier, ""))


static func is_broth_gel(item_id: String) -> bool:
	return item_id in BROTH_GELS


static func is_gel_material(species: String) -> bool:
	return species in GEL_MATERIAL


## Warmth 0..1 (web brothWarmth): monotonic, plateaus.
static func broth_warmth(fermented_seconds: float) -> float:
	if fermented_seconds <= 0.0:
		return 0.0
	return minf(1.0, fermented_seconds / BROTH_RIPE_SECONDS)


## Effective fermented seconds at a wall-clock moment.
static func broth_fermented_effective(
	broth: Dictionary, now_ms: int
) -> float:
	var anchor := int(broth.get("anchor_ms", now_ms))
	return maxf(0.0, float(broth.get("fermented", 0.0))
		+ float(now_ms - anchor) / 1000.0)


## Stage label + line in the game's voice (web
## BROTH_STAGE_COPY; thresholds 0.15 / 0.45 / 0.8).
static func broth_stage(warmth: float) -> Dictionary:
	if warmth < 0.15:
		return {"id": "cold", "label": "Cold",
			"line": "Asleep — slick, inert, cold as a pond stone."}
	if warmth < 0.45:
		return {"id": "waking", "label": "Waking",
			"line": "The surface pearls with bubbles. Something is stirring down there."}
	if warmth < 0.8:
		return {"id": "warm", "label": "Warm",
			"line": "Warm to the wrist, breathing slow. The vat smells faintly of bread."}
	return {"id": "ripe", "label": "Ripe",
		"line": "Ripe — thick, busy, and warm all the way through. It smells of pond and fresh bread."}


## The certified bias table, warmth-scaled (web brothBias):
## cold is a whisper, ripe decides; gel-material kin take
## full strength always. Gentleness is binary and ripe-only.
static func broth_bias(
	species: String, gel_id: String, fermented_seconds: float
) -> Dictionary:
	var warmth := broth_warmth(fermented_seconds)
	if is_gel_material(species):
		warmth = 1.0
	var bias := {
		"vigor_mul": 1.0, "quickness_mul": 1.0,
		"shed_cadence_mul": 1.0, "gentle": false,
		"swift": false,
	}
	var rows := {
		"salt_jelly": ["vigor_mul", 1.0 + 0.3 * warmth],
		"thaw_jelly": ["quickness_mul", 1.0 + 0.15 * warmth],
		"quiver_gel": ["quickness_mul", 1.0 + 0.3 * warmth],
		"gloom_gel": ["shed_cadence_mul", 1.0 - 0.4 * warmth],
		"lake_jelly": ["gentle", warmth >= GENTLENESS_RIPE_WARMTH],
		"hush_gel": ["gentle", warmth >= GENTLENESS_RIPE_WARMTH],
		"bog_jelly": ["swift", true],
	}
	var row: Array = rows.get(gel_id, [])
	if not row.is_empty():
		bias[String(row[0])] = row[1]
	return bias


## bog_jelly's pace (web brothPaceMul): 1 cold, 1.43 ripe.
static func broth_pace_mul(warmth: float) -> float:
	return 1.0 + 0.43 * warmth


## Effective gestation progress (web
## gestationProgressEffective). The bog pace is linear
## within a span, so the span's integral is exactly the
## pace at its midpoint — no approximation, no drift.
static func gestation_progress_effective(
	gestating: Dictionary, broth: Dictionary, now_ms: int
) -> float:
	var total := float(gestating.get("total", 0.0))
	var progress := float(gestating.get("progress", 0.0))
	if progress >= total:
		return total
	var anchor := int(gestating.get("anchor_ms", now_ms))
	var elapsed_ms := maxi(0, now_ms - anchor)
	var pace := 1.0
	if String(broth.get("gel_id", "")) == "bog_jelly":
		var mid_fermented := broth_fermented_effective(
			broth, anchor + elapsed_ms / 2)
		pace = broth_pace_mul(broth_warmth(mid_fermented))
	return minf(total, progress + float(elapsed_ms) / 1000.0 * pace)


## Re-anchor a vat record in place: effective values become
## the new bases, banked now. Call wherever the vat is
## disturbed (broth load/remove); reads never write.
static func touch_vat(vat: Dictionary, now_ms: int) -> void:
	var broth: Dictionary = vat.get("broth", {})
	if not broth.is_empty():
		broth["fermented"] = broth_fermented_effective(broth, now_ms)
		broth["anchor_ms"] = now_ms
	var gestating: Dictionary = vat.get("gestating", {})
	if not gestating.is_empty():
		gestating["progress"] = gestation_progress_effective(
			gestating, broth, now_ms)
		gestating["anchor_ms"] = now_ms


static func _item_name(item_id: String) -> String:
	return String(BioForgeItemData.def_of(item_id).get(
		"name", item_id))


static func _species_name(species: String) -> String:
	return String(BioForgeSpeciesInteractionData.def_of(species)
		.get("name", species))


## Begin a gestation (web handleVatStart): every gate is
## checked BEFORE any item moves, so a refused start costs
## nothing. Returns {ok, title, body, extra_title/body for
## the gentle soft no-op}.
static func start_gestation(
	structure: Dictionary, species: String,
	inventory: BioForgeInventory, now_ms: int
) -> Dictionary:
	var vat: Dictionary = structure.get("vat", {"tier": 1})
	if not Dictionary(vat.get("gestating", {})).is_empty():
		return {"ok": false, "title": "The Vat Is Working",
			"body": "One gestation at a time — this culture is already growing something."}
	var refusal := String(GESTATION_REFUSALS.get(species, ""))
	if not refusal.is_empty():
		return {"ok": false, "title": "The Vat Declines",
			"body": refusal}
	var plan := plan_for(species)
	if int(vat.get("tier", 1)) < int(plan["vat_tier"]):
		var deepen := "deepened"
		if int(plan["vat_tier"]) == 2:
			deepen = "richened"
		return {"ok": false,
			"title": "The Culture Is Too Shallow",
			"body": "A " + _species_name(species) + " needs a "
				+ deepen + " vat — apply the next growth kit first."}
	for line: Array in plan["ingredients"]:
		if inventory.count_of(String(line[0])) < int(line[1]):
			return {"ok": false,
				"title": "The Soup Is Incomplete",
				"body": "Still needed: " + str(int(line[1]))
					+ "x " + _item_name(String(line[0])) + "."}
	# The gloom hard refusal: its whole gift is to the
	# shedding — for a creature that sheds nothing the gel
	# would be eaten for nothing, so the GESTATION refuses
	# and the broth stays loaded, warm and waiting.
	var broth: Dictionary = vat.get("broth", {})
	var def := BioForgeSpeciesInteractionData.def_of(species)
	if String(broth.get("gel_id", "")) == "gloom_gel" \
			and String(def.get("byproduct_item", "")).is_empty():
		return {"ok": false, "title": "The Broth Objects",
			"body": "A gloom broth's gift is to the shedding — and a "
				+ _species_name(species)
				+ " sheds nothing. Pour the broth out first, or grow a creature that sheds."}
	for line: Array in plan["ingredients"]:
		inventory.deduct(String(line[0]), int(line[1]))
	vat["gestating"] = {
		"species": species, "progress": 0.0,
		"total": float(plan["seconds"]), "anchor_ms": now_ms,
	}
	structure["vat"] = vat
	var result := {"ok": true, "title": "Gestation Begins",
		"body": "The vat drinks the " + _species_name(species)
			+ " sample and closes over it. Something is growing."}
	# The gentle soft no-op, said honestly: the gestation
	# runs — the broth is the player's, spent knowingly.
	var gel_id := String(broth.get("gel_id", ""))
	if gel_id in ["lake_jelly", "hush_gel"]:
		var no_hunt := not bool(def.get("has_hunt", false))
		var provoked := bool(def.get("hunt_provoked_only", false))
		if no_hunt or provoked:
			var why := "no hunter at all"
			if provoked:
				why = "already gentle unless provoked"
			result["extra_title"] = "A Quiet Honesty"
			result["extra_body"] = "The " + _item_name(gel_id) \
				+ " will change little for a " \
				+ _species_name(species) + " — it is " + why \
				+ ", and gentleness is a hunter's gift."
	return result


## Apply the next growth kit (web handleVatUpgrade): the
## vat deepens in place; a running gestation is never
## disturbed by the deepening.
static func upgrade_vat(
	structure: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var vat: Dictionary = structure.get("vat", {"tier": 1})
	var tier := int(vat.get("tier", 1))
	var kit := kit_for(tier)
	if kit.is_empty():
		return {"ok": false, "title": "The Culture Is Deep",
			"body": "This vat already grows strange country. There is no deeper kit."}
	if not inventory.deduct(kit, 1):
		return {"ok": false, "title": "Growth Kit Needed",
			"body": "Deepening this vat takes a " + _item_name(kit)
				+ " from the pouch."}
	vat["tier"] = tier + 1
	structure["vat"] = vat
	var body := "The vat goes deep and strange — the wild country can grow here now."
	if tier + 1 == 2:
		body = "The vat richens — wild-country creatures, and anything that hunts, can grow here now."
	return {"ok": true, "title": "The Culture Deepens",
		"body": body}


## Load a broth (web handleVatBrothLoad): one gel, cold at
## loading, anchored now; it keeps fermenting between
## gestations — pour early and let it think.
static func load_broth(
	structure: Dictionary, gel_id: String,
	inventory: BioForgeInventory, now_ms: int
) -> Dictionary:
	var vat: Dictionary = structure.get("vat", {"tier": 1})
	if not Dictionary(vat.get("broth", {})).is_empty():
		return {"ok": false, "title": "The Broth Is Set",
			"body": "One broth at a time — pour out the old one first."}
	if not is_broth_gel(gel_id):
		return {"ok": false, "title": "Not a Broth Gel",
			"body": "The side dish takes gels — " + _item_name(gel_id)
				+ " would only sit there."}
	if not inventory.deduct(gel_id, 1):
		return {"ok": false, "title": "No Gel in Pouch",
			"body": "The broth slot wants a " + _item_name(gel_id)
				+ " the pouch does not hold."}
	touch_vat(vat, now_ms)
	vat["broth"] = {"gel_id": gel_id, "fermented": 0.0,
		"anchor_ms": now_ms}
	structure["vat"] = vat
	return {"ok": true, "title": "The Broth Is Poured",
		"body": "The " + _item_name(gel_id)
			+ " settles into the vat's side dish — "
			+ String(broth_stage(0.0)["line"])
			+ " No fire: it will warm itself."}


## Pour a broth out (web handleVatBrothRemove): the gel
## returns, the culture does not — warmth is poured away.
## Overflow lines ride back for main's pouch gain.
static func remove_broth(
	structure: Dictionary, inventory: BioForgeInventory,
	now_ms: int
) -> Dictionary:
	var vat: Dictionary = structure.get("vat", {"tier": 1})
	var broth: Dictionary = vat.get("broth", {})
	if broth.is_empty():
		return {"ok": false, "title": "The Side Dish Is Empty",
			"body": "There is no broth to pour out."}
	touch_vat(vat, now_ms)
	var gel_id := String(broth["gel_id"])
	vat.erase("broth")
	structure["vat"] = vat
	var entered := inventory.add(gel_id, 1)
	var lines: Array = []
	if entered < 1:
		lines.append([gel_id, 1 - entered])
	return {"ok": true, "title": "The Broth Is Poured Out",
		"body": "The " + _item_name(gel_id)
			+ " comes back, but the culture goes with the dregs — the warmth is gone.",
		"lines": lines}


## Hatch (web handleVatHatch): the finished creature climbs
## out at the vat's side, imprinted — tamed from its first
## breath, following, carrying its granted name. The broth
## is drunk dry here; its biases stamp the hatchling. The
## caller spawns the returned entity into the record.
static func hatch(
	structure: Dictionary, now_ms: int, rng: RandomNumberGenerator
) -> Dictionary:
	var vat: Dictionary = structure.get("vat", {"tier": 1})
	var gestating: Dictionary = vat.get("gestating", {})
	var broth: Dictionary = vat.get("broth", {})
	if gestating.is_empty():
		return {"ok": false, "title": "Nothing Growing",
			"body": "The vat rests, empty and breathing."}
	var progress := gestation_progress_effective(
		gestating, broth, now_ms)
	if progress < float(gestating.get("total", 0.0)):
		return {"ok": false, "title": "Not Ready",
			"body": "The culture is working. The silhouette inside firms up as it grows — come back when it bobs, ready."}
	var species := String(gestating["species"])
	var def := BioForgeSpeciesInteractionData.def_of(species)
	var fermented := 0.0
	if not broth.is_empty():
		fermented = broth_fermented_effective(broth, now_ms)
	var bias := {"vigor_mul": 1.0, "quickness_mul": 1.0,
		"shed_cadence_mul": 1.0, "gentle": false, "swift": false}
	if not broth.is_empty():
		bias = broth_bias(species, String(broth["gel_id"]), fermented)
	# Bonus-spawn species carry their stats in the table;
	# classic census species ride web's sound middle value.
	var base_health := float(def.get("bonus_health", 0.0))
	if base_health <= 0.0:
		base_health = 60.0
	var base_speed := float(def.get("bonus_speed", 0.0))
	if base_speed <= 0.0:
		base_speed = 1.4
	var health := maxi(1, int(round(
		base_health * float(bias["vigor_mul"]))))
	var local: Vector2 = structure.get("local_position", Vector2.ZERO)
	var born := local + Vector2(1.4, 0.4)
	var entity := {
		"id": "fauna_vat_" + species + "_" + str(rng.randi()),
		"species": species,
		"name": _species_name(species),
		"custom_name": String(def.get("pet_name", species)),
		"local_position": born,
		"target": born,
		"rotation": 0.0,
		"scale": 1.0,
		"state": "following",
		"is_tamed": true,
		"tamed_by": "vat",
		"command": "follow",
		"speed": base_speed * float(bias["quickness_mul"]),
		"health": float(health),
		"max_health": float(health),
		"byproduct_timer": 0.0,
		"sample_timer": 0.0,
	}
	if bool(bias["gentle"]):
		entity["broth_gentle"] = true
	if float(bias["shed_cadence_mul"]) != 1.0:
		entity["shed_cadence_mul"] = float(bias["shed_cadence_mul"])
	var broth_name := ""
	if not broth.is_empty():
		broth_name = _item_name(String(broth["gel_id"]))
	structure["vat"] = {"tier": int(vat.get("tier", 1))}
	var body := "The vat irises open — a " + _species_name(species) \
		+ " climbs out, blinking, and falls in behind you. " \
		+ String(def.get("pet_name", species)) + " has arrived."
	if not broth_name.is_empty():
		body = "The vat irises open — a " + _species_name(species) \
			+ " climbs out, blinking, and falls in behind you. " \
			+ String(def.get("pet_name", species)) \
			+ " has arrived, and the " + broth_name \
			+ " broth is drunk dry — every living drop."
	return {"ok": true, "title": "It Hatches", "body": body,
		"entity": entity, "species": species}
