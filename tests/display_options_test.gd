extends Node
## Driven test: display shelf (2026-12-21) — window
## mode / resolution / stretch / aspect defaults match
## project.godot, choices persist in device settings,
## unknown ids refused, apply_display drives a real
## Window's content-scale law, the Options panel builds
## the DISPLAY section, and the HUD takes its
## small-window chip shape at 640x360.
## Run: godot --headless --path . \
##   res://tests/display_options_test.tscn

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
	var path := "user://display_options_test_settings.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(path))
	var settings := BioForgeSettings.new(path)
	_check("default windowed 1152x648 canvas expand",
		settings.display_window_mode() == "windowed"
		and settings.display_resolution() == "1152x648"
		and settings.display_stretch_mode() == "canvas_items"
		and settings.display_aspect() == "expand",
		settings.display_summary())
	_check("tables stocked",
		BioForgeSettings.DISPLAY_WINDOW_MODES.size() == 2
		and BioForgeSettings.DISPLAY_RESOLUTIONS.size() == 5
		and BioForgeSettings.DISPLAY_STRETCH_MODES.size() == 3
		and BioForgeSettings.DISPLAY_ASPECTS.size() == 5)
	_check("set fullscreen",
		settings.set_display_choice("window_mode", "fullscreen")
		and settings.display_window_mode() == "fullscreen")
	_check("set resolution",
		settings.set_display_choice("resolution", "1920x1080")
		and settings.display_resolution_size()
			== Vector2i(1920, 1080))
	_check("set stretch viewport",
		settings.set_display_choice("stretch_mode", "viewport"))
	_check("set aspect keep",
		settings.set_display_choice("aspect", "keep"))
	_check("unknown id refused",
		not settings.set_display_choice("aspect", "diagonal")
		and settings.display_aspect() == "keep")
	_check("unknown key refused",
		not settings.set_display_choice("brightness", "keep"))
	var reloaded := BioForgeSettings.new(path)
	_check("choices persist",
		reloaded.display_window_mode() == "fullscreen"
		and reloaded.display_resolution() == "1920x1080"
		and reloaded.display_stretch_mode() == "viewport"
		and reloaded.display_aspect() == "keep",
		reloaded.display_summary())

	# Apply law on a real (child) Window: content-scale
	# mode/aspect/design size, then windowed size.
	var win := Window.new()
	add_child(win)
	settings.apply_display(win)
	_check("apply viewport stretch + keep aspect",
		win.content_scale_mode
			== Window.CONTENT_SCALE_MODE_VIEWPORT
		and win.content_scale_aspect
			== Window.CONTENT_SCALE_ASPECT_KEEP
		and win.content_scale_size == Vector2i(1152, 648))
	settings.set_display_choice("window_mode", "windowed")
	settings.set_display_choice("resolution", "960x540")
	settings.set_display_choice("stretch_mode", "disabled")
	settings.set_display_choice("aspect", "ignore")
	settings.apply_display(win)
	_check("apply windowed 960x540 no-stretch ignore",
		win.mode == Window.MODE_WINDOWED
		and win.size == Vector2i(960, 540)
		and win.content_scale_mode
			== Window.CONTENT_SCALE_MODE_DISABLED
		and win.content_scale_aspect
			== Window.CONTENT_SCALE_ASPECT_IGNORE,
		str(win.size))
	win.queue_free()

	# Options panel builds the DISPLAY shelf with the
	# chosen states named in words.
	var panel := BioForgeOptionsPanel.new()
	add_child(panel)
	panel.open(settings)
	await get_tree().process_frame
	var texts: Array[String] = []
	_collect_text(panel, texts)
	var joined := " | ".join(texts)
	_check("options shows DISPLAY section",
		joined.contains("DISPLAY")
		and joined.contains("Fullscreen")
		and joined.contains("1920 × 1080")
		and joined.contains("Scale HUD")
		and joined.contains("Expand"))
	_check("chosen named in words",
		joined.contains("Windowed — CHOSEN")
		and joined.contains("960 × 540 — CHOSEN"))
	panel.queue_free()

	# Small-window HUD: 640x360 takes the chip shape,
	# 1152x648 does not.
	var main_scene := load("res://main.tscn") as PackedScene
	var main: Node = main_scene.instantiate()
	add_child(main)
	for i in range(6):
		await get_tree().process_frame
	var hud: BioForgeHud = main.get_node("HUD")
	_check("640x360 is small screen",
		BioForgeHud.is_small_screen(Vector2(640, 360)))
	_check("1152x648 is not small screen",
		not BioForgeHud.is_small_screen(Vector2(1152, 648)))
	hud.apply_responsive(Vector2(640, 360))
	await get_tree().process_frame
	var any_chip := false
	for chip: Button in hud._chips.values():
		if chip.visible:
			any_chip = true
	_check("small window shows accordion chips", any_chip)
	hud.apply_responsive(Vector2(1152, 648))
	await get_tree().process_frame
	var chip_at_design := false
	for chip: Button in hud._chips.values():
		if chip.visible:
			chip_at_design = true
	_check("design size hides chips", not chip_at_design)

	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)


func _collect_text(node: Node, out: Array[String]) -> void:
	if node is Label:
		out.append((node as Label).text)
	if node is Button:
		out.append((node as Button).text)
	for child: Node in node.get_children():
		_collect_text(child, out)
