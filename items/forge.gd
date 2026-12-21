class_name BioForgeForge
extends RefCounted
## The Bio-Forge — slice 8 batch 2 (forge + recipes).
##
## Port of the web crafting law, numbers verbatim:
## - Access (App.tsx checkCraftAccess + BioForgeModal
##   canCraft): within 6 m of a bio-forge station anything
##   crafts; away from it the Field Synthesizer graft
##   (gauntlet_synthesizer_upgrade owned) crafts access
##   tier < 3; tier 3+ is forge-only, graft or no graft.
##   The forge screen itself opens anywhere (web B key /
##   HUD button) — the tether gates the craft, not the
##   looking. Grow prerequisites gate on the PARENT recipe.
## - Access tier derives from the recipe graph (web
##   getRecipeTier: tier 1 = raw ingredients only, tier N
##   needs a tier N-1 product; raw supplies with a crafted
##   alternate door stay tier 0 — RAW_SUPPLY_IDS below,
##   Adam 2026-12-21; a recipe is only ever locked
##   by missing ingredients) with gear display pins
##   (quests.ts GEAR_DISPLAY_TIER) governing access too, so
##   label and lock agree. Crafting tiers are the recipe
##   graph — no artificial locks (Adam).
## - Kind spends (itemKinds.ts): ONE resolver, preview and
##   craft read the same plan; most abundant member first,
##   ties in member-list order; resolution completes whole
##   before any write (atomicity).
## - Craft (useInventory.craftRecipe): ingredients + kind
##   plans deduct, output clamps to the pouch cap computed
##   BEFORE ingredients leave, overflow falls on the
##   ground. A graft recipe's shield is the workbench, not
##   a material — count never moves; the graft stamps the
##   shield's own growth record. A lodestone set consumes
##   and re-outputs its shield — web quirk ported exact:
##   output clamps before the shield leaves, so a pouched
##   maxStack-1 shield overflows onto the ground (a worn
##   Left-Hand shield stows first and meets the same math).
##   Consume-upgrades inherit
##   graft + lodestone (shields.ts graftInheritanceOnCraft).
## - Locks (BioForgeModal canCraft/craftBlockReason, same
##   order): owned gauntlet upgrade, filled graft slot,
##   set lodestone, carried pouch tier, worn helmet/boots
##   piece, missing ingredients, then the tether.
## - Finale gate: craft_deep_biotunnel is the Departure's
##   gift (D3) — web keeps it off the shelf until the
##   Answer visit; Godot shelves it with its gate stated
##   plainly (block_reason) so the lock is honest, and it
##   cannot craft until finale_visit stands (quest roads).
## - Grow prerequisites (Adam, 2026-10-16): recursively
##   craft a short ingredient's whole chain in one atomic
##   pass over a working pouch copy; partial progress
##   keeps. Web's ensure() walks named ingredients only —
##   kind slots are leaf needs (types/game.ts note).
## - Craft timer: web handleCraft waits craftTimeMs * 0.4
##   ("snappy feedback") then commits. The panel owns the
##   wait as a timestamp deadline — compare, never
##   tick-accumulate (gap-fix law).
##
## Shield growth state lives here until equipment (batch 4)
## gives shields their own home; shape is web ShieldGrowthMap
## ({shield_id: {graft, lodestone}}), save-ready optional.

const FORGE_RANGE := 6.0
const SYNTHESIZER_ITEM := "gauntlet_synthesizer_upgrade"
const CRAFT_TIME_FACTOR := 0.4
const GRAFT_NAME := "Thorn Spikes"

## Raw supplies with a second, crafted door (Adam,
## 2026-12-21, Planter Trowel audit): basic_compost is
## harvested everywhere (trimmings on every harvest) and
## clean_bone is shed by the Grave Owl — both are tier-0
## raw stock, and their forge recipes (compost from
## scraps, grown clean bone) are alternate doors, not a
## tier step. Counting them as crafted products made
## every recipe paying compost/bone read one tier high:
## the Planter Module (soft_fiber + basic_compost, both
## raw) showed Tier 2 with no Tier 1 component in it,
## and the shield line read a tier past its own copy.
## Tier N still means: built from a tier N-1 product
## whose only door is the forge.
const RAW_SUPPLY_IDS: Array[String] = [
	"basic_compost", "clean_bone",
]

## Gear display-tier pins (web GEAR_DISPLAY_TIER): the
## radar by its ladder, the shield line 1/2/3 so the
## Fenback is forge-only by the access rule.
const GEAR_TIER_PINS := {
	"prismatic_field_radar": 2,
	"scute_shield": 1,
	"lantern_shield": 2,
	"fenback_shield": 3,
}

## Forge tabs in web order (BioForgeModal categories bar).
const TABS: Array = [
	["all", "All Synthetics"],
	["gauntlet", "Gauntlet"],
	["helmet", "Helmet"],
	["boots", "Quicksteps"],
	["shield", "Shield"],
	["storage", "Storage"],
	["seeds", "Spore & Seeds"],
	["fertilizers", "Fertilizers"],
	["composites", "Living Composites"],
	["base", "Base Supplies"],
]

## Per-piece shield growth lives in the piece now
## (items/equipment.gd, batch 4 — batch 2's seam
## closed). Main injects the shared equipment; a forge
## standing alone grows its own so tests stay honest.
var equipment: BioForgeEquipment = null
var finale_visit := false

var _tier_cache: Dictionary = {}
var _producer_of: Dictionary = {}


## Recipe-graph tier (web getRecipeTier): 1 when every
## ingredient is raw, else one past the deepest producer.
func recipe_tier(recipe: Dictionary) -> int:
	_build_producers()
	return _tier_of(recipe, {})


func _build_producers() -> void:
	if not _producer_of.is_empty():
		return
	for recipe: Dictionary in BioForgeRecipeData.recipes():
		var output_id := String(recipe["output_id"])
		if not _producer_of.has(output_id):
			_producer_of[output_id] = recipe


func _tier_of(recipe: Dictionary, visiting: Dictionary) -> int:
	var recipe_id := String(recipe["id"])
	if _tier_cache.has(recipe_id):
		return int(_tier_cache[recipe_id])
	if visiting.has(recipe_id):
		return 1
	visiting[recipe_id] = true
	var tier := 1
	for slot: Array in recipe["ingredients"]:
		if String(slot[0]) in RAW_SUPPLY_IDS:
			continue
		var producer: Dictionary = _producer_of.get(
			String(slot[0]), {})
		if not producer.is_empty() \
				and String(producer["id"]) != recipe_id:
			tier = maxi(tier, _tier_of(producer, visiting) + 1)
	visiting.erase(recipe_id)
	_tier_cache[recipe_id] = tier
	return tier


## The tier access rules read (web accessTierOf): a pinned
## gear tier when the output has one, else graph depth.
func access_tier(recipe: Dictionary) -> int:
	var output_id := String(recipe["output_id"])
	if GEAR_TIER_PINS.has(output_id):
		return int(GEAR_TIER_PINS[output_id])
	return recipe_tier(recipe)


## How much of a kind a pouch holds (web kindHeld).
func kind_held(inventory: BioForgeInventory, kind: String) -> int:
	var total := 0
	var members: Array = BioForgeRecipeData.kinds() \
		.get(kind, {}).get("members", [])
	for member: String in members:
		total += inventory.count_of(member)
	return total


## THE kind resolver (web resolveKindSpend): plan spending
## count of kind, most abundant member first, ties in
## member-list order. Whole plan or satisfied=false with
## only what could be taken — callers write nothing then.
func resolve_kind_spend(
	inventory: BioForgeInventory, kind: String, count: int
) -> Dictionary:
	var members: Array = BioForgeRecipeData.kinds() \
		.get(kind, {}).get("members", [])
	var candidates: Array = []
	for index in range(members.size()):
		var member := String(members[index])
		var held := inventory.count_of(member)
		if held > 0:
			candidates.append([member, index, held])
	candidates.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[2]) != int(b[2]):
			return int(a[2]) > int(b[2])
		return int(a[1]) < int(b[1])
	)
	var lines: Array = []
	var remaining := count
	for candidate: Array in candidates:
		if remaining <= 0:
			break
		var take := mini(int(candidate[2]), remaining)
		lines.append([String(candidate[0]), take])
		remaining -= take
	return {"lines": lines, "satisfied": remaining <= 0}


func has_ingredients(
	recipe: Dictionary, inventory: BioForgeInventory
) -> bool:
	for slot: Array in recipe["ingredients"]:
		if inventory.count_of(String(slot[0])) < int(slot[1]):
			return false
	for slot: Array in recipe["kind_ingredients"]:
		var plan := resolve_kind_spend(
			inventory, String(slot[0]), int(slot[1]))
		if not bool(plan["satisfied"]):
			return false
	return true


func _equipment() -> BioForgeEquipment:
	if equipment == null:
		equipment = BioForgeEquipment.new()
	return equipment


func graft_of(shield_id: String) -> String:
	return _equipment().graft_of(shield_id)


func lodestone_of(shield_id: String) -> bool:
	return _equipment().lodestone_of(shield_id)


## Why a recipe cannot craft right now, or "" when it can
## (web craftBlockReason order: owned locks speak first,
## ingredients next, the tether last).
func block_reason(
	recipe: Dictionary, inventory: BioForgeInventory,
	near_forge: bool
) -> String:
	var output_id := String(recipe["output_id"])
	if String(recipe["finale_gate"]) == "visit" \
			and not finale_visit:
		return "Given, not known — this recipe is a gift " \
			+ "the forge has not been handed yet"
	if output_id in BioForgeRecipeData.GAUNTLET_UPGRADE_IDS \
			and inventory.count_of(output_id) > 0:
		return "Already grafted onto your gauntlet"
	var graft_shield := String(recipe["graft_shield"])
	if not graft_shield.is_empty() \
			and not graft_of(graft_shield).is_empty():
		return "Already grafted — " + GRAFT_NAME
	var lodestone_shield := String(recipe["lodestone_shield"])
	if not lodestone_shield.is_empty() \
			and lodestone_of(lodestone_shield):
		return "Already set — this shield wears its lodestone"
	var pouch_index := BioForgeInventory.UPGRADE_ITEMS \
		.find(output_id)
	if pouch_index >= 0 and inventory.tier() >= pouch_index + 1:
		return "Already crafted — you already carry this " \
			+ "tier or better"
	if output_id in BioForgeRecipeData.HELMET_GEAR_IDS \
			and inventory.count_of(output_id) > 0:
		return "Already crafted — already worn on your " \
			+ "Homestead Helm"
	if output_id in BioForgeRecipeData.BOOTS_GEAR_IDS \
			and inventory.count_of(output_id) > 0:
		return "Already crafted — already grown on your " \
			+ "Quicksteps"
	if not has_ingredients(recipe, inventory):
		return "Missing ingredients"
	if near_forge:
		return ""
	if access_tier(recipe) >= 3:
		return "Advanced synthesis requires a bio-forge station"
	if inventory.count_of(SYNTHESIZER_ITEM) <= 0:
		return "Too far from a bio-forge — the Field " \
			+ "Synthesizer lets you craft in the field"
	return ""


func can_craft(
	recipe: Dictionary, inventory: BioForgeInventory,
	near_forge: bool
) -> bool:
	return block_reason(recipe, inventory, near_forge).is_empty()


## Craft one recipe (web craftRecipe + App graft stamps).
## Atomic: every check and kind plan resolves before the
## first deduct. Returns {ok} plus overflow for the caller
## to drop at the player's feet, and the stamp outcome.
func craft(
	recipe: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	if String(recipe["finale_gate"]) == "visit" \
			and not finale_visit:
		return {"ok": false}
	if not has_ingredients(recipe, inventory):
		return {"ok": false}
	var kind_plans: Array = []
	for slot: Array in recipe["kind_ingredients"]:
		var plan := resolve_kind_spend(
			inventory, String(slot[0]), int(slot[1]))
		if not bool(plan["satisfied"]):
			return {"ok": false}
		kind_plans.append_array(plan["lines"])
	var graft_shield := String(recipe["graft_shield"])
	var is_graft := not graft_shield.is_empty()
	var output_id := String(recipe["output_id"])
	var output_count := int(recipe["output_count"])
	# Output clamps against the pouch BEFORE ingredients
	# leave (web moment-of-craft capacity); grafts output
	# nothing — the shield stays, the graft grows.
	var fits := 0
	if not is_graft:
		fits = inventory.fits_count(output_id, output_count)
	for slot: Array in recipe["ingredients"]:
		if is_graft and String(slot[0]) == graft_shield:
			continue
		inventory.deduct(String(slot[0]), int(slot[1]))
	for line: Array in kind_plans:
		inventory.deduct(String(line[0]), int(line[1]))
	if not is_graft and fits > 0:
		inventory.add(output_id, fits)
	var overflow := 0
	if not is_graft:
		overflow = output_count - fits
	_stamp_growth(recipe)
	return {
		"ok": true, "output_id": output_id,
		"output_count": output_count,
		"overflow": overflow,
	}


## Graft/lodestone stamps + consume-upgrade inheritance
## delegate to the piece (equipment.inherit_growth).
func _stamp_growth(recipe: Dictionary) -> void:
	_equipment().inherit_growth(recipe)


## Grow a short ingredient's whole chain (web
## growPrerequisites): simulated on a working pouch copy,
## committed as one write, partial progress kept, outputs
## clamp with overflow reported for the ground.
func grow_prerequisites(
	target_id: String, needed: int,
	inventory: BioForgeInventory
) -> Dictionary:
	if needed <= 0:
		return {"grown": [], "overflows": []}
	_build_producers()
	var work := inventory.counts()
	var plan: Dictionary = {}
	var plan_order: Array[String] = []
	var overflows: Dictionary = {}
	_ensure(target_id, needed, work, {}, plan, plan_order,
		overflows, inventory)
	if plan.is_empty():
		return {"grown": [], "overflows": []}
	inventory.replace_counts(work)
	var grown: Array = []
	for recipe_id: String in plan_order:
		grown.append([recipe_id, int(plan[recipe_id])])
	var overflow_lines: Array = []
	for item_id: String in overflows.keys():
		overflow_lines.append([item_id, int(overflows[item_id])])
	return {"grown": grown, "overflows": overflow_lines}


## Leave count of item_id standing in the working pouch,
## crafting recursively whatever is short (web ensure;
## visiting breaks recipe cycles, guard caps the loop).
func _ensure(
	item_id: String, count: int, work: Dictionary,
	visiting: Dictionary, plan: Dictionary,
	plan_order: Array[String], overflows: Dictionary,
	inventory: BioForgeInventory
) -> bool:
	if int(work.get(item_id, 0)) >= count:
		return true
	var recipe: Dictionary = _producer_of.get(item_id, {})
	if recipe.is_empty() or visiting.has(item_id):
		return false
	visiting[item_id] = true
	var guard := 0
	while int(work.get(item_id, 0)) < count and guard < 64:
		guard += 1
		var ready := true
		for slot: Array in recipe["ingredients"]:
			if not _ensure(String(slot[0]), int(slot[1]),
					work, visiting, plan, plan_order,
					overflows, inventory):
				ready = false
		if not ready:
			break
		var stocked := true
		for slot: Array in recipe["ingredients"]:
			if int(work.get(String(slot[0]), 0)) < int(slot[1]):
				stocked = false
		if not stocked:
			break
		for slot: Array in recipe["ingredients"]:
			work[String(slot[0])] = int(
				work.get(String(slot[0]), 0)) - int(slot[1])
		var output_id := String(recipe["output_id"])
		var output_count := int(recipe["output_count"])
		var fits := _fits_in_work(
			output_id, output_count, work, inventory)
		if fits > 0:
			work[output_id] = int(work.get(output_id, 0)) + fits
		var over := output_count - fits
		if over > 0:
			overflows[output_id] = int(
				overflows.get(output_id, 0)) + over
		var recipe_id := String(recipe["id"])
		if not plan.has(recipe_id):
			plan[recipe_id] = 0
			plan_order.append(recipe_id)
		plan[recipe_id] = int(plan[recipe_id]) + 1
		if fits == 0:
			break
	visiting.erase(item_id)
	return int(work.get(item_id, 0)) >= count


## Stack-cap room inside the working pouch (web fitsInWork;
## tier derives from the working copy, pouch law).
func _fits_in_work(
	item_id: String, count: int, work: Dictionary,
	inventory: BioForgeInventory
) -> int:
	var tier := 0
	for index in range(BioForgeInventory.UPGRADE_ITEMS.size()):
		if int(work.get(
				BioForgeInventory.UPGRADE_ITEMS[index], 0)) > 0:
			tier = maxi(tier, index + 1)
	var cap := BioForgeInventory.TIER_CAPS[
		mini(tier, BioForgeInventory.TIER_CAPS.size() - 1)]
	var def := BioForgeItemData.def_of(item_id)
	if not def.is_empty() and int(def["max_stack"]) == 1:
		cap = 1
	return mini(count, maxi(0, cap - int(work.get(item_id, 0))))


## Recipes a tab shelves (web BioForgeModal filter): the
## finale gift stays off every shelf until the visit;
## gear tabs gather by output, Base Supplies gathers base
## supplies + defenses (their one top-level home).
func tab_recipes(tab_id: String) -> Array:
	var out: Array = []
	for recipe: Dictionary in BioForgeRecipeData.recipes():
		if _tab_holds(tab_id, recipe):
			out.append(recipe)
	return out


func _tab_holds(tab_id: String, recipe: Dictionary) -> bool:
	var output_id := String(recipe["output_id"])
	var category := String(recipe["category"])
	var holds := {
		"all": true,
		"gauntlet": output_id \
			in BioForgeRecipeData.GAUNTLET_UPGRADE_IDS,
		"helmet": output_id \
			in BioForgeRecipeData.HELMET_GEAR_IDS,
		"boots": output_id in BioForgeRecipeData.BOOTS_GEAR_IDS,
		"shield": output_id \
			in BioForgeRecipeData.SHIELD_ITEM_IDS,
		"storage": output_id \
			in BioForgeRecipeData.STORAGE_OUTPUT_IDS,
		"base": bool(recipe["is_base_supply"]) \
			or category == "defenses",
	}
	if holds.has(tab_id):
		return bool(holds[tab_id])
	return category == tab_id


## Search (web, Adam 2026-10-16): 3+ letters, consecutive
## substring of the OUTPUT item's name, case-blind, across
## every tab (web search reads RECIPES raw, gift included;
## here it shelves with its gate stated, same as the tabs).
func search_recipes(term: String) -> Array:
	var needle := term.strip_edges().to_lower()
	var out: Array = []
	if needle.length() < 3:
		return out
	for recipe: Dictionary in BioForgeRecipeData.recipes():
		var def := BioForgeItemData.def_of(
			String(recipe["output_id"]))
		var item_name := String(
			def.get("name", recipe["output_id"])).to_lower()
		if needle in item_name:
			out.append(recipe)
	return out


## Tier filter row (web): all / raw (makes raw materials)
## / access tier 1-3, composing with the tab.
func tier_holds(tier_filter: String, recipe: Dictionary) -> bool:
	if tier_filter == "all":
		return true
	if tier_filter == "raw":
		var def := BioForgeItemData.def_of(
			String(recipe["output_id"]))
		return String(def.get("category", "")) == "raw"
	return access_tier(recipe) == int(tier_filter)


## Structures-view shelves (web partitionForgeSubgroups):
## visible recipes partitioned by subgroup in shelf order,
## empty shelves omitted, each recipe exactly once.
func partition_subgroups(recipes: Array) -> Array:
	var by_id: Dictionary = {}
	for recipe: Dictionary in recipes:
		var subgroup := String(recipe["subgroup"])
		if not by_id.has(subgroup):
			by_id[subgroup] = []
		by_id[subgroup].append(recipe)
	var shelves: Array = []
	for shelf: Array in BioForgeRecipeData.subgroups():
		var subgroup_id := String(shelf[0])
		if by_id.has(subgroup_id):
			shelves.append({
				"id": subgroup_id, "label": String(shelf[1]),
				"recipes": by_id[subgroup_id],
			})
	return shelves


## First shelf holding a craftable-now recipe, else first
## non-empty (web defaultOpenSubgroup).
func default_open_subgroup(
	shelves: Array, inventory: BioForgeInventory,
	near_forge: bool
) -> String:
	for shelf: Dictionary in shelves:
		for recipe: Dictionary in shelf["recipes"]:
			if can_craft(recipe, inventory, near_forge):
				return String(shelf["id"])
	if shelves.is_empty():
		return ""
	return String(shelves[0]["id"])


## Save-ready growth state rides the equipment dict
## (optional fields); kept as a forge door for the
## saves batch to walk through either way.
func to_dict() -> Dictionary:
	return {"shield_growth":
		_equipment().shield_growth.duplicate(true)}


func from_dict(state: Dictionary) -> void:
	var raw: Variant = state.get("shield_growth", {})
	if raw is Dictionary:
		_equipment().shield_growth = raw.duplicate(true)
