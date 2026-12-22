extends Node
## Driven proof for the immersion pin list (Adam,
## 2026-12-21 evening): iris arrival grown shut, grey
## hand-names with scanner real name + Codex first name,
## weapon slot late/invisible, hotbar keys follow need
## with locked hidden, toasts retire per module,
## departure portal repair + precursor fate one seed
## roll, garment fails when insufficient, Refuge safe,
## dog at hearth until befriended.
## Run: godot --headless --path . \
##   res://tests/immersion_test.tscn

var _failures: Array[String] = []
var _checks: int = 0


func _check(check_name: String, ok: bool,
		detail: String = "") -> void:
	_checks += 1
	if ok:
		print("ok - ", check_name)
	else:
		_failures.append(check_name + " " + detail)
		print("FAIL - ", check_name, " ", detail)


func _ready() -> void:
	# Iris arrival: starter door flagged, never opens;
	# a grown house door still answers proximity.
	var starter: Array = BioForgeStructures._starter_homestead()
	var arrival: Dictionary = {}
	for record: Dictionary in starter:
		if String(record["id"]) == "struct_start_door":
			arrival = record
	_check("starter iris is arrival door",
		BioForgeImmersion.is_arrival_iris(arrival))
	_check("arrival iris stays shut near",
		BioForgeImmersion.door_target(arrival, true) == 0.0)
	_check("house door opens near",
		BioForgeImmersion.door_target(
			{"id": "door_2", "type": "iris_slit_door"},
			true) == 1.0)

	# Hand names: all 393 rows, grey seen, used, scanned
	# real name with first name kept.
	_check("hand names cover 393",
		BioForgeHandNames.ROWS.size() == 393,
		str(BioForgeHandNames.ROWS.size()))
	var seen := BioForgeImmersion.display_name(
		"lantern_fern", {}, {}, false)
	_check("seen is grey impression",
		bool(seen["grey"])
		and String(seen["text"]).contains("pale bulb"),
		String(seen["text"]))
	var used := BioForgeImmersion.display_name(
		"lantern_fern", {}, {"lantern_fern": true}, false)
	_check("used tier by hand",
		String(used["tier"]) == "used" and bool(used["grey"]))
	var scanned := BioForgeImmersion.display_name(
		"lantern_fern", {}, {}, true)
	_check("scanner always names",
		String(scanned["text"]) == "Lantern Fern"
		and not bool(scanned["grey"])
		and String(scanned["first_name"]).contains("pale bulb"))

	# Cold-read amendments (Buffy, applied 2026-12-22 on
	# Adam's approval): no line knows more than Jonah,
	# legs are legs, four honest deep rows, Frost
	# exceptions stand for Adam's veto.
	var stillmouth: Dictionary = BioForgeHandNames.row_of(
		"stillmouth")
	_check("stillmouth legs are legs",
		String(stillmouth["scanned"])
			== "Rooted ambush mouth with long legs."
		and String(stillmouth["used"])
			== "does not startle; Jonah does")
	var tender: Dictionary = BioForgeHandNames.row_of(
		"feral_tender")
	_check("feral tender no kept history",
		String(tender["scanned"])
			== "Stooped beast that works alone.")
	var deep_rows: int = 0
	var bait_free: bool = true
	for row_line: String in BioForgeHandNames.ROWS:
		if row_line.contains("|in deep water|"):
			deep_rows += 1
		if row_line.contains("bait") \
				or row_line.contains("Once-kept") \
				or row_line.contains("grin included"):
			bait_free = false
	_check("four rows in deep water", deep_rows == 4,
		str(deep_rows))
	_check("no bait or kept history on sheet", bait_free)
	var sumpfish: Dictionary = BioForgeHandNames.row_of(
		"sumpfish")
	var glider: Dictionary = BioForgeHandNames.row_of(
		"lake_glider")
	_check("sumpfish and glider back at shore",
		String(sumpfish["place"]) == "by the water"
		and String(glider["place"]) == "by the water")
	var frost_stag: Dictionary = BioForgeHandNames.row_of(
		"frost_stag")
	_check("frost stag exception stands",
		String(frost_stag["scanned"])
			== "Stag carrying winter on antlers.")

	# Weapon/hotbar: new world shows harvest only, key 1;
	# locked keys wake nothing; builder wakes before
	# solvent in need order; striker invisible until a
	# weapon, then key 7 without shifting others.
	var tools := BioForgeTools.new()
	var pouch := BioForgeInventory.new()
	_check("new world hotbar is harvest only",
		BioForgeImmersion.visible_tools(tools, pouch)
			== ["harvest_glove"])
	_check("locked key wakes nothing",
		BioForgeImmersion.tool_for_key(2, tools, pouch) == ""
		and BioForgeImmersion.tool_for_key(7, tools, pouch)
			== "")
	pouch.add("gauntlet_scanner_module")
	pouch.add("gauntlet_builder_module")
	_check("keys follow need order",
		BioForgeImmersion.key_for("bio_scanner", tools, pouch)
			== 2
		and BioForgeImmersion.key_for("builder", tools, pouch)
			== 3
		and BioForgeImmersion.tool_for_key(3, tools, pouch)
			== "builder")
	pouch.add("briar_barb")
	_check("striker wakes late at 7",
		BioForgeImmersion.key_for("striker", tools, pouch) == 7
		and BioForgeImmersion.key_for("builder", tools, pouch)
			== 3)

	# Toasts: sensation speaks once, retires with module;
	# no counts or recipes in any line.
	var fresh := BioForgeInventory.new()
	var line := BioForgeImmersion.toast_for(
		"scanner", tools, fresh, {})
	_check("scanner toast is a sensation",
		line.contains("hesitates"))
	_check("toast speaks once",
		BioForgeImmersion.toast_for(
			"scanner", tools, fresh,
			{"scanner": true}) == "")
	_check("toast retires with module",
		BioForgeImmersion.toast_for(
			"scanner", tools, pouch, {}) == "")
	var clean := true
	for need: String in BioForgeImmersion.TOAST_ROWS.keys():
		var text := String(
			BioForgeImmersion.TOAST_ROWS[need]["line"])
		if text.contains("Gather") or text.contains("craft"):
			clean = false
	_check("no toast is an errand", clean)

	# Departure: fate one seed roll, stable per seed;
	# repair earns departure, partial does not.
	var fate_a := BioForgeImmersion.precursor_fate("seed-1")
	_check("fate stable per seed",
		fate_a == BioForgeImmersion.precursor_fate("seed-1")
		and not fate_a.is_empty())
	_check("partial repair not earned",
		not BioForgeImmersion.departure_earned(
			{"finaleRepair": {"a": true, "b": false}}))
	_check("whole repair earns departure",
		BioForgeImmersion.departure_earned(
			{"finaleRepair": {"a": true, "b": true}}))

	# Garment: fails once by need, then grown stands.
	var garments: Dictionary = {}
	_check("garment fails when insufficient",
		not BioForgeImmersion.fail_garment(
			"know", garments).is_empty()
		and BioForgeImmersion.fail_garment(
			"know", garments) == "")

	# Refuge safe; dog hearth until befriended.
	_check("refuge safe", BioForgeImmersion.refuge_safe(
		Vector2i.ZERO)
		and not BioForgeImmersion.refuge_safe(Vector2i(1, 0)))
	var dog := {"is_tamed": false, "anchor_x": 0.0,
		"anchor_z": 0.0}
	var clamped := BioForgeImmersion.dog_target(
		dog, Vector2(20, 0), 7.0)
	_check("untamed dog stays at hearth",
		clamped.length() <= 7.01, str(clamped))
	dog["is_tamed"] = true
	_check("befriended dog may leave",
		BioForgeImmersion.dog_target(
			dog, Vector2(20, 0), 7.0) == Vector2(20, 0))

	# Optional save fields round-trip, no version bump.
	tools.used["lantern_fern"] = true
	tools.toasts_seen["iris"] = true
	var restored := BioForgeTools.new()
	restored.from_dict(tools.to_dict())
	_check("immersion state round-trips",
		bool(restored.used.get("lantern_fern", false))
		and bool(restored.toasts_seen.get("iris", false)))

	print("immersion_test: %d/%d" % [
		_checks - _failures.size(), _checks])
	get_tree().quit(0 if _failures.is_empty() else 1)
