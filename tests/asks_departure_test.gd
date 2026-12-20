extends Node3D
## Driven proof for Asks Back + Departure (parity
## landing): deterministic generation from the real
## census, director offers, the baseline latch,
## choice/resolve, dead-anchor echoes, zone
## consequences (generate vs load, sparing the
## player's own, settled names), neglect echoes,
## discovery seal, all four roads, scar motive latch
## + persistence, save round trips, panel smoke.
## Run: Godot --headless --path . res://tests/asks_departure_test.tscn

const T0 := 1700000000000
const DAY_MS := 600000
var failures: Array[String] = []
var checks := 0


func check(cond: bool, name: String) -> void:
	checks += 1
	if cond:
		print("  ok: ", name)
		return
	failures.append(name)
	printerr("  FAIL: ", name)


func ctx(now_ms: int, signals: Dictionary = {}) -> Dictionary:
	return {"now_ms": now_ms, "worldSeed": "asks-test-seed",
		"zoneKey": "2,1", "inventory": {},
		"signals": signals}


func manual_saga(id: String, steps: Array) -> Dictionary:
	return {
		"id": id, "arc": "saga_lost_one",
		"title": "Manual", "text": "Manual saga.",
		"zx": 2, "zz": 1, "zoneKey": "2,1",
		"zoneName": "Test Zone", "day": 0,
		"steps": steps,
		"reward": {"tier": 0, "items": [
			{"itemId": "soft_fiber", "count": 2}]},
		"cooldownTags": [], "owner": "local",
		"status": "active", "currentStep": 0,
		"startDay": 0,
	}


func step(beat: String, goal: Dictionary,
		domain: String, target_id: String) -> Dictionary:
	return {"n": 1, "beat": beat, "title": beat,
		"text": "Step text for " + beat + ".",
		"goal": goal,
		"target": {"domain": domain, "id": target_id,
			"name": target_id}}


func _ready() -> void:
	_test_generation()
	_test_director_and_neglect()
	_test_latch()
	_test_choice_and_dead_anchor()
	_test_consequences()
	_test_departure()
	_test_panel_and_blueprints()
	if failures.is_empty():
		print("ASKS_DEPARTURE_TEST PASS (", checks, " checks)")
		get_tree().quit(0)
		return
	printerr("ASKS_DEPARTURE_TEST FAIL: ", failures)
	get_tree().quit(1)


func _test_generation() -> void:
	print("[generation]")
	var office := BioForgeAsksBack.new()
	var saga: Dictionary = {}
	var coords := Vector2i.ZERO
	for candidate: Vector2i in [Vector2i(2, 1),
			Vector2i(3, 0), Vector2i(1, 2),
			Vector2i(4, 2), Vector2i(0, 3)]:
		saga = office.generate_saga("asks-test-seed",
			candidate, 0, 3, {"arcId": "saga_lost_one"})
		if not saga.is_empty():
			coords = candidate
			break
	check(not saga.is_empty(), "saga generated from census")
	if saga.is_empty():
		return
	var again := office.generate_saga("asks-test-seed",
		coords, 0, 3, {"arcId": "saga_lost_one"})
	check(JSON.stringify(saga) == JSON.stringify(again),
		"same inputs, same saga (deterministic)")
	var steps: Array = saga["steps"]
	check(steps.size() >= 2 and steps.size() <= 6,
		"saga length 2-6")
	var filled := true
	var written := true
	var concrete := false
	for entry: Dictionary in steps:
		if "{" in String(entry["title"]) \
				or "{" in String(entry["text"]):
			filled = false
		var goal: Dictionary = entry["goal"]
		if String(goal["kind"]) == "PROPOSED" \
				and String(goal["signal_name"]) \
					not in BioForgeAsksBack.WRITTEN_SIGNALS:
			written = false
		if String(entry["target"]["domain"]) in [
				"fauna", "flora", "ruin", "home", "zone"]:
			concrete = true
	check(filled, "no unfilled {slots}")
	check(written, "writer registry only")
	check(concrete, "concrete anchor domain")
	check("{" not in String(saga["title"])
		and "{" not in String(saga["text"]),
		"title/text slots filled")
	var facts := BioForgeAsksBack.zone_facts(
		"asks-test-seed", coords)
	var anchor: Dictionary = steps[0]["target"]
	check(String(anchor["id"]) in facts["censusFauna"],
		"anchor is a real census species")


func _test_director_and_neglect() -> void:
	print("[director]")
	var office := BioForgeAsksBack.new()
	office.record_event("zoneVisit",
		{"zoneKey": "2,1"}, T0)
	var changed := office.run_director(
		"asks-test-seed", Vector2i(2, 1), T0)
	check(changed, "director changed the record")
	check((office.state["offers"] as Array).size() == 1,
		"one offer made")
	office.run_director("asks-test-seed",
		Vector2i(2, 1), T0)
	check((office.state["offers"] as Array).size() == 1,
		"no second offer the same day")
	# Two days on, the ignored offer expires into a
	# neglected echo (remembered, not deleted).
	office.run_director("asks-test-seed",
		Vector2i(2, 1), T0 + 2 * DAY_MS)
	var neglected := false
	for echo: Dictionary in office.state["echoes"]:
		if String(echo["kind"]) == "neglected":
			neglected = true
	check(neglected, "ignored offer became neglect echo")
	# Accept path on a fresh office.
	var office2 := BioForgeAsksBack.new()
	office2.record_event("zoneVisit",
		{"zoneKey": "2,1"}, T0)
	office2.run_director("asks-test-seed",
		Vector2i(2, 1), T0)
	var offer: Dictionary = office2.state["offers"][0]
	check(office2.accept_offer(String(offer["id"]), T0),
		"offer accepted")
	check((office2.state["active"] as Array).size() == 1
		and (office2.state["offers"] as Array).is_empty(),
		"offer moved to active")
	# Save round trip through JSON (the real funnel).
	var saved := JSON.stringify(office2.to_dict())
	var restored := BioForgeAsksBack.new()
	restored.from_dict(JSON.parse_string(saved))
	check((restored.state["active"] as Array).size() == 1,
		"asksBack survives JSON round trip")
	var empty := BioForgeAsksBack.new()
	empty.from_dict({})
	check((empty.state["active"] as Array).is_empty(),
		"old save (no asksBack) reads empty")


func _test_latch() -> void:
	print("[latch]")
	var office := BioForgeAsksBack.new()
	office.record_event("zoneVisit",
		{"zoneKey": "2,1"}, T0)
	var saga := manual_saga("q_dyn_manual1", [
		step("anchor", {"kind": "PROPOSED",
			"signal_name": "witnessFauna",
			"detail": {"species": "test_species"}},
			"fauna", "test_species"),
		step("resolution", {"kind": "PROPOSED",
			"signal_name": "plantFlora",
			"detail": {"flora": "test_flora", "count": 1}},
			"flora", "test_flora"),
	])
	office.state["active"] = [saga]
	# Pre-existing progress must not latch the step:
	# the baseline contract.
	office.record_event("witness",
		{"species": "test_species"}, T0)
	var out := office.evaluate(ctx(T0))
	check(int(office.state["active"][0]["currentStep"]) == 0,
		"first evaluation baselines, no advance")
	out = office.evaluate(ctx(T0))
	check(int(office.state["active"][0]["currentStep"]) == 0,
		"pre-step witness does not count")
	office.record_event("witness",
		{"species": "test_species"}, T0)
	out = office.evaluate(ctx(T0))
	check(int(office.state["active"][0]["currentStep"]) == 1,
		"in-step witness advances")
	check((out["advanced"] as Array).size() == 1,
		"advance reported")
	out = office.evaluate(ctx(T0))
	check((office.state["active"] as Array).size() == 1,
		"resolution baselines before completing")
	office.record_event("plant",
		{"flora": "test_flora"}, T0)
	out = office.evaluate(ctx(T0))
	check((office.state["active"] as Array).is_empty()
		and (out["completed"] as Array).size() == 1,
		"saga completed")
	check((out["grants"] as Array).size() == 1,
		"reward granted")
	var zc := office.zone_consequences("2,1")
	check(absf(float(zc["abundance"].get(
		"test_flora", 0.0)) - 1.5) < 0.001,
		"planting resolution thickens flora x1.5")
	# One advance per evaluation, even when sticky
	# known goals are already true.
	var office2 := BioForgeAsksBack.new()
	office2.record_event("zoneVisit",
		{"zoneKey": "2,1"}, T0)
	var sticky := manual_saga("q_dyn_manual2", [
		step("anchor", {"kind": "KNOWN",
			"goal": {"kind": "heart"}}, "ruin", "ruin"),
		step("resolution", {"kind": "KNOWN",
			"goal": {"kind": "heart"}}, "ruin", "ruin"),
	])
	office2.state["active"] = [sticky]
	office2.evaluate(ctx(T0, {"heart": true}))
	check(int(office2.state["active"][0]["currentStep"]) == 0,
		"sticky goal still baselines first")
	office2.evaluate(ctx(T0, {"heart": true}))
	check(int(office2.state["active"][0]["currentStep"]) == 1,
		"exactly one advance per evaluation")


func _test_choice_and_dead_anchor() -> void:
	print("[choice/dead-anchor]")
	var office := BioForgeAsksBack.new()
	office.record_event("zoneVisit",
		{"zoneKey": "2,1"}, T0)
	var saga := manual_saga("q_dyn_manual3", [
		step("anchor", {"kind": "PROPOSED",
			"signal_name": "witnessFauna",
			"detail": {"species": "herd_species"}},
			"fauna", "herd_species"),
		step("choice", {"kind": "PROPOSED",
			"signal_name": "chooseBranch",
			"detail": {"options": [
				"cull:hunter_species",
				"protect:herd_species"]}},
			"fauna", "hunter_species"),
		step("resolution", {"kind": "PROPOSED",
			"signal_name": "resolveBranch",
			"detail": {"anchor": "herd_species"}},
			"fauna", "herd_species"),
	])
	office.state["active"] = [saga]
	var labels := office.choice_labels(saga, saga["steps"][1])
	check(labels.size() == 2
		and "Cull" in String(labels[0]["label"]),
		"choice labels read plainly")
	office.evaluate(ctx(T0))
	office.record_event("witness",
		{"species": "herd_species"}, T0)
	office.evaluate(ctx(T0))
	office.evaluate(ctx(T0)) # baseline choice step
	check(office.record_choice("q_dyn_manual3",
		"protect:herd_species", T0), "choice recorded")
	check(not office.record_choice("q_dyn_manual3",
		"cull:hunter_species", T0),
		"choice latches once, never rewrites")
	office.evaluate(ctx(T0)) # advance past choice
	office.evaluate(ctx(T0)) # baseline resolution
	office.record_event("witness",
		{"species": "herd_species"}, T0)
	var out := office.evaluate(ctx(T0))
	check((out["completed"] as Array).size() == 1,
		"protect resolution completes")
	var zc := office.zone_consequences("2,1")
	check(absf(float(zc["abundance"].get(
		"herd_species", 0.0)) - 1.5) < 0.001,
		"protect thickens the herd x1.5")
	# Dead anchor: culling the anchor species during
	# the saga fails it into an echo.
	var office2 := BioForgeAsksBack.new()
	office2.record_event("zoneVisit",
		{"zoneKey": "2,1"}, T0)
	var doomed := manual_saga("q_dyn_manual4", [
		step("anchor", {"kind": "PROPOSED",
			"signal_name": "witnessFauna",
			"detail": {"species": "doomed_species"}},
			"fauna", "doomed_species"),
		step("resolution", {"kind": "PROPOSED",
			"signal_name": "tameFauna",
			"detail": {"species": "doomed_species"}},
			"fauna", "doomed_species"),
	])
	office2.state["active"] = [doomed]
	office2.record_event("cull",
		{"species": "doomed_species"}, T0)
	var out2 := office2.evaluate(ctx(T0))
	check((out2["deadAnchors"] as Array).size() == 1
		and (office2.state["active"] as Array).is_empty(),
		"dead anchor fails the saga")
	var echo_found := false
	for echo: Dictionary in office2.state["echoes"]:
		if String(echo["kind"]) == "deadAnchor":
			echo_found = true
	check(echo_found, "dead-anchor echo written")


func _test_consequences() -> void:
	print("[consequences]")
	var office := BioForgeAsksBack.new()
	office.shift_abundance("2,1", "thin_species", 0.5)
	office.shift_abundance("2,1", "fat_species", 1.5)
	office.remove_species("2,1", "gone_species")
	office.remove_species("2,1", "gone_flora")
	var fauna: Array = []
	for i in range(4):
		fauna.append({"id": "thin" + str(i),
			"species": "thin_species",
			"local_position": Vector2(i, 0)})
	for i in range(2):
		fauna.append({"id": "fat" + str(i),
			"species": "fat_species",
			"local_position": Vector2(i, 5)})
	fauna.append({"id": "wild_gone",
		"species": "gone_species",
		"local_position": Vector2.ZERO})
	fauna.append({"id": "tamed_gone",
		"species": "gone_species", "is_tamed": true,
		"local_position": Vector2.ONE})
	var flora: Array = [
		{"id": "wild_flora", "species": "gone_flora",
			"local_position": Vector2.ZERO},
		{"id": "planted_flora", "species": "gone_flora",
			"is_player_planted": true,
			"local_position": Vector2.ONE},
	]
	var fresh := office.apply_consequences(
		fauna, flora, Vector2i(2, 1), "generate")
	var counts := {}
	for entity: Dictionary in fresh["fauna"]:
		counts[entity["species"]] = int(
			counts.get(entity["species"], 0)) + 1
	check(int(counts.get("thin_species", 0)) == 2,
		"generate: thin x0.5 keeps ceil half")
	check(int(counts.get("fat_species", 0)) == 3,
		"generate: fat x1.5 clones floor half")
	check(int(counts.get("gone_species", 0)) == 1,
		"removal spares the tamed")
	check((fresh["flora"] as Array).size() == 1
		and String(fresh["flora"][0]["id"]) == "planted_flora",
		"removal spares the planted")
	var loaded := office.apply_consequences(
		fauna, flora, Vector2i(2, 1), "load")
	var load_counts := {}
	for entity: Dictionary in loaded["fauna"]:
		load_counts[entity["species"]] = int(
			load_counts.get(entity["species"], 0)) + 1
	check(int(load_counts.get("thin_species", 0)) == 4
		and int(load_counts.get("fat_species", 0)) == 2,
		"load: abundance never rescales a lived-in zone")
	check(int(load_counts.get("gone_species", 0)) == 1,
		"load: removals still apply")
	var untouched := office.apply_consequences(
		fauna, flora, Vector2i(9, 9), "generate")
	check(not bool(untouched["changed"])
		and (untouched["fauna"] as Array).size() == fauna.size(),
		"unmodified zone returns lists unchanged")
	# Settled named individual: materializes once.
	var office2 := BioForgeAsksBack.new()
	var settled := office2.settle_released(
		"asks-test-seed", Vector2i(2, 1),
		"settled_species", 0, "Thistle")
	check(String(settled["name"]) == "Thistle",
		"released creature settles by name")
	var applied := office2.apply_consequences(
		[], [], Vector2i(2, 1), "load")
	check((applied["fauna"] as Array).size() == 1
		and String(applied["fauna"][0]["custom_name"])
			== "Thistle",
		"settled individual materializes")
	var applied2 := office2.apply_consequences(
		applied["fauna"], [], Vector2i(2, 1), "load")
	check((applied2["fauna"] as Array).size() == 1,
		"settled individual never duplicates")


func _inventory(counts: Dictionary) -> BioForgeInventory:
	var inv := BioForgeInventory.new()
	inv.replace_counts(counts)
	return inv


func _test_departure() -> void:
	print("[departure]")
	var expected := {
		"gardeners": "follow", "long_experiment": "follow",
		"evacuation": "follow", "uplift": "follow",
		"departure": "follow", "becoming": "answer",
		"return_to_water": "answer",
		"taken_out": "confront", "crash": "honor",
		"war": "honor", "sickness": "honor",
	}
	var mapping_ok := true
	var chapters_ok := true
	for fate: String in expected.keys():
		if BioForgeDeparture.family_of_fate(fate) \
				!= String(expected[fate]):
			mapping_ok = false
		var chapter := BioForgeDeparture.chapter_for(fate)
		if String(chapter["body"]).length() < 400:
			chapters_ok = false
		if BioForgeDeparture.lore_line(fate, "heart").is_empty():
			chapters_ok = false
	check(mapping_ok, "eleven fates, four families")
	check(chapters_ok, "eleven chapters + lore present")
	# Discovery seal + sealed road view.
	var office := BioForgeDeparture.new()
	office.stamp_world("asks-test-seed")
	var sealed := office.road_view("asks-test-seed", 2)
	check(bool(sealed["sealed"]) and not sealed.has("family")
		and not sealed.has("chapter_name"),
		"sealed road names no fate/family")
	check(not office.note_fragments(4), "four fragments: sealed")
	check(office.note_fragments(5), "five fragments: discovered")
	check(not office.note_fragments(5), "discovery latches once")
	var open_view := office.road_view("asks-test-seed", 5)
	check(not bool(open_view["sealed"])
		and String(open_view["chapter_body"]).length() > 400,
		"chapter readable after discovery")
	# Follow: pay early, depart only past the seal.
	var follow := BioForgeDeparture.new()
	var inv := _inventory({"prismatic_core": 2,
		"lodestone_plate": 4, "living_thread": 3})
	check(String(follow.address_portal(inv)["outcome"]) == "pay",
		"portal bill payable before discovery")
	check(String(follow.address_portal(inv)["outcome"])
		== "sealed", "whole ring still sealed")
	follow.note_fragments(5)
	check(String(follow.address_portal(inv)["outcome"])
		== "depart", "discovered: through the ring")
	check(String(follow.address_portal(inv)["outcome"])
		== "open", "departed: way stands open")
	# Answer: visit waits, gifts, deep descend sealed.
	var answer := BioForgeDeparture.new()
	check(String(answer.address_presence()["outcome"])
		== "notyet", "presence found early, goodbye waits")
	check(String(answer.address_deep_tunnel()["outcome"])
		== "sealed", "deep descend sealed pre-discovery")
	answer.note_fragments(5)
	check(String(answer.address_presence()["outcome"])
		== "visit" and answer.finale_visit(),
		"visit made, deep recipe gifted")
	check(String(answer.address_presence()["outcome"])
		== "after", "visit is once")
	check(String(answer.address_deep_tunnel()["outcome"])
		== "descend", "deep descend after discovery")
	# Honor: plant, tend once a day, climb sealed.
	var honor := BioForgeDeparture.new()
	var structure: Dictionary = {"type": "memorial"}
	var hinv := _inventory({
		"seed_lantern_fern": 1, "seed_sap_weaver": 1,
		"seed_petal_mill": 1, "basic_compost": 8,
		"dew_essence": 4})
	check(String(honor.address_memorial(
		structure, hinv, 10)["outcome"]) == "plant",
		"stalk planted from three seed kinds")
	check(String(honor.address_memorial(
		structure, hinv, 10)["outcome"]) == "tend",
		"first tend lands")
	check(String(honor.address_memorial(
		structure, hinv, 10)["outcome"]) == "tend-wait",
		"tend is once per world day")
	for day: int in [11, 12, 13]:
		honor.address_memorial(structure, hinv, day)
	check(int(structure["memorial"]["stalkTends"]) == 4,
		"four tendings to climbing height")
	check(String(honor.address_memorial(
		structure, hinv, 14)["outcome"]) == "sealed",
		"climb sealed pre-discovery")
	honor.note_fragments(5)
	check(String(honor.address_memorial(
		structure, hinv, 14)["outcome"]) == "climb",
		"climb after discovery")
	var stalk_round: Dictionary = JSON.parse_string(
		JSON.stringify(structure["memorial"]))
	check(int(stalk_round["stalkTends"]) == 4
		and int(stalk_round["lastTendDay"]) == 13,
		"stalk state persists on the structure")
	# Confront: choice latch, revenge road.
	var scar := BioForgeDeparture.new()
	var ask := scar.address_scar(_inventory({}))
	check(String(ask["outcome"]) == "choose"
		and bool(ask.get("choose_scar", false)),
		"scar asks the stance first")
	check(scar.choose_motive("revenge"), "revenge chosen")
	check(not scar.choose_motive("curiosity"),
		"motive latches once, ever")
	check(String(scar.address_scar(
		_inventory({}))["outcome"]) == "sealed",
		"pursuit sealed pre-discovery")
	scar.note_fragments(5)
	check(String(scar.address_scar(
		_inventory({}))["outcome"]) == "pursue",
		"revenge steps through, no price")
	# Confront: curiosity pays once, then descends.
	var scar2 := BioForgeDeparture.new()
	scar2.choose_motive("curiosity")
	check(String(scar2.address_scar(
		_inventory({}))["outcome"]) == "wait",
		"curiosity price short: waits")
	var price := _inventory({"carapace_scale": 6,
		"cinder_scale": 4, "saltglass_shard": 3,
		"living_thread": 2})
	check(String(scar2.address_scar(price)["outcome"])
		== "pay", "curiosity price paid once")
	check(String(scar2.address_scar(price)["outcome"])
		== "sealed", "paid way still sealed")
	scar2.note_fragments(5)
	check(String(scar2.address_scar(price)["outcome"])
		== "descend", "curiosity descends after discovery")
	# Persistence: motive/paid/departed round trip.
	var restored := BioForgeDeparture.new()
	restored.from_dict(JSON.parse_string(
		JSON.stringify(scar2.to_dict())))
	check(restored.motive() == "curiosity"
		and restored.departed()
		and bool(restored.state["finaleScarPaid"]),
		"scar stance + payment persist")
	var empty := BioForgeDeparture.new()
	empty.from_dict({})
	check(empty.motive().is_empty() and not empty.departed(),
		"old save (no questSignals) reads empty")
	# Ruin loot rules.
	var grand := BioForgeDeparture.heart_loot("grand")
	var shallow := BioForgeDeparture.heart_loot("shallow")
	check(grand.size() == 3 and shallow.size() == 2,
		"fragment only from a grand heart")
	var cache_a := BioForgeDeparture.cache_loot(
		"ruincache_x", "deep")
	var cache_b := BioForgeDeparture.cache_loot(
		"ruincache_x", "deep")
	check(JSON.stringify(cache_a) == JSON.stringify(cache_b)
		and not cache_a.is_empty(),
		"cache loot deterministic by id+band")


func _test_panel_and_blueprints() -> void:
	print("[panel/blueprints]")
	var panel := BioForgeQuestPanel.new()
	add_child(panel)
	var office := BioForgeDeparture.new()
	panel.refresh([], {}, true, {
		"offers": [{"id": "q_dyn_x", "title": "Offer",
			"zoneName": "Zone", "text": "Text.",
			"can_accept": true}],
		"active": [{"id": "q_dyn_y", "title": "Active",
			"zoneName": "Zone", "step_title": "Step",
			"step_text": "Do it.", "progress": "0/1",
			"choices": [{"value": "cull:x",
				"label": "Cull the x"}]}],
		"completed": [{"title": "Done", "zoneName": "Zone"}],
		"departure": office.road_view("asks-test-seed", 1),
		"tracker": {"id": "q_dyn_y", "title": "Active",
			"body": "Step\n0/1"},
		"scar_choice": true,
	})
	check(panel._list.get_child_count() > 10,
		"panel builds saga + departure sections")
	check(panel.tracker_card().visible,
		"pinned saga rides the tracker card")
	var cycle := BioForgeBaseOffice.blueprint_cycle()
	check("portal_ring" not in cycle
		and "the_scar" not in cycle
		and "the_presence" not in cycle,
		"departure pieces are not blueprints")
	check("memorial" in cycle
		and "deep_biotunnel_mouth" in cycle,
		"memorial + deep mouth stay growable")
	panel.free()
