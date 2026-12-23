extends Node
## Driven proof for pooled dynamic lighting rebuilt
## (Adam 2026-12-22): the lightSpecs tables carry
## every species/type, the merge law is the web's
## (4 m cells, sublinear clustering, 48 cap,
## brightest gesture wins), gestures stay bounded
## and land by family, zone multipliers ride the
## variant, and the held lantern claims a pool
## light at the player's feet.
## Run: godot --headless --path . \
##   res://tests/light_pool_test.tscn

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


func _src(id: String, pos: Vector3, intensity: float,
		distance: float, gesture: String = "none",
		color: Color = Color.WHITE) -> Dictionary:
	return {
		"id": id, "pos": pos, "color": color,
		"intensity": intensity, "distance": distance,
		"gesture": gesture,
	}


func _ready() -> void:
	# Tables: every bodied flora species has a light
	# row (lantern fern growth-dynamic apart), and
	# the cave lamp reads its web numbers.
	_check("flora table 198 rows",
		BioForgeLightPool.FLORA_LIGHT_BASE.size() == 198)
	_check("structure table 47 rows",
		BioForgeLightPool.STRUCTURE_LIGHT_BASE.size() == 47)
	var missing: Array[String] = []
	for species: String in BioForgeFloraBuilder.bodied_species():
		if BioForgeLightPool.flora_spec(species, 3).is_empty():
			missing.append(species)
	_check("every bodied species sheds light",
		missing.is_empty(), str(missing))
	var fungus := BioForgeLightPool.flora_spec("glow_fungus", 3)
	_check("glow fungus is the cave lamp",
		float(fungus["intensity"]) == 8.5
		and float(fungus["distance"]) == 6.0
		and String(fungus["gesture"]) == "ripple")
	var seedling := BioForgeLightPool.flora_spec(
		"lantern_fern", 0)
	var mature := BioForgeLightPool.flora_spec(
		"lantern_fern", 5)
	_check("lantern fern grows into its light",
		float(seedling["intensity"]) < 2.0
		and float(mature["intensity"]) > 25.0
		and float(mature["intensity"]) < 40.0)
	var post := BioForgeLightPool.structure_spec(
		{"type": "lantern_fern_post"})
	_check("crafted post outshines wild fern",
		float(post["intensity"]) == 40.0
		and float(post["distance"]) == 26.0)
	var planter := BioForgeLightPool.structure_spec({
		"type": "planter",
		"planter": {"species": "glowcap"}})
	_check("planted planter sheds tenant light dimmed",
		absf(float(planter["intensity"]) - 8.5 * 0.6) < 0.001)
	var wall := BioForgeLightPool.structure_spec({
		"type": "mycologist_wall",
		"wall": {"mounted": ["gloom_cap", "sump_cap",
			"field_cap"]}})
	_check("wall glow mounts shed real light",
		absf(float(wall["intensity"]) - 6.4) < 0.001
		and String(wall["gesture"]) == "pulse")

	# Merge law: three ferns in one cell become one
	# greater light, sublinear; brightest gesture
	# wins; centroid is intensity-weighted.
	var ranked := BioForgeLightPool.merge_sources([
		_src("a", Vector3(0.0, 1.0, 0.0), 10.0, 5.0, "pulse"),
		_src("b", Vector3(1.0, 1.0, 0.0), 10.0, 5.0, "sway"),
		_src("c", Vector3(2.0, 1.0, 0.0), 30.0, 8.0, "ripple"),
	], Vector3.ZERO, 1.0, 1.0)
	_check("one cell merges", ranked.size() == 1)
	var cell: Dictionary = ranked[0]
	_check("merged intensity sublinear",
		absf(float(cell["intensity"])
			- 30.0 * (1.0 + 0.85 * log(3.0) / log(2.0))) < 0.01,
		str(cell["intensity"]))
	_check("merged distance grows by count",
		absf(float(cell["distance"]) - 9.2) < 0.01)
	_check("brightest gesture wins",
		String(cell["gesture"]) == "ripple")
	_check("centroid intensity-weighted",
		absf((cell["pos"] as Vector3).x - 1.4) < 0.01)
	var capped := BioForgeLightPool.merge_sources([
		_src("held", Vector3.ZERO, 90.0, 38.0, "sway"),
		_src("far", Vector3(100.0, 0.0, 0.0), 5.0, 3.0),
	], Vector3.ZERO, 1.0, 1.0)
	_check("nearest cell ranks first",
		String(capped[0]["key"]) == "0,0")
	_check("held reach survives the cap",
		float(capped[0]["distance"]) == 38.0)
	var many: Array = []
	for i: int in 50:
		many.append(_src("s" + str(i),
			Vector3(0.1 * float(i % 5), 0.0, 0.0),
			10.0, 40.0))
	var saturated := BioForgeLightPool.merge_sources(
		many, Vector3.ZERO, 1.0, 1.0)
	_check("distance cap 48",
		float(saturated[0]["distance"]) == 48.0)

	# Zone multipliers ride the variant.
	var marsh := BioForgeLightPool.variant_mults("mirror_marsh")
	_check("mirror marsh throws light far",
		float(marsh[0]) == 2.0 and float(marsh[1]) == 1.2)
	_check("unlisted variant is unity",
		BioForgeLightPool.variant_mults("nowhere")
			== [1.0, 1.0])
	var scaled := BioForgeLightPool.merge_sources([
		_src("a", Vector3.ZERO, 10.0, 5.0),
	], Vector3.ZERO, 2.0, 1.2)
	_check("multipliers scale merged light",
		absf(float(scaled[0]["intensity"]) - 12.0) < 0.01
		and absf(float(scaled[0]["distance"]) - 10.0) < 0.01)

	# Gestures: families by name, curves bounded.
	_check("moss pulses",
		BioForgeLightPool.gesture_for_flora("ribbon_moss")
			== "pulse")
	_check("prism before moss",
		BioForgeLightPool.gesture_for_flora("prism_moss")
			== "hue")
	_check("storm crackles",
		BioForgeLightPool.gesture_for_flora("stormcap")
			== "crackle")
	_check("glass holds still",
		BioForgeLightPool.gesture_for_structure(
			"saltglass_pane") == "still")
	var bounded := true
	for gesture: String in ["pulse", "sway", "twinkle",
			"ripple", "gutter", "thump", "crackle",
			"none", "still", "hue"]:
		for step: int in 200:
			var mod := BioForgeLightPool.gesture_mod(
				gesture, float(step) * 0.37, 1.234)
			if mod < 0.35 or mod > 1.5:
				bounded = false
	_check("gesture multipliers bounded", bounded)
	_check("phase stable per cell",
		BioForgeLightPool.gesture_phase_for("3,-2")
			== BioForgeLightPool.gesture_phase_for("3,-2"))

	# Energy anchor: held lantern web 90 -> ~3.2.
	_check("energy anchor holds",
		absf(BioForgeLightPool.energy_for(90.0) - 3.2) < 0.1)

	# The pool itself: twelve fixed lights, held
	# lantern claims one at the player's feet, glow
	# sprite stands for the cell.
	var world := BioForgeWorldView.new()
	add_child(world)
	var pool := BioForgeLightPool.new()
	add_child(pool)
	pool.setup(world)
	pool.feed_extra([_src("held:lantern",
		Vector3(0.0, 1.6, 0.0), 90.0, 38.0, "sway",
		Color(0.404, 0.910, 0.976))], Vector3.ZERO)
	pool._refresh()
	var lit := 0
	for child: Node in pool.get_children():
		if child is OmniLight3D \
				and (child as OmniLight3D).visible:
			lit += 1
	_check("held lantern claims a pool light", lit == 1,
		str(lit))
	_check("snapshot probes the held cell",
		pool.snapshot.size() == 1
		and float(pool.snapshot[0]["intensity"]) == 90.0)
	pool.feed_extra([], Vector3.ZERO)
	pool._refresh()
	lit = 0
	for child: Node in pool.get_children():
		if child is OmniLight3D \
				and (child as OmniLight3D).visible:
			lit += 1
	_check("empty country, dark pool", lit == 0)

	if _failures.is_empty():
		print("LIGHT POOL TEST PASS ", _checks, "/", _checks)
		get_tree().quit(0)
	else:
		print("LIGHT POOL TEST FAIL ", _failures)
		get_tree().quit(1)
