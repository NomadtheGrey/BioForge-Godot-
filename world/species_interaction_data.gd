class_name BioForgeSpeciesInteractionData
extends RefCounted
## Species interaction truth — slice 8 batch 6.
##
## Extracted 2026-12-14 from web species.ts/speciesLate.ts through
## extract_interactions.ts (evaluated table, never hand-copied):
## 194 species, 116 tameable by bait (114 nectar, the chitin
## stalker's predator offering, the rootfall bear's heart sap;
## 78 bait-null), 58 byproduct sheds, 19 kill-loot tables, 38
## hunt specs. The dealing table (species_data.gd) owns where a
## species lives; this table owns how it answers the lure, what
## it sheds, what its death leaves, how hard it bites, and the
## bonus-spawn home/stats the Culture Vat band and hatch read.
##
## Row shape:
## id|name|pet_name|tame_chance|bait|byproduct_item|
## byproduct_seconds|byproduct_tamed_only|kill_loot(item:count,...)|
## hunt_damage|hunt_bite_range|hunt_bite_cooldown|hunt_provoked_only|
## bonus_biomes(csv or all or empty)|bonus_variant|bonus_health|
## bonus_speed

const ROWS: Array[String] = [
	"soft_puff|Soft-Puff|Luminescent Puff|0.8|nectar|bio_pellet|25|1||0|0|0|0|||0|0",
	"burrow_mouse|Burrow Mouse|Burrow Scout|0.6|nectar|bio_pellet|90|1||0|0|0|0|||0|0",
	"chitin_stalker|Chitin-Stalker|Base Guardian Stalker|0.25|predator|carapace_scale|35|1||8|1.6|1.2|0|||0|0",
	"mirror_moth|Mirror Moth|Mirror Moth|0||dew_essence|50|0||0|0|0|0|||0|0",
	"vesper_glider|Vesper Glider|Vesper Glider|0||sonar_vane|45|0||0|0|0|0|||0|0",
	"scale_bear|Scale-Bear Guardian|Scale-Bear Guardian|0.1|nectar|carapace_scale|420|0|carapace_scale:4|30|2.8|2|1|rootwood||420|0.8",
	"meadowback|Meadowback|Meadowback|0.4|nectar|soft_fiber|40|1||0|0|0|0|meadow||110|1.1",
	"pale_hare|Pale Hare|Pale Hare|0.55|nectar|pale_fur|60|0||0|0|0|0|meadow,frost||25|2.9",
	"frost_vole|Frost Vole|Frost Vole|0.35|nectar||0|0||0|0|0|0|frost,saltglass,bone||20|1.9",
	"dew_gnat|Dew Gnat|Dew Gnat|0|||0|0||0|0|0|0|all||5|2.6",
	"meadow_hopper|Meadow Hopper|Meadow Hopper|0|||0|0||0|0|0|0|meadow||5|2.2",
	"ember_newt|Ember Newt|Ember Newt|0.5|nectar||0|0||0|0|0|0|ember||15|1.4",
	"glint_beetle|Glint Beetle|Glint Beetle|0||saltglass_shard|240|0||0|0|0|0|saltglass||8|1.8",
	"glow_grub|Glow Grub|Glow Grub|0|||0|0||0|0|0|0|fungal||8|0.5",
	"sedge_hen|Sedge Hen|Sedge Hen|0.45|nectar|sedge_egg|1200|0||0|0|0|0|meadow,wetland||20|1.7",
	"valley_goat|Valley Goat|Valley Goat|0.6|nectar||0|0||0|0|0|0|meadow,living||60|1.3",
	"rime_puff|Rime Puff|Rime Puff|0.7|nectar|puff_down|75|0||0|0|0|0|frost||30|1.5",
	"gloom_slug|Gloom Slug|Gloom Slug|0.45|nectar|gloom_gel|1500|0||0|0|0|0|rootwood||25|0.4",
	"sun_lizard|Sun Lizard|Sun Lizard|0.3|nectar||0|0||0|0|0|0|ember,saltglass,meadow||18|1.6",
	"mud_turtle|Mud Turtle|Mud Turtle|0.5|nectar||0|0||0|0|0|0|wetland,meadow,rootwood||35|0.7",
	"bog_cow|Bog Cow|Bog Cow|0.5|nectar||0|0||0|0|0|0|wetland,meadow||130|0.9",
	"spore_stag|Spore Stag|Spore Stag|0.25|nectar||0|0||0|0|0|0|fungal||90|1",
	"hollow_hermit|Hollow Hermit|Hollow Hermit|0|||0|0||0|0|0|0|fungal|fungal_hollow|60|0.3",
	"rootfall_bear|Rootfall Bear|Rootfall Bear|0.2|heart_sap|heart_sap|300|0||18|2.2|2.5|1|rootwood|rootwood_rootfall|160|1",
	"mulch_beetle|Mulch Beetle|Mulch Beetle|0.4|nectar|growth_fertilizer|2400|0||0|0|0|0|meadow,fungal||10|1.5",
	"brine_stilt|Brine Stilt|Brine Stilt|0.35|nectar|saltglass_shard|300|0||0|0|0|0|wetland,saltglass||30|1.1",
	"hello_frog|Hello Frog|Hello Frog|0.5|nectar||0|0||0|0|0|0|wetland,living||12|2.4",
	"foam_frog|Foam Frog|Foam Frog|0.45|nectar||0|0||0|0|0|0|wetland,ember||12|1.6",
	"mudskipper|Mudskipper|Mudskipper|0.35|nectar||0|0||0|0|0|0|wetland,saltglass||10|1.8",
	"landfish|Landfish|Landfish|0.4|nectar||0|0||0|0|0|0|wetland||30|1.1",
	"cinderhound|Cinderhound|Cinderhound|0.15|nectar|cinder_scale|180|0||10|1.8|1.4|0|ember||100|2.8",
	"shard_grazer|Shard Grazer|Shard Grazer|0.3|nectar|saltglass_shard|240|0||0|0|0|0|saltglass||100|1",
	"frost_stag|Frost Stag|Frost Stag|0.3|nectar|frost_velvet|300|0||0|0|0|0|frost||140|1.1",
	"glass_crab|Glass Crab|Glass Crab|0.35|nectar|saltglass_shard|240|0||0|0|0|0|saltglass|saltglass_flats|25|1.6",
	"thawmole|Thawmole|Thawmole|0.5|nectar||0|0||0|0|0|0|saltglass|saltglass_thaw|15|0.9",
	"prism_frog|Prism Frog|Prism Frog|0.4|nectar|prism_skin|300|0||0|0|0|0|saltglass|saltglass_prism|8|2.2",
	"skull_ants|Skull Ants|Skull Ants|0|||0|0||0|0|0|0|bone|leviathan_graveyard|3|1.2",
	"dune_roller|Dune Roller|Dune Roller|0.3|nectar|lodestone_sand|200|0||0|0|0|0|storm|magnetic_dunes|40|1.8",
	"boneback_tortoise|Boneback Tortoise|Boneback Tortoise|0.4|nectar|field_scute|300|0||0|0|0|0|bone|bonefields|150|0.35",
	"marrow_deer|Marrow Deer|Marrow Deer|0.35|nectar|bone_meal|240|0||0|0|0|0|bone|marrow_flats|70|1.6",
	"kiln_star|Kiln Star|Kiln Star|0||saltglass_shard|300|0||0|0|0|0|ember,saltglass||45|0.6",
	"fangwolf|Fangwolf|Fangwolf|0.1|nectar||0|0||9|1.8|1.1|0|frost|frost_fangs|80|3",
	"salt_scorpion|Salt Scorpion|Salt Scorpion|0||saltglass_shard|300|0||11|1.7|1.5|0|saltglass||55|1.5",
	"slag_serpent|Slag Serpent|Slag Serpent|0|||0|0||12|2|1.6|0|ember||95|2.4",
	"prism_cat|Prism Cat|Prism Cat|0||prism_hair|300|0||10|1.7|1.2|0|saltglass||50|3",
	"fen_lurker|Fen Lurker|Fen Lurker|0|||0|0||14|2|1.6|0|wetland||120|2.6",
	"hollow_widow|Hollow Widow|Hollow Widow|0|||0|0||9|1.8|1.3|0|fungal||45|2.2",
	"sporeback|Sporeback|Sporeback|0.1|nectar||0|0||10|2.2|2|0|fungal||160|1.1",
	"bonepicker|Bonepicker|Bonepicker|0.2|nectar|grave_feather|300|0||0|0|0|0|bone||40|2.2",
	"storm_kite|Storm Kite|Storm Kite|0.25|nectar|kite_ribbon|300|0||0|0|0|0|storm||35|2.6",
	"vent_drake|Vent Drake|Vent Drake|0.1|nectar||0|0||11|2|1.5|0|ember||55|2.8",
	"spire_bat|Spire Bat|Spire Bat|0.2|nectar|spire_down|240|0||0|0|0|0|frost|frost_fangs|10|3",
	"dust_moth|Dust Moth|Dust Moth|0|||0|0||0|0|0|0|bone||4|1.2",
	"pool_snapper|Pool Snapper|Pool Snapper|0|||0|0||12|1.8|1.4|0|wetland||85|1.4",
	"meadow_bull|Meadow Bull|Meadow Bull|0|||0|0||12|2.2|2|0|meadow||150|1.3",
	"canopy_sloth|Canopy Sloth|Canopy Sloth|0.45|nectar|canopy_moss|240|0||0|0|0|0|rootwood||40|0.3",
	"crown_cat|Crown Cat|Crown Cat|0.15|nectar||0|0||10|1.8|1.3|0|rootwood|rootwood_canopy|45|2.4",
	"path_beetle|Path Beetle|Path Beetle|0|||0|0||0|0|0|0|precursor||6|1",
	"gladhand|Gladhand|Gladhand|0|||0|0||0|0|0|0|living|welcoming_valley|45|1.1",
	"taster|Taster|Taster|0|||0|0||0|0|0|0|living|hungry_valley|40|0.9",
	"heartbearer|Heartbearer|Heartbearer|0|||0|0||0|0|0|0|living||110|1.2",
	"dusk_grazer|Dusk Grazer|Dusk Grazer|0.5|nectar|dusk_wool|300|0||0|0|0|0|living||55|1",
	"answer_deer|Answer Deer|Answer Deer|0.55|nectar||0|0||0|0|0|0|living||50|1.9",
	"edge_wren|Edge Wren|Edge Wren|0.45|nectar||0|0||0|0|0|0|living||6|2.6",
	"rainback|Rainback|Rainback|0|||0|0||0|0|0|0|meadow,wetland||12|0.5",
	"rime_owl|Rime Owl|Rime Owl|0.15|nectar||0|0||0|0|0|0|frost,rootwood||26|2.2",
	"storm_crow|Storm Crow|Storm Crow|0.3|nectar||0|0||0|0|0|0|storm,rootwood||18|2.9",
	"surge_runner|Surge Runner|Surge Runner|0.2|nectar||0|0||0|0|0|0|wetland,storm||22|3.4",
	"hayfinch|Hayfinch|Hayfinch|0|||0|0||0|0|0|0|meadow,ember||4|2.8",
	"root_otter|Root Otter|Root Otter|0.4|nectar||0|0||0|0|0|0|wetland,rootwood||30|2.3",
	"boiler_crab|Boiler Crab|Boiler Crab|0|||0|0||8|1.6|1.6|0|wetland,ember||40|1.9",
	"far_bat|Eave Bat|Eave Bat|0.3|nectar||0|0||0|0|0|0|storm,precursor,living,fungal||8|2.7",
	"thaw_mouse|Thaw Mouse|Thaw Mouse|0.5|nectar||0|0||0|0|0|0|saltglass,frost,meadow||5|2",
	"meal_moth|Meal Moth|Meal Moth|0|||0|0||0|0|0|0|living||5|1.4",
	"heart_beetle|Heart Beetle|Heart Beetle|0|||0|0||0|0|0|0|living||6|1.8",
	"long_grazer|Long Grazer|Long Grazer|0.15|nectar||0|0||0|0|0|0|meadow||220|1.1",
	"harvest_shrew|Harvest Shrew|Harvest Shrew|0|||0|0||0|0|0|0|meadow||6|2.8",
	"plain_vole|Plain Vole|Plain Vole|0.35|nectar||0|0||0|0|0|0|meadow,bone,saltglass,storm||8|1.9",
	"plainswift|Plainswift|Plainswift|0|||0|0||0|0|0|0|meadow,saltglass,bone,storm||6|3.6",
	"spore_wolf|Spore Wolf|Spore Wolf|0.1|nectar||0|0||8|1.7|1.2|0|meadow,fungal||55|2.7",
	"rib_spider|Rib Spider|Rib Spider|0||rib_silk|300|0||0|0|0|0|bone|leviathan_graveyard|20|1.7",
	"root_serpent|Root Serpent|Root Serpent|0|||0|0||0|0|0|0|rootwood|rootwood_underroot|130|1.6",
	"second_tenant|Second Tenant|Second Tenant|0|||0|0||0|0|0|0|precursor||60|1.1",
	"sap_turtle|Sap Turtle|Sap Turtle|0.4|nectar||0|0||0|0|0|0|rootwood||80|0.7",
	"ashpicker|Ashpicker|Ashpicker|0.2|nectar|ash_feather|300|0||0|0|0|0|ember,bone||14|2.2",
	"grave_owl|Grave Owl|Grave Owl|0.15|nectar|clean_bone|1800|0||0|0|0|0|bone,frost||24|2.3",
	"zot_hopper|Zot Hopper|Zot Hopper|0.3|nectar||0|0||0|0|0|0|storm|charged_flats|14|2.6",
	"hedge_sparrow|Hedge Sparrow|Hedge Sparrow|0.6|nectar||0|0||0|0|0|0|meadow,rootwood,fungal,wetland||6|2.2",
	"snow_finch|Snow Finch|Snow Finch|0.45|nectar||0|0||0|0|0|0|frost,saltglass,bone,storm||6|2.2",
	"winter_wren|Winter Wren|Winter Wren|0.5|nectar||0|0||0|0|0|0|frost,saltglass,bone,storm||6|2",
	"cinder_finch|Cinder Finch|Cinder Finch|0.55|nectar||0|0||0|0|0|0|ember,meadow,storm||6|2.2",
	"fen_finch|Fen Finch|Fen Finch|0.5|nectar||0|0||0|0|0|0|wetland,rootwood,meadow,fungal||6|2.1",
	"ruin_sparrow|Ruin Sparrow|Ruin Sparrow|0.6|nectar||0|0||0|0|0|0|precursor,bone,rootwood,ember||6|2.2",
	"field_crow|Field Crow|Field Crow|0.35|nectar||0|0||0|0|0|0|meadow,rootwood,fungal,wetland,bone,saltglass||12|2.4",
	"moon_moth|Moon Moth|Moon Moth|0|||0|0||0|0|0|0|meadow,ember,storm,living,fungal||6|1.4",
	"dust_lizard|Dust Lizard|Dust Lizard|0.35|nectar||0|0||0|0|0|0|ember,saltglass,bone,meadow||10|3",
	"sleet_frog|Sleet Frog|Sleet Frog|0.45|nectar||0|0||0|0|0|0|frost,wetland,saltglass||8|1.3",
	"frost_newt|Frost Newt|Frost Newt|0.5|nectar||0|0||0|0|0|0|wetland,frost||12|1.2",
	"cinder_toad|Cinder Toad|Cinder Toad|0.55|nectar||0|0||0|0|0|0|fungal,ember||16|0.8",
	"rootborer|Rootborer|Rootborer|0.2|nectar||0|0||0|0|0|0|rootwood|rootwood_canopy|18|1.2",
	"fog_calf|Fog Calf|Fog Calf|0.25|nectar||0|0||0|0|0|0|wetland||30|1",
	"mote_swarm|Mote Swarm|Mote Swarm|0||mote_dust|420|0||0|0|0|0|storm||20|1.6",
	"guest_bird|Guest Bird|Guest Bird|0.3|nectar||0|0||0|0|0|0|living||8|2.2",
	"rib_walker|Rib Walker|Rib Walker|0.35|nectar||0|0||0|0|0|0|bone|leviathan_graveyard|26|1.1",
	"pan_piper|Pan Piper|Pan Piper|0.45|nectar||0|0||0|0|0|0|meadow,saltglass||10|2",
	"logback|Logback|Logback|0.3|nectar|basic_compost|300|0||0|0|0|0|fungal,rootwood||90|0.5",
	"driftmoth|Driftmoth|Driftmoth|0|||0|0||0|0|0|0|storm,living,precursor,bone||8|1.5",
	"stillmouth|Stillmouth|Stillmouth|0|||0|0||0|0|0|0|wetland,rootwood||40|0",
	"pale_grazer|Pale Grazer|Pale Grazer|0.4|nectar||0|0||0|0|0|0|meadow,bone||70|1.6",
	"amber_snail|Amber Snail|Amber Snail|0|||0|0||0|0|0|0|rootwood||14|0.3",
	"sapwing|Sapwing|Sapwing|0.45|nectar|sapwing_film|300|0||0|0|0|0|rootwood||8|2",
	"vent_wisp|Vent Wisp|Vent Wisp|0||scar_mist|420|0||0|0|0|0|ember|ember_scar|10|1.1",
	"brambleback|Brambleback|Brambleback|0.5|nectar|bramble_seed|300|0||0|0|0|0|meadow,rootwood||60|1.3",
	"static_crab|Static Crab|Static Crab|0.25|nectar|fulgurite_shard|360|0||0|0|0|0|storm,saltglass||30|1.6",
	"dust_hawk|Dust Hawk|Dust Hawk|0.15|nectar|hawk_feather|300|0||0|0|0|0|bone||26|2.6",
	"bonebreaker|Bonebreaker|Bonebreaker|0|||0|0||11|1.8|1.3|0|bone||85|2.2",
	"zot_serpent|Zot Serpent|Zot Serpent|0||zot_skin|300|0||10|2|0.9|0|storm|charged_flats|45|2.4",
	"ironjaw|Ironjaw|Ironjaw|0||ironjaw_plate|360|0||13|1.9|1.5|0|ember,storm||160|1.5",
	"hoar_serpent|Hoar Serpent|Hoar Serpent|0|||0|0||0|0|0|0|frost,rootwood||90|1.7",
	"tumble_crab|Tumble Crab|Tumble Crab|0.45|nectar||0|0||0|0|0|0|saltglass|magnetic_dunes|22|2.4",
	"facet_beetle|Facet Beetle|Facet Beetle|0.5|nectar||0|0||0|0|0|0|bone,saltglass||12|1.4",
	"skull_hermit|Skull Hermit|Skull Hermit|0.4|nectar|worn_skull|360|0||0|0|0|0|bone|leviathan_graveyard|18|1",
	"row_grazer|Row Grazer|Row Grazer|0.45|nectar||0|0||0|0|0|0|meadow,precursor||65|1.5",
	"shardwing|Shardwing|Shardwing|0.3|nectar||0|0||0|0|0|0|saltglass|obsidian_garden|14|2.2",
	"ironworm|Ironworm|Ironworm|0.1|nectar|ironworm_plate|300|0||0|0|0|0|ember,storm||40|1",
	"driftworm|Driftworm|Driftworm|0.35|nectar||0|0||0|0|0|0|frost|frost_stillwhite|30|1.1",
	"ashswimmer|Ashswimmer|Ashswimmer|0.15|nectar||0|0||0|0|0|0|ember||22|1.4",
	"glass_snake|Glass Snake|Glass Snake|0.1|nectar|glass_shed|360|0||0|0|0|0|saltglass,frost||20|1.9",
	"steam_eel|Steam Eel|Steam Eel|0.2|nectar||0|0||0|0|0|0|ember,frost||24|1.8",
	"pan_lizard|Pan Lizard|Pan Lizard|0.4|nectar||0|0||0|0|0|0|saltglass||10|2.2",
	"seep_midge|Seep Midge|Seep Midge|0|||0|0||0|0|0|0|frost||3|1.6",
	"spiral_moth|Spiral Moth|Spiral Moth|0.35|nectar||0|0||0|0|0|0|precursor||8|1.8",
	"threshold_hound|Threshold Hound|Threshold Hound|0|||0|0||0|0|0|0|living||55|2",
	"saltpicker|Saltpicker|Saltpicker|0.25|nectar|picker_down|360|0||0|0|0|0|saltglass,bone||16|2.1",
	"marrow_leech|Marrow Leech|Marrow Leech|0|||0|0||0|0|0|0|wetland,bone||35|0.9",
	"hearth_wisp|Hearth Wisp|Hearth Wisp|0|||0|0||0|0|0|0|all||6|1.2",
	"relay_wisp|Relay Wisp|Relay Wisp|0|||0|0||0|0|0|0|precursor,storm||8|1.7",
	"gap_moth|Gap Moth|Gap Moth|0|||0|0||0|0|0|0|precursor,storm||8|2",
	"deck_weaver|Deck Weaver|Deck Weaver|0.35|nectar|deck_silk|300|0||0|0|0|0|rootwood||14|1.5",
	"lake_glider|Lake Glider|Lake Glider|0.25|nectar||0|0||0|0|0|0|frost|frost_singing|18|2.6",
	"frost_fisher|Frost Fisher|Frost Fisher|0.3|nectar|fisher_down|360|0||0|0|0|0|frost||20|2.2",
	"ash_lark|Ash Lark|Ash Lark|0.4|nectar||0|0||0|0|0|0|ember,meadow,storm,saltglass||10|2.3",
	"reedbird|Reedbird|Reedbird|0.25|nectar||0|0||0|0|0|0|wetland,rootwood,fungal,meadow||10|2.1",
	"storm_thrush|Storm Thrush|Storm Thrush|0.4|nectar||0|0||0|0|0|0|meadow,fungal,rootwood,storm||9|2.2",
	"blizzard_kite|Blizzard Kite|Blizzard Kite|0.25|nectar|kite_pennant|300|0||0|0|0|0|storm,frost||15|2.5",
	"shard_moth|Shard Moth|Shard Moth|0||shard_wing|900|0||0|0|0|0|saltglass,precursor||9|1.9",
	"walking_root|Walking Root|Walking Root|0||root_crown|420|0||0|0|0|0|living||45|0.7",
	"scaldback|Scaldback|Scaldback|0.25|nectar|fen_scute|300|0||0|0|0|0|wetland,ember||45|1.1",
	"row_tender|Row Tender|Row Tender|0|||0|0||0|0|0|0|precursor||40|1.3",
	"feral_tender|Feral Tender|Feral Tender|0|||0|0||7|1.1|1.6|0|precursor|precursor_untended|55|1.6",
	"blink_hare|Blink Hare|Blink Hare|0.1|nectar||0|0||0|0|0|0|precursor,storm||10|3.4",
	"sky_jelly|Sky Jelly|Sky Jelly|0|||0|0||0|0|0|0|storm||12|1",
	"hearth_dog|Hearth Dog|Hearth Dog|0|||0|0||0|0|0|0|||0|0",
	"false_greeter|False Greeter|False Greeter|0|||0|0||0|0|0|0|living,precursor||25|1.2",
	"storm_roc|Storm Roc|Storm Roc|0||roc_feather|600|0||0|0|0|0|storm||120|3.2",
	"feral_warden|Feral Bailiff|Feral Bailiff|0|||0|0|requisition:1|11|1.3|1.4|0|precursor|precursor_untended|90|1.9",
	"heartling|Heartling|Heartling|0.7|nectar||0|0||0|0|0|0|living||8|1.6",
	"grass_leviathan|Grass Leviathan|Grass Leviathan|0|||0|0|coat_slab:4,soft_fiber:4|30|2.6|1.6|1|meadow,storm||600|0.9",
	"cloud_whale|Cloud Whale|Cloud Whale|0|||0|0|whale_down:3,dew_essence:4|25|3.2|1.8|1|storm||500|1.4",
	"storm_leviathan|Storm Leviathan|Storm Leviathan|0|||0|0|leviathan_plate:4,bone_fragment:4|40|2.8|1.8|1|bone,storm||800|0.7",
	"garden_colossus|Garden Colossus|Garden Colossus|0|||0|0|prismatic_core:2|45|3|2|1|precursor||700|0.6",
	"sleeping_mountain|Sleeping Mountain|Sleeping Mountain|0|||0|0|cinder_scale:3,bone_fragment:3|55|3.4|2.2|1|ember||900|0",
	"glass_behemoth|Glass Behemoth|Glass Behemoth|0||behemoth_glass|600|0|behemoth_glass:4,saltglass_shard:4|35|2.6|1.6|1|saltglass||450|0.8",
	"old_marrow|Old Marrow|Old Marrow|0|||0|0|bonemoss:4,bone_fragment:3|30|2.4|1.8|1|bone||550|0.5",
	"winter_mother|Winter Mother|Winter Mother|0||mother_wool|480|0|mother_wool:5,coat_slab:2|38|2.6|1.6|1|frost|frost_stillwhite|500|0.9",
	"dune_whale|Dune Whale|Dune Whale|0|||0|0|leviathan_hide:3,lodestone_sand:4|35|2.8|1.7|1|saltglass,storm||480|1.1",
	"great_hermit|Great Hermit|Great Hermit|0|||0|0|tender_husk:3,glow_spore:4|28|2.4|1.8|1|fungal||400|0.4",
	"tempest_worm|Tempest Worm|Tempest Worm|0|||0|0|fulgurite_shard:6,carapace_scale:3|42|3|1.6|1|storm|charged_flats|520|1.3",
	"mirror_jelly|Mirror Jelly|Mirror Jelly|0|||0|0||0|0|0|0|wetland|mirror_marsh|20|0.5",
	"pond_skater|Pond Skater|Pond Skater|0|||0|0||0|0|0|0|wetland||10|2.2",
	"brine_jelly|Brine Jelly|Brine Jelly|0|||0|0||0|0|0|0|wetland,saltglass||22|0.5",
	"sumpfish|Sumpfish|Sumpfish|0.25|nectar||0|0||0|0|0|0|wetland,fungal||18|1.1",
	"brook_minnow|Brook Minnow|Brook Minnow|0|||0|0||0|0|0|0|wetland,meadow,rootwood||6|1.8",
	"ice_maw|Ice Maw|Ice Maw|0|||0|0||14|1.8|1.5|0|frost||60|1.6",
	"drift_krill|Drift Krill|Drift Krill|0|||0|0||0|0|0|0|wetland,frost||8|0.9",
	"deep_carp|Deep Carp|Deep Carp|0|||0|0||0|0|0|0|wetland,rootwood,living||55|0.7",
	"pale_eel|Pale Eel|Pale Eel|0|||0|0||9|1.5|1.6|0|frost,wetland||30|1.4",
	"plunge_duck|Plunge Duck|Plunge Duck|0.55|nectar||0|0||0|0|0|0|wetland,meadow||16|2.4",
	"mirror_fish|Mirror Fish|Mirror Fish|0.2|nectar||0|0||0|0|0|0|wetland|mirror_marsh|12|1",
	"lake_leviathan|Lake Leviathan|Lake Leviathan|0|||0|0|leviathan_plate:3,leviathan_hide:3|45|3|2|1|wetland,frost||800|0.6",
	"deep_reef|Deep Reef|Deep Reef|0|||0|0||0|0|0|0|wetland||80|0",
	"diver_beetle|Diver Beetle|Diver Beetle|0.3|nectar||0|0||0|0|0|0|meadow,wetland,rootwood,fungal||10|1.3",
	"dartfisher|Dartfisher|Dartfisher|0.2|nectar||0|0||0|0|0|0|meadow,wetland,rootwood||11|2.6",
	"glyph_carp|Glyph Carp|Glyph Carp|0.55|nectar||0|0||0|0|0|0|wetland,precursor||34|0.8",
	"silver_skater|Silver Skater|Silver Skater|0.4|nectar||0|0||0|0|0|0|storm||10|2.6",
	"silverfin|Silverfin|Silverfin|0||silver_scale|2100|0||0|0|0|0|storm||14|1.7",
	"plated_crab|Plated Crab|Plated Crab|0.3|nectar||0|0||0|0|0|0|storm||26|0.9",
	"silver_dipper|Silver Dipper|Silver Dipper|0.5|nectar||0|0||0|0|0|0|storm||12|2.2",
	"mirror_heron|Mirror Heron|Mirror Heron|0.15|nectar||0|0||0|0|0|0|wetland|mirror_marsh|20|1.8",
	"lodestone_hound|Lodestone Hound|Lodestone Hound|0.08|nectar||0|0|lodestone_plate:2|22|2.2|1.8|0|storm|magnetic_dunes|90|3.1",
	"fall_hawk|Fall Hawk|Fall Hawk|0.05|nectar||0|0|fall_plume:2|0|0|0|0|storm|skyfall_basin|55|3.2",
	"hush_hound|Hush Hound|Hush Hound|0.05|nectar||0|0|hush_gel:2|20|2|1.6|0|living|twominded_valley|120|3.4",
	"gloom_skitter|Gloom Skitter|Skitter|0.3|nectar||0|0|gloom_chitin:1|0|0|0|0|||0|0",
	"spore_husk|Spore Husk|Husk|0|nectar|husk_spore|600|0|husk_spore:2,gloom_chitin:1|0|0|0|0|||0|0",
]

static var _cache: Dictionary = {}


## One species' interaction row as a dictionary; {} for an
## unknown id (a newer table's species must not crash an
## older reader — save law).
static func def_of(id: String) -> Dictionary:
	if _cache.is_empty():
		for row: String in ROWS:
			var p := row.split("|")
			var loot: Array = []
			if not p[8].is_empty():
				for pair: String in p[8].split(","):
					var bits := pair.split(":")
					loot.append([bits[0], int(bits[1])])
			var biomes: Array[String] = []
			if not p[13].is_empty() and p[13] != "all":
				for family: String in p[13].split(","):
					biomes.append(family)
			_cache[p[0]] = {
				"id": p[0], "name": p[1], "pet_name": p[2],
				"tame_chance": float(p[3]), "bait": p[4],
				"byproduct_item": p[5],
				"byproduct_seconds": float(p[6]),
				"byproduct_tamed_only": p[7] == "1",
				"kill_loot": loot,
				"hunt_damage": float(p[9]),
				"hunt_bite_range": float(p[10]),
				"hunt_bite_cooldown": float(p[11]),
				"hunt_provoked_only": p[12] == "1",
				"has_hunt": float(p[9]) > 0.0,
				"bonus_biomes": biomes,
				"bonus_all": p[13] == "all",
				"bonus_variant": p[14],
				"bonus_health": float(p[15]),
				"bonus_speed": float(p[16]),
			}
	return _cache.get(id, {})


## Every interaction row, table order (panel shelves and the
## driven census read this; gameplay reads def_of).
static func all_defs() -> Array:
	def_of("")
	var out: Array = []
	for row: String in ROWS:
		out.append(_cache[row.split("|")[0]])
	return out
