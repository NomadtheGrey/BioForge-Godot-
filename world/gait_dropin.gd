extends Node3D
## Critter gait drop-in (autoload, 2026-12-20).
##
## Why a watcher: world_view.gd is past the GitHub
## connector's push cap, and _place_bodied already
## writes every part transform each frame. This runs
## after the view (process_priority) and composes a
## stride delta — bob/pitch/roll from
## BioForgeCreatureMotion.gait_state — onto bodied
## creatures that actually moved since last frame.
## Fliers (altitude > 0) keep their flap/bob law;
## placeholder-dress creatures keep web stillness.
## When world_view next splits, fold gait into
## _place_bodied and retire the watcher.
##
## Speed is measured, not simulated: local_position
## delta per creature id, smoothed, so wander, chase,
## companion orders and social engines all gait alike.

var _elapsed := 0.0
var _last_pos: Dictionary = {} # id -> Vector2
var _speed: Dictionary = {} # id -> smoothed m/s
var _gainted := 0 # test seam: creatures gaited last frame


func _ready() -> void:
	# After the view's _process placement (default 0).
	process_priority = 100


func _process(delta: float) -> void:
	_elapsed += delta
	_gainted = 0
	var view := _find_view()
	if view == null or delta <= 0.0:
		return
	var seen := {}
	for record: Dictionary in view.active_records():
		var buckets: Dictionary = record.get("buckets", {})
		for creature: Dictionary in record.get("creatures", []):
			var part_slots: Array = creature.get("part_slots", [])
			if part_slots.is_empty():
				continue
			var entity: Dictionary = creature["entity"]
			var species := String(entity.get("species", ""))
			var body := BioForgeBodyBuilder.body_for(species)
			if float(body.get("altitude", 0.0)) > 0.0:
				continue
			var id := String(entity.get("id", ""))
			seen[id] = true
			var pos: Vector2 = creature["local_position"]
			var speed := 0.0
			if _last_pos.has(id):
				speed = pos.distance_to(_last_pos[id]) / delta
			_last_pos[id] = pos
			var smoothed := lerpf(
				float(_speed.get(id, 0.0)), speed,
				minf(1.0, delta * 8.0))
			_speed[id] = smoothed
			var gait := BioForgeCreatureMotion.gait_state(
				smoothed, _elapsed, float(creature.get("phase", 0.0)))
			if float(gait["amount"]) <= 0.001:
				continue
			_apply_gait(buckets, part_slots, creature, gait)
			_gainted += 1
	for id: String in _last_pos.keys():
		if not seen.has(id):
			_last_pos.erase(id)
			_speed.erase(id)


## Compose the stride delta onto the transforms the
## view just wrote, pivoting at the creature's ground
## point so pitch/roll rock the body, not orbit it.
func _apply_gait(
	buckets: Dictionary, part_slots: Array,
	creature: Dictionary, gait: Dictionary
) -> void:
	var pos: Vector2 = creature["local_position"]
	var pivot_y := INF
	for slot: Array in part_slots:
		var bucket: MultiMesh = buckets.get(slot[0])
		if bucket == null:
			continue
		var t := bucket.get_instance_transform(int(slot[1]))
		pivot_y = minf(pivot_y, t.origin.y)
	if pivot_y == INF:
		return
	var pivot := Vector3(pos.x, pivot_y, pos.y)
	var heading := float(creature.get("heading", 0.0))
	var yaw := Basis(Vector3.UP, heading)
	# Creature space +Z forward: pitch about local X,
	# roll about local Z, bob along world Y.
	var delta_basis := yaw \
		* Basis(Vector3.RIGHT, float(gait["pitch"])) \
		* Basis(Vector3.BACK, float(gait["roll"])) \
		* yaw.transposed()
	var bob := Vector3(0.0, float(gait["bob"]), 0.0)
	for slot: Array in part_slots:
		var bucket: MultiMesh = buckets.get(slot[0])
		if bucket == null:
			continue
		var index := int(slot[1])
		var t := bucket.get_instance_transform(index)
		var origin := pivot + bob \
			+ delta_basis * (t.origin - pivot)
		bucket.set_instance_transform(index, Transform3D(
			delta_basis * t.basis, origin))


func _find_view() -> BioForgeWorldView:
	for node: Node in get_tree().root.get_children():
		var found := node.find_child(
			"World", true, false) as BioForgeWorldView
		if found != null:
			return found
		if node is BioForgeWorldView:
			return node
	return null


## Test seam: creatures gaited on the last frame.
func gaited_count() -> int:
	return _gainted
