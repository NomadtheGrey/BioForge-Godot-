class_name BioForgeToolOffice
extends RefCounted
## Tool verbs against the live world — slice 8 batch 3.
##
## Split from world_view.gd when that file outgrew the
## push argument cap; separation of concerns agrees:
## main owns slot state (items/tools.gd) and pouch
## spends, this office owns targets and verbs, the world
## owns records and rendering. Doorways and the forge
## keep prompt priority in main; the active tool works
## what remains. Target kinds: flora / fauna / structure
## / ground. Labels are the HUD prompt.

var world: BioForgeWorldView
## Ranged striker ledger (batch 4): shots in flight,
## aimed at where the target stood when loosed.
var _projectiles: Array[Dictionary] = []
var _clock := 0.0


## --- Tool slots (slice 8 batch 3) ---
##
## Main owns the slot state (items/tools.gd) and the pouch;
## the world owns targets and verbs. Doorways and the forge
## keep prompt priority in main; the active tool works
## what remains. Target kinds: flora / fauna / structure /
## ground. Labels are the HUD prompt.

## Nearest thing the active tool can work, within interact
## reach. Scanner reads flora/fauna/structure, else the
## ground itself; trowel fertilizes a plant or plants the
## ground; solvent takes the nearer of plant/creature/
## structure (structure dissolve landed batch 5, reclaim
## in the base office); lure addresses a creature (the
## companion office owns its verdicts, batch 6); builder
## placement is the base
## office's. The striker
## has its own target read below (reach differs by kind).
func nearest_tool_target(
	player_pos: Vector3, tool_id: String
) -> Dictionary:
	var best: Dictionary = {}
	var best_dist := BioForgeWorldView.INTERACT_RANGE
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		if tool_id in ["bio_scanner", "planter_trowel",
				"solvent_sprayer", "taming_lure"]:
			for plant: Dictionary in record["plants"]:
				# The lure's only flora verb is feeding a
				# mouth-vine slack (web pacify door).
				if tool_id == "taming_lure" and String(
						plant["species"]) != "mouth_vine":
					continue
				var origin: Vector3 = plant["origin"]
				var world := center + origin
				var dist := Vector2(player_pos.x, player_pos.z) \
					.distance_to(Vector2(world.x, world.z))
				if dist > best_dist:
					continue
				best_dist = dist
				var name := String(plant["entity"].get(
					"name", String(plant["species"])))
				best = {
					"kind": "flora", "record": record,
					"plant": plant, "position": world,
					"label": _tool_label(tool_id, name),
				}
		if tool_id in ["bio_scanner", "solvent_sprayer",
				"taming_lure"]:
			for creature: Dictionary in record["creatures"]:
				var local: Vector2 = creature["local_position"]
				var world := center + Vector3(local.x, 0.0, local.y)
				var dist := Vector2(player_pos.x, player_pos.z) \
					.distance_to(Vector2(world.x, world.z))
				if dist > best_dist:
					continue
				best_dist = dist
				var name := BioForgeCompanionOffice.display_name(
					creature)
				var label := _tool_label(tool_id, name)
				if tool_id == "taming_lure" and bool(
						creature["entity"].get("is_tamed", false)):
					var command := String(creature["entity"].get(
						"command", "follow"))
					if command.is_empty():
						command = "follow"
					label = "E — Command " + name \
						+ " (" + command + ")"
				best = {
					"kind": "fauna", "record": record,
					"creature": creature, "position": world,
					"label": label,
				}
		if tool_id in ["bio_scanner", "solvent_sprayer"]:
			for structure: Dictionary in record["data"] \
					.get("structures", []):
				var pos: Vector2 = structure["local_position"]
				var at_world := center + Vector3(pos.x,
					BioForgeStructures.seat_y(structure,
						world.ground_height_at_world(
							center + Vector3(
								pos.x, 0.0, pos.y))),
					pos.y)
				var dist := Vector2(player_pos.x, player_pos.z) \
					.distance_to(
						Vector2(at_world.x, at_world.z))
				if dist > best_dist:
					continue
				best_dist = dist
				var type := String(structure["type"])
				var def := BioForgeItemData.def_of(type)
				var name := String(def.get("name",
					type.replace("_", " ")))
				var label := "E — Scan " + name
				if tool_id == "solvent_sprayer":
					label = "E — Dissolve " + name
				best = {
					"kind": "structure", "record": record,
					"structure": structure,
					"position": at_world,
					"label": label,
				}
	if not best.is_empty():
		return best
	if tool_id == "bio_scanner":
		return {"kind": "ground", "label": "E — Scan ground",
			"position": player_pos}
	if tool_id == "planter_trowel":
		return {"kind": "ground", "label": "E — Plant here",
			"position": player_pos}
	return {}


func _tool_label(tool_id: String, name: String) -> String:
	var verbs := {
		"bio_scanner": "E — Scan ",
		"planter_trowel": "E — Fertilize ",
		"solvent_sprayer": "E — Dissolve ",
		"taming_lure": "E — Feed Sweet Nectar to ",
	}
	return String(verbs.get(tool_id, "E — ")) + name


## Fertilize one plant (web applyFloraFertilizer): growth
## stamps the 30 s 2.5x clock; yield fattens the next
## harvest. The pouch spend is main's.
func fertilize_plant(plant: Dictionary, kind: String) -> void:
	if kind == "yield":
		plant["fertilized_yield"] = true
		return
	plant["fertilized_growth"] = true
	plant["fertilizer_timer"] = BioForgeWorldView.FERTILIZER_DURATION_SECONDS


## Plant one seed/piece at the player's feet (web
## handlePlanterAction planting half): habitat guards and
## spacing verbatim; the pouch spend is main's, after an
## ok here. Returns {ok} or {ok:false, title, body}.
func plant_seed_at(
	player_pos: Vector3, seed_id: String, species: String
) -> Dictionary:
	var kind := world.instance_kind_name()
	if kind == "ruin":
		return {"ok": false, "title": "Barren Stone",
			"body": "The ruin floor is precursor stone — "
				+ "nothing takes hold here by hand. What "
				+ "grows in a ruin grows on its own terms."}
	if kind == "cavern" and species != "glow_fungus":
		return {"ok": false, "title": "Barren Rock",
			"body": "The cavern floor is bare stone — only "
				+ "glow spores take hold here, rising as "
				+ "glow fungus. The cave grows its own way."}
	if kind == "surface" and seed_id == "glow_spore":
		return {"ok": false, "title": "Wrong Soil",
			"body": "Glow spores refuse domestic soil — "
				+ "plant them in the dark of a cavern, where "
				+ "they rise as glow fungus."}
	if species.is_empty():
		return {"ok": false, "title": "Nothing to Plant",
			"body": "That isn't planting stock — cycle the "
				+ "trowel to a seed or a plantable piece."}
	var record := _record_at(player_pos)
	if record.is_empty():
		return {"ok": false, "title": "Nothing to Plant",
			"body": "No ground under the trowel here."}
	var center: Vector3 = (record["node"] as Node3D).position
	var local := Vector2(player_pos.x - center.x,
		player_pos.z - center.z)
	for plant: Dictionary in record["plants"]:
		var origin: Vector3 = plant["origin"]
		if Vector2(origin.x, origin.z).distance_to(local) \
				< BioForgeWorldView.MIN_PLANT_SPACING:
			return {"ok": false,
				"title": "Already Growing Here",
				"body": "A plant is already rooted at this "
					+ "spot — give it about a meter of space."}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var entity := {
		"id": "flora_planted_" + str(rng.randi()),
		"species": species,
		"name": String(BioForgeSpeciesData.flora_def(species)
			.get("name", species)),
		"local_position": local,
		"rotation": rng.randf() * TAU,
		"scale": 0.9,
		"growth_stage": 0,
		"harvest_timer": BioForgeHarvest.MATURE_SECONDS,
		"fertilized_growth": false,
		"fertilized_yield": false,
		"fertilizer_timer": 0.0,
		"is_player_planted": true,
		"def": BioForgeSpeciesData.flora_def(species),
	}
	record["data"]["flora"].append(entity)
	world.rebuild_flora(record)
	if kind == "surface":
		world.park_record_now(record)
	return {"ok": true, "species": species, "entity": entity}


## The loaded record whose ground the player stands on:
## the instance record inside, else the zone containing
## the position (zone size from world gen).
func _record_at(player_pos: Vector3) -> Dictionary:
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		if absf(player_pos.x - center.x) <= 50.0 \
				and absf(player_pos.z - center.z) <= 50.0:
			return record
	return {}


## Dissolve one plant (web handleSolventFlora): ripe
## returns the full harvest ledger plus its propagule;
## unripe returns the propagule alone (piece species
## their piece — the only reclaim road); wild-only
## unripe returns nothing. Either way the plant is gone.
## No window gate: the solvent is not gated (web).
func dissolve_plant(target: Dictionary) -> Dictionary:
	var plant: Dictionary = target.get("plant", {})
	var record: Dictionary = target.get("record", {})
	if plant.is_empty() or record.is_empty():
		return {}
	var species := String(plant["species"])
	var raw_name := species.replace("_", " ")
	var species_name := raw_name.substr(0, 1).to_upper() \
		+ raw_name.substr(1)
	var propagule := BioForgeHarvest.propagule_item_of(species)
	var collected: Dictionary = {}
	var ripe := float(plant.get("harvest_timer", 0.0)) <= 0.0
	if ripe:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		# The glove ledger minus its seed roll: dissolving
		# reclaims exactly one propagule, never a roll.
		for line: Array in BioForgeHarvest.yields_for(
				species,
				bool(plant.get("fertilized_yield", false)), rng):
			var item_id := String(line[0])
			if item_id == propagule \
					and BioForgeHarvest.propagates_by_seed(species):
				continue
			collected[item_id] = int(collected.get(item_id, 0)) \
				+ int(line[1])
	if not propagule.is_empty() \
			and not BioForgeItemData.def_of(propagule).is_empty():
		collected[propagule] = int(collected.get(propagule, 0)) + 1
	var dissolved_id := String(plant["entity"].get("id", ""))
	var was_planted := bool(
		plant["entity"].get("is_player_planted", false))
	record["data"]["flora"].erase(plant["entity"])
	world.rebuild_flora(record)
	# Flora persistence: a dissolved wild plant stays
	# dissolved across unload/restart; a planted one
	# simply stops re-rooting once parked without it.
	if was_planted:
		world.park_record_now(record)
	if not was_planted and not dissolved_id.is_empty():
		world.note_flora_removed(record, dissolved_id)
	var lines: Array = []
	for item_id: String in collected.keys():
		lines.append([item_id, int(collected[item_id])])
	var body := ""
	if ripe:
		body = species_name + " reclaimed whole."
	if not ripe and not lines.is_empty():
		body = "Unripe " + species_name + " dissolved — its " \
			+ String(BioForgeItemData.def_of(propagule)
				.get("name", "seed")) \
			+ " is back in your pouch."
	if not ripe and lines.is_empty():
		body = "Unripe " + species_name \
			+ " dissolved — nothing to reclaim from it yet."
	return {
		"ok": true, "title": "Plant Dissolved", "body": body,
		"collected": lines, "species": species,
		"position": target["position"],
	}


## Stamp a wild creature with a dissolve (web
## applyDissolve): companions keyed out, Peaceful stamps
## nothing at all. Returns true when stamped.
func apply_dissolve(creature: Dictionary) -> bool:
	if not world.combat_armed:
		return false
	var entity: Dictionary = creature["entity"]
	if bool(entity.get("is_tamed", false)):
		return false
	entity["dissolve_timer"] = BioForgeWorldView.DISSOLVE_SECONDS
	entity["provoked_timer"] = BioForgeWorldView.PROVOKED_SECONDS
	return true




## --- Striker (slice 8 batch 4) ---
##
## Web useToolInteractions strike shape: companion
## immunity before any cost (main checks), pace paid on
## whiffs alike (equipment.try_strike_pace), close hits
## inside reach + grace, ranged shots fly to the aim
## point and land only if the target still stands near
## it (burst takes every wild creature in radius).
## Harm is modes-gated: while combat is unarmed
## (Peaceful default) swings land on nothing.

## Nearest creature the drawn striker can address:
## close inside reach + grace, ranged inside 42 m.
## {} when the swing is at air / the ground.
func striker_target(
	player_pos: Vector3, weapon: Dictionary
) -> Dictionary:
	var reach := BioForgeEquipment.STRIKER_RANGED_MAX
	if String(weapon["kind"]) == "close":
		reach = float(weapon["reach_or_speed"]) \
			+ BioForgeEquipment.STRIKER_REACH_GRACE
	var best: Dictionary = {}
	var best_dist := reach
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for creature: Dictionary in record["creatures"]:
			var local: Vector2 = creature["local_position"]
			var pos := center + Vector3(local.x, 0.0, local.y)
			var dist := Vector2(player_pos.x, player_pos.z) \
				.distance_to(Vector2(pos.x, pos.z))
			if dist > best_dist:
				continue
			best_dist = dist
			var name := String(creature["entity"].get(
				"name", String(creature["species"])))
			best = {
				"kind": "fauna", "record": record,
				"creature": creature, "position": pos,
				"distance": dist,
				"label": "E — Strike " + name,
			}
	return best


## Land a close strike (or refuse the harm while
## Peaceful). Returns {harmed, died}.
func strike_close(
	target: Dictionary, weapon: Dictionary
) -> Dictionary:
	if target.is_empty() or not world.combat_armed:
		return {"harmed": false, "died": false}
	var creature: Dictionary = target["creature"]
	if bool(creature["entity"].get("is_tamed", false)):
		return {"harmed": false, "died": false}
	var died := world.harm_creature(
		target["record"], creature,
		float(weapon["damage"]),
		float(weapon["flinch_or_burst"]))
	return {"harmed": true, "died": died}


## Loose a ranged shot at an aim point. Unarmed combat:
## the projectile never enters the ledger (web law).
func loose_shot(
	player_pos: Vector3, aim: Vector3, weapon: Dictionary
) -> void:
	if not world.combat_armed:
		return
	var distance := Vector2(player_pos.x, player_pos.z) \
		.distance_to(Vector2(aim.x, aim.z))
	var travel := maxf(0.05,
		distance / float(weapon["reach_or_speed"]))
	_projectiles.append({
		"aim": aim, "arrives_at": _clock + travel,
		"damage": float(weapon["damage"]),
		"burst": float(weapon["flinch_or_burst"]),
	})


## Advance the ledger; arrivals resolve against where
## creatures stand NOW. Returns hit lines for main's
## status read [{species, died}].
func step_projectiles(delta: float) -> Array:
	_clock += delta
	var hits: Array = []
	var landed: Array[Dictionary] = []
	for shot: Dictionary in _projectiles:
		if _clock >= float(shot["arrives_at"]):
			landed.append(shot)
	for shot: Dictionary in landed:
		_projectiles.erase(shot)
		hits.append_array(_resolve_shot(shot))
	return hits


func _resolve_shot(shot: Dictionary) -> Array:
	var hits: Array = []
	var aim: Vector3 = shot["aim"]
	var burst := float(shot["burst"])
	var tolerance := BioForgeEquipment.STRIKER_AIM_TOLERANCE
	if burst > 0.0:
		tolerance = burst
	var victims: Array = []
	for record: Dictionary in world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for creature: Dictionary in record["creatures"]:
			if bool(creature["entity"].get("is_tamed", false)):
				continue
			var local: Vector2 = creature["local_position"]
			var pos := center + Vector3(local.x, 0.0, local.y)
			var dist := Vector2(aim.x, aim.z) \
				.distance_to(Vector2(pos.x, pos.z))
			if dist <= tolerance:
				victims.append([record, creature, dist])
	if burst <= 0.0 and victims.size() > 1:
		victims.sort_custom(func(a: Array, b: Array) -> bool:
			return float(a[2]) < float(b[2]))
		victims = [victims[0]]
	for victim: Array in victims:
		var creature: Dictionary = victim[1]
		var died := world.harm_creature(
			victim[0], creature, float(shot["damage"]), 0.0)
		hits.append({
			"species": String(creature["species"]),
			"died": died,
		})
	return hits
