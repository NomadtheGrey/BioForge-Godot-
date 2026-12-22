class_name BioForgeTools
extends RefCounted
## Gauntlet tool slots — slice 8 batch 3.
##
## Provenance: web src/game/quests/quests.ts (ALL_TOOLS,
## MODULE_FOR_TOOL, TOOL_NAMES, deriveUnlockedTools),
## src/hooks/useGameInput.ts (keys 1-7, lock messaging,
## wheel/arrows cycling), src/hooks/useToolInteractions.ts
## (speciesForSeed, fertilizer load). Numbers and words
## verbatim where the web states them.
##
## The law: seven slots on the gauntlet. The harvest glove
## is the bare gauntlet's one gift and has no module; each
## other tool unlocks when its module item is owned (owning
## IS the unlock, derived from the pouch — nothing extra to
## save); the striker unlocks when ANY of the six grown
## weapons is owned. Locked selection refuses with the
## web's own words.
##
## Scope this batch: slot system + scanner + trowel +
## solvent. Later batches woke the striker (4), builder
## (5), and lure (6) behind these same slots.
##
## State is save-ready (optional fields): active tool,
## loaded seed/fertilizer, codex discovery counts.

## Slot rows: [tool_id, display name, module item or ""].
## Order is the web key order 1-7.
const SLOTS: Array = [
	["harvest_glove", "Harvest Glove", ""],
	["bio_scanner", "Bio-Scanner", "gauntlet_scanner_module"],
	["planter_trowel", "Planter Trowel", "gauntlet_planter_module"],
	["solvent_sprayer", "Solvent Sprayer", "gauntlet_solvent_module"],
	["taming_lure", "Taming Lure", "gauntlet_lure_module"],
	["builder", "Bio-Builder", "gauntlet_builder_module"],
	["striker", "Striker", ""],
]

## The six grown weapons that wake slot 7 (web
## WEAPON_ITEM_IDS, game/creatures/weapons.ts).
const WEAPON_ITEMS: Array[String] = [
	"briar_barb", "spit_pod", "chitin_fang",
	"spore_puffer", "glass_sting", "storm_lance",
]

const FERTILIZERS: Array[String] = [
	"growth_fertilizer", "yield_fertilizer",
]

var active_tool := "harvest_glove"
var selected_seed_id := ""
var selected_fertilizer_id := "growth_fertilizer"
## Codex discovery: species/type key -> scan count (web
## codexList discovered + scannedCount). Field-note
## unlocking rides quests; the count is the seam.
var codex: Dictionary = {}
## Immersion (Adam 2026-12-21), optional save fields:
## species learned by hand (Used tier), need toasts
## already spoken this world (they retire per module).
var used: Dictionary = {}
var toasts_seen: Dictionary = {}


static func tool_name(tool_id: String) -> String:
	for slot: Array in SLOTS:
		if String(slot[0]) == tool_id:
			return String(slot[1])
	return tool_id


static func index_of(tool_id: String) -> int:
	for index in range(SLOTS.size()):
		if String(SLOTS[index][0]) == tool_id:
			return index
	return -1


static func tool_at(index: int) -> String:
	if index < 0 or index >= SLOTS.size():
		return ""
	return String(SLOTS[index][0])


## The unlocked set derived from the pouch (web
## deriveUnlockedTools, grandfathering aside — a Godot
## world was never pre-module).
func unlocked(inventory: BioForgeInventory) -> Array[String]:
	var out: Array[String] = []
	for slot: Array in SLOTS:
		var tool_id := String(slot[0])
		var module_id := String(slot[2])
		if tool_id == "striker":
			if _any_weapon_owned(inventory):
				out.append(tool_id)
			continue
		if module_id.is_empty() or inventory.has(module_id):
			out.append(tool_id)
	return out


func is_unlocked(
	tool_id: String, inventory: BioForgeInventory
) -> bool:
	return unlocked(inventory).has(tool_id)


func _any_weapon_owned(inventory: BioForgeInventory) -> bool:
	for item_id: String in WEAPON_ITEMS:
		if inventory.has(item_id):
			return true
	return false


## Try to select a slot. Returns {} on success, else the
## web refusal as {title, body} — the striker's lock names
## the crafts that fill it; a module's lock names the
## forge. Re-selecting the striker swaps its draw in web
## (batch 4); here it is a no-op success.
func select(
	tool_id: String, inventory: BioForgeInventory
) -> Dictionary:
	if tool_name(tool_id) == tool_id and tool_id != "striker":
		return {"title": "No Such Tool", "body": tool_id}
	if is_unlocked(tool_id, inventory):
		active_tool = tool_id
		return {}
	if tool_id == "striker":
		return {
			"title": "The Striker Slot Is Empty",
			"body": "No weapon grown yet — grow a Briar Barb "
				+ "or a Spit Pod at the Bio-Forge and slot 7 "
				+ "wakes.",
		}
	return {
		"title": "Module Not Grafted",
		"body": "The " + tool_name(tool_id) + " is a gauntlet "
			+ "module — craft it at the Bio-Forge to unlock "
			+ "it. Your quest list [Q] shows the way.",
	}


## Which species a planting item grows (web speciesForSeed):
## the propagation table reversed, with the glow family's
## shared spore stock contextual — glow fungus in the
## cavern dark, the cluster that rings surface cave mouths
## above. "" when the item plants nothing.
static func species_for_seed(
	seed_id: String, instance_kind: String
) -> String:
	if seed_id == "glow_spore":
		if instance_kind == "cavern":
			return "glow_fungus"
		return "glow_spore_cluster"
	for species: String in BioForgeHarvest.table().keys():
		if BioForgeHarvest.propagule_item_of(species) == seed_id:
			return species
	return ""


## Planting stock the pouch actually holds, in pouch shelf
## order — the trowel wheel's rotation (web cycleSelectedSeed
## walks the seed inventory; exact web order is the pouch's).
func seed_stock(inventory: BioForgeInventory) -> Array[String]:
	var out: Array[String] = []
	for line: Array in inventory.lines():
		var item_id := String(line[0])
		if not species_for_seed(item_id, "surface").is_empty():
			out.append(item_id)
	return out


## Wheel step through held planting stock. Returns the new
## loaded seed ("" when the pouch holds none).
func cycle_seed(
	inventory: BioForgeInventory, direction: int
) -> String:
	var stock := seed_stock(inventory)
	if stock.is_empty():
		selected_seed_id = ""
		return ""
	var index := stock.find(selected_seed_id)
	if index < 0:
		index = 0
		if direction < 0:
			index = stock.size() - 1
		selected_seed_id = stock[index]
		return selected_seed_id
	index = wrapi(index + direction, 0, stock.size())
	selected_seed_id = stock[index]
	return selected_seed_id


## The loaded seed, healed against the pouch: a seed spent
## to zero reloads to the first held stock (web keeps the
## selection pointing at something real).
func loaded_seed(inventory: BioForgeInventory) -> String:
	if not selected_seed_id.is_empty() \
			and inventory.has(selected_seed_id):
		return selected_seed_id
	var stock := seed_stock(inventory)
	selected_seed_id = ""
	if not stock.is_empty():
		selected_seed_id = stock[0]
	return selected_seed_id


## Arrows step the loaded fertilizer (web
## cycleLoadedFertilizer): growth <-> yield, never a
## silent swap at use time.
func cycle_fertilizer(direction: int) -> String:
	var index := FERTILIZERS.find(selected_fertilizer_id)
	if index < 0:
		index = 0
	index = wrapi(index + direction, 0, FERTILIZERS.size())
	selected_fertilizer_id = FERTILIZERS[index]
	return selected_fertilizer_id


## Record one scan (web setCodexList): discovered, count
## up. Returns the new count; 1 means first discovery.
func record_scan(species_key: String) -> int:
	var count := int(codex.get(species_key, 0)) + 1
	codex[species_key] = count
	return count


func to_dict() -> Dictionary:
	return {
		"active_tool": active_tool,
		"selected_seed_id": selected_seed_id,
		"selected_fertilizer_id": selected_fertilizer_id,
		"codex": codex.duplicate(),
		"used": used.duplicate(),
		"toasts_seen": toasts_seen.duplicate(),
	}


func from_dict(state: Dictionary) -> void:
	active_tool = String(state.get("active_tool", "harvest_glove"))
	selected_seed_id = String(state.get("selected_seed_id", ""))
	selected_fertilizer_id = String(
		state.get("selected_fertilizer_id", "growth_fertilizer"))
	var raw_codex: Variant = state.get("codex", {})
	codex = {}
	if raw_codex is Dictionary:
		for key: String in raw_codex.keys():
			codex[key] = int(raw_codex[key])
	used = _bool_dict(state.get("used", {}))
	toasts_seen = _bool_dict(state.get("toasts_seen", {}))


static func _bool_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if raw is Dictionary:
		for key: String in raw.keys():
			out[key] = bool(raw[key])
	return out
