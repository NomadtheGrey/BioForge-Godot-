extends Node3D
## Driven test: worn keeper models (2026-12-21, Adam:
## every accepted model shows in-game) — gauntlet GLB
## seated in the viewmodel with scheme + vein pulse,
## goggles GLB loads and seats on a co-op avatar,
## structure registry still carries forge/pod/iris.
## Run: Godot --headless --path . tests/worn_model_test.tscn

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
	# Inventory: all five accepted keepers registered.
	for structure_type: String in [
			"bio_forge_station", "storage_pod",
			"iris_slit_door"]:
		_check("structure model " + structure_type,
			BioForgeModelLibrary.has_model(structure_type))
	var gauntlet := BioForgeModelLibrary.instantiate_worn(
		"weird_gauntlet")
	_check("gauntlet GLB loads", gauntlet != null)
	if gauntlet != null:
		add_child(gauntlet)
		var meshes := gauntlet.find_children(
			"*", "MeshInstance3D", true, false)
		_check("gauntlet whole assembly", meshes.size() >= 50,
			str(meshes.size()))
		_check("gauntlet shell present",
			gauntlet.find_child("GauntletShell", true, false)
				!= null)
		gauntlet.queue_free()
	var goggles := BioForgeModelLibrary.instantiate_worn(
		"weird_goggles")
	_check("goggles GLB loads", goggles != null)
	if goggles != null:
		add_child(goggles)
		_check("goggles cups present",
			goggles.find_child("Goggles_Cup_L", true, false)
				!= null
			and goggles.find_child(
				"Goggles_Cup_R", true, false) != null)
		goggles.queue_free()
	_check("unknown worn piece is null",
		BioForgeModelLibrary.instantiate_worn("nope") == null)
	# Viewmodel: keeper arm, scheme swap, vein pulse.
	var viewmodel := BioForgeViewmodel.new()
	add_child(viewmodel)
	await get_tree().process_frame
	_check("viewmodel gauntlet model seated",
		viewmodel.gauntlet_model_present())
	_check("viewmodel vein material live",
		viewmodel.vein_emission() > 0.0,
		str(viewmodel.vein_emission()))
	_check("scheme swap keeps model",
		viewmodel.set_color_scheme("teal_bone")
		and viewmodel.gauntlet_model_present())
	viewmodel.step(0.016, false, false)
	_check("pulse steps on model veins",
		viewmodel.vein_emission() > 0.0,
		str(viewmodel.vein_emission()))
	# Avatar: goggles seated by presence.
	var presence := BioForgePresence.new()
	add_child(presence)
	presence._ensure_avatar("peer-test", "Tester")
	var avatar: Node3D = presence._avatars.get("peer-test")
	_check("avatar built", avatar != null)
	if avatar != null:
		_check("avatar wears goggles",
			avatar.find_child(
				"Model_weird_goggles", true, false) != null)
	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)
