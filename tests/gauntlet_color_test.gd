extends Node3D
## Driven test: gauntlet colour presets (2026-12-20).
## Amber/rust default, four player presets persist in
## device settings, unknown ids refused, viewmodel dress
## resolves scheme roles. Throwaway settings path only.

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
	var path := "user://gauntlet_color_test_settings.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var settings := BioForgeSettings.new(path)
	_check("default amber rust",
		settings.gauntlet_color_scheme() == "amber_rust")
	_check("four presets",
		BioForgeSettings.GAUNTLET_COLOR_SCHEMES.size() == 4)
	for scheme_id: String in ["amber_rust", "teal_bone",
			"violet_copper", "green"]:
		_check("preset " + scheme_id,
			settings.set_gauntlet_color_scheme(scheme_id)
			and settings.gauntlet_color_row()["id"] == scheme_id)
	_check("unknown refused",
		not settings.set_gauntlet_color_scheme("plaid")
		and settings.gauntlet_color_scheme() == "green")
	var reloaded := BioForgeSettings.new(path)
	_check("choice persists",
		reloaded.gauntlet_color_scheme() == "green")
	var vm := BioForgeViewmodel.new()
	add_child(vm)
	_check("viewmodel amber default",
		vm.color_scheme == "amber_rust"
		and vm.scheme_color("vein") == "f59e0b")
	_check("viewmodel teal",
		vm.set_color_scheme("teal_bone")
		and vm.scheme_color("vein") == "14b8a6"
		and vm.scheme_color("scale") == "cbbfa8")
	_check("viewmodel violet",
		vm.set_color_scheme("violet_copper")
		and vm.scheme_color("vein") == "8b5cf6")
	_check("viewmodel green",
		vm.set_color_scheme("green")
		and vm.scheme_color("vein") == "22c55e")
	_check("viewmodel unknown keeps scheme",
		not vm.set_color_scheme("plaid")
		and vm.color_scheme == "green")
	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)
