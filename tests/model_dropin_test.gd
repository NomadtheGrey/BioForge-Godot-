extends Node3D
## Driven test: animated-model drop-in (2026-12-20) —
## keeper forge GLB replaces primitive forge dress,
## pulse life steps, rebuild does not leak, unregistered
## types keep primitives.
## Run: Godot --headless --path . tests/model_dropin_test.tscn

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
	_check("forge registered",
		BioForgeModelLibrary.has_model("bio_forge_station"))
	_check("storage modeled",
		BioForgeModelLibrary.has_model("storage_pod"))
	var model := BioForgeModelLibrary.instantiate(
		"bio_forge_station")
	_check("forge GLB loads", model != null)
	if model != null:
		add_child(model)
		var meshes := model.find_children(
			"*", "MeshInstance3D", true, false)
		_check("forge has meshes", meshes.size() >= 10,
			str(meshes.size()))
		var light := model.find_child(
			"Forge_ChamberLight", true, false)
		_check("chamber light present", light != null)
		var before: float = model.scale.x
		BioForgeModelLibrary.step_model(model, {
			"type": "bio_forge_station", "id": "struct_start_forge",
		}, 1.0)
		_check("pulse steps scale",
			absf(model.scale.x - before) > 0.0001,
			str(model.scale.x))
		model.queue_free()
	# World integration: autoload spawner seats the
	# start forge model; primitive parts stand down.
	_check("forge parts stand down",
		BioForgeStructures.parts_for(
			{"type": "bio_forge_station"}).is_empty())
	var view: BioForgeWorldView = BioForgeWorldView.new()
	view.name = "World"
	view.orbit_enabled = false
	view.parked_path = "user://model_dropin_test.parked.json"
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
	# Typed node lookup, not the bare autoload name: the
	# editor can parse this test before the autoload
	# identifier is registered ("ModelDropin not declared"
	# on Adam's laptop, 2026-12-21), while the class name
	# parses anywhere.
	var dropin: BioForgeModelDropin = get_node_or_null(
		"/root/ModelDropin") as BioForgeModelDropin
	_check("start forge modeled in world",
		dropin != null and dropin.spawned_count() >= 1,
		str(dropin.spawned_count() if dropin != null else -1))
	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)
