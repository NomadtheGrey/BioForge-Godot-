extends Node
## Driven proof for the lantern beam (Adam
## 2026-12-23: glow plus focused beam, both): the
## beam burns only while the lamp is lit, rests
## broad/soft, focuses tighter/longer/brighter when
## braced, aims where the bearer looks with a
## carried lag, and wears the lantern colour. The
## pooled omni glow is untouched — light_pool_test
## holds that half.
## Run: godot --headless --path . \
##   res://tests/lantern_beam_test.tscn

var _failures: Array[String] = []
var _checks: int = 0


func _check(check_name: String, ok: bool,
		detail: String = "") -> void:
	_checks += 1
	if ok:
		print("ok - ", check_name)
	else:
		_failures.append(check_name + " " + detail)
		print("FAIL - ", check_name, " ", detail)


func _settle(beam: BioForgeLanternBeam, lit: bool,
		braced: bool, aim: Vector3,
		seconds: float = 3.0) -> void:
	var steps := int(seconds * 60.0)
	for i in range(steps):
		beam.step(1.0 / 60.0, lit, braced,
			Vector3(0.0, 1.6, 0.0), aim)


func _ready() -> void:
	var beam := BioForgeLanternBeam.new()
	add_child(beam)
	var rest: Dictionary = \
		BioForgeEquipment.LANTERN_BEAM
	var braced_row: Dictionary = \
		BioForgeEquipment.LANTERN_BEAM_BRACED

	# Unlit: dark and invisible, however long it sits.
	_settle(beam, false, false, Vector3.FORWARD)
	_check("unlit beam rests dark",
		not beam.visible and beam.light_energy < 0.01,
		str(beam.light_energy))

	# Lit at rest: broad soft cone at the row numbers.
	_settle(beam, true, false, Vector3.FORWARD)
	_check("lit beam stands visible", beam.visible)
	_check("rest energy at row",
		absf(beam.light_energy
			- float(rest["energy"])) < 0.05,
		str(beam.light_energy))
	_check("rest angle broad",
		absf(beam.spot_angle
			- float(rest["angle"])) < 0.5,
		str(beam.spot_angle))
	_check("rest range at row",
		absf(beam.spot_range
			- float(rest["range"])) < 0.5,
		str(beam.spot_range))
	_check("beam wears lantern colour",
		beam.light_color
			== BioForgeEquipment.LANTERN_COLOR)
	_check("beam casts no shadow",
		not beam.shadow_enabled)

	# Aim: seated on the look (spot shines down -Z).
	var facing := -beam.global_transform.basis.z
	_check("beam aims along the look",
		facing.angle_to(Vector3.FORWARD) < 0.02,
		str(facing))

	# Aim lag: a hard turn is chased, not snapped —
	# one frame in, the beam is still travelling;
	# settled, it lands on the new look.
	beam.step(1.0 / 60.0, true, false,
		Vector3(0.0, 1.6, 0.0), Vector3.RIGHT)
	facing = -beam.global_transform.basis.z
	_check("aim lags a hard turn",
		facing.angle_to(Vector3.RIGHT) > 0.5,
		str(facing.angle_to(Vector3.RIGHT)))
	_settle(beam, true, false, Vector3.RIGHT)
	facing = -beam.global_transform.basis.z
	_check("aim settles on the look",
		facing.angle_to(Vector3.RIGHT) < 0.02,
		str(facing))

	# Braced: tighter, longer, brighter than rest.
	_settle(beam, true, true, Vector3.RIGHT)
	_check("braced angle tighter",
		beam.spot_angle < float(rest["angle"])
			and absf(beam.spot_angle
				- float(braced_row["angle"])) < 0.5,
		str(beam.spot_angle))
	_check("braced range longer",
		beam.spot_range > float(rest["range"])
			and absf(beam.spot_range
				- float(braced_row["range"])) < 0.5,
		str(beam.spot_range))
	_check("braced energy brighter",
		beam.light_energy > float(rest["energy"])
			and absf(beam.light_energy
				- float(braced_row["energy"])) < 0.05,
		str(beam.light_energy))

	# Lamp out: beam dies back to rest, no stale aim
	# swing when it relights facing elsewhere.
	_settle(beam, false, true, Vector3.RIGHT)
	_check("lamp out, beam out",
		not beam.visible and beam.light_energy < 0.01,
		str(beam.light_energy))
	beam.step(1.0 / 60.0, true, false,
		Vector3(0.0, 1.6, 0.0), Vector3.BACK)
	_settle(beam, true, false, Vector3.BACK, 0.5)
	facing = -beam.global_transform.basis.z
	_check("relight seats on the look",
		facing.angle_to(Vector3.BACK) < 0.05,
		str(facing))

	if _failures.is_empty():
		print("LANTERN BEAM TEST PASS ",
			_checks, "/", _checks)
		get_tree().quit(0)
	else:
		print("LANTERN BEAM TEST FAIL ", _failures)
		get_tree().quit(1)
