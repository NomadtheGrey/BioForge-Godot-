class_name BioForgeStorage
extends RefCounted
## Storage law — slice 8 batch 5 (storage + base building).
##
## Port of web src/game/items/pouch.ts storage half +
## src/hooks/useStorage.ts guards, numbers verbatim:
## - Pod 16 kinds / 25 per stack; Hutch 32 / 50; Vault
##   64 / 100 (Adam, 2026-10-17: kinds are storage's axis).
## - Sample Rack 24 / 25, samples only, never upgrades,
##   never clusters.
## - Adjacent pods pool live (Adam, 2026-10-17): connected
##   groups within 2.6 m center-to-center present as one
##   store; kind slots sum; the displayed per-stack cap is
##   the deepest member's, while every physical stack stays
##   bounded by its own pod. Contents never move between
##   entities — the pool is derived, never stored.
## - Slotted upgrades (gauntlet/helmet/Quicksteps/pouch
##   growths) are grown into gear, never loose cargo, and
##   refuse deposit whole.
##
## Member shape here: {record, structure, world_position}
## — the base office gathers members across loaded zones;
## this module owns only the arithmetic, so the driven
## test can hold it to the web truth table without a scene.

const TIERS: Array = [
	{"slots": 16, "per_stack": 25, "name": "Storage Pod"},
	{"slots": 32, "per_stack": 50, "name": "Storage Hutch"},
	{"slots": 64, "per_stack": 100, "name": "Storage Vault"},
]
const RACK_CAPS := {
	"slots": 24, "per_stack": 25, "name": "Sample Rack",
}
const CLUSTER_RADIUS := 2.6


## Capacity row for one storage structure (web
## storageCapsFor): racks read their fixed row whatever
## tier the record claims.
static func caps_for(type: String, tier: int) -> Dictionary:
	if type == "sample_rack":
		return RACK_CAPS.duplicate()
	var index := clampi(tier, 1, TIERS.size()) - 1
	return TIERS[index].duplicate()


## Kit that raises a pod FROM this tier, "" at the top
## (web storageKitFor).
static func kit_for(tier: int) -> String:
	var kits := {1: "storage_kit_hutch", 2: "storage_kit_vault"}
	return String(kits.get(tier, ""))


## A fresh born record (web emptyStorage).
static func empty_contents() -> Dictionary:
	return {"tier": 1, "items": {}}


## Read a structure's storage record healed: absent or
## malformed reads as born-empty, counts clamp positive,
## tier clamps 1..3. The healed copy is written back by
## callers that mutate; pure readers just read it.
static func contents_of(structure: Dictionary) -> Dictionary:
	var raw: Variant = structure.get("storage", {})
	var contents := empty_contents()
	if not raw is Dictionary:
		return contents
	contents["tier"] = clampi(int(raw.get("tier", 1)), 1, 3)
	var items: Dictionary = {}
	var raw_items: Variant = raw.get("items", {})
	if raw_items is Dictionary:
		for item_id: String in raw_items.keys():
			var count := int(raw_items[item_id])
			if count > 0:
				items[item_id] = count
	contents["items"] = items
	return contents


## Distinct stacks held (web storageSlotsUsed).
static func slots_used(contents: Dictionary) -> int:
	var used := 0
	var items: Dictionary = contents.get("items", {})
	for item_id: String in items.keys():
		if int(items[item_id]) > 0:
			used += 1
	return used


## Room for more of one item in one member (web
## storageRoomFor): a new kind needs a free slot; every
## stack is bounded by the member's own per-stack cap.
static func room_for(
	contents: Dictionary, item_id: String, caps: Dictionary
) -> int:
	var items: Dictionary = contents.get("items", {})
	var held := int(items.get(item_id, 0))
	if held <= 0 and slots_used(contents) >= int(caps["slots"]):
		return 0
	return maxi(0, int(caps["per_stack"]) - held)


## Sample vials only (web isSampleItem): the rack's law.
static func is_sample_item(item_id: String) -> bool:
	return item_id.begins_with("sample_")


## Grown into gear, never cargo (web isSlottedUpgrade):
## gauntlet upgrades incl. strikers, helmet gear,
## Quicksteps gear, pouch tiers.
static func is_slotted_upgrade(item_id: String) -> bool:
	return item_id in BioForgeRecipeData.GAUNTLET_UPGRADE_IDS \
		or item_id in BioForgeRecipeData.HELMET_GEAR_IDS \
		or item_id in BioForgeRecipeData.BOOTS_GEAR_IDS \
		or item_id in BioForgeInventory.UPGRADE_ITEMS


## The cluster a pod belongs to (web storageClusterOf):
## connected adjacency chains within CLUSTER_RADIUS, root
## first, neighbors by distance from root. Racks and lone
## pods answer [root]. Members carry world_position so a
## cluster can straddle a zone seam honestly.
static func cluster_of(members: Array, root: Dictionary) -> Array:
	var root_structure: Dictionary = root.get("structure", {})
	if String(root_structure.get("type", "")) != "storage_pod":
		return [root]
	var pods: Array = []
	var root_found := false
	for member: Dictionary in members:
		var structure: Dictionary = member.get("structure", {})
		if String(structure.get("type", "")) != "storage_pod":
			continue
		pods.append(member)
		if String(structure.get("id", "")) \
				== String(root_structure.get("id", "")):
			root_found = true
	if not root_found:
		return [root]
	var joined: Dictionary = {
		String(root_structure["id"]): root,
	}
	var queue: Array = [root]
	while not queue.is_empty():
		var current: Dictionary = queue.pop_front()
		var at: Vector3 = current["world_position"]
		for other: Dictionary in pods:
			var other_id := String(other["structure"]["id"])
			if joined.has(other_id):
				continue
			var other_at: Vector3 = other["world_position"]
			var dist := Vector2(at.x, at.z).distance_to(
				Vector2(other_at.x, other_at.z))
			if dist <= CLUSTER_RADIUS:
				joined[other_id] = other
				queue.append(other)
	var rest: Array = []
	for member_id: String in joined.keys():
		if member_id != String(root_structure["id"]):
			rest.append(joined[member_id])
	var root_at: Vector3 = root["world_position"]
	rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_at: Vector3 = a["world_position"]
		var b_at: Vector3 = b["world_position"]
		return Vector2(root_at.x, root_at.z).distance_to(
				Vector2(a_at.x, a_at.z)) \
			< Vector2(root_at.x, root_at.z).distance_to(
				Vector2(b_at.x, b_at.z))
	)
	var out: Array = [root]
	out.append_array(rest)
	return out


## Cluster contents as one store (web mergedStorageItems).
static func merged_items(members: Array) -> Dictionary:
	var merged: Dictionary = {}
	for member: Dictionary in members:
		var contents := contents_of(member["structure"])
		var items: Dictionary = contents["items"]
		for item_id: String in items.keys():
			merged[item_id] = int(merged.get(item_id, 0)) \
				+ int(items[item_id])
	return merged


## Pooled caps (web pooledStorageCaps): slots sum,
## per-stack shows the deepest member.
static func pooled_caps(members: Array) -> Dictionary:
	var slots := 0
	var per_stack := 0
	for member: Dictionary in members:
		var structure: Dictionary = member["structure"]
		var contents := contents_of(structure)
		var caps := caps_for(
			String(structure["type"]), int(contents["tier"]))
		slots += int(caps["slots"])
		per_stack = maxi(per_stack, int(caps["per_stack"]))
	return {"slots": slots, "per_stack": per_stack}
