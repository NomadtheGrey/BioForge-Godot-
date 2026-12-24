class_name BioForgeSpeciesData
extends RefCounted
## Species dealing tables for conversion slice 4.
##
## Provenance: extracted 2026-12-13 from the web reference tables
## src/game/flora/flora.ts (199 flora/fungus defs, 174 with
## bonusGrow) and src/game/creatures/species.ts +
## speciesLate.ts (194 fauna defs, 186 with bonusSpawn). Only the
## dealing fields cross over here: affinities, gates, counts,
## spacing, speeds. Harvest/taming/hunt behavior belongs to later
## slices; the hunt flag survives only because the web distance
## gradient swells unprovoked-hunter counts (worldGen.ts).
##
## Row formats (pipe-delimited so the tables stay one line per
## species and diff cleanly):
## flora: id|name|kind|biomes|variant|hybrid|weather|pond|count|
##   min_radius|spacing|scale   (biomes "*" = all; hybrid "a,b")
## fauna: id|name|profile|biomes|variant|hybrid|weather|pond|
##   river|count|min_radius|spacing|speed|jitter|health|hunts
##
## Census tables are the web FLORA_CENSUS / FAUNA_CENSUS verbatim
## (worldGen.ts): the guaranteed starter multiset, affinity-gated
## outside the spawn zone.

const FLORA_CENSUS: Array[Dictionary] = [
	{"id": "lantern_fern", "count": 2, "base_weight": 0.28, "near": 1.8, "far": 0.25, "hazardous": false, "biomes": ["*"]},
	{"id": "bell_bloom", "count": 2, "base_weight": 0.22, "near": 1.2, "far": 0.8, "hazardous": false, "biomes": ["meadow", "wetland", "precursor"]},
	{"id": "petal_mill", "count": 2, "base_weight": 0.20, "near": 0.9, "far": 1.15, "hazardous": false, "biomes": ["meadow", "fungal", "rootwood", "living"]},
	{"id": "sap_weaver", "count": 1, "base_weight": 0.18, "near": 0.6, "far": 1.4, "hazardous": false, "biomes": ["fungal", "ember", "rootwood", "precursor"]},
	{"id": "snap_trap", "count": 1, "base_weight": 0.12, "near": 0.03, "far": 2.4, "hazardous": true, "biomes": ["wetland", "fungal"]},
]

const FAUNA_CENSUS: Array[Dictionary] = [
	{"id": "soft_puff", "count": 2, "base_weight": 0.45, "near": 1.6, "far": 0.35, "speed": 1.7, "jitter": 0.1, "health": 40, "biomes": ["meadow", "wetland", "rootwood", "living"]},
	{"id": "burrow_mouse", "count": 2, "base_weight": 0.35, "near": 1.0, "far": 1.0, "speed": 1.85, "jitter": 0.15, "health": 30, "biomes": ["*"]},
	{"id": "chitin_stalker", "count": 1, "base_weight": 0.20, "near": 0.03, "far": 2.6, "speed": 2.4, "jitter": 0.0, "health": 120, "biomes": ["ember", "fungal"]},
]

# Hybrid signature flora per secondary family (worldGen.ts
# SIGNATURE table): the margin's visible proof of the blend.
const HYBRID_SIGNATURE := {
	"meadow": "petal_mill", "wetland": "mirror_lily",
	"fungal": "antenna_shroom", "ember": "cinder_bloom",
	"saltglass": "prism_reed", "frost": "rime_spire",
	"rootwood": "heartroot", "precursor": "precursor_bloom",
	"bone": "gravebloom", "storm": "stormcatcher",
	"living": "dusk_grass",
}

const FLORA_ROWS: Array[String] = [
	"gulp_lily|Gulp Lily|flora|wetland|mirror_marsh|||0|3|10|4|1.1",
	"waygrass|Waygrass|flora|meadow,storm,bone,saltglass||||0|4|6|3|1.0",
	"flame_lily|Flame Lily|flora|ember||||0|3|10|4|1.0",
	"salt_daisy|Salt Daisy|flora|saltglass|saltglass_flats|||0|4|8|3|0.9",
	"compass_cress|Compass Cress|flora|storm|magnetic_dunes|||0|4|8|3|0.8",
	"ice_grass|Ice Grass|flora|frost|frost_singing|||0|4|8|3|1.0",
	"field_cap|Field Cap|fungus|fungal,rootwood,meadow,wetland||||0|4|6|3|1.0",
	"frostcap|Frostcap|fungus|fungal,frost||fungal,frost||0|3|10|4|1.2",
	"haycap|Haycap|fungus|meadow||||0|4|6|3|0.9",
	"coal_cap|Coal Cap|fungus|ember||||0|3|10|4|1.0",
	"snow_morel|Snow Morel|fungus|frost||||0|3|10|4|0.9",
	"ink_cap|Ink Cap|fungus|precursor||||0|3|10|4|1.0",
	"bonemoss|Bonemoss|flora|bone||||0|4|8|3|1.2",
	"listening_fern|Listening Fern|flora|living||||0|3|10|4|1.0",
	"snowbell|Snowbell|flora|frost||||0|3|10|4|0.9",
	"grave_vine|Grave Vine|flora|rootwood,bone||rootwood,bone||0|3|10|4|1.1",
	"saltroot|Saltroot|flora|saltglass,rootwood||saltglass,rootwood||0|2|14|8|1.5",
	"stormroot|Stormroot|flora|storm,living||storm,living||0|3|10|4|1.0",
	"bog_lantern|Bog Lantern|flora|wetland||||0|3|10|4|1.0",
	"gale_grass|Gale Grass|flora|storm|charged_flats|||0|4|8|3|1.1",
	"doorstep_rose|Doorstep Rose|flora|living||||0|3|10|4|0.9",
	"glyph_vine|Glyph Vine|flora|precursor||||0|3|10|4|1.0",
	"glowcap|Glowcap|fungus|fungal||||0|4|8|3|1.1",
	"ash_puff|Ash Puff|fungus|ember|ashen_drift|||0|3|10|4|0.9",
	"meadow_clover|Meadow Clover|flora|meadow||||0|5|6|2|0.6",
	"vent_rose|Vent Rose|flora|ember|ember_scar|||0|2|10|4|1",
	"stormcap|Stormcap|fungus|storm,fungal||storm,fungal||0|3|8|4|1",
	"anvil_cap|Anvil Cap|fungus|precursor||||0|2|10|5|1.1",
	"glass_fern|Glass Fern|flora|saltglass|obsidian_garden|||0|2|10|4|1",
	"forge_bloom|Forge Bloom|flora|ember,precursor||ember,precursor||0|2|10|4|1",
	"ember_ivy|Ember Ivy|flora|ember,living||ember,living||0|3|8|3|1",
	"frost_ivy|Frost Ivy|flora|living,frost||living,frost||0|3|8|3|1",
	"mirror_reed|Mirror Reed|flora|wetland|mirror_marsh|||0|3|8|3|1",
	"rime_grass|Rime Grass|flora|frost||||0|4|8|3|1",
	"fang_fern|Fang Fern|flora|frost|frost_fangs|||0|3|8|3|1",
	"mirror_cap|Mirror Cap|fungus|wetland|mirror_marsh|||0|3|8|3|0.9",
	"meltcap|Meltcap|fungus|fungal||||0|3|8|3|0.9",
	"poolcap|Poolcap|fungus|wetland||||0|3|8|4|1",
	"saltcap|Saltcap|fungus|fungal,saltglass||fungal,saltglass||0|2|10|4|1",
	"tomb_cap|Tomb Cap|fungus|fungal,precursor||fungal,precursor||0|2|10|5|0.9",
	"ring_cap|Ring Cap|fungus|meadow||||0|3|8|3|0.8",
	"veil_cap|Veil Cap|fungus|fungal||||0|3|8|3|0.9",
	"glass_cap|Glass Cap|fungus|saltglass|saltglass_prism|||0|2|10|4|1",
	"heart_shelf|Heart Shelf|fungus|rootwood||||0|2|12|6|1.4",
	"bone_puff|Bone Puff|fungus|bone||||0|3|8|3|0.9",
	"wind_puff|Wind Puff|fungus|storm||||0|3|8|4|0.9",
	"door_cap|Door Cap|fungus|living||||0|2|9|5|0.8",
	"glyph_cap|Glyph Cap|fungus|precursor||||0|2|10|4|0.9",
	"canopy_cup|Canopy Cup|flora|rootwood||||0|2|11|6|1.3",
	"banner_vine|Banner Vine|flora|storm||||0|3|9|4|1.1",
	"charnel_bloom|Charnel Bloom|fungus|bone,fungal||bone,fungal||0|2|10|5|1",
	"wrongbloom|Wrongbloom|flora|precursor|precursor_untended|||0|2|10|5|1",
	"tumble_sage|Tumble Sage|flora|meadow,storm||meadow,storm||0|3|9|4|0.9",
	"amber_bloom|Amber Bloom|flora|rootwood||||0|2|11|6|0.9",
	"silt_rose|Silt Rose|flora|wetland||||0|3|8|3|1",
	"ghost_orchid|Ghost Orchid|flora|fungal||||0|2|10|5|0.9",
	"thaw_rose|Thaw Rose|flora|saltglass|saltglass_thaw|||0|2|10|5|1",
	"dust_rose|Dust Rose|flora|bone||||0|3|9|4|1",
	"obsidian_rose|Obsidian Rose|flora|saltglass|obsidian_garden|||0|2|10|5|1",
	"hedge_rose|Hedge Rose|flora|meadow,rootwood||meadow,rootwood||0|3|8|3|1",
	"raincatcher|Raincatcher|flora|storm||||0|1|14|10|2.2",
	"tending_vine|Tending Vine|flora|precursor||||0|2|10|5|1.1",
	"hearthroot|Hearthroot|flora|living||||0|3|8|4|1",
	"puffbell|Puffbell|fungus|fungal||||0|3|8|3|1",
	"arch_tree|Arch Tree|flora|precursor,rootwood||precursor,rootwood||0|1|16|12|3.0",
	"smoke_tree|Smoke Tree|flora|ember,rootwood||ember,rootwood||0|2|11|6|1.8",
	"lightcreep|Lightcreep|flora|fungal||||0|2|9|5|1.2",
	"zot_star|Zot Star|flora|storm|charged_flats|||0|2|10|5|0.9",
	"grabvine|Grabvine|flora|living|hungry_valley|||0|2|10|5|1.1",
	"maw_bloom|Maw Bloom|flora|living|hungry_valley|||0|1|14|10|1.6",
	"quiver_cap|Quiver Cap|fungus|fungal||||0|2|9|4|1",
	"balloon_vine|Balloon Vine|flora|storm||||0|2|10|5|1.2",
	"noonflower|Noonflower|flora|meadow||||0|3|8|3|1",
	"lambswool|Lambswool|flora|meadow||||0|3|8|3|1",
	"spore_fern|Spore Fern|flora|fungal||||0|3|8|3|1",
	"coalwood|Coalwood|flora|ember||||0|2|11|6|1.8",
	"aurora_vine|Aurora Vine|flora|frost|frost_fangs|||0|2|10|5|1.1",
	"bridge_moss|Bridge Moss|flora|rootwood||||0|3|8|3|1.1",
	"canopy_orchid|Canopy Orchid|flora|rootwood||||0|2|10|5|0.9",
	"rib_grass|Rib Grass|flora|bone|leviathan_graveyard|||0|3|9|3|1",
	"kite_flower|Kite Flower|flora|storm||||0|2|10|5|1.1",
	"guest_flower|Guest Flower|flora|living||||0|3|8|3|0.9",
	"clock_bloom|Clock Bloom|flora|precursor||||0|2|10|5|0.9",
	"roadweed|Roadweed|flora|meadow,rootwood,fungal,wetland,bone,storm,saltglass||||0|3|7|3|0.8",
	"bog_jelly|Bog Jelly|fungus|wetland||||0|3|8|3|0.9",
	"reed_rust|Reed Rust|fungus|wetland||||0|3|8|3|0.9",
	"salt_jelly|Salt Jelly|fungus|saltglass||||0|2|9|4|0.9",
	"ice_shelf|Ice Shelf|fungus|frost|frost_fangs|||0|2|10|5|1",
	"root_cup|Root Cup|fungus|rootwood|rootwood_underroot|||0|3|8|3|0.9",
	"marrow_mold|Marrow Mold|fungus|bone|leviathan_graveyard|||0|2|10|5|0.9",
	"static_cap|Static Cap|fungus|storm|charged_flats|||0|3|8|3|0.9",
	"hearth_cap|Hearth Cap|fungus|living||||0|3|8|3|0.9",
	"bed_cap|Bed Cap|fungus|precursor||||0|3|8|3|0.9",
	"path_puff|Path Puff|fungus|meadow,rootwood,fungal,wetland,bone,storm,saltglass||||0|3|7|3|0.8",
	"dew_mold|Dew Mold|fungus|wetland,meadow,rootwood,fungal,living,precursor||||0|3|7|3|0.8",
	"scar_cap|Scar Cap|fungus|ember|ember_scar|||0|3|8|3|0.9",
	"drift_mold|Drift Mold|fungus|ember||||0|3|8|3|1",
	"glass_mold|Glass Mold|fungus|saltglass|obsidian_garden|||0|2|10|5|0.9",
	"strike_cap|Strike Cap|fungus|storm|charged_flats|||0|2|10|5|0.9",
	"dune_cap|Dune Cap|fungus|saltglass|magnetic_dunes|||0|2|10|5|0.9",
	"basin_puff|Basin Puff|fungus|storm||||0|2|10|5|1",
	"thaw_jelly|Thaw Jelly|fungus|saltglass|saltglass_thaw|||0|2|10|5|0.9",
	"prism_cap|Prism Cap|fungus|saltglass|saltglass_prism|||0|2|10|5|0.9",
	"still_cap|Still Cap|fungus|frost|frost_stillwhite|||0|2|10|5|0.9",
	"fang_shelf|Fang Shelf|fungus|frost|frost_fangs|||0|2|10|5|1",
	"song_cap|Song Cap|fungus|frost|frost_singing|||0|2|10|5|0.9",
	"canopy_cap|Canopy Cap|fungus|rootwood|rootwood_canopy|||0|2|10|5|0.8",
	"gloom_cap|Gloom Cap|fungus|rootwood|rootwood_underroot|||0|3|8|3|0.9",
	"fall_shelf|Fall Shelf|fungus|rootwood||||0|2|10|5|1.2",
	"row_cap|Row Cap|fungus|precursor||||0|3|9|4|0.9",
	"wild_cap|Wild Cap|fungus|precursor|precursor_untended|||0|3|9|4|1.1",
	"dust_cap|Dust Cap|fungus|bone||||0|3|9|4|0.9",
	"marrow_cap|Marrow Cap|fungus|bone||||0|2|10|5|0.9",
	"rib_cap|Rib Cap|fungus|bone|leviathan_graveyard|||0|2|10|5|0.9",
	"scald_cap|Scald Cap|fungus|wetland,ember||wetland,ember||0|2|10|5|0.9",
	"compost_cap|Compost Cap|fungus|meadow,fungal||meadow,fungal||0|3|9|4|0.9",
	"brine_cap|Brine Cap|fungus|wetland,saltglass||wetland,saltglass||0|2|10|5|0.9",
	"iron_cap|Iron Cap|fungus|ember,storm||ember,storm||0|2|10|5|0.9",
	"hedge_cap|Hedge Cap|fungus|meadow,rootwood||meadow,rootwood||0|3|9|4|0.9",
	"sun_cap|Sun Cap|fungus|meadow,saltglass||meadow,saltglass||0|2|10|5|0.9",
	"mist_cap|Mist Cap|fungus|wetland|mirror_marsh|||0|3|9|4|0.9",
	"tool_cap|Tool Cap|fungus|living||||0|2|10|5|0.9",
	"sail_cap|Sail Cap|fungus|storm||||0|2|10|5|1",
	"night_cap|Night Cap|fungus|meadow,rootwood,fungal,wetland,living||||0|3|9|4|0.9",
	"storm_mold|Storm Mold|fungus|storm,meadow,saltglass,ember||||0|3|9|4|1",
	"dark_cap|Dark Cap|fungus|rootwood,bone||||0|2|10|5|0.85",
	"husk_cap|Husk Cap|fungus|bone|leviathan_graveyard|||0|2|10|5|0.85",
	"shell_cap|Shell Cap|fungus|frost|frost_singing|||0|2|10|5|0.9",
	"trail_cap|Trail Cap|fungus|meadow,storm||meadow,storm||0|1|11|6|1.6",
	"sweet_cap|Sweet Cap|fungus|living||||0|2|10|5|0.9",
	"great_puff|Great Puff|fungus|meadow||||0|1|11|6|2",
	"rust_cap|Rust Cap|fungus|ember,storm||ember,storm||0|2|10|5|0.9",
	"answer_tree|Answer Tree|flora|rootwood,living||rootwood,living||0|1|11|6|1.8",
	"greeting_cap|Greeting Cap|fungus|fungal,living||fungal,living||0|2|10|5|0.9",
	"relic_tree|Relic Tree|flora|bone,precursor||bone,precursor||0|1|11|6|1.7",
	"ironwood|Ironwood|flora|ember,storm||ember,storm||0|1|11|6|1.7",
	"glare_vine|Glare Vine|flora|saltglass,living||saltglass,living||0|2|10|5|1.1",
	"marrow_vine|Marrow Vine|flora|bone,living||bone,living||0|2|10|5|1.1",
	"row_moss|Row Moss|flora|precursor||||0|3|9|4|1",
	"prism_moss|Prism Moss|flora|saltglass|saltglass_prism|||0|3|9|4|1",
	"gloam_fern|Gloam Fern|flora|rootwood|rootwood_underroot|||0|3|9|4|0.9",
	"flood_fern|Flood Fern|flora|wetland||||0|3|9|4|0.9",
	"ice_bloom|Ice Bloom|flora|precursor,frost||precursor,frost||0|1|11|6|0.9",
	"ripple_bell|Ripple Bell|flora|wetland|mirror_marsh|||0|2|10|5|0.9",
	"night_candle|Night Candle|flora|ember,meadow,storm,living||||0|2|10|5|1",
	"scar_orchid|Scar Orchid|flora|ember|ember_scar|||0|2|10|5|0.85",
	"ashveil|Ashveil|flora|ember||||0|3|9|4|1",
	"chime_reed|Chime Reed|flora|storm|charged_flats|||0|3|9|4|1",
	"sky_lily|Sky Lily|flora|storm||||0|2|10|5|0.9",
	"fall_orchid|Fall Orchid|flora|rootwood||||0|2|10|5|0.9",
	"deck_flower|Deck Flower|flora|rootwood||||0|3|9|4|0.8",
	"feral_rose|Feral Rose|flora|precursor|precursor_untended|||0|1|11|6|1",
	"bone_orchid|Bone Orchid|flora|bone||||0|2|10|5|0.9",
	"marrow_reed|Marrow Reed|flora|bone||||0|3|9|4|1",
	"pale_sedge|Pale Sedge|flora|bone|leviathan_graveyard|||0|3|9|4|0.9",
	"snow_cress|Snow Cress|flora|frost|frost_stillwhite|||0|3|9|4|0.8",
	"scald_fern|Scald Fern|flora|wetland,ember||wetland,ember||0|3|9|4|0.9",
	"mulch_rose|Mulch Rose|flora|meadow,fungal||meadow,fungal||0|2|10|5|1",
	"brine_rose|Brine Rose|flora|wetland,saltglass||wetland,saltglass||0|2|10|5|1",
	"frost_reed|Frost Reed|flora|wetland,frost||wetland,frost||0|3|9|4|1",
	"snow_shelf|Snow Shelf|fungus|frost,rootwood||frost,rootwood||0|2|10|5|1.1",
	"sump_cap|Sump Cap|fungus|wetland,fungal||wetland,fungal||0|3|9|4|0.9",
	"grave_puff|Grave Puff|fungus|bone,fungal||bone,fungal||0|2|10|5|1",
	"salt_mold|Salt Mold|fungus|saltglass,meadow,storm,ember||||0|3|9|4|1",
	"ash_mold|Ash Mold|fungus|ember,meadow,storm,saltglass||||0|3|9|4|1",
	"nest_cap|Nest Cap|fungus|rootwood|rootwood_canopy|||0|2|10|5|1.1",
	"frost_mold|Frost Mold|fungus|frost,rootwood,bone,wetland||||0|3|9|4|1",
	"steam_cap|Steam Cap|fungus|ember,frost||ember,frost||0|2|10|5|0.9",
	"valley_heart|Valley Heart|flora|living||||0|1|16|12|3.2",
	"mother_grove|Mother Grove|fungus|fungal||||0|1|16|12|3.0",
	"first_tree|First Tree|flora|rootwood||||0|1|16|12|3.2",
	"lake_jelly|Lake Jelly|fungus|wetland,frost||||1|2|0|6|1.2",
	"lantern_fern|Lantern Fern|flora|||||0|0|0|0|1",
	"bell_bloom|Bell-Bloom|flora|||||0|0|0|0|1",
	"petal_mill|Petal-Mill|flora|||||0|0|0|0|1",
	"sap_weaver|Sap-Weaver|flora|||||0|0|0|0|1",
	"snap_trap|Chittering Snap-Trap|flora|||||0|0|0|0|1",
	"ribbon_moss|Ribbon Moss|flora|rootwood,wetland||||0|3|10|4|1.0",
	"mouth_vine|Mouth-Vine|flora|wetland,fungal||||0|2|10|5|1.1",
	"antenna_shroom|Antenna Shroom|fungus|||||0|0|0|0|1",
	"visor_shroom|Visor Shroom|fungus|||||0|0|0|0|1",
	"shelf_shroom|Shelf Shroom|fungus|||||0|0|0|0|1",
	"glow_fungus|Glow Fungus|fungus|||||0|0|0|0|1",
	"glow_spore_cluster|Glow Spore Cluster|fungus|||||0|0|0|0|1",
	"echo_reed|Echo Reed|flora|||||0|0|0|0|1",
	"cinder_bloom|Cinder Bloom|flora|||||0|0|0|0|1",
	"obsidian_bloom|Obsidian Bloom|flora|||||0|0|0|0|1",
	"prism_reed|Prism Reed|flora|||||0|0|0|0|1",
	"rime_spire|Rime Spire|flora|||||0|0|0|0|1",
	"heartroot|Heartroot|flora|||||0|0|0|0|1",
	"dusk_grass|Duskgrass|flora|||||0|0|0|0|1",
	"heartbloom|Heartbloom|flora|||||0|0|0|0|1",
	"stormcatcher|Stormcatcher|flora|||||0|0|0|0|1",
	"gravebloom|Gravebloom|flora|||||0|0|0|0|1",
	"precursor_bloom|Precursor Bloom|flora|||||0|0|0|0|1",
	"mirror_lily|Mirror Lily|flora|||||0|0|0|0|1",
	"bounce_shroom|Bounce-Shroom|fungus|||||0|0|0|0|1",
	"sunshard_cluster|Sunshard Cluster|flora|||||0|0|0|0|1",
	"prism_cluster|Prism Cluster|flora|||||0|0|0|0|1",
]

const FAUNA_ROWS: Array[String] = [
	"soft_puff|Soft-Puff|grazer|||||0|0|0|0|0|0|0|0|0",
	"burrow_mouse|Burrow Mouse|rodent|||||0|0|0|0|0|0|0|0|0",
	"chitin_stalker|Chitin-Stalker|predator|||||0|0|0|0|0|0|0|0|1",
	"mirror_moth|Mirror Moth|drifter|||||0|0|0|0|0|0|0|0|0",
	"vesper_glider|Vesper Glider|glider|||||0|0|0|0|0|0|0|0|0",
	"scale_bear|Scale-Bear Guardian|grazer|rootwood||||0|0|1|16|12|0.8|0.05|420|0",
	"meadowback|Meadowback|grazer|meadow||||0|0|2|12|6|1.1|0.1|110|0",
	"pale_hare|Pale Hare|hare|meadow,frost||||0|0|2|10|4|2.9|0.2|25|0",
	"frost_vole|Frost Vole|rodent|frost,saltglass,bone||||0|0|2|8|3|1.9|0.15|20|0",
	"dew_gnat|Dew Gnat|insect|*||||0|0|3|6|3|2.6|0.4|5|0",
	"meadow_hopper|Meadow Hopper|insect|meadow||||0|0|3|8|3|2.2|0.3|5|0",
	"ember_newt|Ember Newt|amphibian|ember||||0|0|2|10|4|1.4|0.2|15|0",
	"glint_beetle|Glint Beetle|insect|saltglass||||0|0|2|8|3|1.8|0.2|8|0",
	"glow_grub|Glow Grub|insect|fungal||||0|0|3|8|2.5|0.5|0.05|8|0",
	"sedge_hen|Sedge Hen|bird|meadow,wetland||||0|0|2|10|4|1.7|0.15|20|0",
	"valley_goat|Valley Goat|grazer|meadow,living||||0|0|2|12|5|1.3|0.1|60|0",
	"rime_puff|Rime Puff|grazer|frost||||0|0|2|10|4|1.5|0.15|30|0",
	"gloom_slug|Gloom Slug|slug|rootwood||||0|0|2|10|4|0.4|0.05|25|0",
	"sun_lizard|Sun Lizard|lizard|ember,saltglass,meadow||||0|0|2|8|4|1.6|0.3|18|0",
	"mud_turtle|Mud Turtle|turtle|wetland,meadow,rootwood||||0|0|2|10|5|0.7|0.05|35|0",
	"bog_cow|Bog Cow|grazer|wetland,meadow||||0|0|2|12|6|0.9|0.05|130|0",
	"spore_stag|Spore Stag|grazer|fungal||||0|0|1|14|8|1.0|0.05|90|0",
	"hollow_hermit|Hollow Hermit|colony|fungal|fungal_hollow|||0|0|1|10|8|0.3|0.02|60|0",
	"rootfall_bear|Rootfall Bear|territorial|rootwood|rootwood_rootfall|||0|0|1|12|8|1.0|0.05|160|0",
	"mulch_beetle|Mulch Beetle|insect|meadow,fungal||||0|0|2|8|3|1.5|0.15|10|0",
	"brine_stilt|Brine Stilt|bird|wetland,saltglass||||0|0|2|10|5|1.1|0.05|30|0",
	"hello_frog|Hello Frog|amphibian|wetland,living||||0|0|3|8|3|2.4|0.3|12|0",
	"foam_frog|Foam Frog|amphibian|wetland,ember||||0|0|2|8|3|1.6|0.2|12|0",
	"mudskipper|Mudskipper|amphibian|wetland,saltglass||||0|0|2|8|3|1.8|0.2|10|0",
	"landfish|Landfish|amphibian|wetland||||0|0|1|12|6|1.1|0.1|30|0",
	"cinderhound|Cinderhound|predator|ember||||0|0|1|14|8|2.8|0.1|100|1",
	"shard_grazer|Shard Grazer|grazer|saltglass||||0|0|2|12|6|1.0|0.05|100|0",
	"frost_stag|Frost Stag|grazer|frost||||0|0|1|14|8|1.1|0.05|140|0",
	"glass_crab|Glass Crab|insect|saltglass|saltglass_flats|||0|0|2|10|4|1.6|0.25|25|0",
	"thawmole|Thawmole|rodent|saltglass|saltglass_thaw|||0|0|2|8|3|0.9|0.1|15|0",
	"prism_frog|Prism Frog|amphibian|saltglass|saltglass_prism|||0|0|2|8|3|2.2|0.3|8|0",
	"skull_ants|Skull Ants|colony|bone|leviathan_graveyard|||0|0|4|8|2|1.2|0.2|3|0",
	"dune_roller|Dune Roller|radial|storm|magnetic_dunes|||0|0|2|10|5|1.8|0.2|40|0",
	"boneback_tortoise|Boneback Tortoise|turtle|bone|bonefields|||0|0|1|12|8|0.35|0.02|150|0",
	"marrow_deer|Marrow Deer|grazer|bone|marrow_flats|||0|0|2|12|5|1.6|0.15|70|0",
	"kiln_star|Kiln Star|radial|ember,saltglass||||0|0|1|12|6|0.6|0.05|45|0",
	"fangwolf|Fangwolf|predator|frost|frost_fangs|||0|0|3|14|3|3.0|0.15|80|1",
	"salt_scorpion|Salt Scorpion|predator|saltglass||||0|0|1|12|6|1.5|0.1|55|1",
	"slag_serpent|Slag Serpent|serpent|ember||||0|0|1|14|8|2.4|0.1|95|1",
	"prism_cat|Prism Cat|predator|saltglass||||0|0|1|12|6|3.0|0.15|50|1",
	"fen_lurker|Fen Lurker|predator|wetland||||1|0|1|0|8|2.6|0.1|120|1",
	"hollow_widow|Hollow Widow|predator|fungal||||0|0|1|12|8|2.2|0.1|45|1",
	"sporeback|Sporeback|grazer|fungal||||0|0|1|14|8|1.1|0.05|160|1",
	"bonepicker|Bonepicker|glider|bone||||0|0|2|12|6|2.2|0.15|40|0",
	"storm_kite|Storm Kite|glider|storm||||0|0|1|14|8|2.6|0.2|35|0",
	"vent_drake|Vent Drake|flyer|ember||||0|0|1|14|8|2.8|0.15|55|1",
	"spire_bat|Spire Bat|flyer|frost|frost_fangs|||0|0|3|10|3|3.0|0.25|10|0",
	"dust_moth|Dust Moth|flyer|bone||||0|0|3|8|3|1.2|0.2|4|0",
	"pool_snapper|Pool Snapper|turtle|wetland||||1|0|1|0|8|1.4|0.1|85|1",
	"meadow_bull|Meadow Bull|territorial|meadow||||0|0|1|14|8|1.3|0.05|150|1",
	"canopy_sloth|Canopy Sloth|grazer|rootwood||||0|0|1|12|8|0.3|0.02|40|0",
	"crown_cat|Crown Cat|predator|rootwood|rootwood_canopy|||0|0|1|12|8|2.4|0.15|45|1",
	"path_beetle|Path Beetle|insect|precursor||||0|0|3|8|3|1.0|0.05|6|0",
	"gladhand|Gladhand|grazer|living|welcoming_valley|||0|0|1|10|6|1.1|0.05|45|0",
	"taster|Taster|serpent|living|hungry_valley|||0|0|1|10|6|0.9|0.05|40|0",
	"heartbearer|Heartbearer|grazer|living||||0|0|1|12|8|1.2|0.05|110|0",
	"dusk_grazer|Dusk Grazer|grazer|living||||0|0|2|10|5|1.0|0.05|55|0",
	"answer_deer|Answer Deer|grazer|living||||0|0|2|12|5|1.9|0.15|50|0",
	"edge_wren|Edge Wren|flyer|living||||0|0|3|8|3|2.6|0.25|6|0",
	"rainback|Rainback|drifter|meadow,wetland|||rain|0|0|2|8|4|0.5|0.05|12|0",
	"rime_owl|Rime Owl|flyer|frost,rootwood||frost,rootwood||0|0|1|12|8|2.2|0.1|26|0",
	"storm_crow|Storm Crow|flyer|storm,rootwood||storm,rootwood||0|0|3|10|4|2.9|0.2|18|0",
	"surge_runner|Surge Runner|bird|wetland,storm||wetland,storm||0|0|3|10|4|3.4|0.3|22|0",
	"hayfinch|Hayfinch|flyer|meadow,ember||meadow,ember||0|0|4|8|3|2.8|0.3|4|0",
	"root_otter|Root Otter|amphibian|wetland,rootwood||wetland,rootwood||1|0|2|10|5|2.3|0.2|30|0",
	"boiler_crab|Boiler Crab|territorial|wetland,ember||wetland,ember||0|0|2|10|6|1.9|0.1|40|1",
	"far_bat|Eave Bat|flyer|storm,precursor,living,fungal||||0|0|2|12|5|2.7|0.2|8|0",
	"thaw_mouse|Thaw Mouse|rodent|saltglass,frost,meadow||||0|0|3|8|3|2.0|0.25|5|0",
	"meal_moth|Meal Moth|glider|living||||0|0|2|8|4|1.4|0.15|5|0",
	"heart_beetle|Heart Beetle|insect|living||||0|0|3|8|3|1.8|0.2|6|0",
	"long_grazer|Long Grazer|grazer|meadow||||0|0|2|16|10|1.1|0.05|220|0",
	"harvest_shrew|Harvest Shrew|rodent|meadow||||0|0|2|8|5|2.8|0.3|6|0",
	"plain_vole|Plain Vole|rodent|meadow,bone,saltglass,storm||||0|0|3|8|3|1.9|0.2|8|0",
	"plainswift|Plainswift|flyer|meadow,saltglass,bone,storm||||0|0|3|10|4|3.6|0.3|6|0",
	"spore_wolf|Spore Wolf|predator|meadow,fungal||meadow,fungal||0|0|3|12|4|2.7|0.15|55|1",
	"rib_spider|Rib Spider|insect|bone|leviathan_graveyard|||0|0|2|10|5|1.7|0.15|20|0",
	"root_serpent|Root Serpent|serpent|rootwood|rootwood_underroot|||0|0|1|14|8|1.6|0.05|130|0",
	"second_tenant|Second Tenant|colony|precursor||||0|0|1|12|8|1.1|0.05|60|0",
	"sap_turtle|Sap Turtle|turtle|rootwood||||0|0|1|12|8|0.7|0.05|80|0",
	"ashpicker|Ashpicker|flyer|ember,bone||ember,bone||0|0|3|10|4|2.2|0.2|14|0",
	"grave_owl|Grave Owl|flyer|bone,frost||bone,frost||0|0|1|12|8|2.3|0.1|24|0",
	"zot_hopper|Zot Hopper|insect|storm|charged_flats|||0|0|3|8|3|2.6|0.25|14|0",
	"hedge_sparrow|Hedge Sparrow|flyer|meadow,rootwood,fungal,wetland||||0|0|3|7|3|2.2|0.2|6|0",
	"snow_finch|Snow Finch|flyer|frost,saltglass,bone,storm||||0|0|3|8|3|2.2|0.2|6|0",
	"winter_wren|Winter Wren|flyer|frost,saltglass,bone,storm||||0|0|2|8|4|2.0|0.2|6|0",
	"cinder_finch|Cinder Finch|flyer|ember,meadow,storm||||0|0|3|7|3|2.2|0.2|6|0",
	"fen_finch|Fen Finch|flyer|wetland,rootwood,meadow,fungal||||0|0|3|7|3|2.1|0.2|6|0",
	"ruin_sparrow|Ruin Sparrow|flyer|precursor,bone,rootwood,ember||||0|0|3|8|3|2.2|0.2|6|0",
	"field_crow|Field Crow|flyer|meadow,rootwood,fungal,wetland,bone,saltglass||||0|0|2|9|5|2.4|0.2|12|0",
	"moon_moth|Moon Moth|insect|meadow,ember,storm,living,fungal||||0|0|2|9|5|1.4|0.15|6|0",
	"dust_lizard|Dust Lizard|lizard|ember,saltglass,bone,meadow||||0|0|2|8|4|3.0|0.25|10|0",
	"sleet_frog|Sleet Frog|amphibian|frost,wetland,saltglass||||0|0|3|7|3|1.3|0.2|8|0",
	"frost_newt|Frost Newt|amphibian|wetland,frost||wetland,frost||0|0|2|9|4|1.2|0.1|12|0",
	"cinder_toad|Cinder Toad|amphibian|fungal,ember||fungal,ember||0|0|3|8|4|0.8|0.05|16|0",
	"rootborer|Rootborer|insect|rootwood|rootwood_canopy|||0|0|2|10|5|1.2|0.1|18|0",
	"fog_calf|Fog Calf|drifter|wetland||||0|0|2|10|6|1.0|0.1|30|0",
	"mote_swarm|Mote Swarm|colony|storm||||0|0|1|12|8|1.6|0.2|20|0",
	"guest_bird|Guest Bird|flyer|living||||0|0|2|9|5|2.2|0.2|8|0",
	"rib_walker|Rib Walker|insect|bone|leviathan_graveyard|||0|0|2|10|5|1.1|0.05|26|0",
	"pan_piper|Pan Piper|bird|meadow,saltglass||meadow,saltglass||0|0|3|8|4|2.0|0.2|10|0",
	"logback|Logback|slug|fungal,rootwood||fungal,rootwood||0|0|1|12|8|0.5|0.05|90|0",
	"driftmoth|Driftmoth|insect|storm,living,precursor,bone||||0|0|2|11|6|1.5|0.15|8|0",
	"stillmouth|Stillmouth|radial|wetland,rootwood||||0|0|2|10|6|0|0|40|0",
	"pale_grazer|Pale Grazer|grazer|meadow,bone||meadow,bone||0|0|3|10|5|1.6|0.1|70|0",
	"amber_snail|Amber Snail|slug|rootwood||||0|0|2|10|5|0.3|0.02|14|0",
	"sapwing|Sapwing|flyer|rootwood||||0|0|2|9|5|2.0|0.15|8|0",
	"vent_wisp|Vent Wisp|drifter|ember|ember_scar|||0|0|2|10|6|1.1|0.15|10|0",
	"brambleback|Brambleback|grazer|meadow,rootwood||meadow,rootwood||0|0|2|10|6|1.3|0.1|60|0",
	"static_crab|Static Crab|insect|storm,saltglass||storm,saltglass||0|0|2|9|5|1.6|0.15|30|0",
	"dust_hawk|Dust Hawk|flyer|bone||||0|0|1|12|8|2.6|0.15|26|0",
	"bonebreaker|Bonebreaker|predator|bone||||0|0|1|13|8|2.2|0.1|85|1",
	"zot_serpent|Zot Serpent|serpent|storm|charged_flats|||0|0|1|12|8|2.4|0.15|45|1",
	"ironjaw|Ironjaw|predator|ember,storm||ember,storm||0|0|1|13|8|1.5|0.05|160|1",
	"hoar_serpent|Hoar Serpent|serpent|frost,rootwood||frost,rootwood||0|0|1|13|8|1.7|0.05|90|0",
	"tumble_crab|Tumble Crab|insect|saltglass|magnetic_dunes|||0|0|2|9|5|2.4|0.2|22|0",
	"facet_beetle|Facet Beetle|insect|bone,saltglass||||0|0|3|8|3|1.4|0.15|12|0",
	"skull_hermit|Skull Hermit|grazer|bone|leviathan_graveyard|||0|0|2|10|5|1.0|0.1|18|0",
	"row_grazer|Row Grazer|grazer|meadow,precursor||meadow,precursor||0|0|3|9|4|1.5|0.1|65|0",
	"shardwing|Shardwing|flyer|saltglass|obsidian_garden|||0|0|2|10|6|2.2|0.15|14|0",
	"ironworm|Ironworm|insect|ember,storm||ember,storm||0|0|2|10|5|1.0|0.1|40|0",
	"driftworm|Driftworm|insect|frost|frost_stillwhite|||0|0|2|10|5|1.1|0.1|30|0",
	"ashswimmer|Ashswimmer|insect|ember||||0|0|2|10|5|1.4|0.15|22|0",
	"glass_snake|Glass Snake|serpent|saltglass,frost||saltglass,frost||0|0|1|12|8|1.9|0.1|20|0",
	"steam_eel|Steam Eel|serpent|ember,frost||ember,frost||0|0|1|12|8|1.8|0.1|24|0",
	"pan_lizard|Pan Lizard|lizard|saltglass||||0|0|3|8|3|2.2|0.2|10|0",
	"seep_midge|Seep Midge|insect|frost||||0|0|4|8|2|1.6|0.25|3|0",
	"spiral_moth|Spiral Moth|flyer|precursor||||0|0|2|9|5|1.8|0.15|8|0",
	"threshold_hound|Threshold Hound|predator|living||||0|0|1|12|8|2.0|0.1|55|0",
	"saltpicker|Saltpicker|flyer|saltglass,bone||saltglass,bone||0|0|2|10|6|2.1|0.15|16|0",
	"marrow_leech|Marrow Leech|slug|wetland,bone||wetland,bone||0|0|2|10|5|0.9|0.1|35|0",
	"hearth_wisp|Hearth Wisp|drifter|*||||0|0|1|12|8|1.2|0.15|6|0",
	"relay_wisp|Relay Wisp|drifter|precursor,storm||precursor,storm||0|0|1|13|8|1.7|0.05|8|0",
	"gap_moth|Gap Moth|flyer|precursor,storm||||0|0|1|13|8|2.0|0.15|8|0",
	"deck_weaver|Deck Weaver|insect|rootwood||||0|0|2|10|6|1.5|0.15|14|0",
	"lake_glider|Lake Glider|insect|frost|frost_singing|||0|0|2|11|6|2.6|0.15|18|0",
	"frost_fisher|Frost Fisher|flyer|frost||||0|0|2|11|6|2.2|0.15|20|0",
	"ash_lark|Ash Lark|flyer|ember,meadow,storm,saltglass||||0|0|3|9|4|2.3|0.15|10|0",
	"reedbird|Reedbird|flyer|wetland,rootwood,fungal,meadow||||0|0|3|9|4|2.1|0.15|10|0",
	"storm_thrush|Storm Thrush|flyer|meadow,fungal,rootwood,storm||||0|0|3|9|4|2.2|0.15|9|0",
	"blizzard_kite|Blizzard Kite|flyer|storm,frost||storm,frost||0|0|2|11|6|2.5|0.15|15|0",
	"shard_moth|Shard Moth|flyer|saltglass,precursor||saltglass,precursor||0|0|1|12|8|1.9|0.1|9|0",
	"walking_root|Walking Root|grazer|living||||0|0|1|12|8|0.7|0.05|45|0",
	"scaldback|Scaldback|turtle|wetland,ember||wetland,ember||0|0|2|10|6|1.1|0.1|45|0",
	"row_tender|Row Tender|insect|precursor||||0|0|1|12|8|1.3|0.1|40|0",
	"feral_tender|Feral Tender|territorial|precursor|precursor_untended|||0|0|1|12|8|1.6|0.1|55|1",
	"blink_hare|Blink Hare|rodent|precursor,storm||||0|0|1|13|8|3.4|0.2|10|0",
	"sky_jelly|Sky Jelly|drifter|storm||||0|0|2|11|6|1.0|0.1|12|0",
	"hearth_dog|Hearth Dog|grazer|||||0|0|0|0|0|0|0|0|0",
	"false_greeter|False Greeter|grazer|living,precursor||living,precursor||0|0|1|13|8|1.2|0.1|25|0",
	"storm_roc|Storm Roc|flyer|storm||||0|0|1|14|10|3.2|0.1|120|0",
	"feral_warden|Feral Bailiff|territorial|precursor|precursor_untended|||0|0|1|13|8|1.9|0.1|90|1",
	"heartling|Heartling|rodent|living||||0|0|2|10|5|1.6|0.15|8|0",
	"grass_leviathan|Grass Leviathan|grazer|meadow,storm||||0|0|1|16|12|0.9|0.05|600|0",
	"cloud_whale|Cloud Whale|drifter|storm||||0|0|1|16|12|1.4|0.05|500|0",
	"storm_leviathan|Storm Leviathan|grazer|bone,storm||bone,storm||0|0|1|17|12|0.7|0.05|800|0",
	"garden_colossus|Garden Colossus|grazer|precursor||||0|0|1|17|12|0.6|0.05|700|0",
	"sleeping_mountain|Sleeping Mountain|grazer|ember||||0|0|1|16|12|0|0|900|0",
	"glass_behemoth|Glass Behemoth|grazer|saltglass||||0|0|1|16|12|0.8|0.05|450|0",
	"old_marrow|Old Marrow|turtle|bone||||0|0|1|16|12|0.5|0.05|550|0",
	"winter_mother|Winter Mother|grazer|frost|frost_stillwhite|||0|0|1|16|12|0.9|0.05|500|0",
	"dune_whale|Dune Whale|grazer|saltglass,storm||saltglass,storm||0|0|1|16|12|1.1|0.05|480|0",
	"great_hermit|Great Hermit|colony|fungal||||0|0|1|15|12|0.4|0.05|400|0",
	"tempest_worm|Tempest Worm|serpent|storm|charged_flats|||0|0|1|16|12|1.3|0.05|520|0",
	"mirror_jelly|Mirror Jelly|drifter|wetland|mirror_marsh|||1|0|2|0|6|0.5|0.1|20|0",
	"pond_skater|Pond Skater|insect|wetland||||1|0|3|0|4|2.2|0.15|10|0",
	"brine_jelly|Brine Jelly|drifter|wetland,saltglass||wetland,saltglass||1|0|2|0|6|0.5|0.1|22|0",
	"sumpfish|Sumpfish|amphibian|wetland,fungal||wetland,fungal||1|0|3|0|4|1.1|0.1|18|0",
	"brook_minnow|Brook Minnow|colony|wetland,meadow,rootwood||||1|0|5|0|2.5|1.8|0.2|6|0",
	"ice_maw|Ice Maw|predator|frost||||1|0|1|0|10|1.6|0.1|60|1",
	"drift_krill|Drift Krill|colony|wetland,frost||||1|0|5|0|3|0.9|0.15|8|0",
	"deep_carp|Deep Carp|grazer|wetland,rootwood,living||||1|0|2|0|6|0.7|0.1|55|0",
	"pale_eel|Pale Eel|serpent|frost,wetland||||1|0|2|0|6|1.4|0.1|30|1",
	"plunge_duck|Plunge Duck|bird|wetland,meadow||||1|0|2|0|6|2.4|0.15|16|0",
	"mirror_fish|Mirror Fish|amphibian|wetland|mirror_marsh|||1|0|3|0|4|1.0|0.1|12|0",
	"lake_leviathan|Lake Leviathan|grazer|wetland,frost||||1|0|1|0|14|0.6|0.05|800|0",
	"deep_reef|Deep Reef|colony|wetland||||1|0|2|0|8|0|0|80|0",
	"diver_beetle|Diver Beetle|insect|meadow,wetland,rootwood,fungal||||1|0|3|0|3.5|1.3|0.15|10|0",
	"dartfisher|Dartfisher|bird|meadow,wetland,rootwood||||1|0|2|0|5|2.6|0.15|11|0",
	"glyph_carp|Glyph Carp|amphibian|wetland,precursor||wetland,precursor||1|0|2|0|6|0.8|0.1|34|0",
	"silver_skater|Silver Skater|insect|storm||||1|1|3|0|4|2.6|0.15|10|0",
	"silverfin|Silverfin|amphibian|storm||||1|1|3|0|4|1.7|0.15|14|0",
	"plated_crab|Plated Crab|insect|storm||||1|1|2|0|5|0.9|0.1|26|0",
	"silver_dipper|Silver Dipper|bird|storm||||1|1|2|0|5|2.2|0.15|12|0",
	"mirror_heron|Mirror Heron|bird|wetland|mirror_marsh|||1|1|1|0|8|1.8|0.1|20|0",
	"lodestone_hound|Lodestone Hound|predator|storm|magnetic_dunes|||0|0|1|10|10|3.1|0.1|90|0",
	"fall_hawk|Fall Hawk|glider|storm|skyfall_basin|||0|0|1|10|10|3.2|0.1|55|0",
	"hush_hound|Hush Hound|predator|living|twominded_valley|||0|0|1|10|10|3.4|0.1|120|0",
	"gloom_skitter|Gloom Skitter|insect|||||0|0|0|0|0|0|0|0|0",
	"spore_husk|Spore Husk|colony|||||0|0|0|0|0|0|0|0|0",
]

# Swim specs (parity P3), extracted from species.ts/speciesLate.ts
# SpeciesSwim: meters BELOW the surface the body rides (0 = the
# film itself, skaters walk it). The 24 pond fauna, exactly.
# Night rise: drift_krill eases to 0.08 at midnight (diel
# migration). Dive: plunge_duck cycles flight/swim 16 s / 6 s.
const SWIM_DEPTH := {
	"fen_lurker": 0.6, "pool_snapper": 0.9, "root_otter": 0.25,
	"mirror_jelly": 0.15, "pond_skater": 0.0, "brine_jelly": 0.15,
	"sumpfish": 0.9, "brook_minnow": 0.4, "ice_maw": 0.8,
	"drift_krill": 0.5, "deep_carp": 1.2, "pale_eel": 1.1,
	"plunge_duck": 0.0, "mirror_fish": 0.05, "lake_leviathan": 1.1,
	"deep_reef": 1.25, "diver_beetle": 0.6, "dartfisher": 0.0,
	"glyph_carp": 1.0, "silver_skater": 0.0, "silverfin": 0.5,
	"plated_crab": 0.7, "silver_dipper": 0.0, "mirror_heron": 0.0,
}
const SWIM_NIGHT_RISE := {"drift_krill": 0.08}
const DIVE_CYCLE := {"plunge_duck": [16.0, 6.0]}


static func swim_depth(id: String) -> float:
	return float(SWIM_DEPTH.get(id, -1.0))


# Hunt classification for the One Law (slice 6), extracted from
# the hunt specs in species.ts/speciesLate.ts: "gradient" hunters
# wear the distance gradient (immigration.ts isGradientHunter);
# "provoked" is the oversize tier (isOversize) — landmarks that
# never wander and are never sent by the far country. Species
# absent here have no hunt spec. The rows' own "hunts" flag is the
# narrower density-swell set (apex gradient hunters exempt).
const HUNT_KIND := {
	"boiler_crab": "gradient", "bonebreaker": "gradient",
	"chitin_stalker": "gradient", "cinderhound": "gradient",
	"cloud_whale": "provoked", "crown_cat": "gradient",
	"dune_whale": "provoked", "fangwolf": "gradient",
	"fen_lurker": "gradient", "feral_tender": "gradient",
	"feral_warden": "gradient", "garden_colossus": "provoked",
	"glass_behemoth": "provoked", "grass_leviathan": "provoked",
	"great_hermit": "provoked", "hollow_widow": "gradient",
	"hush_hound": "gradient", "ice_maw": "gradient",
	"ironjaw": "gradient", "lake_leviathan": "provoked",
	"lodestone_hound": "gradient", "meadow_bull": "gradient",
	"old_marrow": "provoked", "pale_eel": "gradient",
	"pool_snapper": "gradient", "prism_cat": "gradient",
	"rootfall_bear": "provoked", "salt_scorpion": "gradient",
	"scale_bear": "provoked", "slag_serpent": "gradient",
	"sleeping_mountain": "provoked", "spore_wolf": "gradient",
	"sporeback": "gradient", "storm_leviathan": "provoked",
	"tempest_worm": "provoked", "vent_drake": "gradient",
	"winter_mother": "provoked", "zot_serpent": "gradient",
}

static var _flora_cache: Array[Dictionary] = []
static var _fauna_cache: Array[Dictionary] = []


static func flora_defs() -> Array[Dictionary]:
	if _flora_cache.is_empty():
		for row: String in FLORA_ROWS:
			var p := row.split("|")
			_flora_cache.append({
				"id": p[0], "name": p[1], "kind": p[2],
				"biomes": _split_list(p[3]), "variant": p[4],
				"hybrid": _split_list(p[5]), "weather": p[6],
				"pond": p[7] == "1", "count": int(p[8]),
				"min_radius": float(p[9]), "spacing": float(p[10]),
				"scale": float(p[11]),
			})
	return _flora_cache


static func fauna_defs() -> Array[Dictionary]:
	if _fauna_cache.is_empty():
		for row: String in FAUNA_ROWS:
			var p := row.split("|")
			_fauna_cache.append({
				"id": p[0], "name": p[1], "profile": p[2],
				"biomes": _split_list(p[3]), "variant": p[4],
				"hybrid": _split_list(p[5]), "weather": p[6],
				"pond": p[7] == "1", "river": p[8] == "1",
				"count": int(p[9]), "min_radius": float(p[10]),
				"spacing": float(p[11]), "speed": float(p[12]),
				"jitter": float(p[13]), "health": int(p[14]),
				"hunts": p[15] == "1",
			})
	return _fauna_cache


static func flora_def(id: String) -> Dictionary:
	for def: Dictionary in flora_defs():
		if String(def["id"]) == id:
			return def
	return {}


static func fauna_def(id: String) -> Dictionary:
	for def: Dictionary in fauna_defs():
		if String(def["id"]) == id:
			return def
	return {}


static func hunt_kind(id: String) -> String:
	return String(HUNT_KIND.get(id, ""))


static func is_gradient_hunter(id: String) -> bool:
	return hunt_kind(id) == "gradient"


static func is_oversize(id: String) -> bool:
	return hunt_kind(id) == "provoked"


static func _split_list(text: String) -> Array[String]:
	var out: Array[String] = []
	if text.is_empty():
		return out
	for part: String in text.split(","):
		out.append(part)
	return out
