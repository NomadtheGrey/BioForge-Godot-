extends Node3D
## Driven test: parity fidelity landing (2026-12-20) —
## terrain determinism/ground, viewmodel state, flora
## persistence roundtrip + hazards, BioTunnel pairing.
## Run: Godot --headless --path . tests/parity_fidelity_test.tscn
## Prints PASS/FAIL lines; quits nonzero on any failure.
## Uses a throwaway parked path; never touches real saves.

var _failures := 0
var _checks := 0


func _check(name: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("PASS ", name)
	else:
		_failures += 1
		print("FAIL ", name, " ", detail)


func _ready() -> void:
	_test_terrain()
	_test_hazards()
	_test_tunnel_pairing()
	_test_viewmodel()
	_test_world_integration()
	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)


func _test_terrain() -> void:
	var seed_text := BioForgeWorldGen.DEFAULT_WORLD_SEED
	# Determinism: same point, same height, every ask.
	var h1 := BioForgeTerrain.height_at(seed_text, 13.7, -22.3)
	var h2 := BioForgeTerrain.height_at(seed_text, 13.7, -22.3)
	_check("terrain deterministic", h1 == h2, str(h1))
	# Different country, different height (field is alive).
	var h3 := BioForgeTerrain.height_at(seed_text, 213.7, 180.0)
	_check("terrain varies", absf(h1 - h3) > 0.01,
		str(h1) + " vs " + str(h3))
	# Border continuity: heights agree across a zone seam
	# (border blending law) — no cliff at x=50.
	var west := BioForgeTerrain.height_at(seed_text, 49.9, 10.0)
	var east := BioForgeTerrain.height_at(seed_text, 50.1, 10.0)
	_check("terrain seam continuous",
		absf(west - east) < 0.35,
		str(west) + " vs " + str(east))
	# Grid agrees with exact query at grid points, and
	# bilinear stays within the honesty bound between.
	var grid := BioForgeTerrain.height_grid(
		seed_text, Vector2i.ZERO)
	_check("terrain grid size",
		grid.size() == BioForgeTerrain.VERTS * BioForgeTerrain.VERTS)
	var at_vertex := BioForgeTerrain.grid_height_at(
		grid, Vector2(0.0, 0.0))
	var exact := BioForgeTerrain.height_at(seed_text, 0.0, 0.0)
	_check("terrain grid vertex exact",
		absf(at_vertex - exact) < 0.001,
		str(at_vertex) + " vs " + str(exact))
	var between := BioForgeTerrain.grid_height_at(
		grid, Vector2(11.3, -7.8))
	var exact_between := BioForgeTerrain.height_at(
		seed_text, 11.3, -7.8)
	_check("terrain grid bilinear close",
		absf(between - exact_between) < 0.35,
		str(between) + " vs " + str(exact_between))
	# Mesh + shape build with real displacement.
	var mesh := BioForgeTerrain.ground_mesh(
		seed_text, Vector2i.ZERO, Color(0.2, 0.4, 0.2), 0.25)
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ymin := INF
	var ymax := -INF
	for v: Vector3 in verts:
		ymin = minf(ymin, v.y)
		ymax = maxf(ymax, v.y)
	_check("terrain mesh displaced", ymax - ymin > 0.2,
		str(ymin) + ".." + str(ymax))
	var shape := BioForgeTerrain.ground_shape(
		seed_text, Vector2i.ZERO)
	_check("terrain shape grid",
		shape.map_width == BioForgeTerrain.VERTS
		and shape.map_data.size() == grid.size())
	# Home country mostly buildable (web slope budget).
	var buildable := 0
	var samples := 0
	for ix in range(-4, 5):
		for iz in range(-4, 5):
			samples += 1
			if BioForgeTerrain.is_buildable(
					seed_text, float(ix) * 10.0,
					float(iz) * 10.0):
				buildable += 1
	_check("terrain home buildable majority",
		buildable * 2 > samples,
		str(buildable) + "/" + str(samples))
	# Pond carve: a pond center sits below its rim field.
	var ponds: Array = []
	for zx in range(-4, 5):
		for zz in range(-4, 5):
			ponds = BioForgeWaterField.ponds_at(
				seed_text, Vector2i(zx, zz))
			if not ponds.is_empty():
				break
		if not ponds.is_empty():
			break
	if not ponds.is_empty():
		var pond: Dictionary = ponds[0]
		var floor_y := BioForgeTerrain.height_at(
			seed_text, float(pond["cx"]), float(pond["cz"]))
		_check("terrain pond carved below water",
			floor_y < float(pond["water_y"]),
			str(floor_y) + " vs " + str(pond["water_y"]))


func _test_hazards() -> void:
	var vine := BioForgeFloraHazards.spec_for("mouth_vine")
	var trap := BioForgeFloraHazards.spec_for("snap_trap")
	_check("hazard specs present",
		not vine.is_empty() and not trap.is_empty())
	_check("gulp lily unarmed by design",
		BioForgeFloraHazards.spec_for("gulp_lily").is_empty())
	# Wind-up: warn once, bite after windup, cooldown holds.
	var state := BioForgeFloraHazards.rest_state()
	var r := BioForgeFloraHazards.step(state, trap,
		{"dt": 0.1, "dist": 1.0, "pacified": false,
			"armed": true})
	_check("hazard warn first", r["events"] == ["warn"],
		str(r["events"]))
	state = r["state"]
	r = BioForgeFloraHazards.step(state, trap,
		{"dt": 0.5, "dist": 1.0, "pacified": false,
			"armed": true})
	_check("hazard bite lands", "bite" in r["events"],
		str(r["events"]))
	state = r["state"]
	r = BioForgeFloraHazards.step(state, trap,
		{"dt": 0.1, "dist": 1.0, "pacified": false,
			"armed": true})
	_check("hazard cooldown holds",
		not "bite" in r["events"], str(r["events"]))
	# Stepping out cancels the wind-up cleanly.
	r = BioForgeFloraHazards.step(state, trap,
		{"dt": 0.1, "dist": 99.0, "pacified": false,
			"armed": true})
	_check("hazard leaving cancels",
		float(r["state"]["windup"]) == 0.0
		and r["events"].is_empty())
	# Peaceful: warn theater, never snare/bite.
	state = BioForgeFloraHazards.rest_state()
	var saw_warn := false
	var saw_harm := false
	for i in range(30):
		r = BioForgeFloraHazards.step(state, vine,
			{"dt": 0.1, "dist": 1.0, "pacified": false,
				"armed": false})
		state = r["state"]
		saw_warn = saw_warn or "warn" in r["events"]
		saw_harm = saw_harm or "bite" in r["events"] \
			or "snare" in r["events"]
	_check("hazard peaceful theater only",
		saw_warn and not saw_harm)
	# Armed vine: snare heartbeat + bite.
	state = BioForgeFloraHazards.rest_state()
	var saw_snare := false
	var saw_bite := false
	for i in range(30):
		r = BioForgeFloraHazards.step(state, vine,
			{"dt": 0.1, "dist": 1.0, "pacified": false,
				"armed": true})
		state = r["state"]
		saw_snare = saw_snare or "snare" in r["events"]
		saw_bite = saw_bite or "bite" in r["events"]
	_check("hazard vine snares and bites",
		saw_snare and saw_bite)
	# Pacified rests at any range.
	r = BioForgeFloraHazards.step(
		{"windup": 0.8, "cooldown": 0.0}, vine,
		{"dt": 0.1, "dist": 0.5, "pacified": true,
			"armed": true})
	_check("hazard pacified rests", r["events"].is_empty()
		and float(r["state"]["windup"]) == 0.0)


func _test_tunnel_pairing() -> void:
	var mouth_a := {
		"id": "mouth_a", "type": "biotunnel_mouth",
		"local_position": Vector2(5, 5), "rotation": 0.0,
		"player_placed": true,
	}
	var mouth_b := {
		"id": "mouth_b", "type": "biotunnel_mouth",
		"local_position": [ -10.0, 20.0], "rotation": 1.0,
		"player_placed": true,
	}
	var loaded := [{"coords": Vector2i.ZERO,
		"structures": [mouth_a]}]
	var parked := [{"coords": Vector2i(4, -2),
		"structures": [mouth_b]}]
	var mouths := BioForgeTunnel.find_mouths(loaded, parked)
	_check("tunnel finds both mouths", mouths.size() == 2)
	_check("tunnel whole", BioForgeTunnel.is_whole(mouths))
	var pair := BioForgeTunnel.pair_for(mouths, "mouth_a")
	_check("tunnel pairs across zones",
		String(pair.get("id", "")) == "mouth_b"
		and pair["coords"] == Vector2i(4, -2))
	_check("tunnel parked local hydrated",
		pair["local_position"] == Vector2(-10, 20))
	var lone := BioForgeTunnel.find_mouths(loaded, [])
	_check("tunnel lone dormant",
		BioForgeTunnel.pair_for(lone, "mouth_a").is_empty()
		and not BioForgeTunnel.is_whole(lone))


func _test_viewmodel() -> void:
	var vm := BioForgeViewmodel.new()
	add_child(vm)
	_check("viewmodel default tool",
		vm.current_tool == "harvest_glove")
	vm.set_tool("bio_scanner")
	_check("viewmodel tool switch",
		vm.current_tool == "bio_scanner")
	vm.set_striker_weapon("storm_lance")
	vm.set_tool("striker")
	_check("viewmodel striker drawn",
		vm.current_tool == "striker")
	# Use thrust runs and settles.
	vm.trigger_use()
	_check("viewmodel use active", vm.use_active())
	var before := vm.root_offset()
	for i in range(30):
		vm.step(1.0 / 60.0, true, false)
	_check("viewmodel use settles", not vm.use_active())
	_check("viewmodel bob moves root",
		vm.root_offset() != before)
	# Left hand raise lerps to braced and back.
	vm.set_left_hand("fenback_shield", 3, true)
	for i in range(60):
		vm.step(1.0 / 60.0, false, true)
	_check("viewmodel shield raises",
		vm.raise_amount() > 0.95, str(vm.raise_amount()))
	for i in range(60):
		vm.step(1.0 / 60.0, false, false)
	_check("viewmodel shield lowers",
		vm.raise_amount() < 0.05, str(vm.raise_amount()))
	vm.set_left_hand("hand_lantern_fern", 0, false)
	_check("viewmodel lantern held",
		vm.left_hand_item == "hand_lantern_fern")
	# Menus hide the hands.
	vm.set_menu_hidden(true)
	_check("viewmodel menu hides", not vm.visible)
	vm.set_menu_hidden(false)
	_check("viewmodel menu shows", vm.visible)
	vm.queue_free()


func _test_world_integration() -> void:
	var seed_text := BioForgeWorldGen.DEFAULT_WORLD_SEED
	var world: BioForgeWorldView = BioForgeWorldView.new()
	world.orbit_enabled = false
	world.parked_path = "user://parity_fidelity_test.parked.json"
	# Idempotent runs: yesterday's parked country is not
	# today's fixture.
	for path: String in [world.parked_path,
			"user://parity_fidelity_test2.parked.json"]:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(abs_path)
	add_child(world)
	var camera := Camera3D.new()
	add_child(camera)
	world.setup(seed_text, camera)
	_check("world zones loaded", world.zone_count() == 9,
		str(world.zone_count()))
	# Ground query seats above/below honestly.
	var seat: Vector3 = world.seated_world_position(Vector2(3.0, 9.0))
	_check("world seat on ground",
		absf(seat.y - BioForgeTerrain.height_at(
			seed_text, 3.0, 9.0) - 0.05) < 0.001)
	# Flora seated: plant origins ride the landform
	# (pond flora may ride water instead — allow either
	# ground or just under a liquid surface).
	var record: Dictionary = world.zone_data(Vector2i.ZERO)
	_check("world home data", not record.is_empty())
	var plants: Array = world.active_records()[0].get(
		"plants", [])
	# Find the home record specifically.
	var home: Dictionary = {}
	for rec: Dictionary in world.active_records():
		if rec["data"]["coords"] == Vector2i.ZERO:
			home = rec
	plants = home.get("plants", [])
	_check("world home flora present", plants.size() > 10,
		str(plants.size()))
	var seated := 0
	for plant: Dictionary in plants:
		var origin: Vector3 = plant["origin"]
		var ground := BioForgeTerrain.height_at(
			seed_text, origin.x, origin.z)
		if absf(origin.y - ground) < 0.01:
			seated += 1
	_check("world flora seated on terrain",
		seated >= plants.size() - 4,
		str(seated) + "/" + str(plants.size()))

	# --- Flora persistence roundtrip ---
	var target: Dictionary = {}
	for plant: Dictionary in plants:
		if float(plant["harvest_timer"]) <= 0.0:
			target = {"plant": plant, "record": home,
				"position": plant["origin"]}
			break
	_check("harvest target found", not target.is_empty())
	var plant_id := String(
		target["plant"]["entity"]["id"])
	var result: Dictionary = world.harvest_plant(target, 0.5)
	# Window crops may refuse by hour; accept either a
	# harvest or a refusal, then force the clock to prove
	# persistence of the state itself.
	if not bool(result.get("ok", false)):
		target["plant"]["harvest_timer"] = 120.0
		target["plant"]["growth_stage"] = 2
		world.park_record_now(home)
	var parked: Dictionary = world.parked_snapshot(Vector2i.ZERO)
	var flora_state: Dictionary = parked.get("flora_state", {})
	_check("flora state parked",
		flora_state.has(plant_id), str(flora_state.keys()))
	var timer_before := float(
		flora_state[plant_id]["harvest_timer"])
	_check("flora timer parked positive", timer_before > 0.0)
	# Serialize/deserialize whole store (save shape).
	var store := BioForgeParkedSnapshots.new()
	store.from_dict(world.export_parked(), seed_text,
		world.now_ms(),
		"user://parity_fidelity_test2.parked.json")
	var snap := store.snapshot(Vector2i.ZERO,
		BioForgeWorldGen.zone_info(seed_text, Vector2i.ZERO))
	_check("flora state survives store roundtrip",
		snap.get("flora_state", {}).has(plant_id))
	# Absence regrowth: stamp the clock an hour back,
	# re-apply, timer must shrink (or finish).
	var aged: Dictionary = flora_state[plant_id].duplicate()
	aged["saved_at_ms"] = world.now_ms() - 3600 * 1000
	var data := BioForgeWorldGen.generate_zone(
		seed_text, Vector2i.ZERO)
	var removed: Array = []
	world._apply_parked_flora(data,
		{"flora_state": {plant_id: aged},
			"planted_flora": []}, removed)
	var aged_timer := -1.0
	for entity: Dictionary in data["flora"]:
		if String(entity["id"]) == plant_id:
			aged_timer = float(entity.get("harvest_timer", -1.0))
	_check("flora absence regrows",
		aged_timer >= 0.0 and aged_timer < timer_before,
		str(timer_before) + " -> " + str(aged_timer))
	# Removed flora stays removed.
	var data2 := BioForgeWorldGen.generate_zone(
		seed_text, Vector2i.ZERO)
	var removed2: Array = []
	world._apply_parked_flora(data2,
		{"flora_state": {plant_id: {"removed": true}},
			"planted_flora": []}, removed2)
	var still_there := false
	for entity: Dictionary in data2["flora"]:
		if String(entity["id"]) == plant_id:
			still_there = true
	_check("flora removal persists",
		not still_there and plant_id in removed2)

	# --- BioTunnel travel through live world ---
	# Place two mouths by hand into records (placement
	# law itself is base_office's, already landed).
	var far: Dictionary = {}
	for rec: Dictionary in world.active_records():
		if rec["data"]["coords"] == Vector2i(1, 0):
			far = rec
	var mouth_home := {
		"id": "test_mouth_home", "type": "biotunnel_mouth",
		"local_position": Vector2(8, 8), "rotation": 0.0,
		"level": 0, "player_placed": true,
		"tunnel": {"paired": false},
	}
	var mouth_far := {
		"id": "test_mouth_far", "type": "biotunnel_mouth",
		"local_position": Vector2(-12, 4), "rotation": 0.0,
		"level": 0, "player_placed": true,
		"tunnel": {"paired": false},
	}
	home["data"]["structures"].append(mouth_home)
	far["data"]["structures"].append(mouth_far)
	world.rebuild_structures(home)
	world.rebuild_structures(far)
	world.park_record_now(home)
	world.park_record_now(far)
	_check("tunnel mouths counted",
		world.count_structures_everywhere("biotunnel_mouth") == 2)
	var travel: Dictionary = world.travel_through_tunnel(
		mouth_home, Vector2i.ZERO)
	_check("tunnel travel ok", bool(travel.get("ok", false)),
		str(travel.get("title", "")))
	if bool(travel.get("ok", false)):
		var spawn: Vector3 = travel["spawn"]
		_check("tunnel lands in far zone",
			travel["coords"] == Vector2i(1, 0)
			and absf(spawn.x - 100.0) < 50.0,
			str(spawn))
		_check("tunnel landing seated",
			absf(spawn.y - BioForgeTerrain.height_at(
				seed_text, spawn.x, spawn.z) - 0.05) < 0.01,
			str(spawn.y))
		var back: Dictionary = world.travel_through_tunnel(
			mouth_far, Vector2i(1, 0))
		_check("tunnel travel returns",
			bool(back.get("ok", false))
			and back["coords"] == Vector2i.ZERO)
	# Dissolve one end: survivor dormant.
	far["data"]["structures"].erase(mouth_far)
	world.rebuild_structures(far)
	world.park_record_now(far)
	var dormant: Dictionary = world.travel_through_tunnel(
		mouth_home, Vector2i.ZERO)
	_check("tunnel dormant after dissolve",
		not bool(dormant.get("ok", false)))

	# --- Hazard integration: armed vine bites/snares ---
	world.set_difficulty("normal", Vector2i(2, 0))
	_check("world armed beyond refuge", world.combat_armed)
	# A mouth-vine record by hand: the deal may or may
	# not put one in the 3x3, the step must prove either
	# way (snare + pacify are vine-only law).
	var vine_plant := {
		"species": "mouth_vine",
		"entity": {"id": "test_vine"},
		"origin": Vector3(2, 0, 2),
		"yaw": Basis.IDENTITY, "phase": 0.0, "height": 1.0,
		"mature": false, "part_slots": [],
		"growth_stage": 3, "harvest_timer": 0.0,
		"base_scale": 1.0, "scale_factor": 0.87,
		"fertilized_yield": false, "fertilized_growth": false,
		"fertilizer_timer": 0.0, "is_player_planted": false,
		"hazard_state": BioForgeFloraHazards.rest_state(),
		"pacified_until": -1.0,
	}
	home["plants"].append(vine_plant)
	var center: Vector3 = (home["node"] as Node3D).position
	var origin: Vector3 = vine_plant["origin"]
	world.player_position = center + origin
	world.has_player = true
	world.pending_flora_warnings.clear()
	world.pending_player_hits.clear()
	for i in range(40):
		world.step_simulation(0.1)
	_check("hazard warn queued",
		world.pending_flora_warnings.size() >= 1)
	_check("hazard bite queued bypassing shield",
		world.pending_player_hits.size() >= 1
		and bool(world.pending_player_hits[0].get(
			"bypass_shield", false)))
	_check("hazard snare active",
		world.flora_snare_active())
	# Pacify: no further bites.
	world.pacify_plant(vine_plant)
	world.pending_player_hits.clear()
	for i in range(40):
		world.step_simulation(0.1)
	var vine_bit := false
	for hit: Dictionary in world.pending_player_hits:
		if String(hit.get("attacker_id", "")) == "test_vine":
			vine_bit = true
	_check("hazard pacified no bite", not vine_bit)
	world.queue_free()
