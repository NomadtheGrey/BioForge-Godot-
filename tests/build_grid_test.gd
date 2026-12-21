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
	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)
