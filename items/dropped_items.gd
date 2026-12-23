class_name BioForgeDroppedItems
extends Node3D
## Dropped items in the world — slice 8 batch 1.
##
## Web shape (useWorldEntities dropped-item magnetism):
## drops bob where they fell, drift toward the player inside
## 5.0 m at 3.5 m/s, and pick up inside 2.0 m. A drop born
## stamped (pouch overflow) waits out its holdoff on the
## ground instead of looping pickup -> overflow -> pickup.
## What a drop LOOKS like is web dropShapes.ts: ten
## representative forms tinted by the item's own color —
## vial (samples), seed, kit (crafted goods), cap, plate,
## gem, orb, coil, puff, chunk. Geometry here is the same
## primitive vocabulary as the life buckets, one MultiMesh
## per shape; exact web drop meshes are representative
## dress, named as such.
##
## Ownership: this node owns drop entities and their motion;
## main owns the pouch. step() returns what was picked up
## and main adds it (overflow respawns here with a holdoff).
## Drop state is save-ready plain data ({item_id, count,
## x, y, z}) — persistence itself rides the saves slice.
## The y is optional in old saves (absent reads as 0);
## new saves carry it so a drop on a slope reloads on
## that slope instead of sinking to the datum.

const MAGNET_RADIUS := 5.0 # web standing numbers
const MAGNET_SPEED := 3.5
## Live pull, written by main from the lodestone slot
## (batch 4: 9.0/4.5 worn, 13.0/5.5 braced). Pickup
## radius never changes — the stone calls, the hand takes.
var magnet_radius := MAGNET_RADIUS
var magnet_speed := MAGNET_SPEED
const PICKUP_RADIUS := 2.0
const OVERFLOW_HOLDOFF_SECONDS := 3.0 # DRAFT: web stamps "a
# few seconds" (pickupAt); exact figure not in the hook.
const BOB_HEIGHT := 0.35 # DRAFT rest height above ground
const BOB_AMPLITUDE := 0.08 # DRAFT
const BOB_RATE := 2.0 # DRAFT rad/s

# Shape -> [mesh kind, scale, tilt radians]. Representative
# forms in the bucket primitive vocabulary.
const SHAPE_DRESS := {
	"vial": ["cylinder", Vector3(0.16, 0.34, 0.16), 0.0],
	"seed": ["sphere", Vector3(0.18, 0.26, 0.18), 0.5],
	"kit": ["box", Vector3(0.36, 0.28, 0.36), 0.0],
	"cap": ["cone", Vector3(0.44, 0.3, 0.44), 0.0],
	"plate": ["cylinder", Vector3(0.44, 0.08, 0.44), 0.0],
	"gem": ["cone", Vector3(0.26, 0.48, 0.26), PI],
	"orb": ["sphere", Vector3(0.3, 0.3, 0.3), 0.0],
	"coil": ["torus", Vector3(0.44, 0.2, 0.44), 0.0],
	"puff": ["sphere", Vector3(0.4, 0.28, 0.4), 0.0],
	"chunk": ["box", Vector3(0.32, 0.26, 0.32), 0.4],
}

var _drops: Array[Dictionary] = []
var _elapsed := 0.0
var _buckets: Dictionary = {}
var _meshes: Dictionary = {}
var _material: StandardMaterial3D
var _next_id := 1


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.85
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED


func drop_count() -> int:
	return _drops.size()


## Spawn a drop at a world position. holdoff_seconds > 0
## stamps the pickup holdoff (overflow drops).
func spawn(
	item_id: String, count: int, world_pos: Vector3,
	holdoff_seconds: float = 0.0
) -> void:
	if count <= 0:
		return
	_drops.append({
		"id": "drop_" + str(_next_id),
		"item_id": item_id,
		"count": count,
		"x": world_pos.x,
		"z": world_pos.z,
		"y": world_pos.y,
		"phase": float(_next_id) * 1.37,
		"pickup_at": _elapsed + holdoff_seconds,
	})
	_next_id += 1
	_rebuild()


## Advance magnetism/bob; return picked-up drops as
## [{item_id, count, position}] and remove them. Main adds
## them to the pouch; overflow comes back through spawn()
## with a holdoff.
func step(delta: float, player_pos: Vector3) -> Array:
	_elapsed += delta
	var picked: Array = []
	var remaining: Array[Dictionary] = []
	for drop: Dictionary in _drops:
		var pos := Vector2(float(drop["x"]), float(drop["z"]))
		var player_xz := Vector2(player_pos.x, player_pos.z)
		var dist := pos.distance_to(player_xz)
		var on_holdoff := _elapsed < float(drop["pickup_at"])
		if dist < PICKUP_RADIUS and not on_holdoff:
			picked.append({
				"item_id": String(drop["item_id"]),
				"count": int(drop["count"]),
				"position": Vector3(pos.x, float(drop["y"]), pos.y),
			})
			continue
		if dist < magnet_radius and dist > 0.001:
			pos += (player_xz - pos) / dist * magnet_speed * delta
			drop["x"] = pos.x
			drop["z"] = pos.y
		remaining.append(drop)
	var changed := remaining.size() != _drops.size()
	_drops = remaining
	if changed:
		_rebuild()
	_place()
	return picked


## Standing drops as plain rows for guard-collectors
## (batch 6): id + world position, no live references.
func snapshot() -> Array:
	var out: Array = []
	for drop: Dictionary in _drops:
		out.append({
			"id": String(drop["id"]),
			"item_id": String(drop["item_id"]),
			"count": int(drop["count"]),
			"x": float(drop["x"]), "z": float(drop["z"]),
			"y": float(drop["y"]),
		})
	return out


## Remove one drop by id (a guard-collector fetched it):
## returns the pickup row for main's pouch gain, {} if
## another collector reached it first.
func take(drop_id: String) -> Dictionary:
	for drop: Dictionary in _drops:
		if String(drop["id"]) == drop_id:
			_drops.erase(drop)
			_rebuild()
			return {
				"item_id": String(drop["item_id"]),
				"count": int(drop["count"]),
				"position": Vector3(float(drop["x"]),
					float(drop["y"]), float(drop["z"])),
			}
	return {}


## Save-ready snapshot of standing drops.
func to_dict() -> Dictionary:
	var out: Array = []
	for drop: Dictionary in _drops:
		out.append({
			"item_id": String(drop["item_id"]),
			"count": int(drop["count"]),
			"x": float(drop["x"]),
			"y": float(drop["y"]),
			"z": float(drop["z"]),
		})
	return {"drops": out}


## Restore standing drops from a save (slice 9): the
## ground remembers what fell on it. Holdoff does not
## persist — a loaded drop is simply there to pick up.
func from_dict(state: Dictionary) -> void:
	_drops.clear()
	var raw: Variant = state.get("drops", [])
	if raw is Array:
		for entry: Variant in raw:
			if not entry is Dictionary:
				continue
			var item_id := String(entry.get("item_id", ""))
			var count := int(entry.get("count", 0))
			if item_id.is_empty() or count <= 0:
				continue
			_drops.append({
				"id": "drop_" + str(_next_id),
				"item_id": item_id,
				"count": count,
				"x": float(entry.get("x", 0.0)),
				"z": float(entry.get("z", 0.0)),
				"y": float(entry.get("y", 0.0)),
				"phase": float(_next_id) * 1.37,
				"pickup_at": 0.0,
			})
			_next_id += 1
	_rebuild()
	_place()


func _mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var mesh: Mesh
	match kind:
		"sphere":
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 12
			sphere.rings = 6
			mesh = sphere
		"cone":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.5
			cone.height = 1.0
			cone.radial_segments = 8
			mesh = cone
		"cylinder":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 1.0
			cylinder.radial_segments = 10
			mesh = cylinder
		"torus":
			var torus := TorusMesh.new()
			torus.inner_radius = 0.36
			torus.outer_radius = 0.5
			mesh = torus
		_:
			var box := BoxMesh.new()
			box.size = Vector3.ONE
			mesh = box
	_meshes[kind] = mesh
	return mesh


## Rebuild shape buckets from the drop list (drops are few;
## a rebuild on spawn/pickup is cheaper than slot surgery).
func _rebuild() -> void:
	for key: String in _buckets.keys():
		(_buckets[key]["node"] as Node).queue_free()
	_buckets.clear()
	var by_shape: Dictionary = {}
	for drop: Dictionary in _drops:
		var def := BioForgeItemData.def_of(String(drop["item_id"]))
		var shape := String(def.get("drop_shape", "chunk"))
		if not by_shape.has(shape):
			by_shape[shape] = []
		by_shape[shape].append(drop)
	for shape: String in by_shape.keys():
		var dress: Array = SHAPE_DRESS.get(shape, SHAPE_DRESS["chunk"])
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = _mesh(String(dress[0]))
		multi.instance_count = by_shape[shape].size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = _material
		# Drops roam the whole loaded world; the mesh's own
		# AABB would cull every instance away from origin.
		node.custom_aabb = AABB(
			Vector3(-1000, -300, -1000), Vector3(2000, 600, 2000))
		add_child(node)
		_buckets[shape] = {"node": node, "multi": multi}
		var index := 0
		for drop: Dictionary in by_shape[shape]:
			var def := BioForgeItemData.def_of(String(drop["item_id"]))
			multi.set_instance_color(
				index, def.get("color", Color(0.6, 0.6, 0.6)))
			index += 1
	_place()


func _place() -> void:
	var cursors: Dictionary = {}
	for drop: Dictionary in _drops:
		var def := BioForgeItemData.def_of(String(drop["item_id"]))
		var shape := String(def.get("drop_shape", "chunk"))
		if not _buckets.has(shape):
			continue
		var dress: Array = SHAPE_DRESS.get(shape, SHAPE_DRESS["chunk"])
		var index := int(cursors.get(shape, 0))
		cursors[shape] = index + 1
		var bob := BOB_HEIGHT + sin(
			_elapsed * BOB_RATE + float(drop["phase"])) * BOB_AMPLITUDE
		var dress_basis := Basis(Vector3.BACK, float(dress[2]))
		dress_basis = dress_basis.scaled(dress[1])
		var origin := Vector3(
			float(drop["x"]), float(drop["y"]) + bob, float(drop["z"]))
		(_buckets[shape]["multi"] as MultiMesh) \
			.set_instance_transform(index, Transform3D(dress_basis, origin))
