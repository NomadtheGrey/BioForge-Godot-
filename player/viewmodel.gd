class_name BioForgeViewmodel
extends Node3D
## First-person viewmodel (parity fidelity, 2026-12-20).
## The gauntlet arm is the keeper GLB (2026-12-21);
## tool heads / Left Hand remain web-primitive rows.
##
## The gauntlet hand and its tool head ride low-right in
## front of the camera; the Left Hand (shield ladder /
## lantern) rides low-left and raises to a braced wall.
## Tool heads are data rows of primitive parts — a new
## tool or weapon is a row, not a branch. No machines:
## everything here is grown dress, same idiom as web.
##
## Motion is web's: idle sway, walk bob, use thrust-and-
## dip, shield raise lerp at speed 8. Look-sway (the hand
## lagging a turn) is a DRAFT addition web does not have;
## it is small and settles fast. Numbers DRAFT until
## Adam's pin pass, positions web-verbatim.
##
## Main owns the wiring: which tool is drawn, what the
## Left Hand holds, whether a menu stands open (menus
## hide the hands — a panel is not a place for a gauntlet
## to wave through), and when a use lands. This node
## only dresses and moves. Materials ignore depth so the
## hands never clip into a wall the player faces; shadow
## casting is off (a hand shadow with no body is a lie).

# Web root seat: low-right, in front of the eye.
const ROOT_POS := Vector3(0.3, -0.28, -0.58)
const LEFT_CARRY := Vector3(-0.38, -0.3, -0.5)
const RAISE_SPEED := 8.0 # web updateShieldRaise

var current_tool := "harvest_glove"
var left_hand_item := ""
var menu_hidden := false

var color_scheme := "amber_rust"
var _scheme: Dictionary = {}
var _arm: Node3D
var _root: Node3D
var _tool_holder: Node3D
var _tool_nodes: Dictionary = {}
var _left_arm: Node3D
var _left_dress: Node3D
var _hologram: MeshInstance3D
var _idle_time := 0.0
var _walk_time := 0.0
var _use_time := -1.0 # <0 idle; 0..1 thrust progress
var _raise_t := 0.0
var _left_key := ""
var _sway := Vector2.ZERO
var _materials: Dictionary = {}
# Gauntlet vein pulse (2026-12-20): the scheme vein
# material breathes on the heart double-thump; base
# glow is the preset's, pulse rides on top. Numbers
# DRAFT until Adam's pin pass.
var _vein_material: ShaderMaterial
var _vein_base_glow := 0.9
var _vein_emission := 0.0
var _pulse_value := 0.0


func _ready() -> void:
	_root = Node3D.new()
	_root.name = "GauntletRoot"
	_root.position = ROOT_POS
	add_child(_root)
	_scheme = BioForgeSettings.scheme_row(color_scheme)
	_arm = _build_arm()
	_root.add_child(_arm)
	_tool_holder = Node3D.new()
	_root.add_child(_tool_holder)
	for tool_id: String in TOOL_HEADS.keys():
		var head := _build_parts(TOOL_HEADS[tool_id])
		head.visible = tool_id == current_tool
		_tool_holder.add_child(head)
		_tool_nodes[tool_id] = head
		if tool_id == "builder":
			_hologram = head.get_child(head.get_child_count() - 1)
	_left_arm = Node3D.new()
	_left_arm.name = "LeftHand"
	# Web: the left arm is a child of the gauntlet root,
	# so its carry seat is root-relative — here the
	# offset is folded in (same final seat).
	_left_arm.position = ROOT_POS + LEFT_CARRY
	_left_arm.visible = false
	add_child(_left_arm)


## Player colour scheme (Options presets): rebuild only
## the gauntlet arm dress; tool heads keep their own
## grown colours. Unknown ids keep the current scheme.
func set_color_scheme(scheme_id: String) -> bool:
	var row := BioForgeSettings.scheme_row(scheme_id)
	if row == {}:
		return false
	color_scheme = scheme_id
	_scheme = row
	if _root != null and _arm != null:
		_root.remove_child(_arm)
		_arm.queue_free()
		_arm = _build_arm()
		_root.add_child(_arm)
		_root.move_child(_arm, 0)
	return true


## Test/diagnostic read: resolved dress colour for a role.
func scheme_color(role: String) -> String:
	return String(_scheme.get(role, ""))


## Draw a tool head (web setTool). Unknown ids keep the
## bare gauntlet — a slot with no head is still a hand.
func set_tool(tool_id: String) -> void:
	current_tool = tool_id
	for key: String in _tool_nodes.keys():
		_tool_nodes[key].visible = key == tool_id


## The striker's grown weapon face: recolor/reshow the
## thorn row by weapon id (web setStriker silhouettes,
## simplified to per-weapon part rows).
func set_striker_weapon(weapon_id: String) -> void:
	var old: Node = _tool_nodes.get("striker")
	if old != null:
		_tool_holder.remove_child(old)
		old.queue_free()
	var rows: Array = STRIKER_HEADS.get(
		weapon_id, STRIKER_HEADS["briar_barb"])
	var head := _build_parts(rows)
	head.visible = current_tool == "striker"
	_tool_holder.add_child(head)
	_tool_nodes["striker"] = head


## Left Hand dress: "" bare (hidden), the lantern, or a
## shield by tier (web setLeftHandShield; graft spikes
## ride the row when grafted).
func set_left_hand(item_id: String, tier: int, grafted: bool) -> void:
	var key := item_id + "|" + str(tier) + "|" + str(grafted)
	if key == _left_key:
		return
	_left_key = key
	left_hand_item = item_id
	if _left_dress != null:
		_left_arm.remove_child(_left_dress)
		_left_dress.queue_free()
		_left_dress = null
	if item_id.is_empty():
		_left_arm.visible = false
		return
	var rows: Array
	if item_id == "hand_lantern_fern":
		rows = LANTERN_ROWS
	else:
		rows = _shield_rows(tier, grafted)
	_left_dress = _build_parts(rows)
	_left_arm.add_child(_left_dress)
	_left_arm.visible = not menu_hidden


## A use just landed (web triggerAction): thrust + dip.
func trigger_use() -> void:
	_use_time = 0.0


## Menus hide the hands. Main calls this every frame
## with its panel read; cheap when unchanged.
func set_menu_hidden(hidden: bool) -> void:
	if hidden == menu_hidden:
		return
	menu_hidden = hidden
	visible = not hidden


## Per-frame dress motion. moving: stride bob; raised:
## Left Hand brace; look_delta: radians turned this
## frame (sway lag, DRAFT).
func step(
	delta: float, moving: bool, raised: bool,
	look_delta: Vector2 = Vector2.ZERO
) -> void:
	if menu_hidden:
		return
	_idle_time += delta * 2.0
	if moving:
		_walk_time += delta * 10.0
	# Sway lag: the hand trails a turn, then settles.
	_sway = _sway.lerp(
		Vector2(clampf(-look_delta.x, -0.06, 0.06),
			clampf(look_delta.y, -0.04, 0.04)),
		minf(1.0, delta * 10.0))
	var pos := ROOT_POS
	pos.x += sin(_idle_time * 0.5) * 0.008 + _sway.x
	pos.y += cos(_idle_time) * 0.006 + _sway.y
	if moving:
		pos.x += cos(_walk_time * 0.5) * 0.018
		pos.y += absf(sin(_walk_time)) * 0.025
	if _use_time >= 0.0:
		_use_time += delta * 6.0
		if _use_time < 1.0:
			var progress := sin(_use_time * PI)
			pos.z += progress * 0.09 # web thrust (toward eye
			pos.y -= progress * 0.03 # then dip; sign web's)
		if _use_time >= 1.0:
			_use_time = -1.0
	_root.position = pos
	_step_pulse()
	if _hologram != null and current_tool == "builder":
		_hologram.rotation.y += delta * 2.0
		_hologram.rotation.x += delta * 1.5
	# Left Hand raise (web updateShieldRaise verbatim):
	# carry low-left tilted, braced centered face-forward.
	var target := 1.0 if raised else 0.0
	_raise_t += signf(target - _raise_t) * minf(
		absf(target - _raise_t), delta * RAISE_SPEED)
	var t := _raise_t
	_left_arm.position = ROOT_POS + Vector3(
		-0.38 + t * 0.14, -0.3 + t * 0.1, -0.5 - t * 0.12)
	_left_arm.rotation = Vector3(
		-0.35 + t * 0.35, 0.5 - t * 0.5, 0.12)
	_left_arm.visible = _left_dress != null


## Test/diagnostic read: where the gauntlet root sits.
func root_offset() -> Vector3:
	return _root.position


func raise_amount() -> float:
	return _raise_t


func use_active() -> bool:
	return _use_time >= 0.0


## Vein pulse: heart double-thump (structures law,
## 1.1 s period) swelling vein emission; a use thrust
## flashes it brighter, then it settles.
func _step_pulse() -> void:
	_pulse_value = BioForgeStructures.pulse_heartbeat(
		_idle_time * 0.5, 1.1, 0.0)
	var flash := 0.0
	if _use_time >= 0.0 and _use_time < 1.0:
		flash = sin(_use_time * PI) * 0.8
	_vein_emission = _vein_base_glow * \
		(0.7 + 0.6 * _pulse_value + flash)
	if _vein_material != null:
		_vein_material.set_shader_parameter(
			"pulse_glow", _vein_emission)


## Test seams: pulse phase value and live vein emission.
func pulse_value() -> float:
	return _pulse_value


## Test seam: keeper GLB seated (not primitive arm).
func gauntlet_model_present() -> bool:
	return _arm != null and _arm.name == "GauntletModel"


func vein_emission() -> float:
	return _vein_emission


# ---- Dress: part rows -------------------------------------
# Row: [shape, size:Vector3, pos:Vector3, color:html,
#       emissive_strength, rot:Vector3]
# Shapes: box, sphere, cylinder, cone, torus — unit
# primitives scaled by size, the body-builder idiom.

# Dress roles, resolved through the chosen colour scheme
# preset (shell / vein / scale / bone). Literal hex rows
# (tool heads) pass through unchanged.
const SHELL := "shell"
const VEIN := "vein"
const SCALE := "scale"
const BONE := "bone"

const ARM_ROWS := [
	# Forearm, wrist cuff, palm, knuckle strip (web
	# setupArmAndHands, scheme shell + glowing veins).
	["cylinder", Vector3(0.15, 0.45, 0.15),
		Vector3(0.05, -0.1, 0.2), SHELL, 0.0,
		Vector3(PI / 2.3, 0, -0.25)],
	["torus", Vector3(0.16, 0.16, 0.03),
		Vector3(0.03, -0.04, 0.08), VEIN, 0.9,
		Vector3(PI / 2.3, 0, 0)],
	["box", Vector3(0.09, 0.05, 0.12),
		Vector3(0.02, -0.01, -0.02), SHELL, 0.0,
		Vector3.ZERO],
	["box", Vector3(0.08, 0.015, 0.02),
		Vector3(0.02, 0.02, -0.04), VEIN, 0.9,
		Vector3.ZERO],
	# Cuff scales + bone rib (direction C dress): scheme
	# scale/bone roles, so presets read at a glance.
	["box", Vector3(0.09, 0.02, 0.07),
		Vector3(-0.03, 0.03, 0.10), SCALE, 0.0,
		Vector3(0.5, 0.2, -0.3)],
	["box", Vector3(0.09, 0.02, 0.07),
		Vector3(0.05, 0.05, 0.13), SCALE, 0.0,
		Vector3(0.5, -0.2, 0.3)],
	["torus", Vector3(0.17, 0.17, 0.025),
		Vector3(0.04, -0.06, 0.14), BONE, 0.0,
		Vector3(PI / 2.3, 0, 0)],
]

const TOOL_HEADS := {
	"harvest_glove": [
		["sphere", Vector3(0.032, 0.032, 0.032),
			Vector3(-0.01, -0.035, -0.15), "2dd4bf", 1.2,
			Vector3.ZERO],
		["sphere", Vector3(0.032, 0.032, 0.032),
			Vector3(0.02, -0.035, -0.15), "2dd4bf", 1.2,
			Vector3.ZERO],
		["sphere", Vector3(0.032, 0.032, 0.032),
			Vector3(0.05, -0.035, -0.15), "2dd4bf", 1.2,
			Vector3.ZERO],
	],
	"bio_scanner": [
		["box", Vector3(0.12, 0.06, 0.16),
			Vector3(0.02, 0.04, -0.1), "1e293b", 0.0,
			Vector3.ZERO],
		["box", Vector3(0.09, 0.01, 0.09),
			Vector3(0.02, 0.08, -0.07), "38bdf8", 0.8,
			Vector3(-PI / 4, 0, 0)],
	],
	"planter_trowel": [
		["cone", Vector3(0.12, 0.18, 0.12),
			Vector3(0.02, 0.01, -0.16), "e2e8f0", 0.0,
			Vector3(PI / 2, 0, 0)],
		["sphere", Vector3(0.056, 0.056, 0.056),
			Vector3(0.02, 0.04, -0.08), "4ade80", 1.0,
			Vector3.ZERO],
	],
	"solvent_sprayer": [
		["cylinder", Vector3(0.07, 0.16, 0.07),
			Vector3(0.02, 0.02, -0.09), "0284c7", 0.0,
			Vector3(PI / 2.2, 0, 0)],
		["cone", Vector3(0.05, 0.08, 0.05),
			Vector3(0.02, 0.03, -0.19), "f43f5e", 0.7,
			Vector3(-PI / 2, 0, 0)],
	],
	"taming_lure": [
		["cylinder", Vector3(0.024, 0.22, 0.024),
			Vector3(0.02, 0.02, -0.12), "1e3a34", 0.0,
			Vector3(PI / 2.2, 0, 0)],
		["sphere", Vector3(0.07, 0.07, 0.07),
			Vector3(0.02, 0.04, -0.22), "f59e0b", 1.1,
			Vector3.ZERO],
	],
	"builder": [
		["cylinder", Vector3(0.11, 0.04, 0.11),
			Vector3(0.02, 0.03, -0.06), "334155", 0.0,
			Vector3.ZERO],
		# Hologram cube last: step() spins it.
		["box", Vector3(0.06, 0.06, 0.06),
			Vector3(0.02, 0.1, -0.1), "a855f7", 0.9,
			Vector3.ZERO],
	],
	"striker": [
		["cone", Vector3(0.04, 0.17, 0.04),
			Vector3(0.02, 0.02, -0.17), "65a30d", 0.0,
			Vector3(-PI / 2, 0, 0)],
		["sphere", Vector3(0.064, 0.064, 0.064),
			Vector3(0.02, 0.01, -0.09), "b45309", 0.0,
			Vector3.ZERO],
	],
}

# Web setStriker silhouettes, simplified rows.
const STRIKER_HEADS := {
	"briar_barb": [
		["cone", Vector3(0.04, 0.17, 0.04),
			Vector3(0.02, 0.02, -0.17), "65a30d", 0.0,
			Vector3(-PI / 2, 0, 0)],
		["sphere", Vector3(0.064, 0.064, 0.064),
			Vector3(0.02, 0.01, -0.09), "b45309", 0.0,
			Vector3.ZERO],
	],
	"spit_pod": [
		["sphere", Vector3(0.09, 0.076, 0.12),
			Vector3(0.02, 0.03, -0.1), "4ade80", 0.25,
			Vector3.ZERO],
		["cone", Vector3(0.032, 0.05, 0.032),
			Vector3(0.02, 0.03, -0.17), "166534", 0.0,
			Vector3(-PI / 2, 0, 0)],
	],
	"chitin_fang": [
		["cone", Vector3(0.052, 0.13, 0.052),
			Vector3(0.02, 0.02, -0.13), "d97706", 0.0,
			Vector3(-PI / 2, 0, 0)],
		["cone", Vector3(0.032, 0.12, 0.032),
			Vector3(0.02, 0.025, -0.22), "7c2d12", 0.0,
			Vector3(-PI / 2, 0, 0)],
	],
	"spore_puffer": [
		["sphere", Vector3(0.1, 0.09, 0.12),
			Vector3(0.02, 0.03, -0.1), "a3e635", 0.0,
			Vector3.ZERO],
		["cylinder", Vector3(0.064, 0.05, 0.064),
			Vector3(0.02, 0.03, -0.165), "65a30d", 0.0,
			Vector3(PI / 2, 0, 0)],
	],
	"glass_sting": [
		["cone", Vector3(0.028, 0.24, 0.028),
			Vector3(0.02, 0.02, -0.19), "67e8f9", 0.35,
			Vector3(-PI / 2, 0, 0)],
		["cylinder", Vector3(0.012, 0.1, 0.012),
			Vector3(0.02, 0.015, -0.06), "e2e8f0", 0.0,
			Vector3(PI / 2, 0, 0)],
	],
	"storm_lance": [
		["cylinder", Vector3(0.02, 0.22, 0.02),
			Vector3(0.02, 0.02, -0.13), "334155", 0.0,
			Vector3(PI / 2, 0, 0)],
		["cone", Vector3(0.026, 0.09, 0.026),
			Vector3(0.02, 0.02, -0.27), "fbbf24", 0.8,
			Vector3(-PI / 2, 0, 0)],
		["sphere", Vector3(0.04, 0.04, 0.04),
			Vector3(0.02, 0.03, -0.04), "c084fc", 1.4,
			Vector3.ZERO],
	],
}

const LANTERN_ROWS := [
	["cylinder", Vector3(0.03, 0.16, 0.03),
		Vector3(0, -0.02, 0.05), "1e3a34", 0.0,
		Vector3(PI / 3, 0, 0.3)],
	["sphere", Vector3(0.09, 0.11, 0.09),
		Vector3(0, 0.03, -0.06), "fbbf24", 1.2,
		Vector3.ZERO],
	["cone", Vector3(0.07, 0.06, 0.07),
		Vector3(0, 0.1, -0.06), "65a30d", 0.0,
		Vector3.ZERO],
]


## Shield dress by tier: scute disc, lantern shield
## (lamp heart), fenback (broad + root tendrils).
## Graft adds spike cones on the face.
func _shield_rows(tier: int, grafted: bool) -> Array:
	var face := "92400e" if tier <= 1 else "365314"
	if tier == 2:
		face = "155e75"
	var rows: Array = [
		["cylinder", Vector3(0.34, 0.04, 0.42),
			Vector3(0, 0, -0.08), face, 0.0,
			Vector3(PI / 2, 0, 0)],
		["torus", Vector3(0.36, 0.44, 0.03),
			Vector3(0, 0, -0.1), "b45309", 0.0,
			Vector3.ZERO],
	]
	if tier >= 2:
		rows.append(["sphere", Vector3(0.07, 0.07, 0.07),
			Vector3(0, 0.02, -0.12), "fbbf24", 1.1,
			Vector3.ZERO])
	if tier >= 3:
		for ox: float in [-0.12, 0.0, 0.12]:
			rows.append(["cone", Vector3(0.035, 0.22, 0.035),
				Vector3(ox, -0.28, -0.04), "365314", 0.0,
				Vector3(PI, 0, ox * 1.5)])
	if grafted:
		for offset: Vector2 in [
				Vector2(-0.09, 0.1), Vector2(0.09, 0.1),
				Vector2(0, -0.12)]:
			rows.append(["cone", Vector3(0.03, 0.09, 0.03),
				Vector3(offset.x, offset.y, -0.14),
				"e2e8f0", 0.0, Vector3(-PI / 2, 0, 0)])
	return rows


# Gauntlet keeper seat (fix 2026-12-21, Adam: "that
# doesn't look like the one we built"). Provenance was
# right -- shipped GLB is the v1.6.2 amber/rust keeper
# decimated 150,580 -> 20,060 tris -- the dress/seat
# buried it: yaw was +90 deg (cuff forward, fingers at
# the eye; the comment said -90), the centre offset was
# subtracted unrotated, flat amber emission flooded the
# whole shell, and alpha + no-depth-test let the shell
# draw over scales/ribs. Authored 3.35 long, cuff +x /
# fingers -x, back of hand +y, centre ~(0.40, 0.17,
# -0.07); yaw -90 points fingers forward (-z) with the
# hollow cuff at the eye, slight pitch/roll shows the
# back of the hand (scales + bone ribs) to the camera.
# Numbers DRAFT until Adam's eye on his laptop.
const GAUNTLET_SCALE := 0.095
const GAUNTLET_POS := Vector3(0.03, -0.03, -0.02)
const GAUNTLET_CENTRE := Vector3(0.40, 0.17, -0.07)
const GAUNTLET_ROT := Vector3(0.22, -PI / 2.0 + 0.22, 0.18)
# GLB material name -> colour-scheme dress role.
const GAUNTLET_ROLES := {
	"GauntletSkinVeins": VEIN,
	"GauntletCuffBark": SHELL,
	"GauntletScales": SCALE,
	"GauntletBone": BONE,
}
# Shell/cuff vein shader. The keeper bakes Col as
# normalized variation (final / bark, HDR > 1 in vein
# cores); glTF export clamps COLOR_0 to 1, so the red/
# green vein signal is lost but blue still dips where
# veins run (core ~0.88, rim ~0.43, bark 1.0). Recover
# the mask from blue: scheme shell under, scheme vein
# glowing in the channels, pulse on the mask only --
# never flat emission over the whole shell. Cull off
# so the hollow cuff interior reads.
const GAUNTLET_VEIN_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 shell_color : source_color;
uniform vec4 vein_color : source_color;
uniform float pulse_glow = 0.6;
varying float vein_mask;
void vertex() {
	vein_mask = smoothstep(0.97, 0.55, COLOR.b);
}
void fragment() {
	ALBEDO = mix(shell_color.rgb * 2.8, vein_color.rgb,
		vein_mask * 0.85);
	EMISSION = vein_color.rgb * vein_mask * pulse_glow;
	ROUGHNESS = 0.55;
}
"""


## The keeper gauntlet GLB replaces the primitive arm;
## primitive dress remains the fallback if the model
## ever fails to load (dress is never a failure point).
func _build_arm() -> Node3D:
	var model := BioForgeModelLibrary.instantiate_worn(
		"weird_gauntlet")
	if model == null:
		return _build_parts(ARM_ROWS)
	var holder := Node3D.new()
	holder.name = "GauntletModel"
	model.scale = Vector3.ONE * GAUNTLET_SCALE
	model.rotation = GAUNTLET_ROT
	# Centre offset must ride the same rotation, or the
	# seat lands a hand-width off where POS says.
	model.position = GAUNTLET_POS - Basis.from_euler(
		GAUNTLET_ROT) * (GAUNTLET_CENTRE * GAUNTLET_SCALE)
	holder.add_child(model)
	_dress_gauntlet(model)
	return holder


## Scheme dress on the GLB: shell/cuff get the vein-mask
## shader (scheme shell + vein, pulse in the channels),
## scales/bone take scheme albedo. Opaque with depth
## test ON so scales/ribs occlude correctly -- alpha +
## no-depth-test (the primitive-arm law) sorted the big
## shell instance over its own dress. Trade: at a wall
## the cuff can clip like any held thing; DRAFT.
func _dress_gauntlet(model: Node3D) -> void:
	_vein_base_glow = float(_scheme.get("glow", 0.9))
	_vein_emission = _vein_base_glow
	var shader := Shader.new()
	shader.code = GAUNTLET_VEIN_SHADER
	var vein_mat := ShaderMaterial.new()
	vein_mat.shader = shader
	vein_mat.set_shader_parameter("shell_color",
		Color.html(String(_scheme[SHELL])))
	vein_mat.set_shader_parameter("vein_color",
		Color.html(String(_scheme[VEIN])))
	vein_mat.set_shader_parameter("pulse_glow",
		_vein_emission)
	_vein_material = vein_mat
	var stack: Array[Node] = [model]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		mesh.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in mesh.get_surface_override_material_count():
			var mat := mesh.get_active_material(surface) \
				as StandardMaterial3D
			if mat == null:
				continue
			var role := String(GAUNTLET_ROLES.get(
				mat.resource_name, ""))
			if role.is_empty() or not _scheme.has(role):
				continue
			if role == VEIN or role == SHELL:
				mesh.set_surface_override_material(
					surface, vein_mat)
				continue
			var dressed := mat.duplicate() \
				as StandardMaterial3D
			dressed.albedo_color = Color.html(
				String(_scheme[role]))
			dressed.vertex_color_use_as_albedo = false
			dressed.emission_enabled = false
			dressed.transparency = \
				BaseMaterial3D.TRANSPARENCY_DISABLED
			dressed.no_depth_test = false
			dressed.cull_mode = \
				BaseMaterial3D.CULL_DISABLED
			mesh.set_surface_override_material(
				surface, dressed)

func _build_parts(rows: Array) -> Node3D:
	var holder := Node3D.new()
	for row: Array in rows:
		var instance := MeshInstance3D.new()
		instance.mesh = _primitive(String(row[0]))
		instance.scale = row[1]
		instance.position = row[2]
		instance.rotation = row[5]
		var dress := String(row[3])
		var emissive := float(row[4])
		if _scheme.has(dress):
			if dress == VEIN:
				emissive = float(_scheme.get("glow", emissive))
			dress = String(_scheme[dress])
		instance.material_override = _material(dress, emissive)
		if String(row[3]) == VEIN:
			_vein_base_glow = emissive
			_vein_emission = emissive
		instance.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(instance)
	return holder


static var _primitives: Dictionary = {}


static func _primitive(shape: String) -> Mesh:
	if _primitives.has(shape):
		return _primitives[shape]
	var mesh: Mesh
	match shape:
		"sphere":
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 12
			sphere.rings = 6
			mesh = sphere
		"cylinder":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 1.0
			cylinder.radial_segments = 12
			mesh = cylinder
		"cone":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.5
			cone.height = 1.0
			cone.radial_segments = 10
			mesh = cone
		"torus":
			var torus := TorusMesh.new()
			torus.inner_radius = 0.42
			torus.outer_radius = 0.5
			torus.rings = 16
			torus.ring_segments = 8
			mesh = torus
		_:
			var box := BoxMesh.new()
			box.size = Vector3.ONE
			mesh = box
	_primitives[shape] = mesh
	return mesh


func _material(html: String, emissive_strength: float) -> Material:
	var key := html + "|" + str(emissive_strength)
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	var color := Color.html(html)
	material.albedo_color = color
	material.roughness = 0.35
	# Hands draw over the world they reach into: no wall
	# clipping, no depth fight with the thing being used.
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = 10
	if emissive_strength > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emissive_strength
	_materials[key] = material
	return material
