extends Node3D
## Driven test: animated drop-ins (2026-12-20) —
## storage pod_open + iris door_open baked clips scrub
## from state, gauntlet vein pulse, critter gait math.
## Run: Godot --headless --path . tests/anim_dropin_test.tscn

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


## Sum of every blend-shape weight: furl keys hand off
## to each other, so no single weight tells the pose.
func _morph_weight(model: Node3D) -> float:
	var total := 0.0
	for mesh_node: Node in model.find_children(
			"*", "MeshInstance3D", true, false):
		var mi := mesh_node as MeshInstance3D
		for i in range(mi.get_blend_shape_count()):
			total += mi.get_blend_shape_value(i)
	return total


func _run() -> void:
	# Storage pod: registered, baked clips, scrub poses.
	_check("storage registered",
		BioForgeModelLibrary.has_model("storage_pod"))
	var pod := BioForgeModelLibrary.instantiate("storage_pod")
	_check("pod GLB loads", pod != null)
	if pod != null:
		add_child(pod)
		var names := BioForgeModelLibrary.animation_names(pod)
		_check("pod has baked clips", names.size() >= 2,
			str(names))
		var posed := BioForgeModelLibrary.scrub(pod, 1.0)
		_check("pod scrub poses clips", posed >= 2, str(posed))
		var open_weight := _morph_weight(pod)
		BioForgeModelLibrary.scrub(pod, 0.0)
		var closed_weight := _morph_weight(pod)
		_check("pod morph follows pod_open",
			absf(open_weight - closed_weight) > 0.1,
			str(open_weight) + " vs " + str(closed_weight))
		# step_model reads structure state + tier swell.
		BioForgeModelLibrary.step_model(pod, {
			"type": "storage_pod", "id": "pod1",
			"pod_open": 1.0}, 0.0)
		_check("pod step_model poses open",
			absf(_morph_weight(pod) - open_weight) < 0.01)
		pod.queue_free()
	# Iris door: registered, many morph clips, scrub.
	_check("iris registered",
		BioForgeModelLibrary.has_model("iris_slit_door"))
	var iris := BioForgeModelLibrary.instantiate("iris_slit_door")
	_check("iris GLB loads", iris != null)
	if iris != null:
		add_child(iris)
		var names := BioForgeModelLibrary.animation_names(iris)
		_check("iris has baked clips", names.size() >= 10,
			str(names.size()))
		var posed := BioForgeModelLibrary.scrub(iris, 1.0)
		_check("iris scrub poses clips", posed >= 10, str(posed))
		var open_weight := _morph_weight(iris)
		BioForgeModelLibrary.scrub(iris, 0.0)
		_check("iris morph follows door_open",
			absf(open_weight - _morph_weight(iris)) > 0.05,
			str(open_weight))
		# Whole-assembly rule (Adam 2026-12-20): wall
		# cutout + iris + Overgrowth on outer skin +
		# sparkles in ONE GLB; no hand-rolled vines.
		var node_names: Array = []
		var stack: Array = [iris]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			node_names.append(String(n.name))
			stack.append_array(n.get_children())
		var joined := " ".join(node_names)
		_check("iris wall cutout in GLB",
			joined.contains("socket_wall"))
		_check("iris overgrowth vines in GLB",
			joined.contains("Overgrowth_Vines"))
		_check("iris sparkles in GLB",
			joined.contains("sparkles"))
		_check("iris no hand-rolled vines",
			not joined.contains("grown_vine"))
		_check("iris petals in GLB",
			joined.contains("Petal"))
		_check("iris parts stand down",
			BioForgeStructures.parts_for(
				{"type": "iris_slit_door"}).is_empty())
		iris.queue_free()
	# Gauntlet pulse: vein emission breathes, use flashes.
	var viewmodel := BioForgeViewmodel.new()
	add_child(viewmodel)
	await get_tree().process_frame
	var low := 999.0
	var high := 0.0
	for i in range(40):
		viewmodel.step(0.05, false, false)
		low = minf(low, viewmodel.vein_emission())
		high = maxf(high, viewmodel.vein_emission())
	_check("gauntlet vein pulse breathes", high - low > 0.1,
		str(low) + ".." + str(high))
	viewmodel.trigger_use()
	viewmodel.step(0.05, false, false)
	_check("gauntlet use flash", viewmodel.vein_emission() > high,
		str(viewmodel.vein_emission()))
	viewmodel.queue_free()
	# Critter gait math: still at rest, strides at speed.
	var rest := BioForgeCreatureMotion.gait_state(0.0, 1.0, 0.0)
	_check("gait still at rest",
		float(rest["amount"]) == 0.0 and float(rest["bob"]) == 0.0)
	var max_bob := 0.0
	for i in range(40):
		var gait := BioForgeCreatureMotion.gait_state(
			2.2, float(i) * 0.05, 0.0)
		max_bob = maxf(max_bob, float(gait["bob"]))
	_check("gait bobs at speed", max_bob > 0.02, str(max_bob))
	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)
