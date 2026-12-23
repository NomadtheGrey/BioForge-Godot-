extends Node
## Driven proof for layered biome ground patterns
## (Adam 2026-12-23): every family has a pattern row,
## hybrid margins blend both families, variants keep the
## family pattern, neighbour uniforms ride the material
## so borders cross-fade, and the shader carries the
## three layers Adam named (fine grain, second scale +
## macro mottle, litter) over the web paint law, and
## litter scatter thins away from its sources.
## Run: godot --headless --path . \
##   res://tests/biome_pattern_test.tscn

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


func _ready() -> void:
	var seed_text := "iris-parity-01"
	# Family order matches the biome data table, so the
	# shader index can never drift from the dealing.
	_check("eleven families in pattern order",
		BioForgeBiomePatterns.FAMILY_ORDER.size() == 11)
	var order_matches := true
	for i in range(BioForgeBiomeData.FAMILIES.size()):
		var fam_id := String(
			BioForgeBiomeData.FAMILIES[i]["id"])
		if BioForgeBiomePatterns.FAMILY_ORDER[i] != fam_id:
			order_matches = false
		if not BioForgeBiomePatterns.PATTERN_ROWS.has(fam_id):
			order_matches = false
		if BioForgeBiomePatterns.pattern_index(fam_id) != i:
			order_matches = false
	_check("pattern order matches biome data", order_matches)
	# Every row is sane: intensity near 1, litter alpha
	# a fleck strength, never a coat of paint.
	var rows_sane := true
	for fam_id: String in BioForgeBiomePatterns.FAMILY_ORDER:
		var row: Dictionary = \
			BioForgeBiomePatterns.PATTERN_ROWS[fam_id]
		var intensity := float(row["intensity"])
		var litter: Color = row["litter"]
		if intensity < 0.5 or intensity > 1.25:
			rows_sane = false
		if litter.a <= 0.0 or litter.a > 0.85:
			rows_sane = false
		var reach := float(row.get("source_reach", 0.0))
		if reach < 4.0 or reach > 24.0:
			rows_sane = false
	_check("pattern rows sane", rows_sane)
	# Home descriptor: meadow, no secondary.
	var home := BioForgeWorldGen.zone_info(
		seed_text, Vector2i.ZERO)
	var home_desc := BioForgeBiomePatterns.descriptor(home)
	_check("home is meadow pattern",
		int(home_desc["primary"]) == 0
		and float(home_desc["secondary_weight"]) == 0.0,
		str(home_desc))
	# Hybrid descriptor blends both families half/half.
	var hybrid_info := {
		"family": "meadow", "tint": Color.GREEN,
		"tint_strength": 0.4,
		"hybrid": {"secondary": "rootwood"},
	}
	var hybrid_desc := BioForgeBiomePatterns.descriptor(
		hybrid_info)
	_check("hybrid blends both family patterns",
		int(hybrid_desc["primary"]) == 0
		and int(hybrid_desc["secondary"]) == 6
		and absf(float(hybrid_desc["secondary_weight"])
			- 0.5) < 0.001,
		str(hybrid_desc))
	# Unknown family falls back to meadow, never crashes.
	_check("unknown family falls back",
		BioForgeBiomePatterns.pattern_index("nope") == 0)
	# Material carries centre + four neighbours, so the
	# 9 m border cross-fade is continuous both sides.
	var material := BioForgeBiomePatterns.material_for(
		seed_text, Vector2i.ZERO, home)
	_check("material has shader", material.shader != null)
	var uniforms_ok := true
	for side: String in ["center", "pos_x", "neg_x",
			"pos_z", "neg_z"]:
		for suffix: String in ["_family", "_tint", "_litter",
			"_source"]:
			if material.get_shader_parameter(
					side + suffix) == null:
				uniforms_ok = false
	_check("neighbour uniforms present", uniforms_ok)
	var centre_uniform: Vector2 = \
		material.get_shader_parameter("zone_center")
	_check("zone centre uniform at origin",
		centre_uniform == Vector2.ZERO, str(centre_uniform))
	# Neighbour descriptor agrees with a direct zone_info
	# read of that neighbour (no stale family at borders).
	var east := BioForgeWorldGen.zone_info(
		seed_text, Vector2i(1, 0))
	var east_family: Vector4 = \
		material.get_shader_parameter("pos_x_family")
	_check("east neighbour family matches dealing",
		int(east_family.x) == BioForgeBiomePatterns \
			.pattern_index(String(east["family"])),
		str(east_family) + " vs " + String(east["family"]))
	# Shader carries Adam's three layers + border law +
	# web paint base, and no time motion at rest.
	var code := BioForgeBiomePatterns.shader_code()
	for marker: String in ["pattern_raw", "pattern_layered",
			"litter_flecks", "paint_base", "50.0 - 9.0",
			"descriptor_pattern", "source_proximity",
			"source_thinning"]:
		_check("shader has " + marker, code.contains(marker))
	_check("shader still at rest", not code.contains("TIME"))
	# Source thinning curve: full at a source, sparse
	# floor far away, monotonic between, clamped outside.
	var at_source := BioForgeBiomePatterns.litter_thinning(1.0)
	var far_away := BioForgeBiomePatterns.litter_thinning(0.0)
	var midway := BioForgeBiomePatterns.litter_thinning(0.5)
	_check("litter full at source",
		absf(at_source - 1.0) < 0.001, str(at_source))
	_check("litter thins to sparse floor",
		absf(far_away - BioForgeBiomePatterns.LITTER_FLOOR)
			< 0.001 and far_away > 0.0, str(far_away))
	_check("litter thinning monotonic",
		far_away < midway and midway < at_source,
		str([far_away, midway, at_source]))
	_check("litter thinning clamped",
		BioForgeBiomePatterns.litter_thinning(2.0) == at_source
		and BioForgeBiomePatterns.litter_thinning(-1.0)
			== far_away)
	# Descriptor carries the family's source reach, and
	# the material's source uniform agrees with it.
	_check("descriptor carries source reach",
		absf(float(home_desc["source_reach"]) - 11.0) < 0.001,
		str(home_desc))
	var centre_source: Vector4 = \
		material.get_shader_parameter("center_source")
	_check("source uniform matches descriptor",
		absf(centre_source.x
			- float(home_desc["source_reach"])) < 0.001
		and absf(centre_source.y
			- BioForgeBiomePatterns.LITTER_FLOOR) < 0.001,
		str(centre_source))
	# Border blend width is the landform's 9 m.
	_check("border blend is 9 m",
		absf(BioForgeBiomePatterns.BORDER_BLEND - 9.0) < 0.001)

	if _failures.is_empty():
		print("BIOME PATTERN TEST PASS ", _checks, "/", _checks)
		get_tree().quit(0)
	else:
		print("BIOME PATTERN TEST FAIL ", _failures)
		get_tree().quit(1)
