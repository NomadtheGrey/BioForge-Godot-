class_name BioForgeWorldView
extends Node3D
## Renderer and wander simulation for conversion slice 2.
##
## BioForgeWorldGen owns the dealt facts. This view turns those
## facts into primitive meshes and advances creature wander state;
## it does not deal species or invent census numbers. Wander keeps
## the web shape from src/hooks/useWorldEntities.ts: targets are
## re-rolled within a 12 m square, arrival is 0.4 m, and pauses
## separate walks. Pause durations and zone-bound clamping are
## DRAFT conversion adaptations for the loaded-zone simulation.
##
## Zone record shape: {data:Dictionary, node:Node3D,
##   creatures:Array[Dictionary]}
## Creature record shape: {entity:Dictionary, node:Node3D,
##   local_position:Vector2, target:Vector2, pause:float,
##   phase:float, rng:RandomNumberGenerator}

const LOAD_RADIUS := 1 # DRAFT: home plus immediate neighbors (3x3)
const WANDER_RADIUS := 12.0
const WANDER_ARRIVAL := 0.4
const WANDER_LIMIT := 46.0 # DRAFT zone-bound margin
const ORBIT_RADIUS := 36.0 # DRAFT slice-2 composed view
const ORBIT_HEIGHT := 24.0 # DRAFT slice-2 composed view
const ORBIT_SPEED := 0.035 # DRAFT radians per second

var world_seed: String = BioForgeWorldGen.DEFAULT_WORLD_SEED
var orbit_enabled := true

var _camera: Camera3D
var _zones: Dictionary = {}
var _materials: Dictionary = {}
var _orbit_angle := 0.65
var _elapsed := 0.0


func setup(seed_value: String, camera: Camera3D) -> void:
	world_seed = seed_value
	_camera = camera
	ensure_zones_around(Vector2i.ZERO)
	if orbit_enabled:
		_update_orbit(0.0)


func ensure_zones_around(center: Vector2i) -> void:
	var wanted: Dictionary = {}
	for dx in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
		for dz in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
			var coords := center + Vector2i(dx, dz)
			wanted[_zone_key(coords)] = coords
	for key: String in _zones.keys():
		if wanted.has(key):
			continue
		var record: Dictionary = _zones[key]
		var node: Node3D = record["node"]
		node.queue_free()
		_zones.erase(key)
	for key: String in wanted.keys():
		if _zones.has(key):
			continue
		_build_zone(wanted[key])


func zone_count() -> int:
	return _zones.size()


func creature_count() -> int:
	var total := 0
	for record: Dictionary in _zones.values():
		var creatures: Array = record["creatures"]
		total += creatures.size()
	return total


func creature_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for record: Dictionary in _zones.values():
		for creature: Dictionary in record["creatures"]:
			var node: Node3D = creature["node"]
			positions.append(node.global_position)
	return positions


func zone_data(coords: Vector2i) -> Dictionary:
	var record: Dictionary = _zones.get(_zone_key(coords), {})
	if record.is_empty():
		return {}
	return record["data"]


func _process(delta: float) -> void:
	step_simulation(delta)
	if orbit_enabled:
		_update_orbit(delta)


func step_simulation(delta: float) -> void:
	_elapsed += delta
	for record: Dictionary in _zones.values():
		var data: Dictionary = record["data"]
		var coords: Vector2i = data["coords"]
		for creature: Dictionary in record["creatures"]:
			_step_creature(creature, coords, delta)


func _step_creature(creature: Dictionary, coords: Vector2i, delta: float) -> void:
	var rng: RandomNumberGenerator = creature["rng"]
	var pause: float = creature["pause"]
	if pause > 0.0:
		creature["pause"] = maxf(0.0, pause - delta)
		_place_creature(creature, coords, false)
		return

	var position: Vector2 = creature["local_position"]
	var target: Vector2 = creature["target"]
	var to_target := target - position
	var distance := to_target.length()
	if distance <= WANDER_ARRIVAL:
		creature["pause"] = rng.randf_range(1.0, 4.0) # DRAFT pause
		creature["target"] = _clamp_wander(position + Vector2(
			rng.randf_range(-WANDER_RADIUS * 0.5, WANDER_RADIUS * 0.5),
			rng.randf_range(-WANDER_RADIUS * 0.5, WANDER_RADIUS * 0.5)
		))
		_place_creature(creature, coords, false)
		return

	var entity: Dictionary = creature["entity"]
	var speed: float = entity["speed"]
	var step := minf(distance, speed * delta)
	position += to_target.normalized() * step
	creature["local_position"] = _clamp_wander(position)
	var node: Node3D = creature["node"]
	node.rotation.y = atan2(to_target.x, to_target.y)
	_place_creature(creature, coords, true)


func _place_creature(creature: Dictionary, coords: Vector2i, moving: bool) -> void:
	var node: Node3D = creature["node"]
	var local_position: Vector2 = creature["local_position"]
	var phase: float = creature["phase"]
	var bob := 0.0
	if moving:
		bob = absf(sin(_elapsed * 7.0 + phase)) * 0.05 # DRAFT gait bob
	node.global_position = BioForgeWorldGen.zone_center(coords) + Vector3(
		local_position.x,
		bob,
		local_position.y
	)


func _clamp_wander(position: Vector2) -> Vector2:
	return Vector2(
		clampf(position.x, -WANDER_LIMIT, WANDER_LIMIT),
		clampf(position.y, -WANDER_LIMIT, WANDER_LIMIT)
	)


func _update_orbit(delta: float) -> void:
	if _camera == null:
		return
	_orbit_angle += delta * ORBIT_SPEED
	_camera.global_position = Vector3(
		sin(_orbit_angle) * ORBIT_RADIUS,
		ORBIT_HEIGHT,
		cos(_orbit_angle) * ORBIT_RADIUS
	)
	_camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)


func _build_zone(coords: Vector2i) -> void:
	var data := BioForgeWorldGen.generate_zone(world_seed, coords)
	var zone_node := Node3D.new()
	zone_node.name = "Zone_" + str(coords.x) + "_" + str(coords.y)
	zone_node.position = BioForgeWorldGen.zone_center(coords)
	add_child(zone_node)
	_build_ground(zone_node, data)
	_build_decor(zone_node, data)
	for entity: Dictionary in data["flora"]:
		zone_node.add_child(_build_flora(entity))

	var creatures: Array[Dictionary] = []
	for entity: Dictionary in data["fauna"]:
		var node := _build_creature(entity)
		zone_node.add_child(node)
		var local_position: Vector2 = entity["local_position"]
		var rng := RandomNumberGenerator.new()
		rng.seed = BioForgeWorldGen.hash_text(
			world_seed + ":wander:" + str(coords.x) + "," + str(coords.y) + ":" + String(entity["id"])
		)
		var creature := {
			"entity": entity,
			"node": node,
			"local_position": local_position,
			"target": _clamp_wander(local_position + Vector2(
				rng.randf_range(-6.0, 6.0),
				rng.randf_range(-6.0, 6.0)
			)),
			"pause": rng.randf_range(0.0, 2.0),
			"phase": rng.randf_range(0.0, TAU),
			"rng": rng,
		}
		creatures.append(creature)
		node.rotation.y = float(entity["rotation"])
		_place_creature(creature, coords, false)

	_zones[_zone_key(coords)] = {
		"data": data,
		"node": zone_node,
		"creatures": creatures,
	}


func _build_ground(parent: Node3D, data: Dictionary) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(BioForgeWorldGen.ZONE_SIZE, BioForgeWorldGen.ZONE_SIZE)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = mesh
	ground.material_override = _material(data["ground_color"])
	parent.add_child(ground)

	# Slice 3 collision is plain and honest: one flat ground body
	# per zone, top surface at y=0. Flora stays non-solid.
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(BioForgeWorldGen.ZONE_SIZE, 1.0, BioForgeWorldGen.ZONE_SIZE)
	collision.shape = shape
	collision.position.y = -0.5
	body.add_child(collision)
	parent.add_child(body)

	# Low corner posts make the 100 m zone grid legible from the
	# slice-2 orbit without pretending to be a fence or a wall.
	for corner: Vector2 in [
		Vector2(-49.0, -49.0), Vector2(49.0, -49.0),
		Vector2(-49.0, 49.0), Vector2(49.0, 49.0),
	]:
		var post_mesh := CylinderMesh.new()
		post_mesh.top_radius = 0.16
		post_mesh.bottom_radius = 0.22
		post_mesh.height = 1.4
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = _material(Color(0.45, 0.34, 0.22))
		post.position = Vector3(corner.x, 0.7, corner.y)
		parent.add_child(post)


func _build_decor(parent: Node3D, data: Dictionary) -> void:
	var grass_mesh := CylinderMesh.new()
	grass_mesh.top_radius = 0.0
	grass_mesh.bottom_radius = 0.22
	grass_mesh.height = 0.75
	grass_mesh.radial_segments = 6
	parent.add_child(_multi_mesh(grass_mesh, data["grass"], 0.36))

	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.13
	flower_mesh.height = 0.26
	flower_mesh.radial_segments = 8
	flower_mesh.rings = 4
	parent.add_child(_multi_mesh(flower_mesh, data["flowers"], 0.42))


func _multi_mesh(mesh: Mesh, items: Array, y_offset: float) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = items.size()
	for index in range(items.size()):
		var item: Dictionary = items[index]
		var local_position: Vector2 = item["local_position"]
		var basis := Basis(Vector3.UP, float(item["rotation"])).scaled(
			Vector3.ONE * float(item["scale"])
		)
		multi.set_instance_transform(
			index,
			Transform3D(basis, Vector3(local_position.x, y_offset, local_position.y))
		)
		multi.set_instance_color(index, item["color"])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = _material(Color.WHITE)
	return instance


func _build_flora(entity: Dictionary) -> Node3D:
	var def: Dictionary = entity["def"]
	var root := Node3D.new()
	root.name = String(entity["name"])
	var local_position: Vector2 = entity["local_position"]
	root.position = Vector3(local_position.x, 0.0, local_position.y)
	root.rotation.y = float(entity["rotation"])
	root.scale = Vector3.ONE * float(entity["scale"])

	var stem_height: float = def["stem_height"]
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.07
	stem_mesh.bottom_radius = 0.13
	stem_mesh.height = stem_height
	stem_mesh.radial_segments = 7
	var stem := MeshInstance3D.new()
	stem.mesh = stem_mesh
	stem.material_override = _material(def["stem_color"])
	stem.position.y = stem_height * 0.5
	root.add_child(stem)

	var crown_scale: Vector3 = def["crown_scale"]
	var form := String(def["form"])
	if form == "fern":
		for index in range(6):
			var frond_mesh := CylinderMesh.new()
			frond_mesh.top_radius = 0.0
			frond_mesh.bottom_radius = 0.09
			frond_mesh.height = 1.15
			frond_mesh.radial_segments = 5
			var frond := MeshInstance3D.new()
			frond.mesh = frond_mesh
			frond.material_override = _material(def["crown_color"])
			var angle := TAU * float(index) / 6.0
			frond.position = Vector3(cos(angle) * 0.28, stem_height + 0.28, sin(angle) * 0.28)
			frond.rotation = Vector3(sin(angle) * 0.75, 0.0, -cos(angle) * 0.75)
			root.add_child(frond)
		return root
	if form == "trap":
		for side in [-1.0, 1.0]:
			var jaw_mesh := BoxMesh.new()
			jaw_mesh.size = crown_scale
			var jaw := MeshInstance3D.new()
			jaw.mesh = jaw_mesh
			jaw.material_override = _material(def["crown_color"])
			jaw.position = Vector3(0.0, stem_height + 0.18, side * 0.24)
			jaw.rotation.x = side * 0.42
			root.add_child(jaw)
		return root

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 0.5
	crown_mesh.height = 1.0
	crown_mesh.radial_segments = 12
	crown_mesh.rings = 6
	var crown := MeshInstance3D.new()
	crown.mesh = crown_mesh
	crown.material_override = _material(def["crown_color"])
	crown.scale = crown_scale * 2.0
	crown.position.y = stem_height + crown_scale.y * 0.55
	root.add_child(crown)
	return root


func _build_creature(entity: Dictionary) -> Node3D:
	var def: Dictionary = entity["def"]
	var root := Node3D.new()
	root.name = String(entity["name"])
	root.scale = Vector3.ONE * float(entity["scale"])
	var body_scale: Vector3 = def["body_scale"]
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.5
	body_mesh.height = 1.0
	body_mesh.radial_segments = 14
	body_mesh.rings = 8
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.material_override = _material(def["body_color"])
	body.scale = body_scale * 2.0
	body.position.y = body_scale.y + 0.28
	root.add_child(body)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.5
	head_mesh.height = 1.0
	head_mesh.radial_segments = 12
	head_mesh.rings = 6
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.material_override = _material(def["accent_color"])
	head.scale = Vector3(body_scale.x, body_scale.y, body_scale.x) * 1.15
	head.position = Vector3(0.0, body_scale.y + 0.48, body_scale.z + 0.18)
	root.add_child(head)

	var leg_count: int = def["leg_count"]
	for index in range(leg_count):
		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.055
		leg_mesh.bottom_radius = 0.07
		leg_mesh.height = 0.55
		leg_mesh.radial_segments = 6
		var leg := MeshInstance3D.new()
		leg.mesh = leg_mesh
		leg.material_override = _material(def["accent_color"])
		var side := -1.0
		if index % 2 == 1:
			side = 1.0
		var row := float(index / 2)
		var rows := maxf(1.0, float((leg_count + 1) / 2))
		var z := lerpf(-body_scale.z * 0.65, body_scale.z * 0.65, row / maxf(1.0, rows - 1.0))
		if rows <= 1.0:
			z = 0.0
		leg.position = Vector3(side * body_scale.x * 0.72, 0.28, z)
		root.add_child(leg)

	_build_feature(root, def, body_scale)
	return root


func _build_feature(root: Node3D, def: Dictionary, body_scale: Vector3) -> void:
	var feature := String(def["feature"])
	if feature == "puff":
		var halo_mesh := TorusMesh.new()
		halo_mesh.inner_radius = 0.34
		halo_mesh.outer_radius = 0.46
		var halo := MeshInstance3D.new()
		halo.mesh = halo_mesh
		halo.material_override = _material(def["accent_color"])
		halo.position.y = body_scale.y * 2.0 + 0.42
		halo.rotation.x = PI * 0.5
		root.add_child(halo)
		return
	if feature == "ears" or feature == "horns":
		for side in [-1.0, 1.0]:
			var ear_mesh := CylinderMesh.new()
			ear_mesh.top_radius = 0.0
			ear_mesh.bottom_radius = 0.11
			ear_mesh.height = 0.42
			ear_mesh.radial_segments = 6
			var ear := MeshInstance3D.new()
			ear.mesh = ear_mesh
			ear.material_override = _material(def["accent_color"])
			ear.position = Vector3(
				side * body_scale.x * 0.55,
				body_scale.y * 2.0 + 0.35,
				body_scale.z + 0.12
			)
			ear.rotation.z = -side * 0.35
			root.add_child(ear)
		return
	if feature == "spikes" or feature == "shell" or feature == "broad_back":
		var crest_mesh := BoxMesh.new()
		crest_mesh.size = Vector3(body_scale.x * 1.25, 0.18, body_scale.z * 1.45)
		var crest := MeshInstance3D.new()
		crest.mesh = crest_mesh
		crest.material_override = _material(def["accent_color"])
		crest.position.y = body_scale.y * 2.0 + 0.32
		root.add_child(crest)
		return
	if feature == "beak":
		var beak_mesh := CylinderMesh.new()
		beak_mesh.top_radius = 0.0
		beak_mesh.bottom_radius = 0.13
		beak_mesh.height = 0.42
		beak_mesh.radial_segments = 6
		var beak := MeshInstance3D.new()
		beak.mesh = beak_mesh
		beak.material_override = _material(def["accent_color"])
		beak.position = Vector3(0.0, body_scale.y + 0.48, body_scale.z + 0.55)
		beak.rotation.x = PI * 0.5
		root.add_child(beak)
		return
	if feature == "hopper":
		for side in [-1.0, 1.0]:
			var wing_mesh := BoxMesh.new()
			wing_mesh.size = Vector3(0.72, 0.05, 0.34)
			var wing := MeshInstance3D.new()
			wing.mesh = wing_mesh
			wing.material_override = _material(def["accent_color"])
			wing.position = Vector3(side * 0.48, body_scale.y + 0.55, -0.05)
			wing.rotation.z = side * 0.35
			root.add_child(wing)


func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	_materials[key] = material
	return material


func _zone_key(coords: Vector2i) -> String:
	return str(coords.x) + "," + str(coords.y)
