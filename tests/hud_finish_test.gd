extends Node
## Driven proof for the HUD finish landing: consumable
## badges from live counts, descriptor hover/focus/tap
## + selection flash, draggable layout persistence /
## reset / sanitize / heal law, zone label bounds at
## 1280 and small widths, chip accordion, touch sizes.
## Run: godot --headless --path . \
##   res://tests/hud_finish_test.tscn

var _failures: Array[String] = []
var _checks := 0


func _check(name: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("ok - ", name)
	else:
		_failures.append(name + " " + detail)
		print("FAIL - ", name, " ", detail)


func _ready() -> void:
	var main_scene := load("res://main.tscn") as PackedScene
	var main: Node = main_scene.instantiate()
	add_child(main)
	for i in range(6):
		await get_tree().process_frame
	var hud: BioForgeHud = main.get_node("HUD")
	# Isolate the layout store from the player's device.
	var store_path := "user://hud_finish_test_layout.json"
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(store_path))
	hud.set_layout_store(store_path)
	hud.apply_responsive(Vector2(1280, 720))

	# --- Badges from live counts ---
	main._inventory.add("seed_waygrass", 3)
	main._inventory.add("sweet_nectar", 1)
	main._inventory.add("storage_pod", 2)
	main._inventory.add("gauntlet_planter_module", 1)
	main._world.base_office.selected_blueprint = "storage_pod"
	main._refresh_tools()
	_check("trowel badge is seed count",
		hud.tool_badge_text(2) == "×3", hud.tool_badge_text(2))
	_check("lure badge is nectar count",
		hud.tool_badge_text(4) == "×1", hud.tool_badge_text(4))
	_check("builder badge is blueprint count",
		hud.tool_badge_text(5) == "×2", hud.tool_badge_text(5))
	_check("glove badge while hand-placeable selected",
		hud.tool_badge_text(0) == "×2", hud.tool_badge_text(0))
	_check("scanner carries no badge",
		hud.tool_badge_text(1) == "", hud.tool_badge_text(1))
	main._inventory.deduct("sweet_nectar", 1)
	main._refresh_tools()
	_check("spent badge reads zero",
		hud.tool_badge_text(4) == "×0", hud.tool_badge_text(4))
	_check("zero badge is red, one is amber",
		BioForgeHud.badge_color(0).r > 0.9
		and BioForgeHud.badge_color(1).g > 0.7
		and BioForgeHud.badge_color(5).r > 0.8)

	# --- Descriptor hover / focus / flash ---
	hud._tool_buttons[2].mouse_entered.emit()
	var text := hud.descriptor_text()
	_check("hover raises descriptor with counts",
		text.contains("Planter Trowel")
		and text.contains("Selected Planting")
		and text.contains("×3")
		and text.contains("Gauntlet module"), text)
	hud._tool_buttons[2].mouse_exited.emit()
	_check("hover exit rests descriptor",
		hud.descriptor_text() == "", hud.descriptor_text())
	hud._tool_buttons[4].focus_entered.emit()
	text = hud.descriptor_text()
	_check("focus raises descriptor with bait counts",
		text.contains("Taming Lure")
		and text.contains("Sweet Nectar ×0"), text)
	hud._tool_buttons[4].focus_exited.emit()
	hud.tool_selected.emit(2)
	await get_tree().process_frame
	text = hud.descriptor_text()
	_check("selection flashes EQUIPPED descriptor",
		text.contains("Planter Trowel")
		and text.contains("EQUIPPED"), text)
	# Left Hand badge + descriptor through the same panel.
	main._inventory.add("hand_lantern_fern", 1)
	main._refresh_pouch()
	_check("left hand badge counts held piece",
		hud.left_hand_badge_text() == "×1",
		hud.left_hand_badge_text())
	hud._left_hand_button.mouse_entered.emit()
	text = hud.descriptor_text()
	_check("hand hover descriptor",
		text.contains("LEFT HAND")
		and text.contains("cycle the hand"), text)
	hud._left_hand_button.mouse_exited.emit()

	# --- Layout drag / persist / shapes / reset ---
	hud._begin_drag("vitals", Vector2(100, 100))
	hud._drag_to(Vector2(102, 101))
	_check("sub-threshold press is not a drag",
		hud.hud_layout_offset("vitals") == Vector2.ZERO,
		str(hud.hud_layout_offset("vitals")))
	hud._drag_to(Vector2(160, 130))
	hud._end_drag()
	_check("drag records offset",
		hud.hud_layout_offset("vitals") == Vector2(60, 30),
		str(hud.hud_layout_offset("vitals")))
	var reloaded := BioForgeHudLayout.new(store_path)
	_check("offset persists device-locally",
		reloaded.offset_of("vitals", "landscape")
			== Vector2(60, 30))
	_check("portrait bucket untouched by landscape drag",
		reloaded.offset_of("vitals", "portrait") == Vector2.ZERO)
	hud.apply_responsive(Vector2(480, 800))
	_check("tall screen reads its own arrangement",
		hud.hud_layout_offset("vitals") == Vector2.ZERO,
		str(hud.hud_layout_offset("vitals")))
	hud.apply_responsive(Vector2(1280, 720))
	_check("wide arrangement returns on rotate back",
		hud.hud_layout_offset("vitals") == Vector2(60, 30))
	_check("equality bail refuses standing value",
		not reloaded.set_offset("vitals",
			Vector2(60, 30), "landscape"))
	_check("non-finite offset refused",
		not reloaded.set_offset("vitals",
			Vector2(INF, 0), "landscape"))
	var sanitized := BioForgeHudLayout.sanitize({
		"offsets": {
			"vitals": {"x": 10, "y": 20},
			"zone": {"landscape": {"x": "bad", "y": 1},
				"portrait": {"x": 5, "y": 6}},
			"hotbar": {"landscape": {"x": 99999, "y": 0}},
		}})
	_check("legacy flat offset migrates to landscape",
		sanitized["vitals"]["landscape"] == Vector2(10, 20))
	_check("bad bucket drops alone",
		not sanitized["zone"].has("landscape")
		and sanitized["zone"]["portrait"] == Vector2(5, 6))
	_check("poison offset dropped home",
		not sanitized.has("hotbar"))
	hud.reset_layout()
	_check("reset sends panels home",
		hud.hud_layout_offset("vitals") == Vector2.ZERO
		and BioForgeHudLayout.new(store_path).is_empty())
	# Heal law: zero-size never heals, stranded nudges.
	_check("zero-size rect never heals",
		BioForgeHudLayout.heal_nudge(
			Rect2(0, 0, 0, 0), Vector2(1280, 720))
			== Vector2.ZERO)
	_check("reachable rect needs no heal",
		BioForgeHudLayout.heal_nudge(
			Rect2(24, 24, 200, 100), Vector2(1280, 720))
			== Vector2.ZERO)
	_check("short label fully shown needs no heal",
		BioForgeHudLayout.heal_nudge(
			Rect2(24, 64, 876, 30), Vector2(1280, 720))
			== Vector2.ZERO)
	_check("short label stranded still heals",
		BioForgeHudLayout.heal_nudge(
			Rect2(24, 800, 876, 30), Vector2(1280, 720)).y < 0.0)
	var nudge := BioForgeHudLayout.heal_nudge(
		Rect2(-400, 24, 200, 100), Vector2(1280, 720))
	_check("stranded rect heals back on screen",
		nudge.x > 0.0, str(nudge))

	# --- Zone label bounds ---
	hud.set_zone_label("Frost Country · Trail Lens read — "
		+ "the Frost family; the variant stays the land's "
		+ "secret · Zone -3, 7 · Day 12 · 06:40 · "
		+ "the dial stands at a very long reading indeed")
	hud.apply_responsive(Vector2(1280, 720))
	var zone := hud.get_node("ZoneLabel") as Label
	_check("zone label clear of session column at 1280",
		zone.offset_right
			<= BioForgeHud.zone_label_max_right(
				Vector2(1280, 720))
		and zone.offset_right < 1280.0 - 184.0,
		str(zone.offset_right))
	_check("zone label clips with ellipsis",
		zone.clip_text
		and zone.text_overrun_behavior
			== TextServer.OVERRUN_TRIM_ELLIPSIS)

	# --- Small-screen chips + touch sizes ---
	hud.apply_responsive(Vector2(480, 800))
	_check("small screen rests cards as chips",
		(hud._chips["vitals"] as Button).visible
		and (hud._chips["zone"] as Button).visible
		and (hud._chips["session"] as Button).visible
		and not (hud.get_node("Vitals") as Control).visible
		and not zone.visible)
	_check("zone chip text carries coords",
		(hud._chips["zone"] as Button).text.contains("Zone -3, 7"),
		(hud._chips["zone"] as Button).text)
	hud.toggle_chip("zone")
	_check("chip tap expands its card",
		zone.visible and hud.expanded_chip_id() == "zone")
	hud.toggle_chip("vitals")
	_check("accordion folds the other card",
		(hud.get_node("Vitals") as Control).visible
		and not zone.visible
		and (hud._chips["zone"] as Button).visible)
	hud.toggle_chip("vitals")
	_check("toggling open chip folds it",
		hud.expanded_chip_id() == ""
		and (hud._chips["vitals"] as Button).visible)
	_check("zone bounds hold small",
		zone.offset_right <= 480.0 - 24.0,
		str(zone.offset_right))
	hud.apply_responsive(Vector2(360, 640))
	var bar := hud._tool_bar
	_check("tool bar fits 360 wide",
		bar.offset_right - bar.offset_left <= 360.0,
		str(bar.offset_right - bar.offset_left))
	var thumbs_ok := true
	for button: Button in hud._tool_buttons:
		if button.custom_minimum_size.y < 44.0 \
				or button.custom_minimum_size.x < 44.0:
			thumbs_ok = false
	_check("tool tiles stay thumb-sized small", thumbs_ok)
	_check("chips stay thumb-sized",
		(hud._chips["session"] as Button)
			.custom_minimum_size.y >= 44.0)
	# Tap speaks (touch has no hover).
	hud._tool_buttons[0].pressed.emit()
	await get_tree().process_frame
	_check("tap flashes descriptor",
		hud.descriptor_text().contains("Harvest Glove"),
		hud.descriptor_text())
	# --- Adam 2026-12-23: HUD out of the way ---
	hud.apply_responsive(Vector2(1280, 720))
	hud.set_prompt("E \u2014 Bio-Forge Workbench")
	hud.set_status("Harvest Successful \u2014 Collected Glow Spores")
	_check("desktop hides touch MOVE/JUMP/USE",
		not hud._move_button.visible
		and not hud._jump_button.visible
		and not hud._use_button.visible
		and hud._prompt.visible)
	_check("prompt hugs its words",
		hud._prompt.offset_right - hud._prompt.offset_left
			< 460.0,
		str(hud._prompt.offset_right
			- hud._prompt.offset_left))
	hud._tool_readout.text = "Harvest Glove"
	hud._size_prompt_and_readout()
	_check("tool readout hugs its words",
		hud._tool_readout.offset_right
			- hud._tool_readout.offset_left < 300.0,
		str(hud._tool_readout.offset_right
			- hud._tool_readout.offset_left))
	_check("notification stands, then retires",
		(hud.get_node("Status") as Label).visible)
	hud._process(6.0)
	_check("notification quietly goes away",
		not (hud.get_node("Status") as Label).visible)
	_check("minimap is a veil, not a wall",
		BioForgeMinimapPanel.MAP_ALPHA < 0.5
		and BioForgeMinimapPanel.VEIL_ALPHA < 0.5)
	hud.apply_responsive(Vector2(480, 800))
	_check("phone keeps MOVE/JUMP/USE seats",
		hud._move_button.visible
		and hud._jump_button.visible
		and hud._use_button.visible)
	hud.set_prompt("")
	_check("USE rests with no prompt",
		not hud._use_button.visible
		and not hud._prompt.visible)
	hud.apply_responsive(Vector2(1280, 720))
	_check("desktop restores full cards, no chips",
		(hud.get_node("Vitals") as Control).visible
		and zone.visible
		and not (hud._chips["vitals"] as Button).visible
		and hud._tool_buttons[0].custom_minimum_size
			== Vector2(88, 68))

	print("HUD FINISH TEST: ", _checks - _failures.size(),
		"/", _checks, " passed")
	if _failures.is_empty():
		print("HUD FINISH PASS")
		get_tree().quit(0)
	else:
		for failure: String in _failures:
			print("FAILED: ", failure)
		get_tree().quit(1)
