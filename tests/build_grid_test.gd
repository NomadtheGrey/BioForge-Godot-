extends Node3D
## Driven test: 2.5 m building increments + chitin wall
## (Adam 2026-12-21). One module law (BUILD_CELL =
## STORY_HEIGHT = 2.5), placement snaps to it, edge panels
## sit half a module out, starter homestead wall+iris
## flush with no overlap, chitin keeper GLB registered
## and loading, primitive ghost dress stands for modeled
## kinds, panel collision half-width is the module half.
## Run: Godot --headless --path . tests/build_grid_test.tscn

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
	_run()


func _run() -> void:
	# The one named law.
	_check("BUILD_CELL 2.5",
		BioForgeStructures.BUILD_CELL == 2.5)
	_check("STORY_HEIGHT 2.5",
		BioForgeStructures.STORY_HEIGHT == 2.5)
	_check("base_office CELL_SIZE reads BUILD_CELL",
		BioForgeBaseOffice.CELL_SIZE
			== BioForgeStructures.BUILD_CELL)
	# Story snap (Adam 2026-12-27): closest clean
	# increment — 0, 2.5, 5.0 — with the terrace
	# flattening ground to the datum so the starter
	# pad terraces down to 0 instead of burying.
	_check("story datum is clean zero",
		BioForgeStructures.STORY_DATUM_Y == 0.0)
	_check("snap homestead ground to clean zero",
		absf(BioForgeStructures.snapped_story_y(0.81)
			- 0.0) < 0.001)
	_check("snap high ground to next increment",
		absf(BioForgeStructures.snapped_story_y(2.0)
			- 2.5) < 0.001)
	_check("snap low ground below datum",
		absf(BioForgeStructures.snapped_story_y(-2.0)
			- -2.5) < 0.001)
	var floor_rec := {"id": "f", "type": "root_tile_floor",
		"level": 0}
	var wall_rec := {"id": "w", "type": "chitin_glass_wall",
		"level": 0}
	var door_rec := {"id": "d", "type": "iris_slit_door",
		"level": 0}
	_check("floor wall door share one datum",
		BioForgeStructures.seat_y(floor_rec, 0.79)
			== BioForgeStructures.seat_y(wall_rec, 0.89)
		and BioForgeStructures.seat_y(wall_rec, 0.89)
			== BioForgeStructures.seat_y(door_rec, 0.81))
	var upper_rec := {"id": "u", "type": "root_tile_floor",
		"level": 1}
	_check("level 1 exactly one story above level 0",
		absf(BioForgeStructures.seat_y(upper_rec, 0.81)
			- BioForgeStructures.seat_y(floor_rec, 0.81)
			- BioForgeStructures.STORY_HEIGHT) < 0.001)
	var cave_rec := {"id": "c", "type": "cave_mouth",
		"level": 0}
	_check("dealt landmark keeps own ground",
		BioForgeStructures.seat_y(cave_rec, 0.81) == 0.81)
	var pod_rec := {"id": "p", "type": "storage_pod",
		"level": 0, "player_placed": true}
	_check("player-placed furniture snaps with floor",
		absf(BioForgeStructures.seat_y(pod_rec, 0.81)
			- 0.0) < 0.001)
	# Starter homestead on the module: wall + iris flush.
	var home := BioForgeStructures._starter_homestead()
	var by_id := {}
	for s: Dictionary in home:
		by_id[s["id"]] = s
	var wall: Vector2 = by_id["struct_start_wall_1"][
		"local_position"]
	var door: Vector2 = by_id["struct_start_door"][
		"local_position"]
	_check("starter wall on north edge",
		wall == Vector2(0, -1.25), str(wall))
	_check("starter iris one module east, flush",
		door == Vector2(2.5, -1.25), str(door))
	_check("starter floors on module centres",
		Vector2(by_id["struct_start_floor_4"][
			"local_position"]) == Vector2(2.5, 2.5))
	# Primitive fallback/ghost dress spans the panel.
	var ghost_parts := BioForgeStructures.parts_for(
		{"id": "ghost", "type": "chitin_glass_wall"})
	_check("chitin ghost keeps primitive dress",
		not ghost_parts.is_empty())
	# Panel body (posts + pane) spans the module; post
	# rings/root cones are decoration a hair proud.
	var max_x := 0.0
	var max_y := 0.0
	for part: Dictionary in ghost_parts:
		if String(part["shape"]) in ["torus", "cone"]:
			continue
		var pos: Vector3 = part["pos"]
		var ext: Vector3 = part["extents"]
		max_x = maxf(max_x, absf(pos.x) + ext.x * 0.5)
		max_y = maxf(max_y, pos.y + ext.y * 0.5)
	_check("chitin primitive 2.5 wide",
		absf(max_x - 1.25) < 0.02, str(max_x))
	_check("chitin primitive 2.5 tall",
		absf(max_y - 2.5) < 0.02, str(max_y))
	_check("chitin standing dress stands down (GLB)",
		BioForgeStructures.parts_for(
			{"id": "x", "type": "chitin_glass_wall"}).is_empty())
	var floor_parts := BioForgeStructures.parts_for(
		{"id": "ghost", "type": "root_tile_floor"})
	var slab: Vector3 = floor_parts[0]["extents"]
	_check("floor slab 2.5x2.5x0.1",
		slab == Vector3(2.5, 0.1, 2.5), str(slab))
	# Panel collision law: half-width is the module half.
	var panel := [{
		"type": "chitin_glass_wall",
		"local_position": Vector2.ZERO, "rotation": 0.0,
		"level": 0, "door_open": 0.0,
	}]
	_check("point 1.2 m along panel blocked",
		BioForgeStructures.is_position_blocked(
			Vector2(1.2, 0), panel))
	_check("point past panel end (1.8 m) free",
		not BioForgeStructures.is_position_blocked(
			Vector2(1.8, 0), panel))
	# Chitin keeper GLB registered + loads at panel scale.
	_check("chitin registered",
		BioForgeModelLibrary.has_model("chitin_glass_wall"))
	var model := BioForgeModelLibrary.instantiate(
		"chitin_glass_wall")
	_check("chitin GLB loads", model != null)
	if model != null:
		add_child(model)
		var meshes := model.find_children(
			"*", "MeshInstance3D", true, false)
		_check("chitin assembly meshes >= 8",
			meshes.size() >= 8, str(meshes.size()))
		var names := ""
		for m: Node in meshes:
			names += m.name + " "
		_check("frame+pane+vein in assembly",
			"frame" in names and "pane" in names
				and "vein" in names, names)
		_check("chitin scale 1.0 (authored at standard)",
			model.scale == Vector3.ONE, str(model.scale))
		model.queue_free()
	# Placement law in a live world: cell centres and edge
	# panels snap to the 2.5 module.
	var view: BioForgeWorldView = BioForgeWorldView.new()
	view.name = "World"
	view.orbit_enabled = false
	view.parked_path = "user://build_grid_test.parked.json"
	var abs_path := ProjectSettings.globalize_path(
		view.parked_path)
	if FileAccess.file_exists(view.parked_path):
		DirAccess.remove_absolute(abs_path)
	add_child(view)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	view.setup(BioForgeWorldGen.DEFAULT_WORLD_SEED, camera)
	await get_tree().process_frame
	await get_tree().process_frame
	var office := view.base_office
	var floor_spot := office.ground_spot(
		"root_tile_floor", Vector3(3.4, 0, 1.1),
		Vector2(0, -1))
	_check("floor snaps to 2.5 centre",
		Vector2(floor_spot["local_position"])
			== Vector2(2.5, 0.0),
		str(floor_spot["local_position"]))
	var wall_spot := office.ground_spot(
		"chitin_glass_wall", Vector3(0.4, 0, -1.6),
		Vector2(0, -1))
	_check("wall sits half-module out (edge -1.25)",
		Vector2(wall_spot["local_position"])
			== Vector2(0.0, -1.25),
		str(wall_spot["local_position"]))
	_check("wall spot valid or occupied by starter wall",
		bool(wall_spot["valid"]))
	var conflict := office.occupancy_conflict(
		"chitin_glass_wall", wall_spot)
	_check("starter wall occupies its edge",
		not conflict.is_empty()
			and String(conflict["id"])
				== "struct_start_wall_1",
		str(conflict.get("id", "")))
	var east_spot := office.ground_spot(
		"chitin_glass_wall", Vector3(6.1, 0, -1.6),
		Vector2(0, -1))
	_check("next free panel one module past iris",
		Vector2(east_spot["local_position"])
			== Vector2(5.0, -1.25),
		str(east_spot["local_position"]))
	_check("east panel edge free",
		office.occupancy_conflict(
			"chitin_glass_wall", east_spot).is_empty())
	# Diagonal facing (Adam 2026-12-27: "the diagonals
	# were wonky"): axis and yaw snap to the same
	# cardinal, so the wall seats flush on its edge
	# instead of skewing off it. 30 degrees off north
	# still runs east-west at rotation 0.
	var diag_north := Vector2(-0.5, -0.8660254)
	var diag_spot := office.ground_spot(
		"chitin_glass_wall", Vector3(7.6, 0, -1.6),
		diag_north)
	_check("diagonal-north wall on north edge",
		Vector2(diag_spot["local_position"])
			== Vector2(7.5, -1.25),
		str(diag_spot["local_position"]))
	_check("diagonal-north wall yaw flush (0)",
		absf(float(diag_spot["rotation"])) < 0.001,
		str(diag_spot["rotation"]))
	# 30 degrees off east runs north-south on the
	# east edge at rotation -PI/2, corners on the edge.
	var diag_east := Vector2(0.8660254, -0.5)
	var diag_east_spot := office.ground_spot(
		"chitin_glass_wall", Vector3(6.1, 0, 0.4),
		diag_east)
	_check("diagonal-east wall on east edge",
		Vector2(diag_east_spot["local_position"])
			== Vector2(6.25, 0.0),
		str(diag_east_spot["local_position"]))
	_check("diagonal-east wall yaw flush (-PI/2)",
		absf(float(diag_east_spot["rotation"])
			+ PI * 0.5) < 0.001,
		str(diag_east_spot["rotation"]))
	# Near-half aim picks the near edge, same flush yaw.
	var near_spot := office.ground_spot(
		"chitin_glass_wall", Vector3(10.1, 0, -3.4),
		Vector2(0, -1))
	_check("near-half aim wall on near edge",
		Vector2(near_spot["local_position"])
			== Vector2(10.0, -3.75)
		and absf(float(near_spot["rotation"])) < 0.001,
		str(near_spot["local_position"]))
	# Ladder is grid-bound like panels and snaps with
	# them; uprights are not and keep facing the
	# player exactly, diagonal included.
	_check("diagonal ladder yaw snaps cardinal",
		absf(BioForgeBaseOffice.placement_rotation(
			"vine_ladder", diag_north)) < 0.001)
	_check("upright keeps exact diagonal facing",
		absf(BioForgeBaseOffice.placement_rotation(
			"storage_pod", diag_north)
			- atan2(diag_north.x, diag_north.y)) < 0.001)
	# Sibling: grow-ceiling steps one whole module
	# toward the snapped facing, landing on the next
	# cell centre instead of floating off-grid.
	var ceiling_target := {
		"record": view.active_records()[0],
		"structure": {
			"type": "root_tile_floor", "level": 1,
			"local_position": Vector2(2.5, 2.5),
			"rotation": 0.0,
		},
		"verb": "grow_ceiling",
	}
	var ceiling_spot := office._special_spot(
		"root_tile_floor", ceiling_target,
		Vector3.ZERO, Vector2(0.5, -0.8660254))
	_check("diagonal grow-ceiling steps cardinal module",
		Vector2(ceiling_spot["local_position"])
			== Vector2(2.5, 0.0),
		str(ceiling_spot["local_position"]))
	# Ghost Y is landing Y, on the datum.
	_check("floor ghost seats on datum increment",
		absf(Vector3(floor_spot["world_position"]).y
			- BioForgeStructures.STORY_DATUM_Y) < 0.001,
		str(floor_spot["world_position"]))
	_check("wall ghost seats on same datum",
		absf(Vector3(wall_spot["world_position"]).y
			- BioForgeStructures.STORY_DATUM_Y) < 0.001,
		str(wall_spot["world_position"]))
	# Whole starter pad one Y on real default-seed
	# ground (no bury, no step, iris flush with floor).
	var pad_y := -999.0
	var pad_flat := true
	for s_rec: Dictionary in home:
		var lp: Vector2 = s_rec["local_position"]
		var y := BioForgeStructures.seat_y(s_rec,
			view.ground_height_at_world(
				Vector3(lp.x, 0.0, lp.y)))
		if pad_y < -900.0:
			pad_y = y
		elif absf(y - pad_y) > 0.001:
			pad_flat = false
	_check("starter pad all pieces one datum Y",
		pad_flat and absf(pad_y
			- BioForgeStructures.STORY_DATUM_Y) < 0.001,
		str(pad_y))
	# Terrain flattening: floor pads pull their centre
	# vertex to datum, neighbours stay natural, and
	# the cached natural grid is never mutated.
	var seed_value := BioForgeWorldGen.DEFAULT_WORLD_SEED
	var natural := BioForgeTerrain.height_grid(
		seed_value, Vector2i.ZERO)
	var centre_idx := 20 * BioForgeTerrain.VERTS + 20
	var flat := BioForgeTerrain.flattened_grid(
		seed_value, Vector2i.ZERO,
		[{"local": Vector2.ZERO,
			"y": BioForgeStructures.STORY_DATUM_Y}])
	_check("pad vertex flattened to datum",
		absf(flat[centre_idx]
			- BioForgeStructures.STORY_DATUM_Y) < 0.001,
		str(flat[centre_idx]))
	_check("apron vertex stays natural",
		flat[centre_idx + 1] == natural[centre_idx + 1])
	_check("natural grid cache unmutated",
		BioForgeTerrain.height_grid(
			seed_value, Vector2i.ZERO)[centre_idx]
			== natural[centre_idx]
		and absf(natural[centre_idx]
			- BioForgeStructures.STORY_DATUM_Y) > 0.01,
		str(natural[centre_idx]))
	var pads: Array = view._floor_pads(
		view.active_records()[0]["data"])
	_check("starter floors terrace four pads",
		pads.size() == 4, str(pads.size()))
	var pads_flat := true
	for pad: Dictionary in pads:
		if absf(float(pad["y"])
				- BioForgeStructures.STORY_DATUM_Y) > 0.001:
			pads_flat = false
	_check("all starter pads at datum", pads_flat)
	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)
