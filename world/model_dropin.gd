class_name BioForgeModelDropin
extends Node3D
## Animated-model drop-in spawner (autoload, 2026-12-20).
##
## Why an autoload and not world_view: world_view.gd is
## past the GitHub connector's ~131K push cap, so the
## seam that can land today is this watcher. It finds
## the BioForgeWorldView, reads its active records, and
## seats a keeper GLB (model_library.gd) on every
## structure whose type is registered — primitive dress
## for those kinds stands down in structures.parts_for.
## When world_view next splits, fold this into
## _build_part_entries and retire the watcher.
##
## Life: step_model pulses the forge chamber and scrubs
## baked pod_open / door_open clips. Proximity state is
## driven here because modeled kinds' primitive parts
## stand down, and world_view's iris life pass rides
## those parts — door law mirrors it exactly (2.5 m
## trigger, 0.15 lerp, passable above 0.65 via the
## existing door solids); pod opens at 2.2 m, 0.12 lerp
## (DRAFT numbers, Adam's pin pass).
## Rebuilds/zone loads are absorbed by keying nodes to
## structure id + coords and pruning vanished ones.

var _elapsed := 0.0
var _spawned: Dictionary = {} # key -> {node, structure}


func _process(delta: float) -> void:
	_elapsed += delta
	var view := _find_view()
	if view == null:
		return
	var seen := {}
	for record: Dictionary in view.active_records():
		var coords: Vector2i = record["data"]["coords"]
		var center := BioForgeWorldGen.zone_center(coords)
		for structure: Dictionary in record["data"].get(
				"structures", []):
			var type := String(structure.get("type", ""))
			if not BioForgeModelLibrary.has_model(type):
				continue
			var key := str(coords) + "|" + String(
				structure.get("id", ""))
			seen[key] = true
			if not _spawned.has(key) or not is_instance_valid(
					_spawned[key]["node"]):
				var model := BioForgeModelLibrary.instantiate(type)
				if model == null:
					continue
				var pos: Vector2 = structure["local_position"]
				var origin := Vector3(
					center.x + pos.x, 0.0, center.z + pos.y)
				origin.y = view.ground_height_at_world(origin) \
					+ float(structure.get("level", 0)) \
					* BioForgeStructures.STORY_HEIGHT
				model.transform = Transform3D(
					Basis(Vector3.UP,
						float(structure.get("rotation", 0.0)))
					* model.basis, origin)
				add_child(model)
				_spawned[key] = {
					"node": model, "structure": structure}
			_drive_state(view, structure,
				(_spawned[key]["node"] as Node3D).position)
			BioForgeModelLibrary.step_model(
				_spawned[key]["node"], structure, _elapsed)
	for key: String in _spawned.keys():
		if not seen.has(key):
			var node: Node = _spawned[key]["node"]
			if is_instance_valid(node):
				node.queue_free()
			_spawned.erase(key)


## Authoritative open-state from player proximity.
## door_open is the same field world_view/solids/main
## already read; pod_open is its storage sibling
## (transient, never saved — parked snapshots reset
## door_open the same way).
func _drive_state(
	view: BioForgeWorldView, structure: Dictionary,
	world_pos: Vector3
) -> void:
	var type := String(structure.get("type", ""))
	var spec: Array = {
		"iris_slit_door": ["door_open",
			BioForgeStructures.IRIS_DOOR_TRIGGER_RADIUS, 0.15],
		"storage_pod": ["pod_open", 2.2, 0.12],
	}.get(type, [])
	if spec.is_empty():
		return
	var near := view.has_player and Vector2(
		view.player_position.x - world_pos.x,
		view.player_position.z - world_pos.z).length() \
		< float(spec[1])
	var target := 1.0 if near else 0.0
	var key := String(spec[0])
	structure[key] = float(structure.get(key, 0.0)) \
		+ (target - float(structure.get(key, 0.0))) \
		* float(spec[2])


func _find_view() -> BioForgeWorldView:
	for node: Node in get_tree().root.get_children():
		var found := node.find_child(
			"World", true, false) as BioForgeWorldView
		if found != null:
			return found
		if node is BioForgeWorldView:
			return node
	return null


## Test seam: how many models stand right now.
func spawned_count() -> int:
	return _spawned.size()
