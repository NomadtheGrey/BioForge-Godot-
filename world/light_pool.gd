class_name BioForgeLightPool
extends Node3D
## Pooled dynamic lighting, rebuilt in Godot (Adam,
## 2026-12-22: "we should rebuild the light pooling...
## and utilize it where it's supposed to be", held
## lantern included). The web build's system, ported
## with its numbers verbatim:
##
## - threeEngine.updateLighting: every live flora and
##   structure sheds light from the lightSpecs tables
##   below (198 flora rows — every species but the
##   growth-dynamic lantern fern — and 47 structure
##   rows), plus the held Left Hand lantern and the
##   biolume visor brow-glow, fed by main as extra
##   sources. Sources merge into 4 m grid cells
##   (intensity-weighted centroid and colour; close
##   ferns become one greater light, scaled
##   sublinearly so clustering feels rewarding:
##   mergedI = maxI * (1 + 0.85*log2(count)),
##   mergedD = min(48, maxDist + 0.6*(count-1))).
##   The nearest 12 cells win a fixed pool of real
##   OmniLight3Ds; every cell also gets a glow sprite
##   (additive, opacity 0.32, scale mergedD*0.85) so
##   distant sources still look lit. Source gathering
##   refreshes at 4 Hz; gestures evaluate per frame.
## - lightGestures.ts: one motion signature per family
##   of light (pulse moss, sway lanterns/bells, ripple
##   cave fungus, twinkle spore colonies, gutter ember,
##   crackle storm, thump hearts, hue prisms, still
##   glass), a merged cell wearing its brightest
##   member's gesture, phase hashed from the cell key
##   (ripple from world position), multiplier bounded
##   [0.35, 1.5]. Hue/still drift colour, not strength.
## - The ground-light rule (2026-10-18): a source's y
##   is the ground it stands on plus the row's ride
##   height — world_view.light_sources() seats flora
##   and structures, main seats the held lantern.
## - Zone light multipliers ride the biome variant
##   (biomes.ts lightDistanceMult/lightIntensityMult;
##   mirror marsh throws light twice as far, ashen
##   drift chokes it). Only non-unity rows are tabled.
##
## Why pooling at all, in Godot too: the Compatibility
## renderer caps real omni lights per mesh (8 by
## default), so a light per glowing plant would pop
## in and out by engine choice, worst in a fern farm
## or a fungus cave. The fixed pool of 12 nearest
## cells is the same answer three.js needed, and the
## clustering reward is design, not workaround.
##
## Godot translations, DRAFT until Adam's laptop eye:
## web intensity is physical (intensity / distance^2);
## Godot omni energy is a plain multiplier, so energy
## = 0.34*sqrt(intensity) — anchored on the held
## lantern's proven re-base (web 90 -> 3.2) and
## preserving the table's ratios in compressed form.
## Glow sprites ride one MultiMesh billboard layer
## (the weather field's pattern) instead of a Sprite
## node per cell, capped at the nearest 160 cells —
## the web drew every cell; past 160 the halos are
## beyond reading distance anyway. The held lantern's
## winning light also tracks the hand between 4 Hz
## refreshes, so carrying light never steps.

const POOL_SIZE := 12
const CELL_SIZE := 4.0
const REFRESH_SECONDS := 0.25
const SPRITE_CAP := 160
const ENERGY_SCALE := 0.34
const PLANTER_LIGHT_SCALE := 0.6
const GLOW_CAPS: Array[String] = [
	"glass_cap", "gloom_cap", "static_cap",
	"dark_cap", "sump_cap",
]

## lightSpecs.ts FLORA_LIGHT_BASE verbatim:
## species -> [color, intensity, distance, ride y].
const FLORA_LIGHT_BASE := {
	"sap_weaver": [Color(0.961, 0.620, 0.043), 15, 7, 1.2],
	"petal_mill": [Color(0.925, 0.282, 0.600), 5, 3.5, 1.4],
	"mouth_vine": [Color(0.639, 0.902, 0.208), 4, 3, 1.0],
	"snap_trap": [Color(0.937, 0.267, 0.267), 5, 3, 0.9],
	"bell_bloom": [Color(0.220, 0.741, 0.973), 6, 4, 1.3],
	"ribbon_moss": [Color(0.176, 0.831, 0.749), 4, 2.5, 0.4],
	"echo_reed": [Color(0.176, 0.831, 0.749), 5, 3.5, 1.7],
	"bounce_shroom": [Color(0.659, 0.333, 0.969), 6, 3, 0.6],
	"glow_spore_cluster": [Color(0.024, 0.714, 0.831), 7, 3.5, 0.5],
	"glow_fungus": [Color(0.133, 0.827, 0.933), 8.5, 6, 0.5],
	"sunshard_cluster": [Color(0.961, 0.620, 0.043), 5.5, 3.5, 0.5],
	"prism_cluster": [Color(0.655, 0.545, 0.980), 8.5, 4.5, 0.7],
	"antenna_shroom": [Color(0.486, 0.227, 0.929), 8, 4.5, 2.6],
	"visor_shroom": [Color(0.494, 0.341, 0.761), 4.5, 3, 1.5],
	"shelf_shroom": [Color(0.851, 0.627, 0.357), 2.5, 2.5, 1.6],
	"mirror_lily": [Color(0.624, 0.847, 0.831), 6, 3.5, 0.3],
	"cinder_bloom": [Color(1.000, 0.478, 0.165), 7, 4, 0.7],
	"obsidian_bloom": [Color(0.545, 0.361, 0.965), 5, 3.5, 0.8],
	"prism_reed": [Color(0.659, 0.902, 0.878), 4, 3, 0.9],
	"rime_spire": [Color(0.647, 0.847, 1.000), 4, 3, 1.0],
	"heartroot": [Color(0.851, 0.627, 0.357), 3.5, 2.5, 0.5],
	"gravebloom": [Color(0.941, 0.851, 0.627), 3, 2.5, 0.7],
	"stormcatcher": [Color(0.984, 0.749, 0.141), 4.5, 3, 1.6],
	"dusk_grass": [Color(0.659, 0.333, 0.969), 3, 2.5, 0.5],
	"heartbloom": [Color(0.937, 0.267, 0.267), 6.5, 4, 0.9],
	"precursor_bloom": [Color(0.961, 0.843, 0.431), 4.5, 3, 0.9],
	"gulp_lily": [Color(0.992, 0.643, 0.686), 3.5, 2.5, 0.3],
	"waygrass": [Color(0.518, 0.800, 0.086), 2.5, 2, 0.4],
	"flame_lily": [Color(0.937, 0.267, 0.267), 5.5, 3.5, 0.8],
	"salt_daisy": [Color(0.973, 0.980, 0.988), 3, 2.5, 0.5],
	"compass_cress": [Color(0.404, 0.910, 0.976), 4, 2.5, 0.3],
	"ice_grass": [Color(0.647, 0.953, 0.988), 3.5, 2.5, 0.4],
	"field_cap": [Color(0.839, 0.769, 0.561), 2.5, 2, 0.4],
	"frostcap": [Color(0.878, 0.949, 0.996), 4, 3, 0.7],
	"haycap": [Color(0.918, 0.702, 0.031), 2.5, 2, 0.3],
	"coal_cap": [Color(0.918, 0.345, 0.047), 4, 2.5, 0.4],
	"snow_morel": [Color(0.471, 0.443, 0.424), 2, 2, 0.3],
	"ink_cap": [Color(0.612, 0.639, 0.686), 2, 2, 0.5],
	"bonemoss": [Color(0.078, 0.325, 0.176), 2, 2, 0.2],
	"listening_fern": [Color(0.290, 0.871, 0.502), 3, 2.5, 0.6],
	"snowbell": [Color(0.729, 0.902, 0.992), 4, 2.5, 0.6],
	"grave_vine": [Color(0.945, 0.961, 0.976), 2.5, 2, 0.4],
	"saltroot": [Color(0.647, 0.953, 0.988), 3.5, 3, 0.6],
	"stormroot": [Color(0.984, 0.749, 0.141), 5, 3, 0.4],
	"bog_lantern": [Color(0.639, 0.902, 0.208), 8, 4.5, 0.6],
	"gale_grass": [Color(0.992, 0.902, 0.541), 2.5, 2, 0.5],
	"doorstep_rose": [Color(0.984, 0.443, 0.522), 3, 2.5, 0.4],
	"glyph_vine": [Color(0.639, 0.902, 0.208), 3.5, 2.5, 0.7],
	"glowcap": [Color(0.290, 0.871, 0.502), 8.5, 4.5, 0.4],
	"ash_puff": [Color(0.839, 0.827, 0.820), 2, 2, 0.2],
	"meadow_clover": [Color(0.133, 0.773, 0.369), 2, 2, 0.2],
	"vent_rose": [Color(0.957, 0.247, 0.369), 4.5, 3, 0.3],
	"stormcap": [Color(0.655, 0.545, 0.980), 5, 3, 0.5],
	"anvil_cap": [Color(0.471, 0.443, 0.424), 2, 2, 0.4],
	"glass_fern": [Color(0.404, 0.910, 0.976), 5.5, 3.5, 0.4],
	"forge_bloom": [Color(0.984, 0.573, 0.235), 5, 3, 0.3],
	"ember_ivy": [Color(0.976, 0.451, 0.086), 4, 2.5, 0.4],
	"frost_ivy": [Color(0.729, 0.902, 0.992), 3.5, 2.5, 0.4],
	"mirror_reed": [Color(0.490, 0.827, 0.988), 4, 2.5, 0.9],
	"rime_grass": [Color(0.878, 0.949, 0.996), 3, 2, 0.3],
	"fang_fern": [Color(0.647, 0.953, 0.988), 3.5, 2.5, 0.4],
	"mirror_cap": [Color(0.580, 0.639, 0.722), 3, 2.5, 0.3],
	"meltcap": [Color(0.914, 0.835, 1.000), 4.5, 3, 0.4],
	"poolcap": [Color(0.431, 0.906, 0.718), 3.5, 2.5, 0.3],
	"saltcap": [Color(0.647, 0.953, 0.988), 4.5, 3, 0.4],
	"tomb_cap": [Color(0.839, 0.827, 0.820), 2, 2, 0.3],
	"ring_cap": [Color(0.290, 0.871, 0.502), 3, 2.5, 0.3],
	"veil_cap": [Color(0.945, 0.961, 0.976), 3, 2.5, 0.5],
	"glass_cap": [Color(0.404, 0.910, 0.976), 5.5, 3.5, 0.4],
	"heart_shelf": [Color(0.706, 0.325, 0.035), 2, 2, 0.8],
	"bone_puff": [Color(0.961, 0.961, 0.957), 2.5, 2, 0.3],
	"wind_puff": [Color(0.906, 0.898, 0.894), 2.5, 2, 0.3],
	"door_cap": [Color(0.639, 0.902, 0.208), 3, 2.5, 0.5],
	"glyph_cap": [Color(0.639, 0.902, 0.208), 3.5, 2.5, 0.4],
	"canopy_cup": [Color(0.220, 0.741, 0.973), 3, 2.5, 0.7],
	"banner_vine": [Color(0.396, 0.639, 0.051), 2.5, 2, 0.6],
	"charnel_bloom": [Color(0.984, 0.749, 0.141), 4, 2.5, 0.3],
	"wrongbloom": [Color(0.847, 0.706, 0.996), 4, 2.5, 0.3],
	"tumble_sage": [Color(0.639, 0.639, 0.502), 2, 2, 0.3],
	"amber_bloom": [Color(0.961, 0.620, 0.043), 5, 3, 0.3],
	"silt_rose": [Color(0.624, 0.478, 0.353), 2.5, 2, 0.3],
	"ghost_orchid": [Color(0.945, 0.961, 0.976), 3.5, 2.5, 0.5],
	"thaw_rose": [Color(0.992, 0.643, 0.686), 3.5, 2.5, 0.3],
	"dust_rose": [Color(0.961, 0.961, 0.957), 2.5, 2, 0.3],
	"obsidian_rose": [Color(0.341, 0.325, 0.306), 2, 2, 0.3],
	"hedge_rose": [Color(0.882, 0.114, 0.282), 3, 2.5, 0.4],
	"raincatcher": [Color(0.729, 0.902, 0.992), 4, 3.5, 0.8],
	"tending_vine": [Color(0.992, 0.902, 0.541), 5, 2.5, 0.5],
	"hearthroot": [Color(0.984, 0.573, 0.235), 3.5, 2.5, 0.3],
	"puffbell": [Color(0.847, 0.706, 0.996), 3.5, 2.5, 0.4],
	"arch_tree": [Color(0.573, 0.251, 0.055), 3, 4, 1],
	"smoke_tree": [Color(0.918, 0.345, 0.047), 5, 3.5, 0.5],
	"lightcreep": [Color(0.639, 0.902, 0.208), 4, 2.5, 0.2],
	"zot_star": [Color(0.992, 0.878, 0.278), 4.5, 2.5, 0.2],
	"grabvine": [Color(0.302, 0.486, 0.059), 2, 2, 0.2],
	"maw_bloom": [Color(0.745, 0.094, 0.365), 4, 3, 0.3],
	"quiver_cap": [Color(0.647, 0.953, 0.988), 4, 2.5, 0.3],
	"balloon_vine": [Color(0.525, 0.937, 0.675), 3, 2.5, 0.5],
	"noonflower": [Color(0.980, 0.800, 0.082), 3.5, 2.5, 0.5],
	"lambswool": [Color(0.996, 0.976, 0.765), 2, 2, 0.2],
	"spore_fern": [Color(0.290, 0.871, 0.502), 3, 2.5, 0.3],
	"coalwood": [Color(0.267, 0.251, 0.235), 2.5, 3, 0.8],
	"aurora_vine": [Color(0.431, 0.906, 0.718), 5.5, 3, 0.4],
	"bridge_moss": [Color(0.518, 0.800, 0.086), 2, 2, 0.2],
	"canopy_orchid": [Color(0.941, 0.671, 0.988), 4, 2.5, 0.5],
	"rib_grass": [Color(0.639, 0.639, 0.502), 2, 2, 0.3],
	"kite_flower": [Color(0.490, 0.827, 0.988), 3, 2.5, 0.6],
	"guest_flower": [Color(0.992, 0.643, 0.686), 3, 2, 0.2],
	"clock_bloom": [Color(0.769, 0.710, 0.992), 3.5, 2.5, 0.4],
	"roadweed": [Color(0.396, 0.639, 0.051), 2, 2, 0.2],
	"bog_jelly": [Color(0.961, 0.620, 0.043), 3, 2, 0.2],
	"reed_rust": [Color(0.918, 0.345, 0.047), 2.5, 2, 0.3],
	"salt_jelly": [Color(0.878, 0.949, 0.996), 3, 2, 0.2],
	"ice_shelf": [Color(0.729, 0.902, 0.992), 3, 2.5, 0.4],
	"root_cup": [Color(0.220, 0.741, 0.973), 3, 2, 0.2],
	"marrow_mold": [Color(0.267, 0.251, 0.235), 2, 2, 0.2],
	"static_cap": [Color(0.992, 0.878, 0.278), 4.5, 2.5, 0.3],
	"hearth_cap": [Color(0.984, 0.573, 0.235), 4, 2.5, 0.3],
	"bed_cap": [Color(0.639, 0.639, 0.502), 2.5, 2, 0.3],
	"path_puff": [Color(0.906, 0.898, 0.894), 2, 2, 0.2],
	"dew_mold": [Color(0.886, 0.910, 0.941), 3, 2, 0.2],
	"scar_cap": [Color(0.863, 0.149, 0.149), 4, 2.5, 0.2],
	"drift_mold": [Color(0.659, 0.635, 0.620), 2, 2, 0.2],
	"glass_mold": [Color(0.212, 0.325, 0.078), 2.5, 2, 0.2],
	"strike_cap": [Color(0.839, 0.827, 0.820), 3, 2, 0.3],
	"dune_cap": [Color(0.851, 0.467, 0.024), 2.5, 2, 0.3],
	"basin_puff": [Color(0.729, 0.902, 0.992), 3, 2, 0.3],
	"thaw_jelly": [Color(0.647, 0.953, 0.988), 3.5, 2, 0.2],
	"prism_cap": [Color(0.404, 0.910, 0.976), 5, 2.5, 0.3],
	"still_cap": [Color(0.886, 0.910, 0.941), 3, 2, 0.3],
	"fang_shelf": [Color(0.796, 0.835, 0.882), 2.5, 2, 0.4],
	"song_cap": [Color(0.576, 0.773, 0.992), 4, 2.5, 0.3],
	"canopy_cap": [Color(0.984, 0.749, 0.141), 3.5, 2, 0.3],
	"gloom_cap": [Color(0.376, 0.647, 0.980), 5, 2.5, 0.2],
	"fall_shelf": [Color(0.631, 0.384, 0.027), 2.5, 2, 0.4],
	"row_cap": [Color(0.639, 0.902, 0.208), 3, 2, 0.3],
	"wild_cap": [Color(0.396, 0.639, 0.051), 3, 2, 0.3],
	"dust_cap": [Color(0.906, 0.898, 0.894), 2.5, 2, 0.3],
	"marrow_cap": [Color(0.996, 0.953, 0.780), 3, 2, 0.3],
	"rib_cap": [Color(0.992, 0.902, 0.541), 3, 2, 0.3],
	"scald_cap": [Color(0.984, 0.573, 0.235), 4, 2, 0.3],
	"compost_cap": [Color(0.341, 0.325, 0.306), 2, 2, 0.3],
	"brine_cap": [Color(0.647, 0.953, 0.988), 3.5, 2, 0.3],
	"iron_cap": [Color(0.471, 0.443, 0.424), 3, 2, 0.3],
	"hedge_cap": [Color(0.302, 0.486, 0.059), 2.5, 2, 0.3],
	"sun_cap": [Color(0.992, 0.878, 0.278), 4.5, 2.5, 0.3],
	"mist_cap": [Color(0.886, 0.910, 0.941), 3, 2, 0.3],
	"tool_cap": [Color(0.984, 0.749, 0.141), 3, 2, 0.3],
	"sail_cap": [Color(0.941, 0.976, 1.000), 3, 2, 0.4],
	"night_cap": [Color(0.192, 0.180, 0.506), 3.5, 2, 0.3],
	"storm_mold": [Color(0.420, 0.486, 0.369), 2, 2, 0.2],
	"dark_cap": [Color(0.376, 0.647, 0.980), 3.5, 2, 0.25],
	"husk_cap": [Color(0.839, 0.827, 0.820), 2.5, 2, 0.3],
	"shell_cap": [Color(0.992, 0.902, 0.541), 3, 2, 0.3],
	"trail_cap": [Color(0.631, 0.384, 0.027), 3, 2.5, 0.4],
	"sweet_cap": [Color(0.961, 0.620, 0.043), 4, 2, 0.3],
	"great_puff": [Color(0.973, 0.980, 0.988), 3, 2.5, 0.5],
	"rust_cap": [Color(0.725, 0.110, 0.110), 3, 2, 0.3],
	"answer_tree": [Color(0.302, 0.486, 0.059), 2.5, 2.5, 0.6],
	"greeting_cap": [Color(0.992, 0.878, 0.278), 3.5, 2, 0.3],
	"relic_tree": [Color(0.839, 0.827, 0.820), 3, 2.5, 0.6],
	"ironwood": [Color(0.267, 0.251, 0.235), 2, 2.5, 0.6],
	"glare_vine": [Color(0.647, 0.953, 0.988), 4.5, 2.5, 0.3],
	"marrow_vine": [Color(0.984, 0.812, 0.910), 3, 2, 0.3],
	"row_moss": [Color(0.518, 0.800, 0.086), 2.5, 2, 0.2],
	"prism_moss": [Color(0.404, 0.910, 0.976), 4.5, 2.5, 0.2],
	"gloam_fern": [Color(0.176, 0.831, 0.749), 5, 2.5, 0.3],
	"flood_fern": [Color(0.220, 0.741, 0.973), 3, 2, 0.3],
	"ice_bloom": [Color(0.878, 0.949, 0.996), 4.5, 2.5, 0.3],
	"ripple_bell": [Color(0.576, 0.773, 0.992), 3.5, 2, 0.3],
	"night_candle": [Color(0.996, 0.988, 0.910), 5, 2.5, 0.5],
	"scar_orchid": [Color(0.992, 0.643, 0.686), 3.5, 2, 0.3],
	"ashveil": [Color(0.659, 0.635, 0.620), 2, 2, 0.2],
	"chime_reed": [Color(0.729, 0.902, 0.992), 3, 2, 0.4],
	"sky_lily": [Color(0.941, 0.671, 0.988), 4, 2, 0.3],
	"fall_orchid": [Color(0.976, 0.659, 0.831), 3.5, 2, 0.4],
	"deck_flower": [Color(0.769, 0.710, 0.992), 3.5, 2, 0.3],
	"feral_rose": [Color(0.882, 0.114, 0.282), 3.5, 2, 0.4],
	"bone_orchid": [Color(0.980, 0.980, 0.976), 3, 2, 0.3],
	"marrow_reed": [Color(0.996, 0.953, 0.780), 2.5, 2, 0.4],
	"pale_sedge": [Color(0.906, 0.898, 0.894), 2, 2, 0.25],
	"snow_cress": [Color(0.941, 0.992, 0.957), 3, 2, 0.2],
	"scald_fern": [Color(0.984, 0.573, 0.235), 3.5, 2, 0.3],
	"mulch_rose": [Color(0.745, 0.094, 0.365), 3.5, 2, 0.4],
	"brine_rose": [Color(0.976, 0.659, 0.831), 3.5, 2, 0.4],
	"frost_reed": [Color(0.647, 0.953, 0.988), 3, 2, 0.4],
	"snow_shelf": [Color(0.886, 0.910, 0.941), 2.5, 2, 0.4],
	"sump_cap": [Color(0.290, 0.871, 0.502), 5, 2.5, 0.25],
	"grave_puff": [Color(0.659, 0.635, 0.620), 2.5, 2, 0.3],
	"salt_mold": [Color(0.878, 0.949, 0.996), 3, 2, 0.2],
	"ash_mold": [Color(0.471, 0.443, 0.424), 2, 2, 0.2],
	"nest_cap": [Color(0.631, 0.384, 0.027), 3, 2, 0.3],
	"frost_mold": [Color(0.729, 0.902, 0.992), 3, 2, 0.2],
	"steam_cap": [Color(0.945, 0.961, 0.976), 3.5, 2, 0.3],
	"lake_jelly": [Color(0.290, 0.871, 0.502), 5.5, 2.6, 0.3],
	"valley_heart": [Color(0.518, 0.800, 0.086), 5, 3, 0.6],
	"mother_grove": [Color(0.631, 0.384, 0.027), 4, 3, 0.4],
	"first_tree": [Color(0.212, 0.325, 0.078), 4, 3, 0.6],
}

## lightSpecs.ts STRUCTURE_LIGHT_BASE verbatim:
## type -> [color, intensity, distance, ride y].
## lantern_fern_post is growth/craft-dynamic and
## handled in structure_spec, as the web getter did.
const STRUCTURE_LIGHT_BASE := {
	"root_tile_floor": [Color(0.290, 0.871, 0.502), 4.5, 2.2, 0.5],
	"heart_tile": [Color(0.984, 0.443, 0.522), 5.5, 2.8, 0.5],
	"chitin_glass_wall": [Color(0.404, 0.910, 0.976), 5.5, 2.5, 1.2],
	"rootweave_wall": [Color(0.639, 0.902, 0.208), 3.5, 2.2, 1.2],
	"saltglass_pane": [Color(0.655, 0.953, 0.816), 3, 2.2, 1.2],
	"hearthpod": [Color(0.961, 0.620, 0.043), 6, 3.0, 0.6],
	"pen_fence": [Color(0.518, 0.800, 0.086), 3, 2.0, 1.0],
	"pen_gate": [Color(0.639, 0.902, 0.208), 3.5, 2.2, 1.2],
	"sample_rack": [Color(0.290, 0.871, 0.502), 4, 2.4, 1.0],
	"banner_post": [Color(0.761, 0.706, 0.604), 3, 2.0, 2.0],
	"bone_chime_sentinel": [Color(1.000, 0.910, 0.753), 1.6, 2.2, 2.4],
	"planter": [Color(0.851, 0.788, 0.659), 1, 1.5, 0.5],
	"mycologist_wall": [Color(0.498, 0.890, 0.784), 2.0, 2.5, 1.4],
	"root_table": [Color(0.984, 0.749, 0.141), 2.5, 2.0, 0.9],
	"root_stool": [Color(0.984, 0.749, 0.141), 2, 1.8, 0.6],
	"woven_rug": [Color(0.639, 0.902, 0.208), 1.2, 1.5, 0.3],
	"root_shelf": [Color(0.984, 0.749, 0.141), 2.5, 2.0, 1.1],
	"root_bed": [Color(0.976, 0.659, 0.831), 3, 2.2, 0.7],
	"slumber_husk": [Color(1.000, 0.706, 0.635), 1.4, 2.2, 0.5],
	"iris_slit_door": [Color(0.941, 0.671, 0.988), 5.5, 2.5, 1.2],
	"spore_canopy": [Color(0.655, 0.545, 0.980), 9, 3.5, 2.6],
	"bio_forge_station": [Color(0.133, 0.827, 0.933), 9, 3.5, 1.4],
	"tamed_snap_trap_turret": [Color(0.937, 0.267, 0.267), 7, 3, 1.1],
	"cultivation_mound": [Color(0.290, 0.871, 0.502), 4.5, 2.2, 0.6],
	"storage_pod": [Color(0.961, 0.620, 0.043), 5, 2.4, 0.8],
	"culture_vat": [Color(0.204, 0.827, 0.600), 6.5, 3.4, 1.0],
	"biotunnel_mouth": [Color(0.176, 0.831, 0.749), 6, 3.2, 1.2],
	"vine_ladder": [Color(0.290, 0.871, 0.502), 5, 2.5, 1.2],
	"cave_mouth": [Color(0.659, 0.333, 0.969), 8.5, 4.2, 1.45],
	"cave_exit": [Color(0.659, 0.333, 0.969), 9, 4.5, 1.4],
	"cave_descent": [Color(0.486, 0.227, 0.929), 9, 4.5, 0.8],
	"vine_shaft": [Color(0.204, 0.827, 0.600), 8.5, 4.5, 2.0],
	"ruin_landmark": [Color(0.647, 0.706, 0.988), 5, 3.5, 1.2],
	"tender_husk": [Color(0.839, 0.804, 0.706), 1.5, 2.5, 1.4],
	"bone_fragment": [Color(0.847, 0.812, 0.722), 1, 2, 0.5],
	"leviathan_ribs": [Color(0.886, 0.855, 0.776), 2, 4.5, 3],
	"fulgurite": [Color(0.984, 0.749, 0.141), 3.5, 2.5, 0.6],
	"petrified_shroom": [Color(0.659, 0.635, 0.620), 1.2, 2.5, 2],
	"ruin_exit": [Color(0.176, 0.831, 0.749), 9, 4.5, 1.4],
	"precursor_cache": [Color(0.404, 0.910, 0.976), 5.5, 3, 0.8],
	"artifact_heart": [Color(0.984, 0.443, 0.522), 11, 5.5, 1.5],
	"portal_ring": [Color(0.655, 0.545, 0.980), 15, 10, 2.4],
	"the_presence": [Color(0.518, 0.800, 0.086), 13, 11, 2.6],
	"deep_biotunnel_mouth": [Color(0.290, 0.871, 0.502), 11, 8, 1.6],
	"memorial": [Color(0.984, 0.749, 0.141), 9, 7, 1.8],
	"the_scar": [Color(0.863, 0.149, 0.271), 8, 6, 0.6],
	"ruin_glyph": [Color(0.647, 0.706, 0.988), 6, 3, 1.1],
}

## biomes.ts variant light multipliers, non-unity
## rows only: variant -> [distance mult, intensity
## mult]. Absent reads as [1, 1].
const VARIANT_LIGHT_MULT := {
	"mycelium_web": [1, 1.05],
	"glowfen": [1.15, 1.25],
	"petrified_grove": [1, 0.95],
	"mirror_marsh": [2, 1.2],
	"ashen_drift": [0.6, 0.9],
	"obsidian_garden": [1, 1.15],
	"saltglass_flats": [1.15, 1.6],
	"saltglass_prism": [1, 1.25],
	"frost_fangs": [1, 1.1],
	"frost_singing": [1.3, 1.1],
	"rootwood_canopy": [1, 1.1],
	"rootwood_underroot": [0.7, 0.85],
	"precursor_garden": [1, 1.05],
	"precursor_untended": [1, 0.9],
	"precursor_tending": [1, 1.1],
	"bonefields": [1, 1.05],
	"leviathan_graveyard": [1, 1.05],
	"charged_flats": [1, 1.05],
	"magnetic_dunes": [1, 0.95],
	"skyfall_basin": [1.1, 1.1],
	"welcoming_valley": [1.05, 1.1],
	"hungry_valley": [1, 0.95],
	"twominded_valley": [1, 1.0],
}

var _world: BioForgeWorldView
var _lights: Array[OmniLight3D] = []
var _gesture_state: Array[Dictionary] = []
var _sprite_mesh: MultiMesh
var _sprite_node: MultiMeshInstance3D
var _extra_sources: Array = []
var _player_pos := Vector3.ZERO
var _dist_mult := 1.0
var _int_mult := 1.0
var _elapsed := 0.0
var _refresh_accum := REFRESH_SECONDS
var _held_light_index := -1
var _held_anchor := Vector3.ZERO
var _held_sprite_index := -1
var _held_sprite_anchor := Vector3.ZERO
var _held_sprite_scale := 1.0
var _held_sprite_color := Color.WHITE
## The probe (web lightPoolSnapshot): what the pool
## just did, for tests and devtools reading.
var snapshot: Array = []


func setup(world: BioForgeWorldView) -> void:
	_world = world
	for i: int in POOL_SIZE:
		var light := OmniLight3D.new()
		light.name = "PooledLight_" + str(i)
		light.visible = false
		light.omni_attenuation = 1.2
		add_child(light)
		_lights.append(light)
		_gesture_state.append({
			"gesture": "none", "phase": 0.0,
			"base_energy": 0.0, "color": Color.WHITE,
		})
	_build_sprite_layer()


## Main feeds the carried sources (held lantern,
## visor brow-glow) and the player's feet every
## frame; the pool merges them at its 4 Hz refresh
## and tracks the held winner between refreshes.
func feed_extra(sources: Array, player_pos: Vector3) -> void:
	_extra_sources = sources
	_player_pos = player_pos


## The standing zone's variant light multipliers
## (web setZoneBiome); instances answer unity.
func set_zone_mults(dist_mult: float, int_mult: float) -> void:
	_dist_mult = dist_mult
	_int_mult = int_mult


static func variant_mults(variant_id: String) -> Array:
	return VARIANT_LIGHT_MULT.get(variant_id, [1.0, 1.0])


func _process(delta: float) -> void:
	_elapsed += delta
	_refresh_accum += delta
	if _refresh_accum >= REFRESH_SECONDS:
		_refresh_accum = 0.0
		_refresh()
	_step_gestures()
	_track_held()


func _refresh() -> void:
	if _world == null:
		return
	var sources: Array = _world.light_sources()
	sources.append_array(_extra_sources)
	var ranked := merge_sources(
		sources, _player_pos, _dist_mult, _int_mult)
	snapshot = []
	_held_light_index = -1
	_held_sprite_index = -1
	var held_pos := Vector3.ZERO
	var has_held := false
	for src: Dictionary in _extra_sources:
		if String(src.get("id", "")) == "held:lantern":
			held_pos = src["pos"]
			has_held = true
	for i: int in _lights.size():
		var light := _lights[i]
		if i >= ranked.size():
			light.visible = false
			continue
		var entry: Dictionary = ranked[i]
		light.visible = true
		light.global_position = entry["pos"]
		light.light_color = entry["color"]
		light.omni_range = float(entry["distance"])
		var energy := energy_for(float(entry["intensity"]))
		light.light_energy = energy
		var state := _gesture_state[i]
		state["gesture"] = String(entry["gesture"])
		state["phase"] = float(entry["phase"])
		state["base_energy"] = energy
		state["color"] = entry["color"]
		if has_held and _cell_key(held_pos) \
				== String(entry["key"]):
			_held_light_index = i
			_held_anchor = held_pos
		snapshot.append({
			"key": String(entry["key"]),
			"color": (entry["color"] as Color).to_html(false),
			"intensity": float(entry["intensity"]),
			"distance": float(entry["distance"]),
			"count": int(entry["count"]),
			"gesture": String(entry["gesture"]),
			"pos": entry["pos"],
		})
	_refresh_sprites(ranked, held_pos, has_held)


func _refresh_sprites(
	ranked: Array, held_pos: Vector3, has_held: bool
) -> void:
	var count := mini(ranked.size(), SPRITE_CAP)
	_sprite_mesh.instance_count = count
	for i: int in count:
		var entry: Dictionary = ranked[i]
		var scale := float(entry["distance"]) * 0.85
		var color: Color = entry["color"]
		# Coarse sprite breathing at refresh cadence
		# (web): the halo swells with the cell's
		# gesture, square-rooted.
		var mod := sqrt(gesture_mod(
			String(entry["gesture"]), _elapsed,
			float(entry["phase"])))
		_sprite_mesh.set_instance_transform(i, Transform3D(
			Basis.from_scale(Vector3.ONE * scale * mod),
			entry["pos"]))
		_sprite_mesh.set_instance_color(i, color)
		if has_held and _cell_key(held_pos) \
				== String(entry["key"]):
			_held_sprite_index = i
			_held_sprite_anchor = held_pos
			_held_sprite_scale = scale * mod
			_held_sprite_color = color


## Per-frame gesture motion on the pooled lights
## (web: a dozen cheap closed-form curves; the
## elapsed clock freezes with the tree under pause).
func _step_gestures() -> void:
	for i: int in _lights.size():
		var light := _lights[i]
		var state := _gesture_state[i]
		var gesture := String(state["gesture"])
		if not light.visible or gesture == "none":
			continue
		light.light_energy = float(state["base_energy"]) \
			* gesture_mod(gesture, _elapsed,
				float(state["phase"]))
		var shift := gesture_hue_shift(gesture, _elapsed)
		if shift != 0.0:
			var color: Color = state["color"]
			light.light_color = Color.from_hsv(
				fmod(color.h + shift, 1.0), color.s, color.v)


## The held lantern's winning cell follows the hand
## between 4 Hz refreshes (a Godot smoothness the
## web's 250 ms pool never had; the merge law is
## untouched, only the winner's seat tracks).
func _track_held() -> void:
	var held_pos := Vector3.ZERO
	var has_held := false
	for src: Dictionary in _extra_sources:
		if String(src.get("id", "")) == "held:lantern":
			held_pos = src["pos"]
			has_held = true
	if not has_held:
		return
	if _held_light_index >= 0:
		var light := _lights[_held_light_index]
		light.global_position += held_pos - _held_anchor
		_held_anchor = held_pos
	if _held_sprite_index >= 0 \
			and _held_sprite_index < _sprite_mesh.instance_count:
		var current := _sprite_mesh.get_instance_transform(
			_held_sprite_index)
		current.origin += held_pos - _held_sprite_anchor
		_held_sprite_anchor = held_pos
		_sprite_mesh.set_instance_transform(
			_held_sprite_index, current)


func _build_sprite_layer() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_sprite_mesh = MultiMesh.new()
	_sprite_mesh.transform_format = MultiMesh.TRANSFORM_3D
	_sprite_mesh.use_colors = true
	_sprite_mesh.mesh = quad
	_sprite_mesh.instance_count = 0
	var shader := Shader.new()
	shader.code = (
		"shader_type spatial;\n"
		+ "render_mode unshaded, blend_add,"
		+ " depth_draw_never, cull_disabled;\n"
		+ "uniform sampler2D sprite;\n"
		+ "uniform float alpha = 0.32;\n"
		+ "varying vec4 instance_color;\n"
		+ "varying float instance_scale;\n"
		+ "void vertex() {\n"
		+ "\tinstance_color = COLOR;\n"
		+ "\tinstance_scale = length(MODEL_MATRIX[0].xyz);\n"
		+ "\tvec3 local = vec3(VERTEX.xy"
		+ " * instance_scale, 0.0);\n"
		+ "\tMODELVIEW_MATRIX = VIEW_MATRIX * mat4(\n"
		+ "\t\tINV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],\n"
		+ "\t\tINV_VIEW_MATRIX[2], MODEL_MATRIX[3]);\n"
		+ "\tVERTEX = local;\n"
		+ "}\n"
		+ "void fragment() {\n"
		+ "\tvec4 tex = texture(sprite, UV);\n"
		+ "\tALBEDO = instance_color.rgb;\n"
		+ "\tALPHA = tex.a * alpha;\n"
		+ "}\n"
	)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("sprite", _glow_texture())
	_sprite_node = MultiMeshInstance3D.new()
	_sprite_node.name = "GlowSprites"
	_sprite_node.multimesh = _sprite_mesh
	_sprite_node.material_override = mat
	_sprite_node.cast_shadow = \
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Halos spread across loaded zones and instances
	# far below; culling against a stale AABB would
	# blink them (the weather layers' bargain).
	_sprite_node.custom_aabb = AABB(
		Vector3(-512, -512, -512), Vector3(1024, 1024, 1024))
	add_child(_sprite_node)


## Web makeGlowTexture: white core, 0.45 at 35%,
## gone at the rim.
func _glow_texture() -> Texture2D:
	var size := 128
	var image := Image.create(
		size, size, false, Image.FORMAT_RGBA8)
	for y: int in size:
		for x: int in size:
			var d := Vector2(
				(float(x) + 0.5) / float(size) - 0.5,
				(float(y) + 0.5) / float(size) - 0.5
			).length() * 2.0
			var a := 0.0
			if d < 0.35:
				a = lerpf(1.0, 0.45, d / 0.35)
			elif d < 1.0:
				a = lerpf(0.45, 0.0, (d - 0.35) / 0.65)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(image)


# ------------------------------------------------------------------
# The merge law (web updateLighting, verbatim math).
# Sources: {id, pos: Vector3 (ground-seated), color,
# intensity, distance, gesture}. Returns cells ranked
# nearest-first: {key, pos, color, intensity,
# distance, count, gesture, phase}.
# ------------------------------------------------------------------
static func merge_sources(
	sources: Array, player_pos: Vector3,
	dist_mult: float, int_mult: float
) -> Array:
	var cells: Dictionary = {}
	for src: Dictionary in sources:
		var pos: Vector3 = src["pos"]
		var intensity := float(src["intensity"])
		if intensity <= 0.0:
			continue
		var key := _cell_key(pos)
		var cell: Dictionary = cells.get(key, {
			"sx": 0.0, "sy": 0.0, "sz": 0.0, "si": 0.0,
			"r": 0.0, "g": 0.0, "b": 0.0, "count": 0,
			"max_dist": 0.0, "max_i": 0.0,
			"gesture": "none", "gesture_i": -1.0,
		})
		cell["sx"] = float(cell["sx"]) + pos.x * intensity
		cell["sy"] = float(cell["sy"]) + pos.y * intensity
		cell["sz"] = float(cell["sz"]) + pos.z * intensity
		cell["si"] = float(cell["si"]) + intensity
		var color: Color = src["color"]
		cell["r"] = float(cell["r"]) + color.r * intensity
		cell["g"] = float(cell["g"]) + color.g * intensity
		cell["b"] = float(cell["b"]) + color.b * intensity
		cell["count"] = int(cell["count"]) + 1
		cell["max_dist"] = maxf(
			float(cell["max_dist"]), float(src["distance"]))
		cell["max_i"] = maxf(float(cell["max_i"]), intensity)
		# THE MERGE RULE: the cell wears its brightest
		# member's gesture.
		if intensity > float(cell["gesture_i"]):
			cell["gesture_i"] = intensity
			cell["gesture"] = String(src.get("gesture", "none"))
		cells[key] = cell
	var ranked: Array = []
	for key: String in cells.keys():
		var cell: Dictionary = cells[key]
		var si := float(cell["si"])
		var center := Vector3(
			float(cell["sx"]) / si,
			float(cell["sy"]) / si,
			float(cell["sz"]) / si)
		var count := int(cell["count"])
		# Sublinear but rewarding: 1 source keeps full
		# strength, 3 merged ferns read as one big
		# much-more-effective light, 50 saturate.
		var merged_i := float(cell["max_i"]) \
			* (1.0 + 0.85 * log(float(count)) / log(2.0))
		# The distance cap is 48 (2026-10-18): at 24 it
		# silently ate the held lantern's reach.
		var merged_d := minf(48.0, float(cell["max_dist"])
			+ 0.6 * float(count - 1))
		var gesture := String(cell["gesture"])
		ranked.append({
			"key": key,
			"pos": center,
			"color": Color(
				float(cell["r"]) / si,
				float(cell["g"]) / si,
				float(cell["b"]) / si),
			"intensity": merged_i * int_mult,
			"distance": merged_d * dist_mult,
			"count": count,
			"gesture": gesture,
			"phase": (center.x + center.z) * 0.7 \
				if gesture == "ripple" \
				else gesture_phase_for(key),
			"d2": Vector2(center.x - player_pos.x,
				center.z - player_pos.z).length_squared(),
		})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["d2"]) < float(b["d2"]))
	return ranked


static func _cell_key(pos: Vector3) -> String:
	return str(floori(pos.x / CELL_SIZE)) + "," \
		+ str(floori(pos.z / CELL_SIZE))


## Web physical intensity -> Godot omni energy,
## DRAFT (see header): anchored on the held
## lantern's proven 90 -> 3.2 re-base.
static func energy_for(intensity: float) -> float:
	return ENERGY_SCALE * sqrt(maxf(intensity, 0.0))


# ------------------------------------------------------------------
# Spec getters (web getFloraLightSpec /
# getStructureLightSpec + planter/wall law). Each
# returns {color, intensity, distance, y, gesture}
# with y the ride height above its ground; the
# caller seats it. Unknown rows answer {} — a
# species or type with no row sheds no light,
# exactly as a missing web row would throw; here
# silence is safer than a crash, and the test
# asserts every dealt species/type has a row.
# ------------------------------------------------------------------
static func flora_spec(
	species: String, growth_stage: int
) -> Dictionary:
	if species == "lantern_fern":
		# Growth curve from the per-mesh era: feeble
		# seedling (stage 0) to brilliant mature fern
		# (stage 5). Sways like a flame in a draft.
		var g := (0.45 + float(growth_stage) * 0.14) / 0.45
		return {
			"color": Color(0.024, 0.714, 0.831), # 0x06b6d4
			"intensity": 1.8 * pow(g, 3.0),
			"distance": 8.0 * g, "y": 2.2,
			"gesture": "sway",
		}
	var row: Array = FLORA_LIGHT_BASE.get(species, [])
	if row.is_empty():
		return {}
	return {
		"color": row[0], "intensity": float(row[1]),
		"distance": float(row[2]), "y": float(row[3]),
		"gesture": gesture_for_flora(species),
	}


static func structure_spec(structure: Dictionary) -> Dictionary:
	var type := String(structure.get("type", ""))
	if type == "lantern_fern_post":
		# Crafted beats wild (Adam, 2026-10-17): the
		# post is a LAMP and must outshine the plant
		# it came from (mature wild fern peaks ~30).
		return {
			"color": Color(0.024, 0.714, 0.831), # 0x06b6d4
			"intensity": 40.0, "distance": 26.0, "y": 2.7,
			"gesture": "sway",
		}
	if type == "mycologist_wall":
		# The glow family's mounts make the wall shed
		# real light (fungusWall.wallLightOf): base
		# halo plus a lamp's worth per glow mount,
		# never outshining the post's 40.
		var wall: Dictionary = structure.get("wall", {})
		var mounted: Array = wall.get("mounted", [])
		var glow := 0
		for item: Variant in mounted:
			if String(item) in GLOW_CAPS:
				glow += 1
		return {
			"color": Color(0.498, 0.890, 0.784), # 0x7fe3c8
			"intensity": 2.0 + float(glow) * 2.2,
			"distance": 2.5 + float(mini(glow, 8)) * 1.1,
			"y": 1.4, "gesture": "pulse",
		}
	if type == "planter":
		# A planted planter sheds its tenant's own
		# light at the house 0.6 scale (planter.
		# planterLightOf); empty falls to the bare-pot
		# halo row below.
		var planter: Dictionary = structure.get("planter", {})
		var species := String(planter.get("species", ""))
		if not species.is_empty():
			if species == "lantern_fern":
				return {
					"color": Color(0.024, 0.714, 0.831),
					"intensity": 18.0, "distance": 12.0,
					"y": 1.2, "gesture": "sway",
				}
			var tenant := flora_spec(species, 3)
			if not tenant.is_empty():
				tenant["intensity"] = float(tenant["intensity"]) \
					* PLANTER_LIGHT_SCALE
				tenant["distance"] = float(tenant["distance"]) \
					* PLANTER_LIGHT_SCALE
				return tenant
	var row: Array = STRUCTURE_LIGHT_BASE.get(type, [])
	if row.is_empty():
		return {}
	return {
		"color": row[0], "intensity": float(row[1]),
		"distance": float(row[2]), "y": float(row[3]),
		"gesture": gesture_for_structure(type),
	}


# ------------------------------------------------------------------
# Gestures (lightGestures.ts verbatim curves).
# ------------------------------------------------------------------
static func gesture_phase_for(key: String) -> float:
	var h := 5381
	for i: int in key.length():
		h = ((h << 5) + h + key.unicode_at(i)) & 0xffffffff
	return float(h) / 4294967296.0 * TAU


static func gesture_mod(
	gesture: String, t: float, phase: float
) -> float:
	match gesture:
		"pulse":
			return 1.0 + 0.25 * sin(TAU * t / 3.5 + phase)
		"sway":
			return 1.0 \
				+ 0.1 * sin(TAU * t / 2.3 + phase) \
				+ 0.05 * sin(TAU * t / 0.87 + phase * 1.7)
		"twinkle":
			var dip := pow(maxf(0.0,
				sin(TAU * t / 1.13 + phase)), 12.0)
			var peak := pow(maxf(0.0,
				sin(TAU * t / 2.71 + phase * 2.9)), 16.0)
			return 1.0 - 0.5 * dip + 0.3 * peak
		"ripple":
			return 1.0 + 0.3 * sin(TAU * t / 4.0 + phase)
		"gutter":
			return 1.0 \
				+ 0.2 * sin(TAU * t / 1.7 + phase) \
				+ 0.12 * sin(TAU * t / 0.53 + phase * 2.3) \
				+ 0.08 * sin(TAU * t / 3.3 + phase * 0.7)
		"thump":
			var lub := pow(maxf(0.0,
				sin(TAU * t / 1.2 + phase)), 16.0)
			var dub := pow(maxf(0.0, sin(
				TAU * t / 1.2 + phase + PI / 4.0)), 16.0)
			return 1.0 + 0.35 * lub + 0.22 * dub
		"crackle":
			var spike := pow(maxf(0.0,
				sin(TAU * t / 0.71 + phase * 3.1)), 24.0)
			return 1.0 + 0.4 * spike
	return 1.0


static func gesture_hue_shift(
	gesture: String, t: float
) -> float:
	if gesture == "hue":
		return fmod(t / 60.0, 1.0)
	if gesture == "still":
		return fmod(t / 240.0, 1.0)
	return 0.0


## The family table (lightGestures.ts): prisms first,
## then storm, ember, glass, cave fungus, spore
## colonies, moss, bells, lanterns, hearts. Naming
## lands new species in the right motion.
static func gesture_for_flora(species: String) -> String:
	if species.contains("prism"):
		return "hue"
	if species.contains("zot") \
			or species.contains("storm") \
			or species == "fulgurite":
		return "crackle"
	if species.contains("ember") \
			or species == "cinder_bloom" \
			or species.contains("flame") \
			or species.contains("coal"):
		return "gutter"
	if species.contains("saltglass") \
			or species.begins_with("star"):
		return "still"
	if species == "glow_fungus" or species == "glowcap":
		return "ripple"
	if species == "glow_spore_cluster":
		return "twinkle"
	if species.contains("moss"):
		return "pulse"
	if species.contains("bell"):
		return "sway"
	if species.contains("lantern"):
		return "sway"
	if species.contains("heart"):
		return "thump"
	return "none"


static func gesture_for_structure(type: String) -> String:
	if type == "heart_tile" or type == "valley_heart":
		return "thump"
	if type.contains("glass"):
		return "still"
	return "none"
