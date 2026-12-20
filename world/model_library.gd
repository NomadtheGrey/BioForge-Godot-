class_name BioForgeModelLibrary
extends RefCounted
## Animated-model drop-in registry (2026-12-20).
##
## Keeper models from BioForge_Tools assets/ replace the
## web-primitive dress where we have them. Shipped GLBs
## carry no baked animation (animations: [] in forge,
## gauntlet, goggles — inventoried 2026-12-20); life is
## Godot-driven from authoritative state, same idiom as
## iris doors: forge chamber pulse here, door_open for
## iris when its bake lands, pod_open for storage.
##
## Models ride the repo as .glb.b64 text (the GitHub
## connector is UTF-8 only; split parts for the body
## cap) and load at runtime through GLTFDocument — no
## .import step, exports carry them as plain files.
## Missing/unreadable model -> null, and the caller
## falls back to primitive parts: dress is never a
## single point of failure.
##
## Registry row: files (b64 parts in order), scale
## (authored metres -> structure footprint), yaw.
## Numbers DRAFT until Adam's pin pass.

const MODELS := {
	# Weird Forge keeper (Tools assets/weird-forge,
	# split 38 deg, moss/leaves up, seam glow). Authored
	# 3.19 x 2.86 m footprint, 2.86 tall; forge obstacle
	# radius 1.15, primitive dress was plinth diameter
	# 2.0 — scale 0.62 seats it ~1.98 wide, 1.77 tall.
	# Game GLB decimated 2.70 MB -> 0.46 MB (ratio 0.12),
	# gzip+b64 split under the connector push cap.
	"bio_forge_station": {
		"files": [
			"res://assets/models/weird-forge.glb.gz.b64.1",
			"res://assets/models/weird-forge.glb.gz.b64.2",
			"res://assets/models/weird-forge.glb.gz.b64.3",
			"res://assets/models/weird-forge.glb.gz.b64.4",
		],
		"scale": 0.62,
		"yaw": 0.0,
		"pulse": true,
	},
}

static var _templates: Dictionary = {}


static func has_model(structure_type: String) -> bool:
	return MODELS.has(structure_type)


## A fresh node for the structure type, or null when
## unregistered/unloadable (caller keeps primitives).
static func instantiate(structure_type: String) -> Node3D:
	if not MODELS.has(structure_type):
		return null
	if not _templates.has(structure_type):
		_templates[structure_type] = _load_template(
			MODELS[structure_type]["files"])
	var template: Node3D = _templates[structure_type]
	if template == null:
		return null
	var node := template.duplicate() as Node3D
	node.name = "Model_" + structure_type
	var s := float(MODELS[structure_type]["scale"])
	node.scale = Vector3.ONE * s
	node.rotation.y = float(MODELS[structure_type]["yaw"])
	# Decimated game GLB lost the baked chamber light in
	# re-export; the library seats its own pulse light
	# (authored units, rides the node scale).
	if bool(MODELS[structure_type].get("pulse", false)):
		var light := OmniLight3D.new()
		light.name = "Forge_ChamberLight"
		light.position = Vector3(0.0, 1.8, 0.0)
		light.light_color = Color(1.0, 0.55, 0.25)
		light.light_energy = 1.6
		light.omni_range = 4.0
		node.add_child(light)
	return node


static func _load_template(files: Array) -> Node3D:
	var text := ""
	for path: String in files:
		if not FileAccess.file_exists(path):
			push_warning("model library: missing " + path)
			return null
		text += FileAccess.get_file_as_string(path).strip_edges()
	var packed := Marshalls.base64_to_raw(text)
	# Game-weight GLB rides gzip+b64 (decimated forge);
	# plain b64 still accepted when not gzipped.
	var bytes := packed
	if packed.size() > 2 and packed[0] == 0x1f \
			and packed[1] == 0x8b:
		bytes = packed.decompress_dynamic(
			-1, FileAccess.COMPRESSION_GZIP)
	if bytes.is_empty():
		push_warning("model library: empty decode")
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes, "", state) != OK:
		push_warning("model library: GLB parse failed")
		return null
	return doc.generate_scene(state) as Node3D


## Forge life: chamber light + whole-piece breathing,
## phase per structure id. Driven from _step_structures
## so pause/menu law matches every other grown organ.
static func step_model(
	node: Node3D, structure: Dictionary, elapsed: float
) -> void:
	if not is_instance_valid(node):
		return
	var row: Dictionary = MODELS.get(
		String(structure.get("type", "")), {})
	if not bool(row.get("pulse", false)):
		return
	var phase := BioForgeStructures.phase_for_id(
		String(structure.get("id", "")))
	var breath := 1.0 + 0.012 * sin(elapsed * 1.4 + phase * TAU)
	var s := float(row["scale"]) * breath
	node.scale = Vector3.ONE * s
	var light := node.find_child(
		"Forge_ChamberLight", true, false) as OmniLight3D
	if light != null:
		light.light_energy = 1.6 + 0.7 * (
			0.5 + 0.5 * sin(elapsed * 2.2 + phase * TAU))
