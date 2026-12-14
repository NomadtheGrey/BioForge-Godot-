class_name BioForgeInventory
extends RefCounted
## The pouch — slice 8 batch 1 (tools/crafting foundation).
##
## Port of web src/hooks/useInventory.ts + src/game/items/
## pouch.ts, numbers verbatim:
## - Pouch tiers cap every stack: Pockets 10, Woven Pouch 25,
##   Resin-Bound Satchel 50, Living Rucksack 100. Owning an
##   upgrade item IS the tier, derived from the pouch itself —
##   nothing extra to save. An item whose max_stack is 1
##   (equipment) never stacks, whatever the tier.
## - Gains clamp to the cap; what doesn't fit is OVERFLOW and
##   falls on the ground (Adam's call) — add() returns the
##   excess and the caller drops it. Holdings already above a
##   cap are never trimmed: caps bind gains, not possessions.
## - A fresh explorer starts with the worn gauntlet and
##   nothing else (INITIAL_INVENTORY, Adam's pin 2026-10-14).
##
## State shape is save-ready and optional-field friendly:
## to_dict() -> {"items": {id: count}}; from_dict() tolerates
## missing/extra keys (save law: never bump the version, new
## fields optional). Crafting (batch 2, items/forge.gd)
## spends through deduct()/replace_counts() here so caps
## and kinds stay one law.

const TIER_CAPS: Array[int] = [10, 25, 50, 100]
const TIER_NAMES: Array[String] = [
	"Pockets", "Woven Pouch", "Resin-Bound Satchel",
	"Living Rucksack",
]
const UPGRADE_ITEMS: Array[String] = [
	"woven_pouch", "resin_satchel", "living_rucksack",
]
const INITIAL_ITEMS := {"field_synthesizer_gauntlet": 1}

var _items: Dictionary = {}


func _init() -> void:
	_items = INITIAL_ITEMS.duplicate()


## The pouch tier the current contents earn: highest upgrade
## owned (web pouchTierOf).
func tier() -> int:
	var earned := 0
	for index in range(UPGRADE_ITEMS.size()):
		if count_of(UPGRADE_ITEMS[index]) > 0:
			earned = maxi(earned, index + 1)
	return earned


func tier_name() -> String:
	return TIER_NAMES[tier()]


## The live stack cap for one item (web stackCapFor).
func stack_cap(item_id: String) -> int:
	var def := BioForgeItemData.def_of(item_id)
	if not def.is_empty() and int(def["max_stack"]) == 1:
		return 1
	return TIER_CAPS[mini(tier(), TIER_CAPS.size() - 1)]


func count_of(item_id: String) -> int:
	return int(_items.get(item_id, 0))


func has(item_id: String, min_count: int = 1) -> bool:
	return count_of(item_id) >= min_count


## Distinct kinds held with a positive count.
func kind_count() -> int:
	var kinds := 0
	for item_id: String in _items.keys():
		if int(_items[item_id]) > 0:
			kinds += 1
	return kinds


## Total pieces held.
func piece_count() -> int:
	var pieces := 0
	for item_id: String in _items.keys():
		pieces += maxi(0, int(_items[item_id]))
	return pieces


## Sorted [item_id, count] lines for display: category order
## raw/seed/fertilizer/equipment/structure, then name — a
## stable shelf the player can learn (web pouch tabs group
## the same way; tabs themselves are batch 2 UI).
func lines() -> Array:
	var order := {
		"raw": 0, "seed": 1, "fertilizer": 2,
		"equipment": 3, "structure": 4,
	}
	var out: Array = []
	for item_id: String in _items.keys():
		var count := int(_items[item_id])
		if count > 0:
			out.append([item_id, count])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		var def_a := BioForgeItemData.def_of(String(a[0]))
		var def_b := BioForgeItemData.def_of(String(b[0]))
		var rank_a := int(order.get(String(def_a.get("category", "")), 9))
		var rank_b := int(order.get(String(def_b.get("category", "")), 9))
		if rank_a != rank_b:
			return rank_a < rank_b
		return String(def_a.get("name", a[0])) \
			< String(def_b.get("name", b[0]))
	)
	return out


## Add what fits; return how much entered. The caller drops
## the overflow (count - returned) on the ground — nothing
## silently vanishes (web addInventoryItem).
func add(item_id: String, count: int = 1) -> int:
	if count <= 0:
		return 0
	var room := maxi(0, stack_cap(item_id) - count_of(item_id))
	var fits := mini(count, room)
	if fits > 0:
		_items[item_id] = count_of(item_id) + fits
	return fits


## How much of a gain would fit right now (web fitsCount):
## the forge computes craft overflow against the pouch
## BEFORE ingredients leave — the moment-of-craft capacity.
func fits_count(item_id: String, count: int) -> int:
	var room := maxi(0, stack_cap(item_id) - count_of(item_id))
	return mini(count, room)


## A plain {id: count} snapshot for planners (kind spends,
## grow prerequisites) that simulate before committing.
func counts() -> Dictionary:
	var out: Dictionary = {}
	for item_id: String in _items.keys():
		if int(_items[item_id]) > 0:
			out[item_id] = int(_items[item_id])
	return out


## Commit a simulated pouch whole (grow prerequisites'
## one atomic write, web setInventory(work)).
func replace_counts(next_counts: Dictionary) -> void:
	_items = {}
	for item_id: String in next_counts.keys():
		var count := int(next_counts[item_id])
		if count > 0:
			_items[item_id] = count


## Spend exactly count, or nothing (web deductInventoryItem).
func deduct(item_id: String, count: int = 1) -> bool:
	if count <= 0:
		return true
	if count_of(item_id) < count:
		return false
	_items[item_id] = count_of(item_id) - count
	return true


## Save-ready state (optional fields; see header).
func to_dict() -> Dictionary:
	var items: Dictionary = {}
	for item_id: String in _items.keys():
		if int(_items[item_id]) > 0:
			items[item_id] = int(_items[item_id])
	return {"items": items}


## Restore from a saved dict; unknown ids are kept (a drop
## from a newer table must not crash an older build — the
## drop-shape fallback law), missing keys mean empty.
func from_dict(state: Dictionary) -> void:
	_items = {}
	var items: Dictionary = state.get("items", {})
	for item_id: String in items.keys():
		var count := int(items[item_id])
		if count > 0:
			_items[item_id] = count
