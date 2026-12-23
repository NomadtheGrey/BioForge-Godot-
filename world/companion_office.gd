class_name BioForgeCompanionOffice
extends RefCounted
## Taming, companion orders, sheds, and the Hearth Dog —
## slice 8 batch 6 (parity P4 batch 3's gated seam).
##
## Ported from web useToolInteractions.ts (the lure),
## useWorldEntities.ts (tameFauna, command ring state,
## companion orders, shed sweep, hearth arrival/departure),
## and species.ts (the interaction table). Numbers and
## player copy are web's verbatim; adaptations are named
## where the loaded 3x3 world differs from web's one zone.
##
## Ownership: main owns the pouch and panels; this office
## owns lure verdicts, session command/release marks, and
## companion directives; the world owns records, movement,
## drops, and removal. Entity fields ride the parked fauna
## shape whole (is_tamed, custom_name, command, anchor_x/z,
## timers, cargo_items, hearth clocks) — companions persist
## as web persists them, no new save state.
##
## Shed timers are web's loaded-zone accumulators, NOT
## timestamps: byproduct/sample clocks advance only while
## their zone simulates and park with the creature. The
## timestamp law belongs to grown things (vat, broth,
## planter, wall bin); a creature's body keeps its own time.

const FOLLOW_OFFSET := 2.5
const PATROL_RADIUS := 5.0
const PATROL_ARRIVAL := 0.6
const COLLECT_SEARCH_RADIUS := 12.0
const COLLECT_REACH := 0.8
const TAMED_SPEED_MULT := 1.2
const DEFEND_PLAYER_RANGE := 12.0
const SENTINEL_REGARD := 30.0
const SENTINEL_FACE_RANGE := 40.0
const SENTINEL_BELL_PATIENCE := 45.0
const SAMPLE_SHED_TAMED := 900.0
const SAMPLE_SHED_WILD := 2400.0
const ANSWER_DEER_CALM := 45.0
const HEARTH_FEEDINGS_TO_BOND := 3
const HEARTH_DIGEST_SECONDS := 60.0
const HEARTH_DECIDE_SECONDS := 18000.0 # thirty 600 s days
const HEARTH_ARRIVE_SETTLE := 10.0
const HEARTH_DEPARTURE_QUIET := 600.0
const HEARTH_ARRIVAL_QUIET := 30.0
const HEARTH_SPAWN_DISTANCE := 3.5
const HEARTH_PERIMETER := 7.0
const CARGO_CAP := 4
const EDIBLE_PANTRY: Array[String] = [
	"sweet_nectar", "heart_sap", "sedge_egg",
	"haycap", "sun_cap", "meltcap",
]
const COMMAND_RING: Array[String] = ["stay", "guard", "follow"]

var world: BioForgeWorldView
## Session marks, web's refs: commanded this session, and
## release armed (the guarded last stop). Fresh tames clear
## both — a re-won creature's cycle asks again like new.
## (Web's chitin branch forgets to clear; clearing is the
## ring's stated law, so it holds for the stalker too.)
var _commanded: Dictionary = {}
var _release_armed: Dictionary = {}
var _sentinel_bell_at: Dictionary = {}
var _sentinel_watching: Dictionary = {}
var _rng := RandomNumberGenerator.new()
## Driven-test roll seam: >= 0 replaces the dice so taming
## lines complete deterministically. Production leaves -1.
var roll_override := -1.0


func _init() -> void:
	_rng.randomize()


func _roll() -> float:
	if roll_override >= 0.0:
		return roll_override
	return _rng.randf()


static func _item_name(item_id: String) -> String:
	return String(BioForgeItemData.def_of(item_id).get(
		"name", item_id))


## The name the player knows this creature by: granted name
## first, species name otherwise (web customName read).
static func display_name(creature: Dictionary) -> String:
	var entity: Dictionary = creature["entity"]
	var custom := String(entity.get("custom_name", ""))
	if not custom.is_empty():
		return custom
	return String(entity.get("name",
		String(creature["species"]).replace("_", " ")))


# ---------------------------------------------------------------------
# The lure
# ---------------------------------------------------------------------

## Work the taming lure on one creature target. Returns
## {title, body} for main's status line, plus
## {release_confirm: true} when the ring reaches its
## guarded last stop — main raises the confirm panel and
## calls confirm_release / cancel_release with the target.
func offer(
	target: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var creature: Dictionary = target["creature"]
	var entity: Dictionary = creature["entity"]
	var species := String(creature["species"])
	var def := BioForgeSpeciesInteractionData.def_of(species)
	if bool(entity.get("is_tamed", false)):
		return _command_cycle(target)
	if species == "heartbearer":
		return _load_heartbearer(entity, inventory)
	if species == "answer_deer" \
			and float(entity.get("calm_regard", 0.0)) < ANSWER_DEER_CALM:
		return {"title": "It Keeps What You Bring It",
			"body": "The Answer Deer mirrors the visitor it is with — and what it has been brought so far is hurry. Be near it. Be slow. Let a little calm collect, over time, and then offer, at the speed you brought it."}
	if species == "hearth_dog":
		return _offer_hearth_dog(target, inventory, def)
	if species == "rootfall_bear":
		return _offer_rootfall(target, inventory, def)
	if species == "chitin_stalker":
		return _offer_stalker(target, inventory, def)
	if String(def.get("bait", "")) == "nectar":
		return _offer_nectar(target, inventory, def)
	return {"title": "It Won't Be Lured",
		"body": "The " + String(def.get("name", species))
			+ " wants nothing from the lure. Some creatures are company, not companions."}


## The command ring (Adam, 2026-10-17): stay -> guard ->
## follow -> RELEASE? -> stay. A never-commanded companion
## at default follow enters at STAY, never greeted by the
## release question; leaving follow arms release and asks —
## release never applies on that click.
func _command_cycle(target: Dictionary) -> Dictionary:
	var creature: Dictionary = target["creature"]
	var entity: Dictionary = creature["entity"]
	var id := String(entity["id"])
	var current := String(entity.get("command", "follow"))
	if current.is_empty():
		current = "follow"
	var pet_name := display_name(creature)
	if current == "follow" and not _commanded.has(id):
		_commanded[id] = true
		set_command(target, "stay")
		return {"title": "Pet Command",
			"body": pet_name + " will stay here."}
	if current == "follow" and not _release_armed.has(id):
		_release_armed[id] = true
		return {"title": "RELEASE",
			"body": "Are you sure you want to release " + pet_name
				+ "? It will live wild in this country from now on — the bond is spent, and winning it again means a lure and luck, like any stranger.",
			"release_confirm": true, "pet_name": pet_name}
	_release_armed.erase(id)
	_commanded[id] = true
	var next := COMMAND_RING[
		(COMMAND_RING.find(current) + 1) % COMMAND_RING.size()]
	set_command(target, next)
	var verbs := {"follow": "follow you", "stay": "stay here",
		"guard": "guard this spot"}
	return {"title": "Pet Command",
		"body": pet_name + " will " + String(verbs[next]) + "."}


## Set one command (web setFaunaCommand): guard anchors at
## the creature's feet, target pins to where it stands,
## state follows the order.
func set_command(target: Dictionary, command: String) -> void:
	var creature: Dictionary = target["creature"]
	var entity: Dictionary = creature["entity"]
	var local: Vector2 = creature["local_position"]
	entity["command"] = command
	if command == "guard":
		entity["anchor_x"] = local.x
		entity["anchor_z"] = local.y
	creature["target"] = local
	var states := {"follow": "following", "guard": "patrolling",
		"stay": "idle"}
	entity["state"] = String(states.get(command, "idle"))


## Release confirmed (web releaseFauna): wild again here,
## keeping its granted name — a known animal, not a
## stranger. Asks Back settled-individual consequences are
## that system's seam; the bond state itself is whole here.
func confirm_release(target: Dictionary) -> Dictionary:
	var creature: Dictionary = target["creature"]
	var entity: Dictionary = creature["entity"]
	var pet_name := display_name(creature)
	_release_armed.erase(String(entity["id"]))
	entity["is_tamed"] = false
	entity.erase("tamed_by")
	entity.erase("command")
	entity.erase("anchor_x")
	entity.erase("anchor_z")
	entity["state"] = "wandering"
	return {"title": "Released",
		"body": pet_name
			+ " turns back to the wild. It keeps its name — a known animal, not a stranger."}


## Release declined: the arm stays set, so the next lure
## click passes the stop and wraps to stay (web law).
func cancel_release(target: Dictionary) -> Dictionary:
	var creature: Dictionary = target["creature"]
	return {"title": "Kept",
		"body": display_name(creature)
			+ " stays yours. Lure it again to cycle its orders."}


## The bond itself (web tameFauna): hunters default to
## guard at their tame spot, everyone else follows. A
## creature won mid-dissolve is washed clean by the bond.
func tame(
	target: Dictionary, custom_name: String, state: String
) -> void:
	var creature: Dictionary = target["creature"]
	var entity: Dictionary = creature["entity"]
	var species := String(creature["species"])
	var def := BioForgeSpeciesInteractionData.def_of(species)
	entity["is_tamed"] = true
	entity["custom_name"] = custom_name
	entity["state"] = state
	entity["dissolve_timer"] = 0.0
	if bool(def.get("has_hunt", false)):
		var local: Vector2 = creature["local_position"]
		entity["command"] = "guard"
		entity["anchor_x"] = local.x
		entity["anchor_z"] = local.y
	if not bool(def.get("has_hunt", false)):
		entity["command"] = "follow"
	_commanded.erase(String(entity["id"]))
	_release_armed.erase(String(entity["id"]))


func _domesticated_body(def: Dictionary) -> String:
	var body := String(def["name"]) + " tamed! It follows you"
	if bool(def.get("byproduct_tamed_only", false)):
		body += " and sheds " + _item_name(
			String(def["byproduct_item"]))
	body += ". Lure it again to order it to stay or guard."
	return body


## Generic nectar flow: 1 Sweet Nectar, eaten either way,
## the table's odds decide. Soft-puff and burrow mouse ride
## this same branch in web (identical copy and roll).
func _offer_nectar(
	target: Dictionary, inventory: BioForgeInventory,
	def: Dictionary
) -> Dictionary:
	if not inventory.has("sweet_nectar", 1):
		return {"title": "Sweet Nectar Needed",
			"body": "Harvest Sweet Nectar from Petal-Mills or craft bait in the Bio-Forge [B] to tame a "
				+ String(def["name"]) + "."}
	inventory.deduct("sweet_nectar", 1)
	if _roll() > float(def["tame_chance"]):
		return {"title": "It Darted Away",
			"body": "The " + String(def["name"])
				+ " took the nectar and slipped off, still wild."}
	tame(target, String(def["pet_name"]), "following")
	return {"title": "Companion Domesticated!",
		"body": _domesticated_body(def)}


## The stalker's bespoke offering: 1 Carapace Scale if
## held, else 2 Sweet Nectar; eaten either way.
func _offer_stalker(
	target: Dictionary, inventory: BioForgeInventory,
	def: Dictionary
) -> Dictionary:
	var has_carapace := inventory.has("carapace_scale", 1)
	if not has_carapace and not inventory.has("sweet_nectar", 2):
		return {"title": "Predator Bait Needed",
			"body": "Offer 2x Sweet Nectar or Carapace Scales to subdue and tame this Chitin-Stalker Guardian."}
	if has_carapace:
		inventory.deduct("carapace_scale", 1)
	if not has_carapace:
		inventory.deduct("sweet_nectar", 2)
	if _roll() > float(def["tame_chance"]):
		return {"title": "The Stalker Backs Off",
			"body": "It snatched the offering and melted back, still wild. Stalkers tame on their own terms — bring more bait."}
	tame(target, "Base Guardian Stalker", "patrolling")
	return {"title": "Apex Guardian Tamed!",
		"body": "Chitin-Stalker now patrols your outpost territory and sheds Reinforced Carapace Scales."}


## The landlord's rent: Heart Sap returned, the table's
## 20% decides, sap eaten either way. A hunter, it guards
## its hollow from the tame spot.
func _offer_rootfall(
	target: Dictionary, inventory: BioForgeInventory,
	def: Dictionary
) -> Dictionary:
	if not inventory.has("heart_sap", 1):
		return {"title": "The Landlord’s Rent",
			"body": "The bear takes Heart Sap — its own, returned. It leaves the rent at the hollow mouth; gathering it quietly and offering it back is the whole negotiation."}
	inventory.deduct("heart_sap", 1)
	if _roll() < float(def["tame_chance"]):
		tame(target, String(def["pet_name"]), "idle")
		return {"title": "Tenancy Agreed",
			"body": "The Rootfall Bear accepts the returned rent and, with it, the arrangement: this hollow has a landlord AND a tenant now, and the guard comes with the lease."}
	return {"title": "The Negotiation Continues",
		"body": "The bear eats the sap, considers the tenancy at some length, and rolls over. Nothing about the meeting was a no."}


## The Heartbearer is not tamed, it is loaded: one edible
## from the valley's pantry onto its back, four at most;
## the road delivers it to the heart (social motion).
func _load_heartbearer(
	entity: Dictionary, inventory: BioForgeInventory
) -> Dictionary:
	var cargo: Array = entity.get("cargo_items", [])
	if cargo.size() >= CARGO_CAP:
		return {"title": "Fully Laden",
			"body": "The Heartbearer already carries all its broad back holds. It will deliver, in its own time — follow it, if you want to see the heart's road."}
	var offering := ""
	for item_id: String in EDIBLE_PANTRY:
		if offering.is_empty() and inventory.has(item_id, 1):
			offering = item_id
	if offering.is_empty():
		return {"title": "An Offering for the Road",
			"body": "The Heartbearer carries food to the valley's heart — nectar, heart sap, eggs, caps: something edible from your pouch, laid on its back, is delivered. You carry nothing it can use."}
	inventory.deduct(offering, 1)
	cargo.append(offering)
	entity["cargo_items"] = cargo
	return {"title": "Loaded for the Heart",
		"body": _item_name(offering)
			+ " rides the Heartbearer's back now — "
			+ str(cargo.size())
			+ " aboard. It will be delivered to the valley's heart, and a fed heart answers."}


## The reversed taming: an arrived dog takes three spaced
## offerings; the third is its decision. A dog with no
## decide clock never arrived and cannot be courted.
func _offer_hearth_dog(
	target: Dictionary, inventory: BioForgeInventory,
	def: Dictionary
) -> Dictionary:
	var entity: Dictionary = target["creature"]["entity"]
	if not entity.has("hearth_decide_timer"):
		return {"title": "It Keeps Its Own Counsel",
			"body": "This dog did not arrive — and a dog that did not arrive cannot be courted."}
	if float(entity.get("hearth_fed_timer", 999.0)) \
			< HEARTH_DIGEST_SECONDS:
		return {"title": "Still Deciding",
			"body": "The dog is digesting your last offering — and your character. Give it a minute."}
	if not inventory.has("sweet_nectar", 1):
		return {"title": "Sweet Nectar Needed",
			"body": "An offering is an offering: the dog takes Sweet Nectar like everyone, whatever it privately thinks of the menu."}
	inventory.deduct("sweet_nectar", 1)
	var feedings := mini(HEARTH_FEEDINGS_TO_BOND,
		int(entity.get("hearth_feedings", 0)) + 1)
	entity["hearth_feedings"] = feedings
	entity["hearth_fed_timer"] = 0.0
	var days_left := maxi(0, int(ceil(
		float(entity.get("hearth_decide_timer", 0.0)) / 600.0)))
	if feedings >= HEARTH_FEEDINGS_TO_BOND:
		tame(target, String(def["pet_name"]), "following")
		return {"title": "The Dog Has Decided",
			"body": "Three offerings, honestly given — the Hearth Dog has chosen this home. Follow, stay, and guard, all at full fluency: it has been watching how you live, and it has views."}
	if feedings == 2:
		return {"title": "Second Offering Accepted",
			"body": "The dog eats, then settles a little closer to the door than last time. It has started keeping your hours. The decision comes within "
				+ str(days_left) + " days, one way or the other."}
	return {"title": "First Offering Accepted",
		"body": "The dog eats, unhurried, watching you over the dish. The audition has begun — yours. He will decide within "
			+ str(days_left)
			+ " days; the ring over his head keeps the count."}


# ---------------------------------------------------------------------
# Companion orders (directives for the world's movement office)
# ---------------------------------------------------------------------

## One tamed creature's order for this step, web shape:
## follow / stay / guard (hunter patrol, meadowback
## sentinel, sanitation collect), defend folded into
## follow. Returns the social-motion directive shape plus
## defender/collect queues the world applies after the
## creature pass (never mid-iteration).
func step_companion(
	record: Dictionary, creature: Dictionary,
	player_local: Vector2, has_player: bool,
	delta: float, sim_clock: float
) -> Dictionary:
	var entity: Dictionary = creature["entity"]
	var species := String(creature["species"])
	var position: Vector2 = creature["local_position"]
	var directive := {
		"engaged": true, "hold": false, "face_player": false,
		"sentinel": false, "target": position,
		"speed_mult": TAMED_SPEED_MULT, "alert": false,
		"defender_target": {}, "defender_damage": 0.0,
		"collect_drop_id": "",
	}
	entity["bite_timer"] = maxf(0.0,
		float(entity.get("bite_timer", 0.0)) - delta)
	entity["dissolve_timer"] = 0.0
	var command := String(entity.get("command", ""))
	if command.is_empty() \
			and String(entity.get("state", "")) == "following":
		command = "follow" # legacy companion, pre-command
	var def := BioForgeSpeciesInteractionData.def_of(species)
	var workers := {
		"follow": func() -> void:
			_follow_step(record, creature, entity, def,
				player_local, has_player, directive),
		"stay": func() -> void:
			entity["state"] = "idle"
			directive["hold"] = true,
		"guard": func() -> void:
			_guard_step(record, creature, entity, def,
				position, sim_clock, directive),
	}
	var worker: Callable = workers.get(command, Callable())
	if worker.is_valid():
		worker.call()
	if not worker.is_valid():
		# Tamed with no order standing: web leaves it to the
		# generic wander (state untouched). Rare, honest.
		directive["engaged"] = false
		directive["speed_mult"] = 1.0
	return directive


func _follow_step(
	record: Dictionary, creature: Dictionary,
	entity: Dictionary, def: Dictionary,
	player_local: Vector2, has_player: bool,
	directive: Dictionary
) -> void:
	entity["state"] = "following"
	if has_player:
		var id := String(entity["id"])
		directive["target"] = player_local + Vector2(
			sin(float(id.length())) * FOLLOW_OFFSET,
			cos(float(id.length())) * FOLLOW_OFFSET)
	# DEFEND folds into FOLLOW (Adam, 2026-10-15): a
	# follower that can hunt watches for a wild hunter
	# attacking its person and goes for it. Harm stays
	# modes-gated: while combat is unarmed no threat can
	# be attacking, so the bite ledger stays empty.
	if not bool(def.get("has_hunt", false)) or not has_player:
		return
	if world == null or not world.combat_armed:
		return
	var threat: Dictionary = {}
	for other: Dictionary in record["creatures"]:
		var other_entity: Dictionary = other["entity"]
		if bool(other_entity.get("is_tamed", false)):
			continue
		var other_def := BioForgeSpeciesInteractionData.def_of(
			String(other["species"]))
		if not bool(other_def.get("has_hunt", false)):
			continue
		var attacking := String(other_entity.get("state", "")) \
				== "attacking" or bool(other.get("alert", false))
		if not attacking:
			continue
		var other_pos: Vector2 = other["local_position"]
		if other_pos.distance_to(player_local) \
				<= DEFEND_PLAYER_RANGE and threat.is_empty():
			threat = other
	if threat.is_empty():
		return
	var threat_pos: Vector2 = threat["local_position"]
	directive["target"] = threat_pos
	entity["state"] = "attacking"
	var position: Vector2 = creature["local_position"]
	if position.distance_to(threat_pos) \
			<= float(def["hunt_bite_range"]) \
			and float(entity.get("bite_timer", 0.0)) <= 0.0:
		directive["defender_target"] = threat
		directive["defender_damage"] = float(def["hunt_damage"])
		entity["bite_timer"] = float(def["hunt_bite_cooldown"])


func _guard_step(
	record: Dictionary, creature: Dictionary,
	entity: Dictionary, def: Dictionary,
	position: Vector2, sim_clock: float, directive: Dictionary
) -> void:
	var species := String(creature["species"])
	if bool(def.get("has_hunt", false)):
		_guard_patrol(creature, entity, position, directive)
		return
	if species == "meadowback":
		_guard_sentinel(record, creature, entity, position,
			sim_clock, directive)
		return
	_guard_collect(record, creature, entity, position, directive)


## Guard, hunters: waypoints on a 5 m ring around the
## anchor post, a new one on every arrival.
func _guard_patrol(
	creature: Dictionary, entity: Dictionary,
	position: Vector2, directive: Dictionary
) -> void:
	entity["state"] = "patrolling"
	var target: Vector2 = creature["target"]
	if position.distance_to(target) <= PATROL_ARRIVAL:
		var anchor := Vector2(
			float(entity.get("anchor_x", position.x)),
			float(entity.get("anchor_z", position.y)))
		var rng: RandomNumberGenerator = creature["rng"]
		var angle := rng.randf() * TAU
		target = anchor + Vector2(sin(angle), cos(angle)) \
			* PATROL_RADIUS
	directive["target"] = target


## Guard, the Meadowback: SENTINEL. It takes its post and
## watches; the bell is the report — threat on armed
## worlds, visitor on Peaceful, patience 45 s. The sound
## is the sound slice's; the warning text queues here.
func _guard_sentinel(
	record: Dictionary, creature: Dictionary,
	entity: Dictionary, position: Vector2,
	sim_clock: float, directive: Dictionary
) -> void:
	var post := Vector2(
		float(entity.get("anchor_x", position.x)),
		float(entity.get("anchor_z", position.y)))
	entity["state"] = "patrolling"
	if position.distance_to(post) > 3.0:
		directive["target"] = post
		return
	directive["target"] = position
	directive["hold"] = true
	directive["sentinel"] = true
	var hunter_in_regard := false
	var hunting_now := false
	for other: Dictionary in record["creatures"]:
		var other_entity: Dictionary = other["entity"]
		if bool(other_entity.get("is_tamed", false)):
			continue
		var other_def := BioForgeSpeciesInteractionData.def_of(
			String(other["species"]))
		if not bool(other_def.get("has_hunt", false)):
			continue
		var other_pos: Vector2 = other["local_position"]
		if other_pos.distance_to(position) > SENTINEL_REGARD:
			continue
		hunter_in_regard = true
		if String(other_entity.get("state", "")) == "attacking" \
				or bool(other.get("alert", false)):
			hunting_now = true
	var id := String(entity["id"])
	var bell_ready := sim_clock - float(
		_sentinel_bell_at.get(id, -1000000.0)) \
		> SENTINEL_BELL_PATIENCE
	var armed := world != null and world.combat_armed
	if bell_ready and armed and hunting_now:
		_ring_sentinel(record, creature, id, sim_clock,
			true,
			"A low bell-note rolls out from your Meadowback — something nearby is hunting.")
	if bell_ready and not armed and hunter_in_regard \
			and not bool(_sentinel_watching.get(id, false)):
		_ring_sentinel(record, creature, id, sim_clock,
			false,
			"A low bell-note from your Meadowback, unhurried — it has seen a visitor, and announced it.")
	_sentinel_watching[id] = hunter_in_regard


func _ring_sentinel(
	record: Dictionary, creature: Dictionary,
	id: String, sim_clock: float, threat: bool,
	body: String
) -> void:
	_sentinel_bell_at[id] = sim_clock
	if world != null:
		# P6: identity + world position ride the warning
		# so main can ring the bell in the individual's
		# own glass voice (audio/chime.gd).
		var origin := (record["node"] as Node3D).position
		var local: Vector2 = creature["local_position"]
		world.pending_chime_warnings.append({
			"title": "The Sentinel Bell", "body": body,
			"kind": "sentinel_bell",
			"key": id,
			"species": String(creature["species"]),
			"threat": threat,
			"x": origin.x + local.x,
			"z": origin.z + local.y,
		})


## Guard, everyone else: sanitation duty — fetch the
## nearest loose drop within 12 m back to the pouch; with
## nothing to fetch, return to the anchor post and wait.
func _guard_collect(
	record: Dictionary, creature: Dictionary,
	entity: Dictionary, position: Vector2, directive: Dictionary
) -> void:
	var center: Vector3 = (record["node"] as Node3D).position
	var best: Dictionary = {}
	var best_dist := COLLECT_SEARCH_RADIUS
	if world != null and world.drop_source != null:
		for drop: Dictionary in world.drop_source.snapshot():
			var local := Vector2(
				float(drop["x"]) - center.x,
				float(drop["z"]) - center.z)
			var dist := local.distance_to(position)
			if dist < best_dist:
				best_dist = dist
				best = {"id": String(drop["id"]), "local": local}
	if not best.is_empty():
		directive["target"] = best["local"]
		entity["state"] = "wandering"
		if best_dist <= COLLECT_REACH:
			directive["collect_drop_id"] = String(best["id"])
		return
	var anchor := Vector2(
		float(entity.get("anchor_x", position.x)),
		float(entity.get("anchor_z", position.y)))
	directive["target"] = anchor
	entity["state"] = "wandering"
	if position.distance_to(anchor) <= 0.4:
		entity["state"] = "idle"
		directive["hold"] = true


# ---------------------------------------------------------------------
# Sheds and hearth clocks (loaded-zone time, web verbatim)
# ---------------------------------------------------------------------

## Sample + byproduct sheds for one creature this step.
## Every creature sheds a sample of itself (tamed 900 s,
## wild 2400 s); 58 species shed a byproduct on their own
## clock, tamed-only where the table says so. The
## shed-cadence stamp scales both thresholds.
func step_sheds(
	record: Dictionary, creature: Dictionary, delta: float
) -> void:
	var entity: Dictionary = creature["entity"]
	var species := String(creature["species"])
	var def: Dictionary = creature.get("interaction", {})
	if def.is_empty():
		def = BioForgeSpeciesInteractionData.def_of(species)
	var cadence := float(entity.get("shed_cadence_mul", 1.0))
	var tamed := bool(entity.get("is_tamed", false))
	var sample_timer := float(entity.get("sample_timer", 0.0)) + delta
	var threshold := SAMPLE_SHED_WILD
	if tamed:
		threshold = SAMPLE_SHED_TAMED
	if sample_timer >= threshold * cadence:
		sample_timer = 0.0
		if world != null:
			world.pending_drops.append({
				"item_id": "sample_" + species, "count": 1,
				"position": _drop_position(record, creature)})
	entity["sample_timer"] = sample_timer
	var byproduct_timer := float(
		entity.get("byproduct_timer", 0.0)) + delta
	var item := String(def.get("byproduct_item", ""))
	if not item.is_empty() \
			and byproduct_timer > float(def["byproduct_seconds"]) * cadence \
			and (not bool(def["byproduct_tamed_only"]) or tamed):
		byproduct_timer = 0.0
		if world != null:
			world.pending_drops.append({
				"item_id": item, "count": 1,
				"position": _drop_position(record, creature)})
	entity["byproduct_timer"] = byproduct_timer


## Where a shed lands: on the ground under the creature,
## the same seating death drops use. This used to return
## y = 0, which buried sheds under any terrain above the
## datum (and floated them over dips) — the drops existed
## and even vacuumed into the pouch, Jonah just could not
## see them (Adam, 2026-12-22). Instances keep their flat
## floor, exactly as _creature_ground_y rules.
func _drop_position(
	record: Dictionary, creature: Dictionary
) -> Vector3:
	var center: Vector3 = (record["node"] as Node3D).position
	var local: Vector2 = creature["local_position"]
	var at := center + Vector3(local.x, 0.0, local.y)
	var data: Dictionary = record.get("data", {})
	if world == null or bool(data.get("instance", false)):
		return at
	at.y = world.ground_height_at_world(at)
	return at


## Hearth Dog clocks: decide countdown + digestion while
## undecided, growth always (pup at arrival, full-grown by
## day ten). Returns true when the dog departs undecided —
## no remains, no sample; it was never yours to lose.
func step_hearth(entity: Dictionary, delta: float) -> bool:
	var tamed := bool(entity.get("is_tamed", false))
	if not tamed and entity.has("hearth_decide_timer"):
		entity["hearth_decide_timer"] = maxf(0.0,
			float(entity["hearth_decide_timer"]) - delta)
		entity["hearth_fed_timer"] = float(
			entity.get("hearth_fed_timer", 0.0)) + delta
	var age_default := 0.0
	if tamed:
		age_default = 10.0
	entity["hearth_age_days"] = float(
		entity.get("hearth_age_days", age_default)) + delta / 600.0
	return not tamed and entity.has("hearth_decide_timer") \
		and float(entity["hearth_decide_timer"]) <= 0.0 \
		and int(entity.get("hearth_feedings", 0)) \
			< HEARTH_FEEDINGS_TO_BOND


## Render growth for the dog (web threeEngine): half-size
## pup to full-grown at day ten, on hearth_age_days.
static func hearth_growth(entity: Dictionary) -> float:
	var age_default := 0.0
	if bool(entity.get("is_tamed", false)):
		age_default = 10.0
	var age := float(entity.get("hearth_age_days", age_default))
	return 0.5 + 0.5 * clampf(age / 10.0, 0.0, 1.0)
