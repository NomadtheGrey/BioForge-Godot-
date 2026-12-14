class_name BioForgeOneLaw
extends RefCounted
## ONE LAW OF LIFE — the wild resolver (conversion slice 6).
##
## Ported from the web reference src/game/creatures/immigration.ts
## under Adam's pinned design (one-law-of-life.md, 2026-10-20):
## wandering transfers a real individual from an adjacent parked
## zone; wild births add age-0 young to a thriving zone; the far
## country creates exactly one old, weathered walker at genuine
## zero after a week. The census is the carrying capacity and the
## per-species intersection rule governs every road.
##
## This module is pure logic over snapshot dictionaries. It never
## mutates its inputs, never reads the clock or disk, and returns
## donor updates plus settled-record moves for the seam to apply.
## Coordinates are Godot zone-local metres, centred on the zone
## (-50..50 on both axes); the web resolver's 0..100 convention is
## translated at the border-arrival seam and nowhere else.
##
## Snapshot shape: {coords:Vector2i, fauna:Array[Dictionary],
##   census:Dictionary, parked_at_ms:int, prey_rose_at_ms:int,
##   removed:Array, settled:Array}
## Fauna entity shape is BioForgeWorldGen's, plus optional law
## fields when present: age_days, is_tamed, custom_name,
## color_variant, pond_radius, wild_dmg, wild_aggro, home_variant.
## Absent age_days means grown (the web field's own convention).
##
## THE PLAYER'S HAND (2026-12-14, Adam's amendment): the
## resolver reads each zone's dial from its own player
## structures (world/hand_office.gd is the dial's home) —
## no new save state. Calling raises receiver/birth lines
## and shortens steps, never ceiling or intersection;
## warded bars all three roads and emigrates residents
## species-blind to country that will have them.

const BORDER_BAND_MIN := 4
const BORDER_BAND_MAX := 12
const AGE_ADULT_DAYS := 10.0
const FAR_STRANGER_AGE_DAYS := 30.0
const PARKED_AGE_CAP_DAYS := 30
const RECEIVER_FIRST_LINE := 0.6
const RECEIVER_SECOND_LINE := 0.4
const FIRST_STEP_MS := 30 * 60_000
const SECOND_STEP_MS := 24 * 3_600_000
const DONOR_FLOOR := 0.5
const HEALTH_LINE := 0.8
const BIRTH_STEP_MS := 48 * 3_600_000
const BIRTH_STEP_SEASON_MS := 24 * 3_600_000
const BIRTH_CAP := 1
const BIRTH_CAP_SEASON := 2
const FAR_COUNTRY_MS := 7 * 24 * 3_600_000
const FAR_RARE_CHANCE := 0.25
const SEASON_CYCLE_DAYS := 92.0
const GROWING_SEASON_DAYS := 23.0
const TEETH_WINDOW_MS := 48 * 3_600_000
const SKY_DAY_MS := 600_000.0
const SHOWER_BLOCK_DAYS := 23


static func census_from_fauna(fauna: Array) -> Dictionary:
	var census: Dictionary = {}
	for entity: Dictionary in fauna:
		if bool(entity.get("is_tamed", false)):
			continue
		var species := String(entity["species"])
		census[species] = int(census.get(species, 0)) + 1
	return census


static func census_total(census: Dictionary) -> int:
	var total := 0
	for species: String in census.keys():
		total += int(census[species])
	return total


static func is_young(entity: Dictionary) -> bool:
	return entity.has("age_days") and float(entity["age_days"]) < AGE_ADULT_DAYS


## Render growth on the shared age field (web threeEngine.ts):
## half-size at birth, full-grown at AGE_ADULT_DAYS.
static func age_scale(entity: Dictionary) -> float:
	if not entity.has("age_days"):
		return 1.0
	var frac := clampf(float(entity["age_days"]) / AGE_ADULT_DAYS, 0.0, 1.0)
	return 0.5 + 0.5 * frac


static func sky_day_float(created_at_ms: int, now_ms: int) -> float:
	return maxf(0.0, float(now_ms - created_at_ms) / SKY_DAY_MS)


static func is_growing_season(day_float: float) -> bool:
	var into_cycle := fposmod(day_float, SEASON_CYCLE_DAYS)
	return into_cycle < GROWING_SEASON_DAYS


## Whether a meteor-shower night fell in (from_ms, to_ms]. The web
## sky calendar deals exactly one shower night per 23-day block:
## block_rng's first draw picks the night (skyCalendar.ts
## nightSkyAt), so only that draw is needed here.
static func absence_spanned_shower(
	world_seed: String, created_at_ms: int, from_ms: int, to_ms: int
) -> bool:
	if to_ms <= from_ms:
		return false
	var from_day := int(floor(sky_day_float(created_at_ms, from_ms)))
	var to_day := int(floor(sky_day_float(created_at_ms, to_ms)))
	if to_day - from_day > SHOWER_BLOCK_DAYS:
		return true
	for day in range(from_day, to_day + 1):
		var block := int(floor(float(day) / float(SHOWER_BLOCK_DAYS)))
		if day == shower_day_in_block(world_seed, block):
			return true
	return false


## The shower night a 23-day block deals (web skyCalendar.ts).
static func shower_day_in_block(world_seed: String, block: int) -> int:
	var rng := BioForgeWorldGen.WebRng.new(BioForgeWorldGen.hash_text(
		world_seed + "|shower-block|" + str(block)
	))
	return block * SHOWER_BLOCK_DAYS + 2 \
		+ int(floor(rng.next_float() * float(SHOWER_BLOCK_DAYS - 4)))


static func _wild_count(fauna: Array) -> int:
	var count := 0
	for entity: Dictionary in fauna:
		if not bool(entity.get("is_tamed", false)):
			count += 1
	return count


static func _wild_count_of(fauna: Array, species: String) -> int:
	var count := 0
	for entity: Dictionary in fauna:
		if bool(entity.get("is_tamed", false)):
			continue
		if String(entity["species"]) == species:
			count += 1
	return count


static func _clone_fauna(fauna: Array) -> Array:
	var out: Array = []
	for entity: Dictionary in fauna:
		out.append(entity.duplicate(true))
	return out


static func _zone_key(coords: Vector2i) -> String:
	return str(coords.x) + "," + str(coords.y)


## A walker's door in the receiver: the shared edge with its donor
## (or a dice-chosen edge for the far country), inside the border
## band, aimed at the interior. Godot local coordinates.
static func _border_arrival(
	dice: BioForgeWorldGen.WebRng, donor_offset: Vector2i,
	has_donor: bool, along: float
) -> Dictionary:
	var band := float(BORDER_BAND_MIN + dice.int_range(0, BORDER_BAND_MAX - BORDER_BAND_MIN))
	var across := clampf(along + float(dice.int_range(-8, 8)), -46.0, 46.0)
	var target := Vector2(
		float(dice.int_range(-18, 18)), float(dice.int_range(-18, 18))
	)
	var edge := 0
	if has_donor and donor_offset.x > 0:
		edge = 1 # donor east: arrive on the east border
	if has_donor and donor_offset.x < 0:
		edge = 0 # donor west
	if has_donor and donor_offset.y > 0:
		edge = 3 # donor south (+Z)
	if has_donor and donor_offset.y < 0:
		edge = 2 # donor north (-Z)
	if not has_donor:
		edge = dice.int_range(0, 3)
	var pos := Vector2(-50.0 + band, across)
	if edge == 1:
		pos = Vector2(50.0 - band, across)
	if edge == 2:
		pos = Vector2(across, -50.0 + band)
	if edge == 3:
		pos = Vector2(across, 50.0 - band)
	return {"local_position": pos, "target": target}


## Ordering rank among eligible wanderers: homecoming first, then
## known (settled/named), then teeth while the prey note is fresh.
## Lower walks earlier; deficit and dice break remaining ties.
static func _candidate_rank(candidate: Dictionary) -> int:
	var rank := 0
	if not bool(candidate["homecoming"]):
		rank += 4
	if not bool(candidate["known"]):
		rank += 2
	if not bool(candidate["teeth"]):
		rank += 1
	return rank


static func _stamp_native(entity: Dictionary, input: Dictionary) -> void:
	if BioForgeSpeciesData.is_gradient_hunter(String(entity["species"])):
		entity["wild_dmg"] = float(input.get("native_dmg", 1.0))
		entity["wild_aggro"] = float(input.get("native_aggro", 1.0))
		return
	entity.erase("wild_dmg")
	entity.erase("wild_aggro")


## Resolve one zone load. Input shape:
## {now_ms:int, world_seed:String, receiver:Dictionary,
##  donors:Array[Dictionary], dealt_cast:Array,
##  shower_spanned:bool, in_growing_season:bool,
##  native_dmg:float, native_aggro:float,
##  allow_settled_moves:bool}
## Donor shape: {coords:Vector2i, snapshot:Dictionary}.
## Result shape: {receiver:Dictionary, donor_updates:Dictionary,
##   settled_moves:Array, wanderers:int, births:int,
##   emigrants:int, far_country:bool, changed:bool}
static func resolve(input: Dictionary) -> Dictionary:
	var now_ms := int(input["now_ms"])
	var receiver: Dictionary = input["receiver"]
	var receiver_coords: Vector2i = receiver["coords"]
	var receiver_key := _zone_key(receiver_coords)
	var census: Dictionary = receiver.get("census", {})
	var total := census_total(census)
	var settled_moves: Array = []
	var donor_updates: Dictionary = {}
	var wanderers := 0
	var births := 0
	var emigrants := 0
	var far_country := false
	var prey_arrived := false

	# No census, no law: the snapshot returns untouched and the
	# absence is NOT spent on a resolution that never ran.
	if total <= 0:
		return {
			"receiver": receiver, "donor_updates": donor_updates,
			"settled_moves": settled_moves, "wanderers": 0,
			"births": 0, "emigrants": 0,
			"far_country": false, "changed": false,
		}

	var parked_at := int(receiver.get("parked_at_ms", 0))
	var absence_ms := 0
	if parked_at > 0:
		absence_ms = maxi(0, now_ms - parked_at)
	var dice := BioForgeWorldGen.WebRng.new(BioForgeWorldGen.hash_text(
		"one-law|" + String(input["world_seed"]) + "|" + receiver_key
		+ "|" + str(parked_at)
	))

	# Aging first: stamped animals grow by whole parked days,
	# capped. The aged list is the residents AS PARKED — layer 2's
	# parents are judged from it alone.
	var age_gain := mini(PARKED_AGE_CAP_DAYS, int(absence_ms / 86_400_000))
	var fauna := _clone_fauna(receiver.get("fauna", []))
	if age_gain > 0:
		for entity: Dictionary in fauna:
			if entity.has("age_days"):
				entity["age_days"] = float(entity["age_days"]) + float(age_gain)
	var parked_fauna := fauna.duplicate()
	var parked_wild := _wild_count(parked_fauna)

	var donor_lists: Dictionary = {}
	var donor_meta: Dictionary = {}
	for donor: Dictionary in input.get("donors", []):
		var donor_coords: Vector2i = donor["coords"]
		var key := _zone_key(donor_coords)
		donor_meta[key] = donor
		donor_lists[key] = _clone_fauna(donor["snapshot"].get("fauna", []))

	var removed: Array = receiver.get("removed", [])
	# The dial, read from the zone's own structures —
	# structures ride every snapshot, so the hand
	# needs no save state of its own.
	var dial := BioForgeHandOffice.dial_of(
		receiver.get("player_structures", []))
	var donor_dials: Dictionary = {}
	for donor: Dictionary in input.get("donors", []):
		donor_dials[_zone_key(donor["coords"])] = \
			BioForgeHandOffice.dial_of(
				donor["snapshot"].get("player_structures", []))

	# --- Layer 1: wandering -------------------------------------
	# Calling raises the lines and shortens the steps;
	# warded bars the road outright. Ceiling and
	# intersection below never move.
	var first_line := RECEIVER_FIRST_LINE
	var second_line := RECEIVER_SECOND_LINE
	var first_step_ms := FIRST_STEP_MS
	var second_step_ms := SECOND_STEP_MS
	if dial == "calling":
		first_line = BioForgeHandOffice.CALLING_FIRST_LINE
		second_line = BioForgeHandOffice.CALLING_SECOND_LINE
		first_step_ms = BioForgeHandOffice.CALLING_FIRST_STEP_MS
		second_step_ms = BioForgeHandOffice.CALLING_SECOND_STEP_MS
	var wanted := 0
	if dial != "warded" \
			and _wild_count(fauna) < first_line * float(total):
		var first_step := absence_ms
		if bool(input.get("shower_spanned", false)):
			first_step = absence_ms * 2
		if first_step >= first_step_ms:
			wanted = 1
		if _wild_count(fauna) < second_line * float(total) \
				and absence_ms >= second_step_ms:
			wanted = 2
	var prey_rose_at := int(receiver.get("prey_rose_at_ms", 0))
	var teeth_fresh := prey_rose_at > 0 and now_ms - prey_rose_at <= TEETH_WINDOW_MS

	var candidates: Array = []
	if wanted > 0:
		for donor: Dictionary in input.get("donors", []):
			var donor_coords: Vector2i = donor["coords"]
			var donor_key := _zone_key(donor_coords)
			var settled: Array = donor["snapshot"].get("settled", [])
			for entity: Dictionary in donor_lists[donor_key]:
				var species := String(entity["species"])
				if bool(entity.get("is_tamed", false)):
					continue
				if removed.has(species):
					continue
				if not census.has(species):
					continue
				if entity.has("pond_radius"):
					continue
				if BioForgeSpeciesData.is_oversize(species):
					continue
				if is_young(entity):
					continue
				var record: Dictionary = {}
				for settled_record: Dictionary in settled:
					if String(settled_record.get("id", "")) == String(entity["id"]):
						record = settled_record
				if not record.is_empty() \
						and not bool(input.get("allow_settled_moves", true)):
					continue
				var origin := ""
				if not record.is_empty():
					origin = String(record.get("origin_zone", record.get("zone_key", "")))
				var dealt := int(census[species])
				var deficit := 0.0
				if dealt > 0:
					deficit = float(dealt - _wild_count_of(fauna, species)) / float(dealt)
				candidates.append({
					"donor_key": donor_key,
					"entity": entity,
					"homecoming": not origin.is_empty() and origin == receiver_key,
					"known": not record.is_empty() or entity.has("custom_name"),
					"teeth": teeth_fresh \
						and BioForgeSpeciesData.is_gradient_hunter(species),
					"deficit": deficit,
					"record": record,
				})
		var shuffled := dice.shuffled(candidates)
		for index in range(shuffled.size()):
			shuffled[index]["shuffle_index"] = index
		shuffled.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var rank_a := _candidate_rank(a)
			var rank_b := _candidate_rank(b)
			if rank_a != rank_b:
				return rank_a < rank_b
			if not is_equal_approx(float(a["deficit"]), float(b["deficit"])):
				return float(a["deficit"]) > float(b["deficit"])
			return int(a["shuffle_index"]) < int(b["shuffle_index"])
		)
		candidates = shuffled

	for pick: Dictionary in candidates:
		if wanderers >= wanted:
			break
		if _wild_count(fauna) >= total:
			break
		var entity: Dictionary = pick["entity"]
		var species := String(entity["species"])
		if _wild_count_of(fauna, species) >= int(census.get(species, 0)):
			continue
		var donor_key := String(pick["donor_key"])
		var donor: Dictionary = donor_meta[donor_key]
		var donor_coords: Vector2i = donor["coords"]
		var list: Array = donor_lists[donor_key]
		var still_there := false
		for resident: Dictionary in list:
			if String(resident["id"]) == String(entity["id"]):
				still_there = true
		if not still_there:
			continue
		var donor_census: Dictionary = donor["snapshot"].get("census", {})
		# A calling donor holds its own (floor rises);
		# a warded donor's floor is waived for pulls
		# too — the ward wants them gone either way
		# (doc open point, resolved at build, DRAFT).
		# The never-last-of-a-species rule below
		# still holds for every pull.
		var donor_floor := DONOR_FLOOR
		var donor_dial := String(donor_dials.get(donor_key, ""))
		if donor_dial == "calling":
			donor_floor = BioForgeHandOffice.CALLING_DONOR_FLOOR
		if donor_dial == "warded":
			donor_floor = 0.0
		if _wild_count(list) - 1 < donor_floor * float(census_total(donor_census)):
			continue
		if _wild_count_of(list, species) - 1 < 1:
			continue
		var remaining: Array = []
		for resident: Dictionary in list:
			if String(resident["id"]) != String(entity["id"]):
				remaining.append(resident)
		donor_lists[donor_key] = remaining
		var entity_pos: Vector2 = entity["local_position"]
		var along := entity_pos.y
		if donor_coords.x == receiver_coords.x:
			along = entity_pos.x
		var arrival := _border_arrival(
			dice, donor_coords - receiver_coords, true, along
		)
		var walker := entity.duplicate(true)
		walker["local_position"] = arrival["local_position"]
		walker["target"] = arrival["target"]
		walker["state"] = "wandering"
		fauna.append(walker)
		var record: Dictionary = pick["record"]
		if not record.is_empty():
			settled_moves.append({
				"id": String(record["id"]),
				"from_key": donor_key,
				"to_key": receiver_key,
			})
		if not BioForgeSpeciesData.is_gradient_hunter(species):
			prey_arrived = true
		wanderers += 1

	# --- The ward's emigration -------------------------------
	# Residents LEAVE a warded zone: up to 2 per
	# absence step (wandering clock, capped), species-
	# blind, to adjacent country that will have them —
	# the destination's intersection, ceiling, saga
	# removals, and own dial govern. Nowhere legal =
	# stays. Kept animals (tamed) are never emigrated.
	if dial == "warded" and absence_ms >= FIRST_STEP_MS:
		var steps := mini(
			BioForgeHandOffice.EMIGRATION_MAX_STEPS,
			int(absence_ms / FIRST_STEP_MS))
		var quota := steps * BioForgeHandOffice.EMIGRANTS_PER_STEP
		var leavers: Array = []
		for entity: Dictionary in fauna:
			if bool(entity.get("is_tamed", false)):
				continue
			if entity.has("pond_radius"):
				continue
			if BioForgeSpeciesData.is_oversize(
					String(entity["species"])):
				continue
			if is_young(entity):
				continue
			leavers.append(entity)
		leavers = dice.shuffled(leavers)
		for entity: Dictionary in leavers:
			if emigrants >= quota:
				break
			var species := String(entity["species"])
			var homes: Array = []
			for donor: Dictionary in input.get("donors", []):
				var dest_key := _zone_key(donor["coords"])
				if String(donor_dials.get(dest_key, "")) == "warded":
					continue
				var dest_census: Dictionary = donor["snapshot"].get(
					"census", {})
				if not dest_census.has(species):
					continue
				if donor["snapshot"].get("removed", []).has(species):
					continue
				var dest_list: Array = donor_lists[dest_key]
				if _wild_count(dest_list) >= census_total(dest_census):
					continue
				if _wild_count_of(dest_list, species) \
						>= int(dest_census[species]):
					continue
				homes.append(donor)
			if homes.is_empty():
				continue
			var home: Dictionary = homes[
				dice.int_range(0, homes.size() - 1)]
			var home_key := _zone_key(home["coords"])
			var home_coords: Vector2i = home["coords"]
			var remaining: Array = []
			for resident: Dictionary in fauna:
				if String(resident["id"]) != String(entity["id"]):
					remaining.append(resident)
			fauna = remaining
			var entity_pos: Vector2 = entity["local_position"]
			var along := entity_pos.y
			if home_coords.x == receiver_coords.x:
				along = entity_pos.x
			var arrival := _border_arrival(
				dice, receiver_coords - home_coords, true, along)
			var walker := entity.duplicate(true)
			walker["local_position"] = arrival["local_position"]
			walker["target"] = arrival["target"]
			walker["state"] = "wandering"
			donor_lists[home_key].append(walker)
			for settled_record: Dictionary in receiver.get(
					"settled", []):
				if String(settled_record.get("id", "")) \
						== String(entity["id"]):
					settled_moves.append({
						"id": String(settled_record["id"]),
						"from_key": receiver_key,
						"to_key": home_key,
					})
			emigrants += 1

	for donor_key: String in donor_lists.keys():
		var donor: Dictionary = donor_meta[donor_key]
		var original: Array = donor["snapshot"].get("fauna", [])
		if donor_lists[donor_key].size() != original.size():
			var updated: Dictionary = donor["snapshot"].duplicate(true)
			updated["fauna"] = donor_lists[donor_key]
			donor_updates[donor_key] = updated

	# --- Layer 2: wild births ------------------------------------
	var birth_step := BIRTH_STEP_MS
	var birth_cap := BIRTH_CAP
	var health_line := HEALTH_LINE
	if bool(input.get("in_growing_season", false)):
		birth_step = BIRTH_STEP_SEASON_MS
		birth_cap = BIRTH_CAP_SEASON
	if dial == "calling":
		health_line = BioForgeHandOffice.CALLING_HEALTH_LINE
		birth_step = BioForgeHandOffice.CALLING_BIRTH_STEP_MS
		if bool(input.get("in_growing_season", false)):
			birth_step = BioForgeHandOffice.CALLING_BIRTH_STEP_SEASON_MS
	if dial != "warded" and parked_wild >= health_line * float(total) and absence_ms >= birth_step:
		var parent_species: Dictionary = {}
		for entity: Dictionary in parked_fauna:
			if bool(entity.get("is_tamed", false)) or is_young(entity):
				continue
			var species := String(entity["species"])
			if not parent_species.has(species):
				parent_species[species] = []
			parent_species[species].append(entity)
		var options: Array = []
		for species: String in parent_species.keys():
			var parents: Array = parent_species[species]
			if parents.size() < 2 or removed.has(species):
				continue
			var dealt := int(census.get(species, 0))
			if dealt <= 0 or _wild_count_of(fauna, species) >= dealt:
				continue
			options.append({
				"species": species,
				"parents": parents,
				"deficit": float(dealt - _wild_count_of(fauna, species)) / float(dealt),
			})
		options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["deficit"]) > float(b["deficit"])
		)
		for option: Dictionary in options:
			if births >= birth_cap or _wild_count(fauna) >= total:
				break
			var species := String(option["species"])
			if _wild_count_of(fauna, species) >= int(census.get(species, 0)):
				continue
			var parents: Array = option["parents"]
			var parent: Dictionary = parents[dice.int_range(0, parents.size() - 1)]
			var newborn := parent.duplicate(true)
			newborn["id"] = "born_" + String.num_int64(
				BioForgeWorldGen.hash_text(
					String(input["world_seed"]) + "|" + receiver_key + "|"
					+ species + "|" + str(parked_at) + "|" + str(births)
				), 16
			)
			var parent_pos: Vector2 = parent["local_position"]
			newborn["local_position"] = Vector2(
				clampf(parent_pos.x + float(dice.int_range(-3, 3)), -48.0, 48.0),
				clampf(parent_pos.y + float(dice.int_range(-3, 3)), -48.0, 48.0)
			)
			newborn["target"] = parent.get("target", parent_pos)
			newborn["state"] = "wandering"
			newborn["is_tamed"] = false
			newborn["health"] = float(parent.get("max_health", parent.get("health", 1.0)))
			newborn["age_days"] = 0.0
			for key: String in [
				"tamed_by", "custom_name", "command", "bite_timer",
				"dissolve_timer", "flinch_timer", "provoked_timer",
				"phase_timer", "social_state", "social_timer",
				"social_travel", "calm_regard", "cargo_items",
				"route_x", "route_z", "hearth_feedings",
				"hearth_decide_timer", "hearth_fed_timer",
				"hearth_age_days", "broth_gentle", "shed_cadence_mul",
				"cavern_roam", "color_variant",
			]:
				newborn.erase(key)
			var variant := String(receiver.get("variant", ""))
			if variant.is_empty():
				newborn.erase("home_variant")
			if not variant.is_empty():
				newborn["home_variant"] = variant
			_stamp_native(newborn, input)
			fauna.append(newborn)
			births += 1

	# --- Layer 3: the far country --------------------------------
	var dealt_cast: Array = input.get("dealt_cast", [])
	if dial != "warded" and _wild_count(fauna) == 0 and wanderers == 0 and births == 0 \
			and absence_ms >= FAR_COUNTRY_MS and not dealt_cast.is_empty():
		var cast_species: Array[String] = []
		for species: String in census.keys():
			if removed.has(species):
				continue
			if BioForgeSpeciesData.is_oversize(species):
				continue
			cast_species.append(species)
		if not cast_species.is_empty():
			cast_species.sort_custom(func(a: String, b: String) -> bool:
				return int(census[a]) > int(census[b])
			)
			var species := cast_species[0]
			var rare_edge: Array[String] = []
			for candidate_species: String in cast_species:
				var dealt := int(census[candidate_species])
				if dealt >= 1 and dealt <= 2:
					rare_edge.append(candidate_species)
			if not rare_edge.is_empty() and dice.chance(FAR_RARE_CHANCE):
				species = rare_edge[dice.int_range(0, rare_edge.size() - 1)]
			var template: Dictionary = {}
			for entity: Dictionary in dealt_cast:
				if String(entity["species"]) == species \
						and not bool(entity.get("is_tamed", false)):
					template = entity
					break
			if not template.is_empty():
				var template_pos: Vector2 = template["local_position"]
				var arrival := _border_arrival(dice, Vector2i.ZERO, false, template_pos.y)
				var walker := template.duplicate(true)
				walker["id"] = "far_" + String.num_int64(
					BioForgeWorldGen.hash_text(
						String(input["world_seed"]) + "|" + receiver_key
						+ "|far|" + str(parked_at)
					), 16
				)
				walker["local_position"] = arrival["local_position"]
				walker["target"] = arrival["target"]
				walker["state"] = "wandering"
				walker["is_tamed"] = false
				walker["health"] = float(template.get("max_health", template.get("health", 1.0)))
				walker["age_days"] = FAR_STRANGER_AGE_DAYS
				walker["color_variant"] = "weathered"
				for key: String in ["tamed_by", "custom_name", "command"]:
					walker.erase(key)
				_stamp_native(walker, input)
				fauna.append(walker)
				far_country = true

	var next_prey_rose_at := prey_rose_at
	if births > 0 or prey_arrived:
		next_prey_rose_at = now_ms
	if births == 0 and not prey_arrived and prey_rose_at > 0 \
			and now_ms - prey_rose_at > TEETH_WINDOW_MS:
		next_prey_rose_at = 0

	var resolved := receiver.duplicate(true)
	resolved["fauna"] = fauna
	resolved["census"] = census.duplicate()
	resolved["prey_rose_at_ms"] = next_prey_rose_at
	resolved["parked_at_ms"] = 0
	return {
		"receiver": resolved,
		"donor_updates": donor_updates,
		"settled_moves": settled_moves,
		"wanderers": wanderers,
		"births": births,
		"emigrants": emigrants,
		"far_country": far_country,
		"changed": fauna != receiver.get("fauna", []) \
			or not donor_updates.is_empty() \
			or not settled_moves.is_empty() or parked_at > 0,
	}
