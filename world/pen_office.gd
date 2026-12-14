class_name BioForgePenOffice
extends RefCounted
## Clarissa's pens — the managed expression of the One
## Law of Life (one-law-of-life.md, THE MANAGED
## EXPRESSION; detail carried in from
## breeding-design-seed.md's pen sections). Built
## 2026-12-14 on Adam's word, behind parity as ruled.
##
## The law in one breath: a pair CHOSEN (two tamed
## adults of a species penned together), a cycle FED
## (the trough's bio_pellets — kept animals' own
## byproducts), a pace QUICKER than the wild road,
## young born onto the shared age field, born tamed
## (tamed_by "born"). Capacity is the pen's cap, grown
## by building: pens near each other merge into YARDS
## (union of their circles; overlap or rim-gap joining),
## caps sum plus Adam's confirmed synergy riding the
## overlap (+1 per join, +1 more when discs truly
## cross). The pen's laws are TAUGHT — placement
## preview, Bio-Forge entry, inventory description,
## and this office's panel view. Wild layers stay
## silent; the managed layer is taught, because the
## player operates it.
##
## Numbers: cap 6 and rim-gap 4 m are the doc's
## PROPOSED values; radius, cycle length, cooldown,
## feed cost, and trough size are DRAFT at build (the
## doc left them to the pen build). Every one is a
## named constant below for Adam's pin pass.
##
## Shape decisions, named:
## - One structure, trough built in (seed law; fence
##   segments were the rejected sprawl version — the
##   briar fence/gate panels still place as panels).
## - A resident is a TAMED creature standing in the
##   yard whose command is not "follow": you walk a
##   companion in and order it to stay or guard, and
##   the pen knows it lives there. Followers passing
##   through are visitors, not residents. Residents
##   roam the whole union and are held inside it
##   (containment clamp in the world's move step).
## - Cycle state rides the yard's canonical pen (lowest
##   id) in structure["pen"]["cycles"], keyed by the
##   pair's sorted ids, so a split yard keeps each
##   cycle on the side its canonical pen stands.
##   Trough stock is yard-shared: deposit lands in the
##   pen you clicked, eating draws across the yard.
## - Feed law: one pellet fuels one game-day of a
##   cycle, paid as each day begins. An empty trough
##   PAUSES a cycle at its day mark, never harms, and
##   progress already banked is never lost. Timestamps
##   throughout (house law): absence is earned time,
##   and a trough that runs dry mid-absence pauses
##   the cycle honestly at the mark it reached.
## - Penned animals are managed, not wild: tamed
##   creatures already stand outside the zone census
##   (one_law census_from_fauna), so pen young never
##   press the wild ceiling and never wander roads.
## - v1 eligibility (seed's open question, answered
##   honestly): flyers and pond citizens are not
##   pen-bred — wings leave, ponds need water. The
##   panel says why, in plain words. Oversize is
##   unruled and allowed until Adam says otherwise.

const PEN_TYPE := "holding_pen"
# DRAFT numbers for Adam's pin pass (doc-proposed
# where the doc proposed: cap, rim-gap, synergy).
const PEN_RADIUS := 6.0 # DRAFT: footprint disc, metres
const CAP_PER_PEN := 6 # proposed (one-law numbers-pass)
const JOIN_RIM_GAP := 4.0 # proposed: rims this close join
const SYNERGY_PER_JOIN := 1 # Adam-confirmed
const SYNERGY_PER_OVERLAP := 1 # Adam-confirmed, discs cross
const CYCLE_DAYS := 2.0 # DRAFT: quicker than the wild road
const COOLDOWN_DAYS := 1.0 # DRAFT: rest after a birth
const PELLETS_PER_CYCLE := 2 # DRAFT: one per cycle day
const TROUGH_MAX := 50 # DRAFT: per pen; yards sum
const DAY_MS := 600_000.0 # one game day, sky law
const FEED_ITEM := "bio_pellet"

var world: BioForgeWorldView
## Containment cache, rebuilt on the 1 Hz pen step and
## on placement/dissolve: resident creature id -> yard
## discs (world XZ centres). The move step reads this
## only — no per-frame yard scans (optimization is
## deferred, but waste is not a feature).
var _resident_discs: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


# ---------------------------------------------------------------------
# Yards: grouping, capacity arithmetic
# ---------------------------------------------------------------------

## Every loaded pen as {record, structure, world_xz}.
func pens_loaded() -> Array:
	var out: Array = []
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for structure: Dictionary in record["data"].get(
				"structures", []):
			if String(structure["type"]) != PEN_TYPE:
				continue
			var pos: Vector2 = structure["local_position"]
			out.append({
				"record": record, "structure": structure,
				"world_xz": Vector2(center.x + pos.x,
					center.z + pos.y),
			})
	return out


## Do two pen discs join? Overlap, or rims within the
## joining gap (seed merge rule). Returns "" (no join),
## "rim" (near-touching), or "overlap" (discs cross).
static func join_kind(a: Vector2, b: Vector2) -> String:
	var dist := a.distance_to(b)
	if dist < PEN_RADIUS * 2.0:
		return "overlap"
	if dist <= PEN_RADIUS * 2.0 + JOIN_RIM_GAP:
		return "rim"
	return ""


## Capacity arithmetic, the seed's shape: caps sum,
## +1 per join, +1 more per true overlap. Joins are
## the spanning joins (N pens, N-1 joins), so a yard
## of N tangent pens holds 6N + (N-1) and deeply
## overlapped up to 6N + 2(N-1) — linear, no exploit.
static func capacity_for(
	pen_count: int, joins: int, overlaps: int
) -> int:
	return pen_count * CAP_PER_PEN \
		+ joins * SYNERGY_PER_JOIN \
		+ overlaps * SYNERGY_PER_OVERLAP


## Group pens into yards. Each yard: {pens, joins,
## overlaps, capacity, canonical} where canonical is
## the lowest-id pen (cycle state's home). Spanning
## joins prefer true overlaps so the synergy the
## builder paid for in ground is the synergy shown.
static func group_yards(pens: Array) -> Array:
	var edges: Array = []
	for i in range(pens.size()):
		for j in range(i + 1, pens.size()):
			var kind := join_kind(
				pens[i]["world_xz"], pens[j]["world_xz"])
			if kind.is_empty():
				continue
			edges.append({
				"a": i, "b": j, "kind": kind,
				"dist": Vector2(pens[i]["world_xz"]) \
					.distance_to(pens[j]["world_xz"]),
			})
	edges.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var xo := 0
		if String(x["kind"]) == "overlap":
			xo = 1
		var yo := 0
		if String(y["kind"]) == "overlap":
			yo = 1
		if xo != yo:
			return xo > yo
		return float(x["dist"]) < float(y["dist"]))
	var parent: Array[int] = []
	for i in range(pens.size()):
		parent.append(i)
	var joins_of: Dictionary = {}
	var overlaps_of: Dictionary = {}
	for edge: Dictionary in edges:
		var ra := _find(parent, int(edge["a"]))
		var rb := _find(parent, int(edge["b"]))
		if ra == rb:
			continue
		parent[rb] = ra
		joins_of[ra] = int(joins_of.get(ra, 0)) \
			+ int(joins_of.get(rb, 0)) + 1
		overlaps_of[ra] = int(overlaps_of.get(ra, 0)) \
			+ int(overlaps_of.get(rb, 0))
		if String(edge["kind"]) == "overlap":
			overlaps_of[ra] = int(overlaps_of[ra]) + 1
	var by_root: Dictionary = {}
	for i in range(pens.size()):
		var root := _find(parent, i)
		var members: Array = by_root.get(root, [])
		members.append(pens[i])
		by_root[root] = members
	var yards: Array = []
	for root: int in by_root.keys():
		var members: Array = by_root[root]
		var joins := int(joins_of.get(root, 0))
		var overlaps := int(overlaps_of.get(root, 0))
		var canonical: Dictionary = members[0]
		for pen: Dictionary in members:
			if String(pen["structure"]["id"]) \
					< String(canonical["structure"]["id"]):
				canonical = pen
		yards.append({
			"pens": members, "joins": joins,
			"overlaps": overlaps,
			"capacity": capacity_for(
				members.size(), joins, overlaps),
			"canonical": canonical,
		})
	return yards


static func _find(parent: Array[int], i: int) -> int:
	var root := i
	while parent[root] != root:
		root = parent[root]
	var walk := i
	while parent[walk] != root:
		var next := parent[walk]
		parent[walk] = root
		walk = next
	return root


func yards_loaded() -> Array:
	return group_yards(pens_loaded())


## The yard a placed pen belongs to ({} if it stands
## in an unloaded record — panels only open loaded).
func yard_for_structure(structure: Dictionary) -> Dictionary:
	for yard: Dictionary in yards_loaded():
		for pen: Dictionary in yard["pens"]:
			if String(pen["structure"]["id"]) \
					== String(structure["id"]):
				return yard
	return {}


## Placement preview teaching (seed deliverable): what
## this pen would hold, alone or joined, before the
## player commits. Reads the same grouping law.
func preview_text(world_xz: Vector2) -> String:
	var pens := pens_loaded()
	pens.append({
		"record": {}, "world_xz": world_xz,
		"structure": {"id": "preview", "type": PEN_TYPE},
	})
	for yard: Dictionary in group_yards(pens):
		for pen: Dictionary in yard["pens"]:
			if String(pen["structure"]["id"]) != "preview":
				continue
			var count: int = yard["pens"].size()
			var capacity := int(yard["capacity"])
			if count == 1:
				return "Holding Pen — holds " + str(capacity) \
					+ ". Pens grown near each other join " \
					+ "into a yard and hold more."
			var share := capacity - count * CAP_PER_PEN
			var text := "Yard of " + str(count) \
				+ " — holds " + str(capacity) \
				+ " (" + str(count) + " pens × " \
				+ str(CAP_PER_PEN) + " = " \
				+ str(count * CAP_PER_PEN) \
				+ ", +" + str(share) + " yard share"
			if int(yard["overlaps"]) > 0:
				text += " — the pens overlap"
			return text + ")."
	return ""


## World centres of the pens a preview pen would join,
## for the ghost's merged outline.
func preview_join_centers(world_xz: Vector2) -> Array:
	var pens := pens_loaded()
	pens.append({
		"record": {}, "world_xz": world_xz,
		"structure": {"id": "preview", "type": PEN_TYPE},
	})
	for yard: Dictionary in group_yards(pens):
		var has_preview := false
		for pen: Dictionary in yard["pens"]:
			if String(pen["structure"]["id"]) == "preview":
				has_preview = true
		if not has_preview:
			continue
		var centers: Array = []
		for pen: Dictionary in yard["pens"]:
			if String(pen["structure"]["id"]) == "preview":
				continue
			centers.append(pen["world_xz"])
		return centers
	return []


# ---------------------------------------------------------------------
# Residents and pairs
# ---------------------------------------------------------------------

static func in_yard(yard: Dictionary, world_xz: Vector2) -> bool:
	for pen: Dictionary in yard["pens"]:
		if world_xz.distance_to(pen["world_xz"]) <= PEN_RADIUS:
			return true
	return false


## Residents: tamed, standing in the union, not under
## follow orders. Each {record, creature, world_xz}.
func residents_of(yard: Dictionary) -> Array:
	var out: Array = []
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for creature: Dictionary in record["creatures"]:
			var entity: Dictionary = creature["entity"]
			if not bool(entity.get("is_tamed", false)):
				continue
			if String(entity.get("command", "")) == "follow":
				continue
			var local: Vector2 = creature["local_position"]
			var world_xz := Vector2(
				center.x + local.x, center.z + local.y)
			if not in_yard(yard, world_xz):
				continue
			out.append({
				"record": record, "creature": creature,
				"world_xz": world_xz,
			})
	return out


## v1 pen eligibility, plain words (seed's open
## question): wings leave, pond citizens need water,
## the Hearth Dog's road is its own.
static func eligibility(species: String) -> Dictionary:
	if species == "hearth_dog":
		return {"ok": false, "reason":
			"the Hearth Dog keeps its own road — it is " \
			+ "not pen-bred"}
	var body := BioForgeBodyBuilder.body_for(species)
	if float(body.get("altitude", 0.0)) > 1.0:
		return {"ok": false, "reason":
			"it has wings — a pen cannot hold it, and " \
			+ "never pretended to"}
	var def := BioForgeSpeciesData.fauna_def(species)
	if bool(def.get("pond", false)):
		return {"ok": false, "reason":
			"it is a pond citizen — a pen holds no water " \
			+ "for it"}
	return {"ok": true, "reason": ""}


## Pair the eligible adults: same species, sorted by
## id so pairing is stable across loads, consecutive
## twos. Returns {pairs, unpaired, ineligible, young}
## where pairs are [resident, resident] and the rest
## carry their plain-word reasons for the panel.
func pair_up(residents: Array) -> Dictionary:
	var by_species: Dictionary = {}
	var young: Array = []
	var ineligible: Array = []
	for resident: Dictionary in residents:
		var creature: Dictionary = resident["creature"]
		var species := String(creature["species"])
		var gate := eligibility(species)
		if not bool(gate["ok"]):
			ineligible.append({
				"resident": resident,
				"reason": String(gate["reason"]),
			})
			continue
		if BioForgeOneLaw.is_young(creature["entity"]):
			young.append(resident)
			continue
		var list: Array = by_species.get(species, [])
		list.append(resident)
		by_species[species] = list
	var pairs: Array = []
	var unpaired: Array = []
	var species_list: Array = by_species.keys()
	species_list.sort()
	for species: String in species_list:
		var list: Array = by_species[species]
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return String(a["creature"]["entity"]["id"]) \
				< String(b["creature"]["entity"]["id"]))
		var i := 0
		while i + 1 < list.size():
			pairs.append([list[i], list[i + 1]])
			i += 2
		if i < list.size():
			unpaired.append(list[i])
	return {
		"pairs": pairs, "unpaired": unpaired,
		"ineligible": ineligible, "young": young,
	}


static func pair_key(a: Dictionary, b: Dictionary) -> String:
	var ida := String(a["creature"]["entity"]["id"])
	var idb := String(b["creature"]["entity"]["id"])
	if ida < idb:
		return ida + "|" + idb
	return idb + "|" + ida


# ---------------------------------------------------------------------
# Trough and cycles
# ---------------------------------------------------------------------

static func pen_state(structure: Dictionary) -> Dictionary:
	var state: Dictionary = structure.get("pen", {})
	if not state.has("trough"):
		state["trough"] = 0
	if not state.has("cycles"):
		state["cycles"] = {}
	structure["pen"] = state
	return state


static func trough_stock(yard: Dictionary) -> int:
	var total := 0
	for pen: Dictionary in yard["pens"]:
		total += int(pen_state(pen["structure"])["trough"])
	return total


static func trough_room(yard: Dictionary) -> int:
	return yard["pens"].size() * TROUGH_MAX \
		- trough_stock(yard)


## Eat n pellets from the yard's troughs, canonical
## pen first. Caller checks stock; this only draws.
static func trough_eat(yard: Dictionary, count: int) -> void:
	var left := count
	var pens: Array = yard["pens"].duplicate()
	pens.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["structure"]["id"]) \
			< String(b["structure"]["id"]))
	for pen: Dictionary in pens:
		if left <= 0:
			return
		var state := pen_state(pen["structure"])
		var take := mini(left, int(state["trough"]))
		state["trough"] = int(state["trough"]) - take
		left -= take


## Deposit bio_pellets from the pouch into the clicked
## pen (yard-shared once landed). count <= 0 = all.
func deposit(
	target: Dictionary, inventory: BioForgeInventory,
	count: int
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var yard := yard_for_structure(structure)
	if yard.is_empty():
		return {"ok": false, "title": "No Pen Here",
			"body": "The pen stands outside the loaded " \
				+ "country."}
	var held := inventory.count_of(FEED_ITEM)
	if held <= 0:
		return {"ok": false, "title": "No Bio-Pellets",
			"body": "Kept Soft-Puffs and Burrow Mice shed " \
				+ "Bio-Pellets — the trough eats what " \
				+ "kept animals leave behind."}
	var room := trough_room(yard)
	if room <= 0:
		return {"ok": false, "title": "Trough Full",
			"body": "The trough holds all it can — " \
				+ str(trough_stock(yard)) + " pellets. " \
				+ "The pairs will eat it down in time."}
	var want := held
	if count > 0:
		want = mini(count, held)
	var moved := mini(want, room)
	if not inventory.deduct(FEED_ITEM, moved):
		return {"ok": false, "title": "No Bio-Pellets",
			"body": "The pouch came up empty."}
	var state := pen_state(structure)
	state["trough"] = int(state["trough"]) + moved
	world.park_record_now(target["record"])
	return {"ok": true, "title": "Trough Stocked",
		"body": str(moved) + " Bio-Pellets into the trough — " \
			+ str(trough_stock(yard)) + " on hand. A fed " \
			+ "pair makes more of itself in about " \
			+ _days_text(CYCLE_DAYS) + "."}


static func _days_text(days: float) -> String:
	if days == 1.0:
		return "a day"
	return str(snappedf(days, 0.1)) + " days"


## Effective cycle progress in days, read-only: banked
## progress plus honest elapsed since the anchor,
## capped at the cycle's length. A paused cycle
## (anchor 0) reads its banked progress whole.
static func cycle_progress(
	cycle: Dictionary, now_ms: int
) -> float:
	var progress := float(cycle.get("progress", 0.0))
	var anchor := int(cycle.get("anchor_ms", 0))
	if anchor > 0 and now_ms > anchor:
		progress += float(now_ms - anchor) / DAY_MS
	return minf(progress, CYCLE_DAYS)


## Advance every loaded yard's cycles; returns birth
## events {title, body, record, entity} for the world
## to spawn and main to announce. Called on the 1 Hz
## pen step — timestamps carry the real time, this
## only settles what the clock has earned.
func step(now_ms: int) -> Array:
	var births: Array = []
	_resident_discs = {}
	for yard: Dictionary in yards_loaded():
		var residents := residents_of(yard)
		var discs: Array = []
		for pen: Dictionary in yard["pens"]:
			discs.append(pen["world_xz"])
		for resident: Dictionary in residents:
			_resident_discs[String(
				resident["creature"]["entity"]["id"])] = discs
		var grouped := pair_up(residents)
		var canonical: Dictionary = yard["canonical"]
		var state := pen_state(canonical["structure"])
		var cycles: Dictionary = state["cycles"]
		var live_keys: Dictionary = {}
		for pair: Array in grouped["pairs"]:
			var key := pair_key(pair[0], pair[1])
			live_keys[key] = true
			var cycle: Dictionary = cycles.get(key, {
				"progress": 0.0, "anchor_ms": 0, "paid": 0,
				"cooldown_until_ms": 0,
			})
			cycles[key] = cycle
			var birth := _advance_cycle(
				yard, residents, pair, cycle, now_ms)
			if not birth.is_empty():
				births.append(birth)
				residents.append(birth["resident_stub"])
		# A pair that left the yard banks its progress
		# and pauses; the state waits for its return.
		for key: String in cycles.keys():
			if live_keys.has(key):
				continue
			var cycle: Dictionary = cycles[key]
			if int(cycle.get("anchor_ms", 0)) > 0:
				cycle["progress"] = cycle_progress(
					cycle, now_ms)
				cycle["anchor_ms"] = 0
	return births


## One pair's cycle, settled against the clock. Feed
## law: a pellet pays for each day as it begins; an
## empty trough pauses at the day mark. Capacity law:
## a full yard holds a ready birth — it waits, it is
## never culled and never forced.
func _advance_cycle(
	yard: Dictionary, residents: Array, pair: Array,
	cycle: Dictionary, now_ms: int
) -> Dictionary:
	if now_ms < int(cycle.get("cooldown_until_ms", 0)):
		return {}
	if residents.size() >= int(yard["capacity"]) \
			and int(cycle.get("paid", 0)) == 0:
		# A full yard does not start cycles it cannot
		# finish — the trough is not eaten for nothing.
		return {}
	var guard := 0
	while guard < 8:
		guard += 1
		var progress := cycle_progress(cycle, now_ms)
		var paid := int(cycle.get("paid", 0))
		if progress >= CYCLE_DAYS:
			if residents.size() >= int(yard["capacity"]):
				cycle["progress"] = CYCLE_DAYS
				cycle["anchor_ms"] = 0
				return {}
			return _birth(yard, pair, cycle, now_ms)
		# Days fully earned but not yet settled: bank
		# to the next day mark and pay for the day
		# that follows, if the trough can.
		var day_mark := float(paid)
		if progress >= day_mark and paid < PELLETS_PER_CYCLE:
			if trough_stock(yard) <= 0:
				cycle["progress"] = minf(progress, day_mark)
				cycle["anchor_ms"] = 0
				return {}
			trough_eat(yard, 1)
			cycle["paid"] = paid + 1
			cycle["progress"] = progress
			cycle["anchor_ms"] = now_ms
			continue
		if int(cycle.get("anchor_ms", 0)) == 0 \
				and paid > 0 and progress < CYCLE_DAYS:
			# Fed and mid-day but paused (a split yard
			# or a reload): resume the clock.
			cycle["anchor_ms"] = now_ms
		return {}
	return {}


func _birth(
	yard: Dictionary, pair: Array, cycle: Dictionary,
	now_ms: int
) -> Dictionary:
	var a: Dictionary = pair[0]
	var b: Dictionary = pair[1]
	var species := String(a["creature"]["species"])
	var def := BioForgeSpeciesInteractionData.def_of(species)
	var fauna := BioForgeSpeciesData.fauna_def(species)
	var base_health := float(def.get("bonus_health", 0.0))
	if base_health <= 0.0:
		base_health = float(fauna.get("health", 60))
	var base_speed := float(def.get("bonus_speed", 0.0))
	if base_speed <= 0.0:
		base_speed = float(fauna.get("speed", 1.4))
	var mid: Vector2 = (Vector2(a["world_xz"]) \
		+ Vector2(b["world_xz"])) * 0.5
	var record: Dictionary = a["record"]
	var center: Vector3 = (record["node"] as Node3D).position
	var born_local := Vector2(
		mid.x - center.x, mid.y - center.z)
	var entity := {
		"id": "fauna_pen_" + species + "_" + str(_rng.randi()),
		"species": species,
		"name": String(fauna.get("name", species)),
		"custom_name": String(def.get("pet_name", species)),
		"local_position": born_local,
		"target": born_local,
		"rotation": _rng.randf() * TAU,
		"scale": 1.0,
		"state": "idle",
		"is_tamed": true,
		"tamed_by": "born",
		"command": "stay",
		"age_days": 0.0,
		"speed": base_speed,
		"health": base_health,
		"max_health": base_health,
		"byproduct_timer": 0.0,
		"sample_timer": 0.0,
	}
	cycle["progress"] = 0.0
	cycle["paid"] = 0
	cycle["anchor_ms"] = 0
	cycle["cooldown_until_ms"] = now_ms \
		+ int(COOLDOWN_DAYS * DAY_MS)
	var pet_name := String(def.get("pet_name", species))
	return {
		"title": "Born in the Pen",
		"body": "A young " + String(fauna.get("name", species)) \
			+ " stands blinking by the trough — born " \
			+ "tamed, already home. " + pet_name \
			+ " will grow over about ten days.",
		"record": record, "entity": entity,
		"resident_stub": {"creature": {"entity": entity}},
		"yard": yard,
	}


## Containment for the world's move step: a resident's
## landed point, held inside its yard's union. Reads
## the 1 Hz cache; non-residents pass through whole.
func contain(
	entity_id: String, record: Dictionary, landed: Vector2
) -> Vector2:
	var discs: Array = _resident_discs.get(entity_id, [])
	if discs.is_empty():
		return landed
	var center: Vector3 = (record["node"] as Node3D).position
	var world_xz := Vector2(
		center.x + landed.x, center.z + landed.y)
	var nearest: Vector2 = discs[0]
	var nearest_dist := world_xz.distance_to(nearest)
	for disc: Vector2 in discs:
		if world_xz.distance_to(disc) <= PEN_RADIUS:
			return landed
		if world_xz.distance_to(disc) < nearest_dist:
			nearest = disc
			nearest_dist = world_xz.distance_to(disc)
	var held := nearest + (world_xz - nearest).normalized() \
		* (PEN_RADIUS - 0.4)
	return Vector2(held.x - center.x, held.y - center.z)


func is_resident(entity_id: String) -> bool:
	return _resident_discs.has(entity_id)


# ---------------------------------------------------------------------
# The panel — UI IS THE LAW (Adam's amendment)
# ---------------------------------------------------------------------

## The pen panel view: purpose first, residents,
## capacity WITH its arithmetic, pairs and progress
## and plain-word reasons, trough stock and deposit.
func panel_view(
	target: Dictionary, inventory: BioForgeInventory,
	now_ms: int
) -> Dictionary:
	var structure: Dictionary = target["structure"]
	var yard := yard_for_structure(structure)
	if yard.is_empty():
		return {}
	var residents := residents_of(yard)
	var grouped := pair_up(residents)
	var pen_count: int = yard["pens"].size()
	var capacity := int(yard["capacity"])
	var title := "Holding Pen"
	if pen_count > 1:
		title = "Yard of " + str(pen_count) + " Pens"
	var subtitle := "Kept animals, kept fed, will in time " \
		+ "make more of themselves. Pen two tamed adults " \
		+ "of a kind — walk them in, order them to stay — " \
		+ "and keep the trough stocked with Bio-Pellets."
	var sections: Array = []

	var resident_lines: Array = []
	var paired_ids: Dictionary = {}
	for pair: Array in grouped["pairs"]:
		var name_a := BioForgeCompanionOffice.display_name(
			pair[0]["creature"])
		var name_b := BioForgeCompanionOffice.display_name(
			pair[1]["creature"])
		paired_ids[String(pair[0]["creature"]["entity"]["id"])] \
			= name_b
		paired_ids[String(pair[1]["creature"]["entity"]["id"])] \
			= name_a
	for resident: Dictionary in residents:
		var creature: Dictionary = resident["creature"]
		var entity: Dictionary = creature["entity"]
		var species_name := String(BioForgeSpeciesData \
			.fauna_def(String(creature["species"])) \
			.get("name", creature["species"]))
		var line := BioForgeCompanionOffice.display_name(
			creature) + " — " + species_name
		if BioForgeOneLaw.is_young(entity):
			var grown := int(round(float(
				entity.get("age_days", 0.0))
				/ BioForgeOneLaw.AGE_ADULT_DAYS * 100.0))
			line += ", young (" + str(grown) + "% grown)"
		if paired_ids.has(String(entity["id"])):
			line += ", paired with " \
				+ String(paired_ids[String(entity["id"])])
		resident_lines.append({
			"text": line, "action": "", "item_id": "",
			"disabled": true,
		})
	if residents.is_empty():
		resident_lines.append({
			"text": "No residents yet. A tamed companion " \
				+ "ordered to stay inside the ring lives " \
				+ "here; one following you is only visiting.",
			"action": "", "item_id": "", "disabled": true,
		})
	sections.append({
		"heading": "Residents — " + str(residents.size()) \
			+ " of " + str(capacity),
		"lines": resident_lines,
	})

	var capacity_lines: Array = []
	if pen_count == 1:
		capacity_lines.append({
			"text": "One pen holds " + str(CAP_PER_PEN) \
				+ ". Grow another pen near this one — " \
				+ "rims within " + str(int(JOIN_RIM_GAP)) \
				+ " m — and the two join into a yard " \
				+ "that holds more than both alone.",
			"action": "", "item_id": "", "disabled": true,
		})
	if pen_count > 1:
		capacity_lines.append({
			"text": str(pen_count) + " pens × " \
				+ str(CAP_PER_PEN) + " = " \
				+ str(pen_count * CAP_PER_PEN) + " room",
			"action": "", "item_id": "", "disabled": true,
		})
		var share := capacity - pen_count * CAP_PER_PEN
		var share_line := "+" + str(share) + " yard share"
		if int(yard["overlaps"]) > 0:
			share_line += " — the pens overlap, and " \
				+ "shared ground holds more"
		if int(yard["overlaps"]) == 0:
			share_line += " — the pens stand near; " \
				+ "overlap them and the share grows"
		capacity_lines.append({
			"text": share_line, "action": "",
			"item_id": "", "disabled": true,
		})
		capacity_lines.append({
			"text": "The yard holds " + str(capacity) \
				+ " in all. A full yard pauses breeding " \
				+ "— it never culls.",
			"action": "", "item_id": "", "disabled": true,
		})
	sections.append({
		"heading": "Capacity", "lines": capacity_lines,
	})

	var pair_lines: Array = []
	var canonical: Dictionary = yard["canonical"]
	var cycles: Dictionary = pen_state(
		canonical["structure"])["cycles"]
	var stock := trough_stock(yard)
	for pair: Array in grouped["pairs"]:
		var species := String(pair[0]["creature"]["species"])
		var species_name := String(BioForgeSpeciesData \
			.fauna_def(species).get("name", species))
		var names := BioForgeCompanionOffice.display_name(
			pair[0]["creature"]) + " + " \
			+ BioForgeCompanionOffice.display_name(
				pair[1]["creature"])
		var cycle: Dictionary = cycles.get(
			pair_key(pair[0], pair[1]), {})
		pair_lines.append({
			"text": names + " (" + species_name + ") — " \
				+ _pair_reason(yard, residents, cycle,
					stock, now_ms),
			"action": "", "item_id": "", "disabled": true,
		})
	for resident: Dictionary in grouped["unpaired"]:
		var creature: Dictionary = resident["creature"]
		var species_name := String(BioForgeSpeciesData \
			.fauna_def(String(creature["species"])) \
			.get("name", creature["species"]))
		pair_lines.append({
			"text": BioForgeCompanionOffice.display_name(
				creature) + " (" + species_name \
				+ ") — waiting for a second adult of its " \
				+ "kind in the yard.",
			"action": "", "item_id": "", "disabled": true,
		})
	for entry: Dictionary in grouped["ineligible"]:
		var creature: Dictionary = entry["resident"]["creature"]
		var species_name := String(BioForgeSpeciesData \
			.fauna_def(String(creature["species"])) \
			.get("name", creature["species"]))
		pair_lines.append({
			"text": BioForgeCompanionOffice.display_name(
				creature) + " (" + species_name \
				+ ") — not pen-bred: " \
				+ String(entry["reason"]) + ".",
			"action": "", "item_id": "", "disabled": true,
		})
	if pair_lines.is_empty():
		pair_lines.append({
			"text": "No pairs yet. Two tamed adults of a " \
				+ "kind, both staying in the yard, are a " \
				+ "pair — the pen does the rest, fed.",
			"action": "", "item_id": "", "disabled": true,
		})
	sections.append({
		"heading": "Pairs", "lines": pair_lines,
	})

	var trough_lines: Array = []
	var stock_line := str(stock) + " Bio-Pellets on hand"
	if stock <= 0:
		stock_line += " — EMPTY. Pairs pause until the " \
			+ "trough is fed; nothing is harmed, and " \
			+ "progress already made is kept."
	if stock > 0 and stock < PELLETS_PER_CYCLE:
		stock_line += " — low. A cycle eats " \
			+ str(PELLETS_PER_CYCLE) + "."
	if stock >= PELLETS_PER_CYCLE:
		stock_line += ". A cycle eats " \
			+ str(PELLETS_PER_CYCLE) + "."
	trough_lines.append({
		"text": stock_line, "action": "", "item_id": "",
		"disabled": true,
	})
	var held := inventory.count_of(FEED_ITEM)
	trough_lines.append({
		"text": "Deposit 1 Bio-Pellet (pouch: " \
			+ str(held) + ")",
		"action": "pen_deposit", "item_id": "1",
		"disabled": held <= 0,
	})
	trough_lines.append({
		"text": "Deposit 10 Bio-Pellets",
		"action": "pen_deposit", "item_id": "10",
		"disabled": held <= 0,
	})
	sections.append({
		"heading": "Trough", "lines": trough_lines,
	})

	return {
		"title": title, "subtitle": subtitle,
		"sections": sections,
		"actions": [{
			"id": "pen_deposit_all",
			"label": "Deposit all Bio-Pellets",
			"disabled": held <= 0,
		}],
		"footer": "Young are born tamed and grow over " \
			+ "about ten days. Penned animals are kept, " \
			+ "not wild — they never press the country's " \
			+ "own numbers.",
	}


## Why a pair is or is not cycling, plain words (the
## house's refusal honesty; the vat is precedent).
func _pair_reason(
	yard: Dictionary, residents: Array, cycle: Dictionary,
	stock: int, now_ms: int
) -> String:
	var cooldown := int(cycle.get("cooldown_until_ms", 0))
	if now_ms < cooldown:
		var left := float(cooldown - now_ms) / DAY_MS
		return "resting after a birth — about " \
			+ _days_text(maxf(left, 0.1)) + " to go."
	var progress := cycle_progress(cycle, now_ms)
	if residents.size() >= int(yard["capacity"]) \
			and int(cycle.get("paid", 0)) == 0:
		return "waiting — the yard is full (" \
			+ str(residents.size()) + " of " \
			+ str(int(yard["capacity"])) \
			+ "). Room first, then young."
	if progress >= CYCLE_DAYS \
			and residents.size() >= int(yard["capacity"]):
		return "ready, but the yard is full (" \
			+ str(residents.size()) + " of " \
			+ str(int(yard["capacity"])) \
			+ ") — the young one waits for room."
	if stock <= 0 and int(cycle.get("paid", 0)) == 0:
		return "waiting on the trough — deposit " \
			+ "Bio-Pellets and the cycle begins."
	if stock <= 0 and progress >= float(
			int(cycle.get("paid", 0))):
		return "paused — the trough is empty at " \
			+ str(snappedf(progress, 0.1)) + " of " \
			+ str(snappedf(CYCLE_DAYS, 0.1)) \
			+ " days. Feed it and the cycle resumes."
	return "cycling — " + str(snappedf(progress, 0.1)) \
		+ " of " + str(snappedf(CYCLE_DAYS, 0.1)) \
		+ " days toward a young one."
