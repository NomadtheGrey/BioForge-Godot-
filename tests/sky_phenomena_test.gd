extends Node
## Driven proof for Shelf 1 sky phenomena (2026-12-22):
## the calendar deals the web's comet roster, shower
## nights, aurora, and alignments from the seed alone;
## the sky flies them (comet visible in its window,
## meteors latch and fire, aurora gates by country,
## cavern dark hides the lot).
## Run: godot --headless --path . \
##   res://tests/sky_phenomena_test.tscn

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
	var seed_value := BioForgeWorldGen.DEFAULT_WORLD_SEED

	# The roster: five members, one per period band,
	# great visitor last, same seed same roster.
	var roster := BioForgeSkyCalendar.comet_roster(seed_value)
	_check("roster has five comets", roster.size() == 5)
	var bands_ok := true
	for i in range(5):
		var band := BioForgeSkyCalendar.COMET_PERIOD_BANDS[i]
		var period := float(roster[i]["period_days"])
		if period < band.x or period > band.y:
			bands_ok = false
	_check("periods in web bands", bands_ok)
	_check("great visitor is class 3",
		int(roster[4]["size_class"]) == 3
		and int(roster[3]["size_class"]) == 2)
	var roster_again := BioForgeSkyCalendar.comet_roster(seed_value)
	_check("roster is seed-stable",
		float(roster_again[4]["period_days"])
			== float(roster[4]["period_days"]))

	# Comet states: somewhere in two years of days the
	# great visitor stands visible at full brightness,
	# and outside its window it is simply not there.
	var saw_visible := false
	var saw_dark := false
	var bright_ok := true
	var day := 0.0
	while day < 730.0:
		var state: Dictionary = BioForgeSkyCalendar.comet_states_at(
			roster, day)[4]
		if bool(state["visible"]):
			saw_visible = true
			if float(state["brightness"]) < 0.0 \
					or float(state["brightness"]) > 1.0:
				bright_ok = false
		else:
			saw_dark = true
		day += 0.37
	_check("great visitor comes and goes", saw_visible and saw_dark)
	_check("brightness in range", bright_ok)

	# The shower calendar: exactly one shower night per
	# 23-day block, agreeing with One Law's absence read.
	var shower_ok := true
	for block in range(6):
		var count := 0
		for d in range(block * 23, block * 23 + 23):
			var night := BioForgeSkyCalendar.night_sky_at(seed_value, d)
			if not (night["shower"] as Dictionary).is_empty():
				count += 1
				if d != BioForgeOneLaw.shower_day_in_block(
						seed_value, block):
					shower_ok = false
		if count != 1:
			shower_ok = false
	_check("one shower night per block, One Law agrees", shower_ok)

	# Baseline meteors every night, chronological.
	var baseline_ok := true
	for d in range(30):
		var night := BioForgeSkyCalendar.night_sky_at(seed_value, d)
		var baseline: Array = night["baseline"]
		if baseline.size() < 3 or baseline.size() > 7:
			baseline_ok = false
		for i in range(1, baseline.size()):
			if float(baseline[i]["night_t"]) \
					< float(baseline[i - 1]["night_t"]):
				baseline_ok = false
	_check("baseline 3..7, chronological", baseline_ok)

	# Aurora deals some nights, never all, intensity sane.
	var aurora_nights := 0
	var aurora_ok := true
	for d in range(120):
		var aurora: Dictionary = BioForgeSkyCalendar.night_sky_at(
			seed_value, d)["aurora"]
		if bool(aurora["active"]):
			aurora_nights += 1
			var intensity := float(aurora["intensity"])
			if intensity <= 0.0 or intensity > 1.0:
				aurora_ok = false
	_check("aurora some nights, not all",
		aurora_nights > 0 and aurora_nights < 120 and aurora_ok,
		str(aurora_nights))

	# Alignments: high transits are listed, double
	# transits stay rare (the narrow definition).
	var high := 0
	var double := 0
	for d in range(365):
		for event: Dictionary in BioForgeSkyCalendar.alignments_on(d):
			if String(event["kind"]) == "double_transit":
				double += 1
			else:
				high += 1
	_check("high transits listed", high > 0, str(high))
	_check("double transits rare", double < 40, str(double))

	# The live sky: build it, seed it, stand it at
	# midnight in frost country on an aurora night.
	var camera := Camera3D.new()
	add_child(camera)
	var environment := Environment.new()
	var sky := BioForgeSky.new()
	add_child(sky)
	sky.setup(camera, environment)
	sky.set_sky_world(seed_value)
	sky.set_sky_zone("frost", 2, 4)
	var aurora_day := -1
	for d in range(60):
		if bool(BioForgeSkyCalendar.night_sky_at(
				seed_value, d)["aurora"]["active"]):
			aurora_day = d
			break
	sky.set_world_day_float(float(aurora_day) + 0.5)
	sky.set_phase(0.0)
	var curtains_lit := 0
	for curtain: Dictionary in sky._aurora_curtains:
		if (curtain["mesh"] as MeshInstance3D).visible:
			curtains_lit += 1
	_check("aurora curtains lit over frost", curtains_lit == 7,
		str(curtains_lit))
	# The near meadows see nothing.
	sky.set_sky_zone("meadow", 0, 0)
	sky.set_phase(0.0)
	curtains_lit = 0
	for curtain: Dictionary in sky._aurora_curtains:
		if (curtain["mesh"] as MeshInstance3D).visible:
			curtains_lit += 1
	_check("aurora dark over near meadow", curtains_lit == 0)

	# Meteors latch at nightfall and fire as the phase
	# crosses their spawn points.
	sky.set_world_day_float(10.5)
	sky.set_phase(0.75)
	_check("meteor night latched", sky._meteor_latched
		and sky._meteor_night.size() >= 3,
		str(sky._meteor_night.size()))
	sky.set_phase(0.99)
	sky.set_phase(0.24)
	_check("meteors fired through the night",
		sky._meteor_fired.size() == sky._meteor_night.size(),
		str(sky._meteor_fired.size()) + "/"
			+ str(sky._meteor_night.size()))
	# Daylight ends the latch.
	sky.set_phase(0.5)
	_check("daylight clears meteors", not sky._meteor_latched)

	# A called shower deals tonight (the block's own).
	sky.set_world_day_float(10.5)
	_check("call shower accepted", sky.call_shower_tonight())
	sky.set_phase(0.76)
	_check("called shower tonight", sky.shower_tonight()
		and sky._meteor_night.size() > 10,
		str(sky._meteor_night.size()))

	# Cavern dark hides the phenomena.
	sky.set_cavern_dark(1, {})
	var any_visible := false
	for unit: Dictionary in sky._comet_fleet:
		if (unit["mesh"] as MeshInstance3D).visible:
			any_visible = true
	for curtain: Dictionary in sky._aurora_curtains:
		if (curtain["mesh"] as MeshInstance3D).visible:
			any_visible = true
	_check("cavern dark hides phenomena", not any_visible)
	sky.clear_cavern_dark()

	# Dome dressing stands: constellations, nebulae,
	# galaxies joined the night-fade list (3 field
	# layers + constellation stars + joins + 5 nebulae
	# + 3 galaxies = 13).
	_check("dome dressing seated",
		sky._star_materials.size() == 13,
		str(sky._star_materials.size()))

	if _failures.is_empty():
		print("SKY PHENOMENA ALL PASS (", _checks, " checks)")
	else:
		print("SKY PHENOMENA FAILURES: ", _failures)
	get_tree().quit(0 if _failures.is_empty() else 1)
