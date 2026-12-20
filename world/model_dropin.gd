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
## Life is Godot-driven (shipped GLBs have no baked
## animation): step_model pulses the forge chamber.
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
			BioForgeModelLibrary.step_model(
				_spawned[key]["node"], structure, _elapsed)
	for key: String in _spawned.keys():
		if not seen.has(key):
			var node: Node = _spawned[key]["node"]
			if is_instance_valid(node):
				node.queue_free()
			_spawned.erase(key)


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
