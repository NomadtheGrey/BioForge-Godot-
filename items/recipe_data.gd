class_name BioForgeRecipeData
extends RefCounted
## The recipe book — slice 8 batch 2 (forge + recipes).
##
## Provenance: extracted 2026-12-13 from the web reference
## (src/game/items/recipesData.ts RECIPES, evaluated through
## tsx so subgroup/base-supply membership resolve by the web
## classifiers in forgeSubgroups.ts + baseSupplies.ts, the
## same evaluated-at-extraction law as drop shapes).
## Census: 85 web recipes — 71 composites, 10 defenses,
## plus craft_holding_pen (2026-12-14, Godot-born with
## Clarissa's pens; cost DRAFT for Adam's pin pass) and
## craft_calling_bloom / craft_bitterthorn_ward
## (2026-12-14, the Player's Hand; costs DRAFT).
## 3 fertilizers, 1 seeds; 1 kind-spend
## (craft_compost_from_scraps: any cap x4 + any gel x1),
## 3 shield grafts, 3 lodestone sets, 1 finale-gated
## (craft_deep_biotunnel, finaleGate 'visit' — the
## Departure's gift, off the shelf until the Answer visit).
## Recipe-sense swaps 2026-12-14 (Adam: obvious fixes
## first; RECIPE-SENSE-AUDIT.md): named materials paid
## (chitin-glass, root furniture, memorial, lantern lamp,
## spore canopy, vine ladder, lure), bone_meal into Yield
## Fertilizer, dew tax dropped where unexplained, pen
## pellets -> compost (feed stays a runtime cost). Web
## recipes unchanged — divergence noted in tracker.
## Clean bone production + bone spending 2026-12-14
## (Adam: "allow clean bone to be produced"): clean_bone
## grown from bone_meal + resin_sap (counts DRAFT), so
## supply no longer hangs on the Grave Owl alone; the
## owl shed stays the wild door. Bone spending lands on
## singular pieces per shelf audit option (c) — forge,
## helm, shield line, husk — see bone, paid bone.
## Refinement (Adam, same evening): bone belongs to
## the gauntlet FRAME (canonical bone wrist ribs), not
## sprinkled across tool modules — modules pay for
## what they are. No base gauntlet recipe exists yet
## (starting gear), so the frame's bone is a named
## seam until one does. Bulk pieces unchanged.
## Stretch pass 2026-12-14 (Adam: adjust the sentences
## unless way too cheap): cheapness check flagged the
## Field Synthesizer (remote crafting, no core), the
## Saltglass Pane (frame from nothing), and the Hutch
## Kit (nutrient unpaid) — ingredient additions, counts
## DRAFT. Remaining stretches get honest copy: dew's
## life-water role stated or the tax dropped, named
## materials softened to what is paid. Briar/membrane
## items still await Adam's pin; those names remain.
## Access tiers are NOT baked: items/forge.gd derives them
## from the recipe graph + gear pins exactly as web
## getRecipeTier/accessTierOf do, so label and lock agree.
##
## Row format (pipe-delimited, one recipe per line):
## id|output_id|output_count|name|category|craft_ms|
##   ingredients(id:count,...)|kind_ingredients(kind:count,...)|
##   flags(finale:visit,graft:<shield>,lodestone:<shield>,base)|
##   subgroup|description
## 'base' marks base-supply membership (web isBaseSupply);
## subgroup is the Structures-view shelf (web forgeSubgroupOf,
## a partition — defenses membership wins, no double-listing).

const RECIPE_ROWS: Array[String] = [
	"craft_hand_lantern_fern|hand_lantern_fern|1|Hand Lantern-Fern|seeds|1500|seed_lantern_fern:1,basic_compost:1|||more|Pot a young lantern-fern in a compost cup to carry in your left hand — a living torch for dark places.",
	"craft_bio_forge_station|bio_forge_station|1|Bio-Forge Station|composites|4000|clean_bone:2,carapace_scale:2,cinder_scale:1,resin_sap:2,soft_fiber:2||base|stations|Grow a second Bio-Forge on a clean-bone ribcage, cinder scale at its heart for the heat — an advanced bio-fabrication station for late-tier synthesis.",
	"craft_growth_fertilizer|growth_fertilizer|2|Growth Fertilizer|fertilizers|1500|basic_compost:2,bio_pellet:2|||more|Mix organic compost and critter Bio-Pellets to accelerate plant maturation.",
	"craft_yield_fertilizer|yield_fertilizer|2|Yield Fertilizer|fertilizers|2000|bone_meal:1,bio_pellet:1,dew_essence:1|||more|Blend bone meal and Bio-Pellets in dew essence — soil food from soil food, to boost harvest yield.",
	"craft_clean_bone|clean_bone|1|Grow Clean Bone|composites|2000|bone_meal:2,resin_sap:1||base|materials|Knit bone meal and resin sap in the synthesizer until the meal sets into bone stock — grown, not gathered, same clean grain the Grave Owl leaves at the roost.",
	"craft_root_tile|root_tile_floor|4|Root-Tile Floor (x4)|composites|1000|soft_fiber:2,basic_compost:1||base|walls|Weave Ribbon-Moss fiber over compost until the mat roots itself stiff — a floor tile that holds like rootwork.",
	"craft_pen_fence|pen_fence|2|Briar Fence (x2)|composites|1000|soft_fiber:2,resin_sap:1||base|ways|Lash fiber stakes, resin-hardened to a thorn's temper, into pen panels. Two to a craft, points out.",
	"craft_pen_gate|pen_gate|1|Briar Gate|composites|1500|soft_fiber:3,resin_sap:2||base|ways|Frame a hardened-fiber panel and hang it on a resin hinge — the one gap in the pen that opens, and only for you.",
	"craft_holding_pen|holding_pen|1|Holding Pen|composites|3000|soft_fiber:6,resin_sap:3,basic_compost:2||base|home|Grow a thorn-hard fiber ring, compost-fed, with a trough at its heart. Pen two tamed adults of a kind, order them to stay, and keep the trough fed with Bio-Pellets — kept animals, kept fed, make more of themselves. Pens grown near each other join into a yard and hold more than both alone.",
	"craft_calling_bloom|calling_bloom|1|Calling Bloom|composites|3000|vibrant_petal:3,sweet_nectar:2,soft_fiber:2||base|home|Grow a flower that calls the country: this zone's wild life returns fuller and quicker, up to what the land was dealt — never beyond, never what it was not dealt. One dial per zone.",
	"craft_bitterthorn_ward|bitterthorn_ward|1|Bitterthorn Ward|composites|3000|soft_fiber:4,resin_sap:3,carapace_scale:2||base|defenses|Grow a carapace-barbed thorn-post that wards the country: nothing wild arrives or is born in this zone, and residents walk out as the country allows. Species-blind, kept animals untouched. One dial per zone.",
	"craft_rootweave_wall|rootweave_wall|2|Rootweave Wall (x2)|composites|1200|soft_fiber:3,resin_sap:1||base|walls|Weave root slats and fiber withies into opaque wall panels, bound with resin. Cheap cover that asks nothing of a beetle.",
	"craft_saltglass_pane|saltglass_pane|1|Saltglass Pane|composites|1500|saltglass_shard:2,soft_fiber:1||base|walls|Set a sheet of saltglass in a woven fiber frame with a mullion cross — a window that asks only for what the Prism Beds shed.",
	"craft_hearthpod|hearthpod|1|Hearthpod|composites|2500|soft_fiber:2,resin_sap:2,glow_spore:1||base|home|Grow a hearth-organ: glow-spore culture fermenting slow inside a fiber-resin pod, warm as a held hand, amber-lit, and never able to burn a thing.",
	"craft_chitin_wall|chitin_glass_wall|2|Chitin-Glass Wall (x2)|composites|1200|carapace_scale:1,saltglass_shard:1,resin_sap:1||base|walls|Set carapace scale in saltglass, bonded with flex resin — chitin and glass, both paid.",
	"craft_iris_door|iris_slit_door|1|Iris-Slit Proximity Door|composites|2000|resin_sap:3,vibrant_petal:2,soft_fiber:2||base|ways|Living wall section: vibrant petals grown thick into iris blades, fiber tendons drawing them open upon proximity, resin sealing the rim.",
	"craft_lantern_post|lantern_fern_post|1|Lantern-Fern Lamp|composites|1200|seed_lantern_fern:1,soft_fiber:2,basic_compost:1||base|light|Root a lantern-fern in compost on a fiber post — a bioluminescent pillar providing ambient light.",
	"craft_bone_chime_sentinel|bone_chime_sentinel|1|Bone Chime Sentinel|composites|2400|clean_bone:2,rib_silk:2,chime_straw:3,worn_skull:1||base|defenses|Grow a bone-frame warning sentinel: it chimes when hunters walk within its regard, so the camp is never ambush country again.",
	"craft_planter|planter|1|Planter|composites|2400|resin_sap:2,soft_fiber:2,basic_compost:1||base|home|Grow a handsome pot with soil already in it: plant one seed or cutting and it grows where you put it — a plant with an address.",
	"craft_mycologist_wall|mycologist_wall|1|Mycologist's Wall|composites|3000|soft_fiber:4,resin_sap:2,living_thread:1||base|home|Grow a lattice wall that mounts fungus caps — thirty-seven kinds, one of each — and keeps them working: glow caps light the camp, rot-eaters compost at its foot.",
	"craft_vine_ladder|vine_ladder|1|Vine Ladder|composites|1200|mouth_vine:1,soft_fiber:2||base|ways|Train a mouth-vine cutting into a ladder that grips a wall face and carries you between stories — mind your ankles until it knows the garden.",
	"craft_cultivation_mound|cultivation_mound|2|Cultivation Mound (x2)|composites|1000|basic_compost:2,soft_fiber:1||base|stations|Enriched soil mound engineered for planting domestic flora.",
	"craft_spore_canopy|spore_canopy|1|Spore-Canopy Ceiling|composites|2000|soft_fiber:4,resin_sap:2,glow_spore:1,dew_essence:1||base|walls|Domed spore-canopy shelter that shields the interior and harvests rainwater, glow spores in the weave.",
	"craft_snap_trap_turret|tamed_snap_trap_turret|1|Snap-Trap Defense Sentry|defenses|3000|seed_snap_trap:1,carapace_scale:2,resin_sap:3||base|defenses|Stationary defensive bio-turret that targets and subdues wild hostile predators.",
	"craft_synthesizer_graft|gauntlet_synthesizer_upgrade|1|Field Synthesizer|composites|3000|carapace_scale:3,resin_sap:3,dew_essence:2,prismatic_core:1|||more|Graft a miniature bio-forge onto your gauntlet: carapace shell, resin sac, dew charge, and a prismatic core for a heart. Remote tier 1-2 synthesis — the bench is your hand.",
	"craft_scanner_module|gauntlet_scanner_module|1|Scanner Module|composites|2000|dew_essence:2,carapace_scale:1|||more|Graft an eye onto your gauntlet — unlocks the Bio-Scanner (tool 2).",
	"craft_planter_module|gauntlet_planter_module|1|Planter Module|composites|2000|soft_fiber:2,basic_compost:1|||more|Graft a green thumb onto your gauntlet — unlocks the Planter Trowel (tool 3): plant seeds, and feed what grows by applying fertilizer. One trowel, both duties.",
	"craft_builder_module|gauntlet_builder_module|1|Builder Module|composites|2000|resin_sap:3,soft_fiber:2|||more|Graft a builder's thumb onto your gauntlet — unlocks the Bio-Builder (tool 6).",
	"craft_solvent_module|gauntlet_solvent_module|1|Solvent Module|composites|2000|dew_essence:2,resin_sap:1|||more|Graft a solvent sprayer onto your gauntlet: dew essence is the solvent, a resin bladder the tank. Unlocks the Solvent Sprayer (tool 4).",
	"craft_lure_module|gauntlet_lure_module|1|Taming Lure Module|composites|2000|sweet_nectar:1,soft_fiber:2|||more|Graft a sweet lure onto your gauntlet — unlocks the Taming Lure (tool 5).",
	"craft_briar_barb|briar_barb|1|Briar Barb|composites|2500|resin_sap:2,soft_fiber:2,carapace_scale:1|||more|Grow a resin-hardened fiber thorn, carapace-footed, off the gauntlet knuckle — unlocks the Striker slot (tool 7), close draw.",
	"craft_spit_pod|spit_pod|1|Spit Pod|composites|2500|soft_fiber:2,dew_essence:2,resin_sap:1|||more|Grow a squeezable pod along the gauntlet wrist: fiber spines hardened in resin, dew pressure behind them — unlocks the Striker slot (tool 7), ranged draw.",
	"craft_chitin_fang|chitin_fang|1|Chitin Fang|composites|3000|briar_barb:1,carapace_scale:2,cinder_scale:1|||more|Regrow the Briar Barb through layered carapace and cinder scale into a fire-hardened fang. Consumes the Barb.",
	"craft_spore_puffer|spore_puffer|1|Spore Puffer|composites|3000|spit_pod:1,bio_pellet:2,glow_spore:2|||more|Regrow the Spit Pod around a fungal heart so its shots burst in spore. Consumes the Pod.",
	"craft_glass_sting|glass_sting|1|Glass Sting|composites|4000|chitin_fang:1,saltglass_shard:2,living_thread:1|||more|Regrow the Chitin Fang to a saltglass edge on a living-thread spine. Consumes the Fang.",
	"craft_storm_lance|storm_lance|1|Storm Lance|composites|4000|spore_puffer:1,fulgurite_shard:1,prismatic_core:1,living_thread:1|||more|Regrow the Spore Puffer around a fulgurite spine and a prismatic heart. Consumes the Puffer.",
	"craft_woven_pouch|woven_pouch|1|Woven Pouch|composites|2000|soft_fiber:6|||more|Weave a belt pouch from Ribbon-Moss fiber — every stack you carry grows to 25.",
	"craft_resin_satchel|resin_satchel|1|Resin-Bound Satchel|composites|2500|resin_sap:4,resonant_reed:4,soft_fiber:2|||more|Stiffen a satchel with resin and wetland reeds — every stack you carry grows to 50.",
	"craft_living_rucksack|living_rucksack|1|Living Rucksack|composites|3000|carapace_scale:4,prismatic_core:1,soft_fiber:4|||more|Grow a symbiote pack around a prismatic heart — carapace shell, fiber flesh the heart keeps alive — every stack you carry grows to 100.",
	"craft_storage_pod|storage_pod|1|Storage Pod|composites|2500|resin_sap:4,soft_fiber:4,carapace_scale:2||base|home|Grow a storage pod to place with the Bio-Builder: resin-sealed fiber walls under carapace ribs. 4 kinds of things, 25 each. Click it to open.",
	"craft_root_table|root_table|1|Root Table|composites|1500|heartwood:1,resin_sap:1,soft_fiber:1||base|home|Join a heartwood slab to four root legs, resin-bound.",
	"craft_root_stool|root_stool|1|Root Stool|composites|1000|ironwood:1,soft_fiber:2||base|home|Ironwood legs, a fiber-woven seat, no arguments.",
	"craft_woven_rug|woven_rug|1|Woven Rug|composites|1200|soft_fiber:3||base|walls|Weave fiber thick enough to walk on.",
	"craft_root_shelf|root_shelf|1|Root Shelf|composites|1500|heartwood:1,resin_sap:1,soft_fiber:2||base|home|A standing frame of heartwood shelves, resin-bound.",
	"craft_root_bed|root_bed|1|Root Bed|composites|2500|heartwood:1,soft_fiber:3,resin_sap:1,dew_essence:1||base|home|A heartwood frame and a fiber-soft mattress, dew-damp so it stays living-soft. For resting — never for returning.",
	"craft_slumber_husk|slumber_husk|1|Slumber Husk|composites|3000|root_bed:1,bog_jelly:2,clean_bone:1,soft_fiber:3,dew_essence:2,living_thread:1||base|home|Grow the root bed INTO a living hollow: a clean-bone ribcage spine, quivering gel-flesh under a fiber skin, stitched with living thread, kept alive with dew. It breathes whether you are in it or not — and it sleeps you through the night, straight to dawn.",
	"craft_sample_rack|sample_rack|1|Sample Rack|composites|2000|soft_fiber:2,resin_sap:2||base|stations|Grow a specimen rack for the collection: twenty-four shelves of sample vials, and nothing else fits them.",
	"craft_storage_kit_hutch|storage_kit_hutch|1|Hutch Growth Kit|composites|2500|resin_sap:4,resonant_reed:2,soft_fiber:2,bio_pellet:1|||more|Apply to a placed Storage Pod from its panel: pellet-fed, reed-stiffened growth into a Hutch — 8 kinds of things, 50 each.",
	"craft_storage_kit_vault|storage_kit_vault|1|Vault Growth Kit|composites|3000|carapace_scale:4,prismatic_core:1,resin_sap:2|||more|Apply to a placed Storage Hutch from its panel: carapace ribs around a prismatic capacity-heart grows it into a Vault — 12 kinds of things, 100 each.",
	"craft_resonant_antenna_fan|resonant_antenna_fan|1|Resonant Antenna Fan|composites|2000|resonant_reed:4,soft_fiber:2|||more|Fan resonant reeds wide and bind them in soft fiber — an ear the size of a sail.",
	"craft_sonar_receiver|sonar_receiver|1|Sonar Receiver|composites|2000|sonar_vane:2,prismatic_core:1|||more|Tune shed glider vanes around a prismatic core until the world starts answering back.",
	"craft_chitin_housing|chitin_housing|1|Chitin Housing|composites|2500|carapace_scale:3,resin_sap:2|||more|Seal carapace scales in resin sap — a shell that shrugs off weather, mud, and worse.",
	"craft_biolume_power_cell|biolume_power_cell|1|Biolume Power Cell|composites|2000|seed_lantern_fern:1,dew_essence:2,bio_pellet:2|||more|Wake lantern-fern spores in dew essence and bio-pellets — power that glows because it is alive.",
	"craft_prismatic_field_radar|prismatic_field_radar|1|Prismatic Field Radar|composites|4000|resonant_antenna_fan:1,sonar_receiver:1,chitin_housing:1,biolume_power_cell:1|||more|Grow the four subassemblies into one instrument. Tier 2 by the recipe graph — it is built from built things. It rides in the Homestead Helm and pings caves, ruins, and deep shafts on the minimap.",
	"craft_prismatic_lifefinder|prismatic_lifefinder|1|Prismatic Lifefinder|composites|4000|resonant_antenna_fan:1,biolume_power_cell:1,glow_spore:2,dew_essence:1|||more|Grow the second listening array onto the helm radar — glow spore and dew tuned to living warmth — the upgrade that hears the living. The radar itself stays; this is a growth, not a replacement.",
	"craft_homestead_helm|homestead_helm|1|Homestead Helm|composites|2500|carapace_scale:2,clean_bone:1,soft_fiber:2,resin_sap:1|||more|Grow the helmet platform from hearthlands country — a shell cap on clean-bone struts, with a band ready for radar. Every lens you ever grind mounts here.",
	"craft_trail_lens|trail_lens|1|Trail Lens|composites|2000|sunshard:1,resin_sap:1|||more|A sunshard lens in a resin seat: names the family of the country you stand in.",
	"craft_spore_filter|spore_filter|1|Spore Filter|composites|2000|glow_spore:2,soft_fiber:1,resin_sap:1|||more|Weave glow spore into a living mask: the Hollow's tax stops at the filter.",
	"craft_biolume_visor|biolume_visor|1|Biolume Visor|composites|2500|sunshard:2,glow_spore:2|||more|Sunshard and glow spore ground together: living light, read through the deepest dark.",
	"craft_shade_visor|shade_visor|1|Shade Visor|composites|2000|saltglass_shard:1,resin_sap:1|||more|A saltglass pane in resin: glare country dims to bearable.",
	"craft_identifier_lens|identifier_lens|1|Identifier Lens|composites|3000|saltglass_shard:2,prismatic_core:1|||more|Saltglass around a prismatic heart: the country gives up its name — family, variant, and all.",
	"craft_glyph_lens|glyph_lens|1|Glyph Lens|composites|3000|precursor_shard:2,saltglass_shard:1|||more|Precursor shard behind saltglass: the old script reads deeper, and caches glow through ruin walls.",
	"craft_charge_sight|charge_sight|1|Charge Sight|composites|3000|fulgurite_shard:1,prismatic_core:1|||more|Fulgurite over a prismatic heart: a coming strike paints its own warned spot on the ground.",
	"craft_quicksteps|quicksteps|1|Quicksteps|composites|2000|soft_fiber:3,resin_sap:2,carapace_scale:1|||more|Grow the base set of the movement platform — living footwear on carapace soles, fitted to your own feet. Every impediment growth mounts on this pair.",
	"craft_waders|waders|1|Waders|composites|2000|dew_essence:2,soft_fiber:1,resin_sap:1|||more|Dew-stocked, resin-sealed leg wraps: the Mirror Marsh's drag, answered.",
	"craft_stillsteps|stillsteps|1|Stillsteps|composites|2500|webfoots:1,dew_essence:2,resin_sap:1|||more|The Webfoots grown further — a tension film of dew and resin under the sole: walk the water.",
	"craft_webfoots|webfoots|1|Webfoots|composites|2500|resonant_reed:2,soft_fiber:2,resin_sap:1|||more|Reed-vane webs, resin-stiffened: the swim becomes a stroke, not a struggle.",
	"craft_ember_soles|ember_soles|1|Ember Soles|composites|2500|obsidian_shard:2,resin_sap:1|||more|Obsidian tread in heat-cured resin: cross the fire country on your own feet.",
	"craft_windlung_sprig|windlung_sprig|1|Windlung Sprig|composites|2500|puff_down:2,soft_fiber:2,dew_essence:1|||more|A first small lung for the Quicksteps, down-lined and dew-fed: every effort costs less, every rest gives more.",
	"craft_windlung_bellows|windlung_bellows|1|Windlung Bellows|composites|4000|windlung_sprig:1,whale_down:1,living_thread:1,spire_down:2|||more|The Sprig grown out into paired bellows: sprinting is cheap and breath comes back fast.",
	"craft_windlung_heart|windlung_heart|1|Windlung Heart|composites|5000|windlung_bellows:1,fall_plume:1,heart_sap:2,living_thread:1|||more|The Bellows grown into a true second heart for the road: a sprint barely sips, and a spent bar refills almost at once.",
	"craft_biotunnel_mouth|biotunnel_mouth|2|BioTunnel Mouths|composites|4000|prismatic_core:1,bio_pellet:2,living_thread:2,resin_sap:4||base|ways|Grow a BioTunnel: ONE organism with two mouths. The recipe grows the pair — set one mouth down by hand where you stand, carry the other wherever the tunnel should lead, and step through. Pellet-fed growth, living-thread throat, then no fuel and no food: the tunnel simply lives. One pair at a time.",
	"craft_compost_from_scraps|basic_compost|2|Compost from Scraps|fertilizers|2500||cap:4,gel:1|base|materials|Grind down whatever caps and gels the country gave you — any four caps, any one gel — into honest compost.",
	"craft_memorial|memorial|1|The Memorial|composites|4000|heartwood:2,saltglass_shard:4,soft_fiber:4||base|stations|Raise the remembering ground: heartwood posts, saltglass, and woven fiber. Plant the beanstalk in it, tend it day by day, and climb.",
	"craft_deep_biotunnel|deep_biotunnel_mouth|1|The Deep BioTunnel|composites|8000|prismatic_core:1,lodestone_plate:2,living_thread:4,heart_sap:3,resin_sap:6||finale:visit,base|ways|Grow the tunnel that doesn't stop: down, and through, and out. Heart sap and lodestone paid as significance, not anatomy. Their gift, at Tier 4 — set the mouth down and descend.",
	"craft_culture_vat|culture_vat|1|Culture Vat|composites|3000|resin_sap:4,soft_fiber:3,basic_compost:2,dew_essence:2||base|stations|Grow a Culture Vat to place with the Bio-Builder: a resin-sealed fiber sac over compost culture, dew-kept alive. Feed it a creature's Sample and the right soup, and it grows the creature — imprinted, and following you. Renewal, the BioForge way.",
	"craft_vat_kit_rich|vat_kit_rich|1|Rich Culture Kit|composites|2500|bio_pellet:2,resin_sap:2|||more|Apply to a placed Culture Vat from its panel: richens the culture for wild-country creatures and anything that hunts.",
	"craft_vat_kit_deep|vat_kit_deep|1|Deep Culture Kit|composites|3000|bio_pellet:2,living_thread:1,prismatic_core:1|||more|Apply to a richened Culture Vat from its panel: living thread and a prismatic core ripen the culture for the wild country — Tier 3 homes and the variant-gated rares.",
	"craft_scute_shield|scute_shield|1|Scute Shield|defenses|3000|field_scute:3,clean_bone:1,resin_sap:2,soft_fiber:2|||defenses|Grow overlapping Boneback scutes onto a clean-bone frame, resin-lashed, worn on the forearm. Tier 1 of the shield line — the Left Hand's wall.",
	"craft_lantern_shield|lantern_shield|1|Lantern Shield|defenses|4000|hand_lantern_fern:1,scute_shield:1,resin_sap:4,glow_spore:3|||defenses|Grow a Hand Lantern-Fern into the face of a Scute Shield. Tier 2: the wall is unchanged — the tier buys the light. Consumes the lantern and the shield.",
	"craft_fenback_shield|fenback_shield|1|Fenback Shield|defenses|5000|lantern_shield:1,fen_scute:4,saltglass_shard:2,living_thread:2|||defenses|Grow Scaldback fen-scutes around a Lantern Shield until the ward wraps the bearer. Tier 3, consume-and-keep: the lamp and any spike graft survive the grow.",
	"craft_plume_charm|plume_charm|1|Plume Charm|composites|4000|fall_plume:1,spire_down:2,soft_fiber:2|||more|Weave a Fall Hawk plume through spire-down until the charm remembers the air. Carried, a fast fall glides instead of dropping.",
	"craft_banner_post|banner_post|1|Banner Post|composites|4000|banner_fiber:2,kite_pennant:1,gale_straw:2,resin_sap:1||base|home|Grow a tall marker post and hang it with pennant cloth. Placed bare; click it later with any cloth, silk, or wool in hand to dye the banner that cloth's color.",
	"graft_spikes_scute|scute_shield|1|Spike Graft — Scute Shield|defenses|2500|scute_shield:1,clean_bone:2,resin_sap:2||graft:scute_shield|defenses|Graft clean-bone spikes across the Scute Shield's face. A Tier 2 addition: strikes landing on the shield answer with bone-spike damage — minor carried, more braced. The shield stays; the graft is what grows.",
	"graft_spikes_lantern|lantern_shield|1|Spike Graft — Lantern Shield|defenses|2500|lantern_shield:1,clean_bone:2,resin_sap:2||graft:lantern_shield|defenses|Graft clean-bone spikes across the Lantern Shield's face — the lamp keeps its seat between the spikes. A Tier 2 addition; the graft survives the shield's later consume-upgrades.",
	"graft_spikes_fenback|fenback_shield|1|Spike Graft — Fenback Shield|defenses|2500|fenback_shield:1,clean_bone:2,resin_sap:2||graft:fenback_shield|defenses|Graft clean-bone spikes across the Fenback's wider plates. A Tier 2 addition; spore bursts shed by a braced, grafted Fenback carry bone-pricks.",
	"set_lodestone_scute|scute_shield|1|Set Lodestone — Scute Shield|defenses|2500|scute_shield:1,lodestone_plate:2,carapace_scale:3,resin_sap:3||lodestone:scute_shield|defenses|Set lodestone plates into the Scute Shield: the shield gains the pull — worn, drops drift to you from nine meters; braced, from thirteen.",
	"set_lodestone_lantern|lantern_shield|1|Set Lodestone — Lantern Shield|defenses|2500|lantern_shield:1,lodestone_plate:2,carapace_scale:3,resin_sap:3||lodestone:lantern_shield|defenses|Set lodestone plates into the Lantern Shield: the shield gains the pull — worn, drops drift to you from nine meters; braced, from thirteen.",
	"set_lodestone_fenback|fenback_shield|1|Set Lodestone — Fenback Shield|defenses|2500|fenback_shield:1,lodestone_plate:2,carapace_scale:3,resin_sap:3||lodestone:fenback_shield|defenses|Set lodestone plates into the Fenback Shield: the shield gains the pull — worn, drops drift to you from nine meters; braced, from thirteen.",
]

## Category kinds (web itemKinds.ts ITEM_KINDS): members in
## spend-list order; the resolver in items/forge.gd spends
## most-abundant-first, ties in this order.
## Row format: kind|label|member,member,...
const KIND_ROWS: Array[String] = [
	"cap|Any Cap|ink_cap,stormcap,saltcap_heart,tomb_cap,glass_cap,door_cap,static_cap,hearth_cap,bed_cap,scar_cap,strike_cap,dune_cap,still_cap,canopy_cap,gloom_cap,row_cap,wild_cap,dust_cap,marrow_cap,rib_cap,scald_cap,compost_cap,brine_cap,iron_cap,hedge_cap,sun_cap,mist_cap,night_cap,dark_cap,husk_cap,shell_cap,trail_cap,sweet_cap,rust_cap,greeting_cap,sump_cap,steam_cap",
	"gel|Any Gel|quiver_gel,gloom_gel,hush_gel,bog_jelly,salt_jelly,thaw_jelly,lake_jelly",
	"wool|Any Wool|dusk_wool,lambswool,mother_wool",
	"down|Any Down|picker_down,fisher_down",
	"greenery|Any Greenery|listening_frond,ice_petal,glyph_leaf,vent_petal,glass_frond,forge_petal,ember_leaf,frost_leaf,sage_leaf,silt_petal,dust_petal,obsidian_petal,clock_petal,roadweed_leaf,gloam_frond,scald_frond,mulch_petal",
]

## Structures-view shelves in display order (web
## FORGE_SUBGROUPS: base-supply families with Defenses
## spliced after Light & Defense). Row: id|label.
const SUBGROUP_ROWS: Array[String] = [
	"walls|Walls & Shell",
	"ways|Doors, Gates & Ways",
	"stations|Stations & Growing",
	"home|Storage & Furnishings",
	"light|Light & Defense",
	"defenses|Defenses",
	"materials|Building Materials",
	"more|More Base Pieces",
]

## Gear-tab membership (web constants/quests/shields):
## the forge tabs filter by what a recipe MAKES.
const GAUNTLET_UPGRADE_IDS: Array[String] = [
	"field_synthesizer_gauntlet",
	"gauntlet_scanner_module",
	"gauntlet_planter_module",
	"gauntlet_builder_module",
	"gauntlet_solvent_module",
	"gauntlet_lure_module",
	"gauntlet_synthesizer_upgrade",
	"briar_barb",
	"spit_pod",
	"chitin_fang",
	"spore_puffer",
	"glass_sting",
	"storm_lance",
]

const HELMET_GEAR_IDS: Array[String] = [
	"prismatic_field_radar",
	"prismatic_lifefinder",
	"homestead_helm",
	"trail_lens",
	"spore_filter",
	"biolume_visor",
	"shade_visor",
	"identifier_lens",
	"glyph_lens",
	"charge_sight",
]

const BOOTS_GEAR_IDS: Array[String] = [
	"quicksteps",
	"waders",
	"stillsteps",
	"webfoots",
	"ember_soles",
	"windlung_sprig",
	"windlung_bellows",
	"windlung_heart",
]

const SHIELD_ITEM_IDS: Array[String] = [
	"scute_shield",
	"lantern_shield",
	"fenback_shield",
]

## Storage tab membership (web BioForgeModal): the vault
## line plus the pouch tier line.
const STORAGE_OUTPUT_IDS: Array[String] = [
	"storage_pod", "storage_kit_hutch", "storage_kit_vault",
	"woven_pouch", "resin_satchel", "living_rucksack",
]

static var _table: Dictionary = {}
static var _order: Array[String] = []
static var _kinds: Dictionary = {}


## The book as id -> recipe dictionary, parsed once.
## Ingredients parse to [[item_id, count], ...], kind slots
## to [[kind, count], ...]; flags to named fields.
static func table() -> Dictionary:
	if not _table.is_empty():
		return _table
	for row: String in RECIPE_ROWS:
		var f := row.split("|")
		var recipe := {
			"id": f[0], "output_id": f[1],
			"output_count": int(f[2]), "name": f[3],
			"category": f[4], "craft_ms": int(f[5]),
			"ingredients": _parse_slots(f[6]),
			"kind_ingredients": _parse_slots(f[7]),
			"finale_gate": "", "graft_shield": "",
			"lodestone_shield": "", "is_base_supply": false,
			"subgroup": f[9], "description": f[10],
		}
		for flag: String in f[8].split(",", false):
			var pair := flag.split(":")
			if pair[0] == "finale":
				recipe["finale_gate"] = pair[1]
			if pair[0] == "graft":
				recipe["graft_shield"] = pair[1]
			if pair[0] == "lodestone":
				recipe["lodestone_shield"] = pair[1]
			if pair[0] == "base":
				recipe["is_base_supply"] = true
		_table[f[0]] = recipe
		_order.append(f[0])
	return _table


static func _parse_slots(text: String) -> Array:
	var slots: Array = []
	for slot: String in text.split(",", false):
		var pair := slot.split(":")
		slots.append([pair[0], int(pair[1])])
	return slots


## Recipes in book order (web RECIPES order — the shelf
## order every tab inherits).
static func recipes() -> Array:
	table()
	var out: Array = []
	for recipe_id: String in _order:
		out.append(_table[recipe_id])
	return out


static func recipe_of(recipe_id: String) -> Dictionary:
	return table().get(recipe_id, {})


static func recipe_count() -> int:
	return RECIPE_ROWS.size()


## Kinds as kind -> {label, members}, parsed once.
static func kinds() -> Dictionary:
	if not _kinds.is_empty():
		return _kinds
	for row: String in KIND_ROWS:
		var f := row.split("|")
		var members: Array[String] = []
		for member: String in f[2].split(",", false):
			members.append(member)
		_kinds[f[0]] = {"label": f[1], "members": members}
	return _kinds


static func kind_label(kind: String) -> String:
	return String(kinds().get(kind, {}).get("label", kind))


## Shelves as [[id, label], ...] in display order.
static func subgroups() -> Array:
	var out: Array = []
	for row: String in SUBGROUP_ROWS:
		var f := row.split("|")
		out.append([f[0], f[1]])
	return out
