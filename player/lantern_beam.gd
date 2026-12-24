class_name BioForgeLanternBeam
extends SpotLight3D
## The focused half of the Left Hand lamp (Adam
## 2026-12-23: the light "could do both" — lantern
## glow plus a focused beam, "more useful and
## certainly not far fetched"). The glow stays where
## it always was: a pooled omni source fed by main
## (world/light_pool.gd), web numbers untouched.
## This beam is the searching half: a SpotLight3D
## seated at the hand, aimed where the bearer looks.
##
## Shape law, plainly:
## - Lit only while the lamp is lit (Left Hand rule:
##   a pouched lantern lights nothing — glow or beam).
## - At rest broad and soft; braced it tightens,
##   lengthens and brightens, because bracing already
##   throws the glow forward — the guard is the
##   searching posture, so the beam focuses with it.
## - Aim lags a breath behind the look (a carried
##   lamp, not a laser sight), and energy/angle/range
##   ease between shapes so raising the guard breathes
##   the beam in instead of snapping it.
## - Steady, no sway: the glow sways with the walk
##   (pool gesture); the beam is the instrument half.
## - No shadows: the pool lights cast none, and a
##   shadow-casting spot is a real perf step on the
##   Compatibility renderer — Adam's call if the beam
##   ever wants teeth.
##
## Numbers live as data rows in items/equipment.gd
## (LANTERN_BEAM / LANTERN_BEAM_BRACED), DRAFT until
## Adam's laptop eye. Main owns the wiring: it calls
## step() once a frame with the lamp state, the hand
## seat and the look direction.

## Ease rates per second (exponential approach).
const ENERGY_EASE := 6.0
const SHAPE_EASE := 5.0
const AIM_EASE := 10.0
## Below this energy the beam rests invisible and
## costs no light slot in the renderer.
const REST_ENERGY := 0.01

var _aim_dir := Vector3.FORWARD
var _has_aim := false


func _init() -> void:
	light_color = BioForgeEquipment.LANTERN_COLOR
	light_energy = 0.0
	spot_range = float(
		BioForgeEquipment.LANTERN_BEAM["range"])
	spot_angle = float(
		BioForgeEquipment.LANTERN_BEAM["angle"])
	# Soft cone edge and a gentle falloff curve: a
	# fern lamp's beam, not a searchlight's hard disc.
	spot_angle_attenuation = 1.6
	spot_attenuation = 0.7
	shadow_enabled = false
	visible = false


## One frame of beam. `origin` is the hand seat,
## `aim` the bearer's look direction (any length).
func step(delta: float, lit: bool, braced: bool,
		origin: Vector3, aim: Vector3) -> void:
	var row: Dictionary = \
		BioForgeEquipment.LANTERN_BEAM_BRACED \
		if braced else BioForgeEquipment.LANTERN_BEAM
	var target_energy := float(row["energy"]) \
		if lit else 0.0
	var energy_weight := 1.0 - exp(-ENERGY_EASE * delta)
	light_energy = lerpf(
		light_energy, target_energy, energy_weight)
	var shape_weight := 1.0 - exp(-SHAPE_EASE * delta)
	spot_range = lerpf(spot_range,
		float(row["range"]), shape_weight)
	spot_angle = lerpf(spot_angle,
		float(row["angle"]), shape_weight)
	visible = light_energy > REST_ENERGY
	if not visible:
		_has_aim = false
		return
	if aim.length() > 0.001:
		var wanted := aim.normalized()
		if not _has_aim:
			# First lit frame: seat on the look at
			# once, no swing in from a stale aim.
			_aim_dir = wanted
			_has_aim = true
		elif _aim_dir.angle_to(wanted) < 0.002:
			# Settled: snap the last hair instead of
			# slerping a near-zero angle, whose axis
			# math spams normalization errors.
			_aim_dir = wanted
		else:
			var aim_weight := 1.0 \
				- exp(-AIM_EASE * delta)
			_aim_dir = _aim_dir.slerp(
				wanted, aim_weight).normalized()
	# SpotLight3D shines down its -Z; Basis.looking_at
	# builds the basis whose -Z is the aim. The up
	# hint flips near straight up/down so the basis
	# never degenerates. (look_at spammed axis errors
	# on hard turns; the explicit basis does not.)
	var up := Vector3.UP
	if absf(_aim_dir.dot(Vector3.UP)) > 0.99:
		up = Vector3.FORWARD
	global_transform = Transform3D(
		Basis.looking_at(_aim_dir, up), origin)
