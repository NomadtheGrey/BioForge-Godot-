class_name BioForgeHarvest
extends RefCounted
## Flora harvest yields — slice 8 batch 1.
##
## Provenance: extracted 2026-12-13 from the web flora table
## (src/game/flora/flora.ts: harvest + propagation +
## harvestWindow per species) and the glove rules in
## src/hooks/useToolInteractions.ts handleHarvestFlora.
## Census finding: the web computeHarvestYields switch (25
## bespoke cases) is fully shadowed — every switch species
## also carries a table harvest, and the table is read
## first. The table is the one truth; the 33 species with no
## table harvest take the switch default (dew_essence 2,
## yield-fertilized 4, + soft_fiber 1). The dead switch is
## not ported.
##
## The glove harvest (web numbers verbatim):
## - Plant must be harvest-ready; regrowth is
##   FLORA_MATURE_SECONDS = 120 s, growthStage 0 -> 5.
## - Window crops (5 species) refuse outside their hour:
##   phase within 0.09 of noon (0.5) or midnight (0), with
##   the species' own closedText as the tell. The solvent
##   is not gated (batch 2).
## - Yield + extras from the table; yield-fertilized plants
##   pay the fertilized count (fertilizer itself is batch 2;
##   the flag rides the plant record, default false).
## - Seed-bearers shed seed on the glove: 0-2 weighted
##   1/4-1/2-1/4; yield-fertilized shed 1-2. Piece species
##   shed nothing — taking their piece costs the plant,
##   which is the solvent's bargain. A species whose crop
##   IS its seed (bounce-shroom) is never double-counted.
## - Trimmings: every harvest yields basic_compost x1.
##
## Row format: species|propagation|yield_item|count|
##   fertilized_count|extras(item:count,...)|window_around|
##   closed_text. Propagation "seed" = seed-bearer; any
##   other string is the piece item that plants it (and
##   dissolving reclaims it); empty = wild-only.

const MATURE_SECONDS := 120.0 # web FLORA_MATURE_SECONDS
const WINDOW_TOLERANCE := 0.09 # web harvest-window gate

const HARVEST_ROWS: Array[String] = [
	"gulp_lily|seed|dew_essence|2|3|||",
	"waygrass|seed|soft_fiber|2|3|||",
	"flame_lily|seed|vibrant_petal|2|3|dew_essence:1||",
	"salt_daisy|seed|vibrant_petal|2|3|||",
	"compass_cress|seed|lodestone_sand|2|3|||",
	"ice_grass|seed|dew_essence|2|3|||",
	"field_cap|seed|basic_compost|2|3|glow_spore:1||",
	"frostcap|glow_spore|glow_spore|2|4|||",
	"haycap|seed|haycap|2|3|||",
	"coal_cap|seed|basic_compost|2|3|glow_spore:1||",
	"snow_morel|seed|snow_morel|2|3|||",
	"ink_cap|seed|ink_cap|2|3|||",
	"bonemoss|bonemoss|bonemoss|2|3|||",
	"listening_fern|seed|listening_frond|2|3|||",
	"snowbell|seed|ice_petal|2|3|||",
	"grave_vine|gravevine_flower|gravevine_flower|2|3|||",
	"saltroot|seed|saltroot_glass|2|3|||",
	"stormroot|seed|storm_fruit|2|3|||",
	"bog_lantern|seed|bog_light|1|2|||",
	"gale_grass|seed|gale_straw|2|3|||",
	"doorstep_rose|seed|vibrant_petal|2|3|||",
	"glyph_vine|glyph_leaf|glyph_leaf|2|3|||",
	"glowcap|glow_spore|glow_spore|2|4|||",
	"ash_puff|seed|ash_puff|2|3|||",
	"meadow_clover|seed|basic_compost|1|2|||",
	"vent_rose|seed|vent_petal|1|2|||",
	"stormcap|seed|stormcap|1|2|||",
	"anvil_cap|seed|anvil_bracket|1|2|||",
	"glass_fern|seed|glass_frond|1|2|||",
	"forge_bloom|seed|forge_petal|1|2|||",
	"ember_ivy|ember_leaf|ember_leaf|1|2|||",
	"frost_ivy|frost_leaf|frost_leaf|1|2|||",
	"mirror_reed|mirror_bloom|mirror_bloom|1|2|||",
	"rime_grass|seed|soft_fiber|1|2|||",
	"fang_fern|seed|basic_compost|1|2|||",
	"mirror_cap|glow_spore|glow_spore|1|2|||",
	"meltcap|seed|meltcap|1|2||midnight|In this light it is already half meltwater — the cap keeps only at midnight. Come back in the deep of the night.",
	"poolcap|seed|poolcap|1|2|||",
	"saltcap|seed|saltglass_shard|1|2|saltcap_heart:1||",
	"tomb_cap|seed|tomb_cap|1|2|||",
	"ring_cap|glow_spore|glow_spore|1|2|||",
	"veil_cap|seed|veil_cloth|1|2|||",
	"glass_cap|seed|glass_cap|1|2|||",
	"heart_shelf|seed|soft_fiber|1|2|||",
	"bone_puff|seed|bone_puff|1|2|||",
	"wind_puff|glow_spore|glow_spore|1|2|||",
	"door_cap|seed|door_cap|1|2|||",
	"glyph_cap|seed|basic_compost|1|2|||",
	"canopy_cup|seed|cup_water|1|2|||",
	"banner_vine|banner_fiber|banner_fiber|1|2|||",
	"charnel_bloom|seed|grave_pollen|1|2|||",
	"wrongbloom|seed|wrong_thread|1|2|||",
	"tumble_sage|seed|sage_leaf|1|2|||",
	"amber_bloom|seed|amber_bloom|1|1|||",
	"silt_rose|seed|silt_petal|1|2|||",
	"ghost_orchid|seed|ghost_bloom|1|2|||",
	"thaw_rose|seed|thaw_bloom|1|2|||",
	"dust_rose|seed|dust_petal|1|2|||",
	"obsidian_rose|seed|obsidian_petal|1|2|||",
	"hedge_rose|seed|hedge_hip|1|2|||",
	"raincatcher|||0|0|||",
	"tending_vine||tending_cutting|1|2|||",
	"hearthroot|seed|hearth_bloom|1|2|||",
	"puffbell|puff_spore|puff_spore|1|2|||",
	"arch_tree|||0|0|||",
	"smoke_tree|smoke_heart|smoke_heart|1|1|||",
	"lightcreep|creep_sheet|creep_sheet|1|2|||",
	"zot_star||star_glass|1|2|||",
	"grabvine||living_thread|1|1|||",
	"maw_bloom|||0|0|||",
	"quiver_cap|quiver_gel|quiver_gel|1|2|||",
	"balloon_vine|seed|pod_bladder|1|2|||",
	"noonflower|noon_seed|noon_seed|1|2||noon|The head is shut fast — it opens for one hour at true noon, in all weathers, and the meadow keeps the appointment. Come back at midday.",
	"lambswool|lambswool|lambswool|1|2|||",
	"spore_fern|seed|basic_compost|2|3|||",
	"coalwood|seed|coalwood_timber|1|1|||",
	"aurora_vine|aurora_cord|aurora_cord|1|2|||",
	"bridge_moss|||0|0|||",
	"canopy_orchid|seed|canopy_bloom|1|2|||",
	"rib_grass|rib_seed|rib_seed|1|2|||",
	"kite_flower|seed|kite_bud|1|2|||",
	"guest_flower|||0|0|||",
	"clock_bloom|seed|clock_petal|1|2|||",
	"roadweed|seed|roadweed_leaf|1|2|||",
	"bog_jelly|bog_jelly|bog_jelly|1|2|||",
	"reed_rust|||0|0|||",
	"salt_jelly|salt_jelly|salt_jelly|1|2|||",
	"ice_shelf|seed|ice_shelf|1|2|||",
	"root_cup|seed|cup_water|1|1|||",
	"marrow_mold|seed|marrow_earth|1|2|||",
	"static_cap|seed|static_cap|1|2|||",
	"hearth_cap|seed|hearth_cap|1|2|||",
	"bed_cap|seed|bed_cap|1|2|||",
	"path_puff|seed|path_puff|1|2|||",
	"dew_mold|||0|0|||",
	"scar_cap|seed|scar_cap|1|2|||",
	"drift_mold|||0|0|||",
	"glass_mold|||0|0|||",
	"strike_cap|seed|strike_cap|1|2|||",
	"dune_cap|seed|dune_cap|1|2|||",
	"basin_puff|seed|basin_puff|1|1|||",
	"thaw_jelly|thaw_jelly|thaw_jelly|1|2|||",
	"prism_cap|seed|prism_gill|1|1|||",
	"still_cap|seed|still_cap|1|2|||",
	"fang_shelf|seed|fang_shelf|1|2|||",
	"song_cap|||0|0|||",
	"canopy_cap|seed|canopy_cap|1|2|||",
	"gloom_cap|seed|gloom_cap|1|2|||",
	"fall_shelf|||0|0|||",
	"row_cap|seed|row_cap|1|2|||",
	"wild_cap|seed|wild_cap|1|2|||",
	"dust_cap|seed|dust_cap|1|2|||",
	"marrow_cap|seed|marrow_cap|1|2|||",
	"rib_cap|seed|rib_cap|1|2|||",
	"scald_cap|seed|scald_cap|1|2|||",
	"compost_cap|seed|compost_cap|1|2|||",
	"brine_cap|seed|brine_cap|1|2|||",
	"iron_cap|seed|iron_cap|1|2|||",
	"hedge_cap|seed|hedge_cap|1|2|||",
	"sun_cap|seed|sun_cap|1|2||noon|The cap is shut — it opens at noon and closes by two, and the pans keep the deadline. Come back at the height of the day, at a run.",
	"mist_cap|seed|mist_cap|1|2|||",
	"tool_cap|seed|tool_foam|1|2|||",
	"sail_cap|||0|0|||",
	"night_cap|seed|night_cap|1|2||midnight|By day the cap is down and the pantry is shut — it fruits at midnight, picked by lantern. Come back in the dark hours.",
	"storm_mold|||0|0|||",
	"dark_cap|seed|dark_cap|1|2|||",
	"husk_cap|seed|husk_cap|1|2|||",
	"shell_cap|seed|shell_cap|1|2|||",
	"trail_cap|seed|trail_cap|1|1|||",
	"sweet_cap|seed|sweet_cap|1|2|||",
	"great_puff|seed|great_puff|1|1|||",
	"rust_cap|seed|rust_cap|1|2|||",
	"answer_tree|||0|0|||",
	"greeting_cap|seed|greeting_cap|1|2|||",
	"relic_tree|seed|relic_fruit|1|1|||",
	"ironwood|seed|ironwood|1|1|||",
	"glare_vine|||0|0|||",
	"marrow_vine|marrow_bloom|marrow_bloom|1|2|||",
	"row_moss|||0|0|||",
	"prism_moss|||0|0|||",
	"gloam_fern|seed|gloam_frond|1|2|||",
	"flood_fern|seed|flood_ribbon|1|2|||",
	"ice_bloom|seed|ice_bloom|1|1|||",
	"ripple_bell|seed|ripple_bell|1|2|||",
	"night_candle|seed|night_wax|1|2||midnight|By day it is only a promise — the candle blooms at midnight, and the wax renders from the bloom. Come back in the dark.",
	"scar_orchid|seed|scar_bloom|1|1|||",
	"ashveil|||0|0|||",
	"chime_reed|chime_straw|chime_straw|1|2|||",
	"sky_lily|||0|0|||",
	"fall_orchid|||0|0|||",
	"deck_flower|||0|0|||",
	"feral_rose|feral_cutting|feral_cutting|1|1|||",
	"bone_orchid|seed|bone_bloom|1|2|||",
	"marrow_reed|||0|0|||",
	"pale_sedge|||0|0|||",
	"snow_cress|||0|0|||",
	"scald_fern|seed|scald_frond|1|2|||",
	"mulch_rose|seed|mulch_petal|1|2|||",
	"brine_rose|seed|brine_bloom|1|1|||",
	"frost_reed|||0|0|||",
	"snow_shelf|||0|0|||",
	"sump_cap|seed|sump_cap|1|2|||",
	"grave_puff|seed|grave_puff|1|2|||",
	"salt_mold|||0|0|||",
	"ash_mold|||0|0|||",
	"nest_cap|||0|0|||",
	"frost_mold|||0|0|||",
	"steam_cap|seed|steam_cap|1|2|||",
	"valley_heart|||0|0|||",
	"mother_grove|||0|0|||",
	"first_tree|||0|0|||",
	"lake_jelly|lake_jelly|lake_jelly|1|2|||",
	"lantern_fern|seed|soft_fiber|2|5|dew_essence:1||",
	"bell_bloom|seed|dew_essence|2|4|soft_fiber:1||",
	"petal_mill|seed|vibrant_petal|3|6|sweet_nectar:2||",
	"sap_weaver|seed|resin_sap|3|6|||",
	"snap_trap|seed|carapace_scale|1|1|||",
	"ribbon_moss|ribbon_moss|ribbon_moss|2|3|dew_essence:1||",
	"mouth_vine|mouth_vine|mouth_vine|2|3|soft_fiber:1||",
	"antenna_shroom|glow_spore|glow_spore|2|4|dew_essence:1||",
	"visor_shroom|glow_spore|basic_compost|2|3|glow_spore:1||",
	"shelf_shroom|glow_spore|soft_fiber|2|4|basic_compost:1||",
	"glow_fungus|glow_spore|glow_spore|2|4|dew_essence:1||",
	"glow_spore_cluster|glow_spore|glow_spore|2|4|dew_essence:1||",
	"echo_reed|resonant_reed|resonant_reed|2|4|dew_essence:1||",
	"cinder_bloom|resin_sap|resin_sap|2|3|dew_essence:1||",
	"obsidian_bloom||obsidian_shard|2|3|dew_essence:1||",
	"prism_reed|saltglass_shard|saltglass_shard|2|3|dew_essence:1||",
	"rime_spire||nevermelt_ice|2|3|dew_essence:1||",
	"heartroot|heartwood|heartwood|2|3|soft_fiber:1||",
	"dusk_grass|seed|soft_fiber|2|3|dew_essence:1||",
	"heartbloom||heart_sap|1|2|dew_essence:2||",
	"stormcatcher|fulgurite_shard|fulgurite_shard|2|3|dew_essence:1||",
	"gravebloom|seed|bone_meal|2|3|dew_essence:1||",
	"precursor_bloom|seed|living_thread|2|3|dew_essence:1||",
	"mirror_lily|seed|dew_essence|3|5|resonant_reed:1||",
	"bounce_shroom|seed|seed_bounce_shroom|1|2|dew_essence:1||",
	"sunshard_cluster||sunshard|2|4|dew_essence:1||",
	"prism_cluster||prismatic_core|1|2|||",
]

static var _table: Dictionary = {}


static func table() -> Dictionary:
	if not _table.is_empty():
		return _table
	for row: String in HARVEST_ROWS:
		var f := row.split("|")
		var extras: Array = []
		if not f[5].is_empty():
			for pair: String in f[5].split(","):
				var bits := pair.split(":")
				extras.append([bits[0], int(bits[1])])
		_table[f[0]] = {
			"propagation": f[1], "item": f[2],
			"count": int(f[3]), "fertilized_count": int(f[4]),
			"extras": extras, "window": f[6],
			"closed_text": f[7],
		}
	return _table


static func def_of(species: String) -> Dictionary:
	return table().get(species, {})


## The item a species is planted with (web propaguleItemOf):
## seed_<species> for seed-bearers, its piece item for the
## rest, "" when wild-only.
static func propagule_item_of(species: String) -> String:
	var route := String(def_of(species).get("propagation", ""))
	if route == "seed":
		return "seed_" + species
	return route


static func propagates_by_seed(species: String) -> bool:
	return String(def_of(species).get("propagation", "")) == "seed"


## Window gate (web): "" when the crop may be taken at this
## sky phase, else the species' closedText refusal.
static func window_refusal(species: String, phase: float) -> String:
	var def := def_of(species)
	var around := String(def.get("window", ""))
	if around.is_empty():
		return ""
	var dist := absf(phase - 0.5)
	if around != "noon":
		dist = minf(phase, 1.0 - phase)
	if dist > WINDOW_TOLERANCE:
		return String(def.get("closed_text", ""))
	return ""


## What one glove harvest collects: [[item_id, count], ...]
## merged like the web ledger (yield + extras + seed roll +
## trimmings). rng is the caller's stream so tests can seed
## the seed roll; production passes a live generator.
static func yields_for(
	species: String, fertilized: bool, rng: RandomNumberGenerator
) -> Array:
	var def := def_of(species)
	var collected: Dictionary = {}
	# The web switch default for table-less species; the
	# table row overrides it whole when one stands.
	var yield_item := "dew_essence"
	var yield_count := 2
	var extras: Array = [["soft_fiber", 1]]
	if fertilized:
		yield_count = 4
	if not String(def.get("item", "")).is_empty():
		yield_item = String(def["item"])
		yield_count = int(def["count"])
		if fertilized:
			yield_count = int(def["fertilized_count"])
		extras = def["extras"]
	collected[yield_item] = int(collected.get(yield_item, 0)) \
		+ yield_count
	for extra: Array in extras:
		collected[String(extra[0])] = \
			int(collected.get(String(extra[0]), 0)) + int(extra[1])
	if propagates_by_seed(species):
		var seed_item := propagule_item_of(species)
		if not seed_item.is_empty() and seed_item != yield_item:
			var roll := 0
			if fertilized:
				roll = 1 + rng.randi_range(0, 1)
			if not fertilized:
				var luck := rng.randf()
				roll = 1
				if luck < 0.25:
					roll = 0
				if luck >= 0.75:
					roll = 2
			if roll > 0:
				collected[seed_item] = \
					int(collected.get(seed_item, 0)) + roll
	collected["basic_compost"] = \
		int(collected.get("basic_compost", 0)) + 1
	var out: Array = []
	for item_id: String in collected.keys():
		out.append([item_id, int(collected[item_id])])
	return out
