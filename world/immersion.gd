class_name BioForgeImmersion
extends RefCounted
## Starting immersion — Adam pin list 2026-12-21 evening.
##
## The pins, in his order: iris arrival (the country grew
## over the door Jonah came through; closed, not locked,
## not revertible), grey hand-names (scanner gives the
## real name; Codex keeps Jonah's first name underneath),
## weapon slot late and invisible until it wakes, hotbar
## keys follow need with locked slots hidden, toasts are
## hand sensations that retire when the answering module
## exists, departure portal repair with the precursor
## fate as one seed roll, garment fails when insufficient
## and is replaced/recrafted grown, Refuge safe in every
## world, dog stays at the hearth until befriended.
## Jonah's old job (opposed/same) is undecided — no code
## here spends that ignorance.
##
## This office is pure law: no nodes, no save format bump.
## State rides optional fields in tools/equipment dicts.

# --- Iris arrival ---------------------------------------

## The starter iris is the arrival door. The country saw
## a portal, healed it like a wound, and does not know it
## was a door. It never opens again — closed, not locked:
## there is no key, no recipe, no reverting it.
static func is_arrival_iris(structure: Dictionary) -> bool:
	return bool(structure.get("arrival_iris", false)) \
		or String(structure.get("id", "")) \
			== "struct_start_door"


## Door openness target: proximity for grown house doors,
## forever shut for the arrival iris.
static func door_target(
	structure: Dictionary, near: bool
) -> float:
	if is_arrival_iris(structure):
		return 0.0
	return 1.0 if near else 0.0


## What the hand feels at the arrival iris. A sensation,
## never an errand: no count, no recipe, no quest card.
const IRIS_TOUCH_LINE := \
	"The hand rests on the iris. Something green " \
	+ "moves under the growth, slow, like a held breath " \
	+ "let out. It does not open. It was never a lock."

# --- Hand names / knowing tiers -------------------------

## Knowing tiers as phrases, not numbers: seen (grey
## impression), used (learned by hand), scanned (real
## name). An installed scanner always names the thing —
## the impression never has to hide the name (Adam ruling
## 2026-12-21); grey is only for the not-yet-known.
static func knowing_tier(
	species_id: String, codex: Dictionary,
	used: Dictionary, scanner_owned: bool
) -> String:
	if scanner_owned or int(codex.get(species_id, 0)) > 0:
		return "scanned"
	if bool(used.get(species_id, false)):
		return "used"
	return "seen"


## Display name for a living thing right now:
## {text, grey, tier, first_name}. Seen/used read grey
## and quiet, no category, no question mark. Scanned
## reads the real name; first_name keeps Jonah's grey
## impression for the Codex line underneath.
static func display_name(
	species_id: String, codex: Dictionary,
	used: Dictionary, scanner_owned: bool
) -> Dictionary:
	var row := BioForgeHandNames.row_of(species_id)
	var tier := knowing_tier(
		species_id, codex, used, scanner_owned)
	if row.is_empty():
		return {
			"text": species_id.replace("_", " "),
			"grey": tier != "scanned", "tier": tier,
			"first_name": "",
		}
	var first_name := String(row["seen"]) \
		+ " " + String(row["place"])
	if tier == "scanned":
		return {
			"text": String(row["real"]), "grey": false,
			"tier": tier, "first_name": first_name,
			"scanned_line": String(row["scanned"]),
		}
	if tier == "used":
		return {
			"text": first_name, "grey": true,
			"tier": tier, "first_name": first_name,
			"used_line": String(row["used"]),
		}
	return {
		"text": first_name, "grey": true, "tier": tier,
		"first_name": first_name,
	}

# --- Weapon slot + hotbar keys follow need --------------

## Wake order is need order, not web slot order: harvest
## gratis, scanner by lingering look, planter by seed in
## hand, builder by shelter thought, solvent, lure, and
## the Striker last — teeth grown late, as a verdict.
const WAKE_ORDER: Array[String] = [
	"harvest_glove", "bio_scanner", "planter_trowel",
	"builder", "solvent_sprayer", "taming_lure",
	"striker",
]


## Tools the hotbar may show: unlocked only. Locked bits
## are not visible yet — no padlocked checklist, and the
## weapon slot does not exist until a weapon wakes it.
static func visible_tools(
	tools: BioForgeTools, inventory: BioForgeInventory
) -> Array[String]:
	var unlocked := tools.unlocked(inventory)
	var out: Array[String] = []
	for tool_id: String in WAKE_ORDER:
		if unlocked.has(tool_id):
			out.append(tool_id)
	return out


## Keys follow need: visible tools grow left to right in
## wake order, keyed 1..n as they wake. The Striker keeps
## 7 — when teeth arrive, they arrive at the far end of
## the hand, never shifting the keys already learned.
## -1 when the tool has not woken (no key, no slot).
static func key_for(
	tool_id: String, tools: BioForgeTools,
	inventory: BioForgeInventory
) -> int:
	var visible := visible_tools(tools, inventory)
	if not visible.has(tool_id):
		return -1
	if tool_id == "striker":
		return 7
	var key := 0
	for id: String in visible:
		if id == "striker":
			continue
		key += 1
		if id == tool_id:
			return key
	return -1


## Which tool a number key means right now ("" = the key
## wakes nothing yet; pressing it is silence, not a
## refusal card naming a locked thing).
static func tool_for_key(
	key: int, tools: BioForgeTools,
	inventory: BioForgeInventory
) -> String:
	for tool_id: String in visible_tools(tools, inventory):
		if key_for(tool_id, tools, inventory) == key:
			return tool_id
	return ""

# --- Toasts: hand sensations, retiring ------------------

## Need rows: need -> {module, line}. A toast may state
## what the hand feels near the thing; never an errand, a
## count, or a recipe. It retires the moment the
## answering module exists — a permanent toast stream is
## a quest list wearing a smaller hat. "Nothing here
## answers" is deliberately absent: silence over a lying
## toast (Buffy/Marlowe merge 2026-12-21).
const TOAST_ROWS: Dictionary = {
	"scanner": {
		"module": "gauntlet_scanner_module",
		"line": "The hand hesitates over it, "
			+ "wanting a name it does not have.",
	},
	"planter": {
		"module": "gauntlet_planter_module",
		"line": "The seed sits warm in the palm. "
			+ "The hand wants ground for it.",
	},
	"builder": {
		"module": "gauntlet_builder_module",
		"line": "Wind finds the seams of the jacket. "
			+ "The hand thinks about walls.",
	},
	"solvent": {
		"module": "gauntlet_solvent_module",
		"line": "It will not come off the fingers "
			+ "clean. The hand dislikes being sticky.",
	},
	"lure": {
		"module": "gauntlet_lure_module",
		"line": "It keeps its distance and watches. "
			+ "The empty hand has nothing to say.",
	},
	"striker": {
		"module": "",
		"line": "Empty hands. The hand closes "
			+ "on nothing and wishes it hadn't.",
	},
	"iris": {
		"module": "",
		"line": IRIS_TOUCH_LINE,
	},
}


## The toast for a need, or "" when it has retired (the
## module exists / a weapon is owned) or already spoken
## this world. seen rides tools' optional dict field.
static func toast_for(
	need: String, tools: BioForgeTools,
	inventory: BioForgeInventory, seen: Dictionary
) -> String:
	if bool(seen.get(need, false)):
		return ""
	var row: Dictionary = TOAST_ROWS.get(need, {})
	if row.is_empty():
		return ""
	var module_id := String(row.get("module", ""))
	if not module_id.is_empty() and inventory.has(module_id):
		return ""
	if need == "striker" \
			and tools.is_unlocked("striker", inventory):
		return ""
	return String(row["line"])

# --- Departure portal / precursor fate ------------------

## One seed roll: the precursor fate is derived from the
## world seed alone, the same every time it is asked,
## discovered by repairing the departure portal — never
## chosen, never re-rolled, never named before its time.
static func precursor_fate(world_seed: String) -> String:
	return BioForgeStructures.fate_for_world(world_seed)


## Departure is earned by repair: the road's final act
## waits until the portal bill is paid whole (follow
## family) or the family's own price is met. Return is
## free once whole — departed never re-locks.
static func departure_earned(departure_state: Dictionary) -> bool:
	if bool(departure_state.get("departed", false)):
		return true
	var repair: Dictionary = departure_state.get(
		"finaleRepair", {})
	if repair.is_empty():
		return false
	for key: String in repair.keys():
		if not bool(repair[key]):
			return false
	return true

# --- Garment failure ------------------------------------

## Earth garments replaced by grown tools when each
## proves insufficient — need exposes it, not a timer or
## checklist (Adam 2026-12-21). Row: need ->
## {garment, grown, line}. No visible locks: the garment
## simply stops being enough, and the country answers.
const GARMENT_ROWS: Dictionary = {
	"harvest": {
		"garment": "work glove", "grown": "gauntlet",
		"line": "The glove cannot harvest. "
			+ "The country grows the hand a better one.",
	},
	"know": {
		"garment": "bare eyes", "grown": "goggles",
		"line": "Eyes cannot read this country. "
			+ "Something grows to read it with.",
	},
	"move": {
		"garment": "boots", "grown": "quicksteps",
		"line": "Boots were made for roads. "
			+ "There are no roads here.",
	},
	"ward": {
		"garment": "jacket", "grown": "shield",
		"line": "The jacket was weather's answer. "
			+ "This is not weather.",
	},
}


## Fail a garment by need, once: returns the replacement
## line, or "" when it already failed (recrafted grown
## pieces do not fail back into Earth cloth). state is
## equipment's optional garments dict.
static func fail_garment(
	need: String, state: Dictionary
) -> String:
	var row: Dictionary = GARMENT_ROWS.get(need, {})
	if row.is_empty() or bool(state.get(need, false)):
		return ""
	state[need] = true
	return String(row["line"])

# --- Refuge + dog ---------------------------------------

## The Refuge (0,0) is safe in every world, every mode:
## staging, never a fight. Harm law already floors
## health there; this names the pin in one place.
static func refuge_safe(coords: Vector2i) -> bool:
	return coords == Vector2i.ZERO


## The dog stays near the hearth until befriended: an
## untamed hearth dog's world is the hearth perimeter,
## shown in the body (distance, stopping at lines),
## never a countdown ring. Befriended, it may follow.
static func dog_may_leave_hearth(entity: Dictionary) -> bool:
	return bool(entity.get("is_tamed", false))


## Clamp an untamed dog's target to its hearth anchor
## radius; tamed dogs pass through untouched.
static func dog_target(
	entity: Dictionary, target: Vector2, radius: float
) -> Vector2:
	if dog_may_leave_hearth(entity):
		return target
	var anchor := Vector2(
		float(entity.get("anchor_x", target.x)),
		float(entity.get("anchor_z", target.y)))
	var offset := target - anchor
	if offset.length() <= radius:
		return target
	return anchor + offset.normalized() * radius
