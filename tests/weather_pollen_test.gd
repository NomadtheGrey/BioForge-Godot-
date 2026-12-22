extends Node
## Driven proof for visible weather + pollen
## (2026-12-22): the zone sky resolves mode AND
## intensity with the web numbers, weather_at still
## answers the mode alone, the field renders each
## mode with its signature motion, pollen drifts and
## stays in its box, family motes wear the spec
## table, and indoors hides the whole sky.
## Run: godot --headless --path . \
##   res://tests/weather_pollen_test.tscn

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
	# The resolver: scan a country grid, every mode
	# the web deals should appear, intensities in the
	# web range, weather_at agreeing with the sky.
	var modes_seen: Dictionary = {}
	var intensity_ok := true
	var agree_ok := true
	var seed_value := BioForgeWorldGen.DEFAULT_WORLD_SEED
	for zx in range(-14, 15):
		for zz in range(-14, 15):
			var coords := Vector2i(zx, zz)
			var sky := BioForgeWorldGen.weather_sky_at(
				seed_value, coords)
			var mode := String(sky["mode"])
			var intensity := float(sky["intensity"])
			modes_seen[mode] = true
			if intensity < 0.0 or intensity > 1.35:
				intensity_ok = false
			if mode == "none" and intensity != 0.0:
				intensity_ok = false
			if BioForgeWorldGen.weather_at(
					seed_value, coords) != mode:
				agree_ok = false
	_check("resolver deals rain", modes_seen.has("rain"))
	_check("resolver deals snow", modes_seen.has("snow"))
	_check("resolver deals ash", modes_seen.has("ash"))
	_check("resolver deals calm", modes_seen.has("none"))
	_check("intensities in web range", intensity_ok)
	_check("weather_at agrees with sky", agree_ok)

	# Spec tables carry the web signatures.
	var rain := BioForgeWeatherField.weather_spec("rain")
	_check("rain falls fast",
		float(rain["vy"]) == -23.0
		and bool(rain["streak"]))
	var uprain := BioForgeWeatherField.weather_spec(
		"uprain")
	_check("uprain rises",
		float(uprain["vy"]) == 8.5
		and bool(uprain["streak"]))
	_check("none has no weather row",
		BioForgeWeatherField.weather_spec("none")
			.is_empty())
	_check("eleven family mote rows",
		BioForgeWeatherField.MOTE_SPECS.size() == 11)
	var fungal := BioForgeWeatherField.mote_spec("fungal")
	var fungal_day := BioForgeWeatherField \
		.mote_presence_at(fungal, 0.5, 0.0)
	var fungal_night := BioForgeWeatherField \
		.mote_presence_at(fungal, 0.0, 1.0)
	_check("fungal spores brighten after dark",
		fungal_night > fungal_day,
		str(fungal_day) + " -> " + str(fungal_night))
	var meadow := BioForgeWeatherField.mote_spec("meadow")
	var dawn := BioForgeWeatherField.mote_presence_at(
		meadow, 0.25, 0.5)
	var noon := BioForgeWeatherField.mote_presence_at(
		meadow, 0.5, 0.0)
	_check("meadow fluff is a dawn thing", dawn > noon,
		str(noon) + " -> " + str(dawn))
	_check("unknown country gets thin meadow air",
		float(BioForgeWeatherField.mote_spec("nowhere")
			["density"]) == 0.2)

	# The field itself, stepped by hand.
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.6, 0.0)
	add_child(camera)
	var sky_node := BioForgeSky.new()
	add_child(sky_node)
	var field := BioForgeWeatherField.new()
	add_child(field)
	field.setup(camera, sky_node)
	await get_tree().process_frame

	field.set_country("rain", 1.0, "meadow")
	_check("rain shows the full field",
		field.weather_visible_count() == 750,
		str(field.weather_visible_count()))
	_check("meadow motes aloft at density",
		field.mote_active_count() == 255,
		str(field.mote_active_count()))
	_check("pollen aloft under rain",
		field.pollen_visible())
	var before: Array[Vector3] = []
	for i in range(750):
		before.append(field.weather_position(i))
	field.tick(0.05)
	var fell := 0
	for i in range(750):
		var dy := field.weather_position(i).y \
			- before[i].y
		if dy < 0.0 or dy > 20.0:
			fell += 1
	_check("rain particles fall (or wrap)", fell == 750,
		str(fell))

	field.set_country("uprain", 1.2, "storm")
	_check("uprain intensity caps at the field",
		field.weather_visible_count() == 750)
	before.clear()
	for i in range(750):
		before.append(field.weather_position(i))
	field.tick(0.05)
	var rose := 0
	for i in range(750):
		var dy := field.weather_position(i).y \
			- before[i].y
		if dy > 0.0 or dy < -20.0:
			rose += 1
	_check("uprain particles rise (or wrap)",
		rose == 750, str(rose))
	_check("storm motes aloft at density",
		field.mote_active_count() == 330,
		str(field.mote_active_count()))

	field.set_country("rain", 0.45, "wetland")
	_check("wetland drizzle is a partial field",
		field.weather_visible_count() == 338,
		str(field.weather_visible_count()))

	field.set_country("none", 0.0, "meadow")
	_check("calm zone hides weather",
		field.weather_visible_count() == 0)
	_check("pollen still drifts in calm country",
		field.pollen_visible())

	# Pollen drift: positions move, box holds.
	var pollen_before := field.pollen_position(0)
	field.tick(0.1)
	_check("pollen drifts",
		field.pollen_position(0) != pollen_before)
	var in_box := true
	for i in range(450):
		var p := field.pollen_position(i)
		if absf(p.x) > 42.0 or absf(p.z) > 42.0 \
				or p.y < 0.5 or p.y > 7.6:
			in_box = false
	_check("pollen stays in its box", in_box)

	# Indoors: no sky falls in a cavern.
	field.set_country("snow", 0.9, "frost")
	_check("snow shows before going indoors",
		field.weather_visible_count() == 675,
		str(field.weather_visible_count()))
	field.set_indoors(true)
	field.tick(0.05)
	_check("indoors hides weather",
		field.weather_visible_count() == 0)
	_check("indoors hides pollen",
		not field.pollen_visible())
	_check("indoors hides family motes",
		field.mote_active_count() == 0)
	field.set_indoors(false)
	field.tick(0.05)
	_check("surface restores the sky",
		field.weather_visible_count() == 675
		and field.pollen_visible())

	if _failures.is_empty():
		print("WEATHER POLLEN ALL PASS ", _checks, "/",
			_checks)
	else:
		print("WEATHER POLLEN FAILURES: ",
			_failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)
