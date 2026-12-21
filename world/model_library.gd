class_name BioForgeModelLibrary
extends RefCounted
## Animated-model drop-in registry (2026-12-20).
##
## Keeper models from BioForge_Tools replace the
## web-primitive dress where we have them (Adam
## 2026-12-21: every accepted model shows in-game).
## Inventory: forge/pod/chitin/iris structure rows;
## gauntlet (viewmodel) + goggles (worn) are WORN_MODELS.
## Forge/gauntlet/goggles GLBs carry no baked animation;
## storage pod and iris door DO: pod_open
## (lid hinge + sac shape key, keyframed in the addon) and
## door_open (petal furl + membrane slit shape keys, baked
## 0..1 at export). Baked clips are scrubbed, never played
## free: authoritative state (door_open / pod_open, driven
## by proximity in model_dropin) sets the pose, so pause,
## co-op and save law stay single-sourced.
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
	# Weird Storage Pod #4 (woven nest + clam shell +
	# stomach sac). Authored 1.07 x 1.04 m, 1.14 tall;
	# primitive pod ~1.08 wide. Scale 1.15 DRAFT, tier
	# swell [1, 1.22, 1.45] mirrors primitive dress.
	# pod_open clip: lid hinge + sac mouth morph.
	"storage_pod": {
		"files": [
			"res://assets/models/weird-storage-pod.glb.gz.b64.1",
			"res://assets/models/weird-storage-pod.glb.gz.b64.2",
			"res://assets/models/weird-storage-pod.glb.gz.b64.3",
			"res://assets/models/weird-storage-pod.glb.gz.b64.4",
		],
		"scale": 1.15,
		"yaw": 0.0,
		"anim_state": "pod_open",
		"tier_scale": true,
	},
	# Assembled Iris Wall unit (Adam 2026-12-20): socket
	# wall panel 2.5x2.5 with CSG cutout + house iris +
	# Overgrowth tool only on the outer skin (PortalSkin)
	# + subtle glow sparkles, ONE GLB, floor origin.
	# Hand-rolled corner/ring vines and socket wall-vine
	# dress removed (Adam 2026-12-20).
	# Whole-assembly rule: every export carries wall +
	# iris + vines, manifest-verified (verify_assembly).
	# Scale 1.0: panel is authored at the wall standard,
	# no shrink. Skin decimated 134k -> 5k tris; petal/
	# membrane morphs carry door_open (30 weight clips,
	# scrubbed together).
	# Chitin-Glass Wall (Adam 2026-12-21): homestead
	# CHITIN_GLASS whole assembly — carapace frame +
	# membrane pane + glow veins both faces + moss +
	# climbing vines/caulk trim + corner posts, ONE GLB,
	# floor origin, bbox exactly 2.5 wide x 2.5 tall
	# (manifest-verified). Scale 1.0: authored at the
	# wall standard. Primitive dress in structures.gd
	# stands down; ghost keeps the primitive footprint.
	"chitin_glass_wall": {
		"files": [
			"res://assets/models/weird-chitin-wall.glb.gz.b64.1",
			"res://assets/models/weird-chitin-wall.glb.gz.b64.2",
		],
		"scale": 1.0,
		"yaw": 0.0,
	},
	"iris_slit_door": {
		"files": [
			"res://assets/models/weird-iris-door.glb.gz.b64.1",
			"res://assets/models/weird-iris-door.glb.gz.b64.2",
			"res://assets/models/weird-iris-door.glb.gz.b64.3",
			"res://assets/models/weird-iris-door.glb.gz.b64.4",
			"res://assets/models/weird-iris-door.glb.gz.b64.5",
			"res://assets/models/weird-iris-door.glb.gz.b64.6",
			"res://assets/models/weird-iris-door.glb.gz.b64.7",
			"res://assets/models/weird-iris-door.glb.gz.b64.8",
			"res://assets/models/weird-iris-door.glb.gz.b64.9",
			"res://assets/models/weird-iris-door.glb.gz.b64.10",
			"res://assets/models/weird-iris-door.glb.gz.b64.11",
			"res://assets/models/weird-iris-door.glb.gz.b64.12",
			"res://assets/models/weird-iris-door.glb.gz.b64.13",
			"res://assets/models/weird-iris-door.glb.gz.b64.14",
			"res://assets/models/weird-iris-door.glb.gz.b64.15",
			"res://assets/models/weird-iris-door.glb.gz.b64.16",
			"res://assets/models/weird-iris-door.glb.gz.b64.17",
			"res://assets/models/weird-iris-door.glb.gz.b64.18",
			"res://assets/models/weird-iris-door.glb.gz.b64.19",
			"res://assets/models/weird-iris-door.glb.gz.b64.20",
			"res://assets/models/weird-iris-door.glb.gz.b64.21",
			"res://assets/models/weird-iris-door.glb.gz.b64.22",
			"res://assets/models/weird-iris-door.glb.gz.b64.23",
			"res://assets/models/weird-iris-door.glb.gz.b64.24",
			"res://assets/models/weird-iris-door.glb.gz.b64.25",
			"res://assets/models/weird-iris-door.glb.gz.b64.26",
			"res://assets/models/weird-iris-door.glb.gz.b64.27"
		],
		"scale": 1.0,
		"yaw": 0.0,
		"anim_state": "door_open",
	},
}

# Worn keeper pieces (Adam 2026-12-21). Same whole-
# assembly GLB law, seated by their owners: gauntlet in
# the first-person viewmodel, goggles on co-op avatars.
# Gauntlet v1.6.2 amber/rust keeper (seam sewn), game
# GLB vertex-cluster decimated 150,580 -> 20,060 tris
# (4.65 MB -> 0.61 MB); authored 3.35 long, cuff -x,
# fingers +x, so the viewmodel scales/yaws it to seat.
# Goggles v0.1.2 A->B keeper, decimated 14,492 ->
# 7,900 tris; authored wearable 0.165 x 0.089 x 0.24 m.
const WORN_MODELS := {
	"weird_gauntlet": {
		"files": [
			"res://assets/models/weird-gauntlet.glb.gz.b64.1",
			"res://assets/models/weird-gauntlet.glb.gz.b64.2",
			"res://assets/models/weird-gauntlet.glb.gz.b64.3",
			"res://assets/models/weird-gauntlet.glb.gz.b64.4",
			"res://assets/models/weird-gauntlet.glb.gz.b64.5",
			"res://assets/models/weird-gauntlet.glb.gz.b64.6",
			"res://assets/models/weird-gauntlet.glb.gz.b64.7",
			"res://assets/models/weird-gauntlet.glb.gz.b64.8",
		],
	},
	"weird_goggles": {
		"files": [
			"res://assets/models/weird-goggles.glb.gz.b64.1",
			"res://assets/models/weird-goggles.glb.gz.b64.2",
		],
	},
}

static var _templates: Dictionary = {}


## A fresh worn-piece node, or null when unloadable
## (caller keeps primitive dress). Seating (scale/yaw/
## position) is the owner's row, not the library's.
static func instantiate_worn(piece_id: String) -> Node3D:
	if not WORN_MODELS.has(piece_id):
		return null
	var key := "worn:" + piece_id
	if not _templates.has(key):
		_templates[key] = _load_template(
			WORN_MODELS[piece_id]["files"])
	var template: Node3D = _templates[key]
	if template == null:
		return null
	var node := template.duplicate() as Node3D
	node.name = "Model_" + piece_id
	return node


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
	# Baked clips scrub from state; never autoplay.
	var player := node.find_child(
		"AnimationPlayer", true, false) as AnimationPlayer
	if player != null:
		node.set_meta("anim_player", player)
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


## Model life, driven from model_dropin so pause/menu
## law matches every other grown organ. Forge: chamber
## pulse + breathing. Animated kinds: scrub every baked
## clip to the authoritative 0..1 state (door_open /
## pod_open); tier swell for storage mirrors primitives.
static func step_model(
	node: Node3D, structure: Dictionary, elapsed: float
) -> void:
	if not is_instance_valid(node):
		return
	var row: Dictionary = MODELS.get(
		String(structure.get("type", "")), {})
	if row.is_empty():
		return
	if bool(row.get("tier_scale", false)):
		var tier := clampi(int(BioForgeStorage
			.contents_of(structure).get("tier", 1)), 1, 3)
		var swell: float = [1.0, 1.22, 1.45][tier - 1]
		node.scale = Vector3.ONE * float(row["scale"]) * swell
	var state_key := String(row.get("anim_state", ""))
	if not state_key.is_empty():
		scrub(node, clampf(
			float(structure.get(state_key, 0.0)), 0.0, 1.0))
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


## Pose every baked clip at t01 of its length. Export
## emits one clip per animated object (petals, membrane,
## lid, sac); scrubbing all keeps the overlapping timers
## the addons authored. Returns clips posed (test seam).
static func scrub(node: Node3D, t01: float) -> int:
	var player: AnimationPlayer = node.get_meta(
		"anim_player", null)
	if player == null:
		player = node.find_child(
			"AnimationPlayer", true, false) as AnimationPlayer
		if player == null:
			return 0
		node.set_meta("anim_player", player)
	var posed := 0
	for anim_name: StringName in player.get_animation_list():
		var anim := player.get_animation(anim_name)
		if anim == null or anim.length <= 0.0:
			continue
		player.play(anim_name)
		player.seek(t01 * anim.length, true)
		player.pause()
		posed += 1
	return posed


## Test seam: baked clip names on a model node.
static func animation_names(node: Node3D) -> Array:
	var player := node.find_child(
		"AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		return []
	return Array(player.get_animation_list())
