class_name BioForgeQuestOffice
extends RefCounted
## Quests core chain (parity landing 4): the web
## gauntlet making chain (quests.ts QUESTS, chapters
## 1-3) as data rows. Gather lists mirror the GODOT
## recipes where they diverged from web (clean bone,
## core-hearted graft), so checkmarks never lie.
## Completion latches: gather goods get spent, the
## record remembers. Ask the World + Departure lines
## are the named next quest landings, not faked here.
##
## Row: id|chapter|title|complete_item|gather|blurb

const ROWS: Array = [
	"q_first_harvest|1|First Harvest|hand_lantern_fern|seed_lantern_fern:1,basic_compost:1|Harvest the glowing lantern ferns at the homestead, then pot a Hand Lantern-Fern — your first light.",
	"q_pouch|1|Room to Breathe|woven_pouch|soft_fiber:6|Pockets hold 10 of anything. Weave a Woven Pouch and every stack grows to 25.",
	"q_satchel|1|Bound for More|resin_satchel|resin_sap:4,resonant_reed:4,soft_fiber:2|Stiffen a Resin-Bound Satchel — every stack grows to 50.",
	"q_storage|1|A Place for Things|storage_pod|resin_sap:4,soft_fiber:4,carapace_scale:2|Grow a Storage Pod and set it down — a home for the surplus.",
	"q_scanner|1|Eyes Open|gauntlet_scanner_module|dew_essence:2,carapace_scale:1|Craft the Scanner Module. Knowing what a thing is comes before using it.",
	"q_planter|1|Sow the Future|gauntlet_planter_module|soft_fiber:2,basic_compost:1|Craft the Planter Module and start gardening — the trowel sows and feeds.",
	"q_builder|1|Raise the Walls|gauntlet_builder_module|resin_sap:3,soft_fiber:2|Craft the Builder Module and the homestead can grow.",
	"q_solvent|1|Nothing Wasted|gauntlet_solvent_module|dew_essence:2,resin_sap:1|Craft the Solvent Module — nothing built is a mistake; it dissolves back.",
	"q_lure|1|Make a Friend|gauntlet_lure_module|sweet_nectar:1,soft_fiber:2|Craft the Taming Lure, and wildlife stops being scenery.",
	"q_field_synthesis|2|The Forge in Your Hand|gauntlet_synthesizer_upgrade|carapace_scale:3,resin_sap:3,dew_essence:2,prismatic_core:1|Graft Field Synthesis onto the gauntlet — tier 1-2 recipes anywhere.",
	"q_radar|2|The Keen Eye|prismatic_field_radar|resonant_antenna_fan:1,sonar_receiver:1,chitin_housing:1,biolume_power_cell:1|Four subassemblies, one instrument. It rides in the helm and pings places worth walking for.",
	"q_lifefinder|2|The Near Eye|prismatic_lifefinder|resonant_antenna_fan:1,biolume_power_cell:1,glow_spore:2,dew_essence:1|Grow the Lifefinder — the minimap answers for rare lives too.",
	"q_rucksack|2|The Pack That Breathes|living_rucksack|carapace_scale:4,prismatic_core:1,soft_fiber:4|A symbiote pack around a prismatic heart — every stack grows to 100.",
	"q_helm|3|Eyes on the Land|homestead_helm|carapace_scale:2,clean_bone:1,soft_fiber:2,resin_sap:1|Grow the Homestead Helm — its band carries radar; every lens mounts on it.",
	"q_trail_lens|3|First Words|trail_lens|sunshard:1,resin_sap:1|Grind a Trail Lens and the land introduces itself.",
	"q_quicksteps|3|Take the Step|quicksteps|soft_fiber:3,resin_sap:2,carapace_scale:1|Grow the Quicksteps — sure footing first; marsh, water, fire after.",
	"q_waders|3|Dry Feet|waders|dew_essence:2,soft_fiber:1,resin_sap:1|The Mirror Marsh drags at every step. Waders answer.",
	"q_webfoots|3|The River's Own|webfoots|resonant_reed:2,soft_fiber:2,resin_sap:1|Reed-vane webs for the swim.",
	"q_stillsteps|3|Walk the Water|stillsteps|webfoots:1,dew_essence:2,resin_sap:1|Grow the Webfoots further — still water holds you.",
	"q_ember_soles|3|Cross the Fire|ember_soles|obsidian_shard:2,resin_sap:1|Obsidian tread in heat-cured resin answers the Scar.",
	"q_spore_filter|3|Breathe Easy|spore_filter|glow_spore:2,soft_fiber:1,resin_sap:1|A Spore Filter stops the Hollow's tax at your face.",
	"q_biolume_visor|3|Light Below|biolume_visor|sunshard:2,glow_spore:2|Read living light through the deepest dark.",
	"q_shade_visor|3|Against the Glare|shade_visor|saltglass_shard:1,resin_sap:1|Dims glare country to bearable.",
	"q_identifier|3|Name the Country|identifier_lens|saltglass_shard:2,prismatic_core:1|The land gives up its name — family, variant, and all.",
	"q_glyph_lens|3|Read the Stones|glyph_lens|precursor_shard:2,saltglass_shard:1|Glyph stones read deeper; ruin caches glow through walls.",
	"q_charge_sight|3|Where the Sky Falls|charge_sight|fulgurite_shard:1,prismatic_core:1|A coming strike paints its warned spot on the ground.",
]

var completed: Array[String] = []
var tracked_id: String = ""
var dismissed_id: String = ""
var show_hud: bool = true


static func defs() -> Array:
	var out: Array = []
	for row: String in ROWS:
		var parts := row.split("|")
		var gather: Array = []
		for pair: String in String(parts[4]).split(","):
			var kv := pair.split(":")
			gather.append({"item": kv[0],
				"count": int(kv[1])})
		out.append({"id": parts[0],
			"chapter": int(parts[1]), "title": parts[2],
			"complete_item": parts[3], "gather": gather,
			"blurb": parts[5]})
	return out


## Live view: gather progress + derived completion.
## owned_extra carries held gear (Left Hand lantern)
## the pouch count cannot see.
func view(def: Dictionary, counts: Dictionary,
		owned_extra: Array) -> Dictionary:
	var gather: Array = []
	for objective: Dictionary in def["gather"]:
		var have := int(counts.get(objective["item"], 0))
		gather.append({"item": objective["item"],
			"count": objective["count"], "have": have,
			"done": have >= int(objective["count"])})
	var item := String(def["complete_item"])
	var complete := int(counts.get(item, 0)) > 0 \
		or owned_extra.has(item) \
		or completed.has(String(def["id"]))
	return {"def": def, "gather": gather,
		"complete": complete,
		"latched": completed.has(String(def["id"]))}


func views(counts: Dictionary,
		owned_extra: Array) -> Array:
	var out: Array = []
	for def: Dictionary in defs():
		out.append(view(def, counts, owned_extra))
	return out


## Latch every newly-earned completion; returns the
## defs that just completed (caller notifies). Silent
## adoption for old saves passes notify=false upstream
## by ignoring the return.
func evaluate(counts: Dictionary,
		owned_extra: Array) -> Array:
	var newly: Array = []
	for def: Dictionary in defs():
		if completed.has(String(def["id"])):
			continue
		if bool(view(def, counts, owned_extra)["complete"]):
			completed.append(String(def["id"]))
			newly.append(def)
	return newly


## Tracker pick (web trackedQuest): tracked pick while
## unfinished, else chain front, resting when the
## front quest was dismissed from the tracker card.
func tracked(counts: Dictionary,
		owned_extra: Array) -> Dictionary:
	var all := views(counts, owned_extra)
	if not tracked_id.is_empty():
		for entry: Dictionary in all:
			if String(entry["def"]["id"]) == tracked_id \
					and not bool(entry["complete"]):
				return entry
	for entry: Dictionary in all:
		if not bool(entry["complete"]):
			if String(entry["def"]["id"]) == dismissed_id:
				return {}
			return entry
	return {}


func track(quest_id: String) -> void:
	tracked_id = quest_id
	if dismissed_id == quest_id:
		dismissed_id = ""


func dismiss(quest_id: String) -> void:
	dismissed_id = quest_id
	if tracked_id == quest_id:
		tracked_id = ""


func to_dict() -> Dictionary:
	return {"completed": completed.duplicate(),
		"tracked": tracked_id, "dismissed": dismissed_id,
		"showHud": show_hud}


func from_dict(state: Dictionary) -> void:
	completed.clear()
	for entry: Variant in state.get("completed", []):
		completed.append(String(entry))
	tracked_id = String(state.get("tracked", ""))
	dismissed_id = String(state.get("dismissed", ""))
	show_hud = bool(state.get("showHud", true))
