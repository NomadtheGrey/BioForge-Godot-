extends Node
## Driven proof for layered biome ground patterns and
## the whole-fleck litter revision (Adam + Buffy
## 2026-12-23): every family has a pattern row with a
## transport kind, hybrid margins blend both families,
## neighbour + diagonal uniforms ride the material,
## litter lands whole and thins by count (never fade,
## never shrink, largest survive longest), transport
## falloffs behave per kind, and the shader carries
## the three layers Adam named over the web paint law.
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
	# a constant fleck strength, transport kind known,
	# population numbers in range.
	var rows_sane := true
	var transports_seen: Dictionary = {}
	for fam_id: String in BioForgeBiomePatterns.FAMILY_ORDER:
		var row: Dictionary = \
			BioForgeBiomePatterns.PATTERN_ROWS[fam_id]
		var intensity := float(row["intensity"])
		var litter: Color = row["litter"]
		var transport := String(row["transport"])
		transports_seen[transport] = true
		if intensity < 0.5 or intensity > 1.25:
			rows_sane = false
		if litter.a <= 0.0 or litter.a > 0.85:
			rows_sane = false
		if not BioForgeBiomePatterns.TRANSPORT_IDS.has(transport):
			rows_sane = false
		if float(row["density"]) <= 0.0 \
				or float(row["density"]) > 1.0:
			rows_sane = false
		if float(row["scale"]) < 0.5 \
				or float(row["scale"]) > 4.0:
			rows_sane = false
		if float(row["size"]) <= 0.0 \
				or float(row["size"]) > 0.6:
			rows_sane = false
		if float(row["source_reach"]) < 4.0 \
				or float(row["source_reach"]) > 24.0:
			rows_sane = false
		if float(row["tail_reach"]) <= 0.0 \
				or float(row["tail_reach"]) > 40.0:
			rows_sane = false
		if float(row["floor"]) < 0.0 \
				or float(row["floor"]) > 0.6:
			rows_sane = false
	_check("pattern rows sane", rows_sane)
	# All five transport kinds are in use somewhere.
	_check("five transport kinds in use",
		transports_seen.size() == 5, str(transports_seen.keys()))
	# Buffy's two brightness faults, answered in rows:
	# ember ash has contrast of its own; fungal spore is
	# no longer confetti-bright.
	var ember: Color = BioForgeBiomePatterns \
		.PATTERN_ROWS["ember"]["litter"]
	var ember_luma := 0.299 * ember.r + 0.587 * ember.g \
		+ 0.114 * ember.b
	_check("ember ash has own brightness",
		ember_luma > 0.45 and ember.a >= 0.5,
		str([ember, ember_luma]))
	var fungal: Color = BioForgeBiomePatterns \
		.PATTERN_ROWS["fungal"]["litter"]
	_check("fungal spore dimmed",
		fungal.b < 0.75 and fungal.a <= 0.42, str(fungal))
	# Home descriptor: meadow, no secondary.
	var home := BioForgeWorldGen.zone_info(
		seed_text, Vector2i.ZERO)
	var home_desc := BioForgeBiomePatterns.descriptor(home)
	_check("home is meadow pattern",
		int(home_desc["primary"]) == 0
		and float(home_desc["secondary_weight"]) == 0.0,
		str(home_desc))
	_check("home litter drops",
		String(home_desc["transport"]) == "dropping")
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
	# Material carries centre + all eight neighbours, so
	# grain corners and litter carryover are continuous.
	var material := BioForgeBiomePatterns.material_for(
		seed_text, Vector2i.ZERO, home)
	_check("material has shader", material.shader != null)
	var uniforms_ok := true
	for side: String in ["center", "pos_x", "neg_x",
			"pos_z", "neg_z", "pos_x_pos_z", "pos_x_neg_z",
			"neg_x_pos_z", "neg_x_neg_z"]:
		for suffix: String in ["_family", "_tint", "_litter",
			"_source", "_shape", "_litter2", "_source2",
			"_shape2", "_rect"]:
			if material.get_shader_parameter(
					side + suffix) == null:
				uniforms_ok = false
	_check("neighbour + diagonal uniforms present", uniforms_ok)
	var centre_uniform: Vector2 = \
		material.get_shader_parameter("zone_center")
	_check("zone centre uniform at origin",
		centre_uniform == Vector2.ZERO, str(centre_uniform))
	var wind: Vector2 = material.get_shader_parameter("wind_dir")
	_check("prevailing wind is a unit vector",
		absf(wind.length() - 1.0) < 0.001, str(wind))
	_check("prevailing wind seeded stable",
		BioForgeBiomePatterns.prevailing_wind(seed_text) == wind)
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
	# Diagonal rect offset points at the diagonal centre.
	var diag_rect: Vector4 = \
		material.get_shader_parameter("pos_x_pos_z_rect")
	_check("diagonal rect offset",
		diag_rect.x == 100.0 and diag_rect.y == 100.0,
		str(diag_rect))
	# Shader carries Adam's three layers + border law +
	# whole-fleck litter machinery, still at rest.
	var code := BioForgeBiomePatterns.shader_code()
	for marker: String in ["pattern_raw", "pattern_layered",
			"litter_flecks", "paint_base", "41.0, 50.0",
			"descriptor_pattern", "node_density",
			"source_density", "transport_falloff",
			"litter_contribution", "side_litter",
			"rect_center - 50.0",
			"pos_x_pos_z_rect", "wind_dir"]:
		_check("shader has " + marker, code.contains(marker))
	_check("shader still at rest", not code.contains("TIME"))
	# Litter no longer rides the grain blend: the old
	# density-scaled fleck size is gone from the shader.
	_check("no density-scaled fleck size",
		not code.contains("mix(0.85, 1.3"))
	# Whole flecks: size depends on size rank alone,
	# large flecks survive thinning longest.
	_check("fleck size grows with rank",
		BioForgeBiomePatterns.fleck_size(0.3, 1.0)
			> BioForgeBiomePatterns.fleck_size(0.3, 0.0))
	_check("large flecks survive longest",
		BioForgeBiomePatterns.fleck_survival_score(0.4, 1.0)
			< BioForgeBiomePatterns.fleck_survival_score(0.4, 0.0))
	# Buffy's far seeds were slightly small: large
	# flecks must survive thinning much longer than
	# small ones, so the last flecks are large and few.
	_check("large flecks survive much longer",
		BioForgeBiomePatterns.fleck_survival_score(0.4, 1.0)
			< BioForgeBiomePatterns.fleck_survival_score(
				0.4, 0.0) * 0.45)
	_check("survival score reaches none",
		BioForgeBiomePatterns.fleck_survival_score(0.99, 1.0)
			> 0.5)
	# Transport falloffs: full at home, less -> none
	# outward, each kind behaving as Adam described.
	for transport: String in ["dropping", "drifting",
			"weathering", "washing", "creeping"]:
		var at_home := BioForgeBiomePatterns.transport_falloff(
			transport, 0.0, 10.0, 2.5, 0.8, 1.0, 1.0)
		# Creeping stays full behind its front, then falls;
		# sample it past the front shoulder.
		var near_dist := 7.0 if transport == "creeping" else 3.0
		var near := BioForgeBiomePatterns.transport_falloff(
			transport, near_dist, 10.0, 2.5, 0.8, 1.0, 1.0)
		var far := BioForgeBiomePatterns.transport_falloff(
			transport, 30.0, 10.0, 2.5, 0.8, 1.0, 1.0)
		_check(transport + " falloff full->less->none",
			at_home == 1.0 and near < at_home and far < near
			and far >= 0.0,
			str([at_home, near, far]))
	# Dropping is Adam's 1/r^2-ish: quarter-ish at core.
	var drop_core := BioForgeBiomePatterns.transport_falloff(
		"dropping", 3.8, 3.8, 2.5)
	_check("dropping half at tail reach",
		absf(drop_core - 0.5) < 0.001, str(drop_core))
	# Drifting: far downwind, near-nothing upwind.
	var drift_down := BioForgeBiomePatterns.transport_falloff(
		"drifting", 15.0, 22.0, 1.35, 0.5, 1.0)
	var drift_up := BioForgeBiomePatterns.transport_falloff(
		"drifting", 15.0, 22.0, 1.35, 0.5, -1.0)
	_check("ash drifts downwind not upwind",
		drift_down > 0.2 and drift_up < 0.01,
		str([drift_down, drift_up]))
	# Weathering: abrupt tail, lengthened downhill.
	var shard_flat := BioForgeBiomePatterns.transport_falloff(
		"weathering", 4.0, 1.7, 3.0, 0.5, 0.0, 0.0)
	var shard_slide := BioForgeBiomePatterns.transport_falloff(
		"weathering", 4.0, 1.7, 3.0, 0.5, 0.0, 1.0)
	_check("shards stop short, slide downhill",
		shard_flat < 0.1 and shard_slide > shard_flat * 3.0,
		str([shard_flat, shard_slide]))
	# Washing crosses only downhill.
	var wash_down := BioForgeBiomePatterns.transport_falloff(
		"washing", 5.0, 9.0, 2.0, 0.5, 0.0, 1.0)
	var wash_up := BioForgeBiomePatterns.transport_falloff(
		"washing", 5.0, 9.0, 2.0, 0.5, 0.0, -1.0)
	_check("washing downhill only",
		wash_down > 0.5 and wash_up < 0.05,
		str([wash_down, wash_up]))
	# Creeping: fungus wins some borders, loses others.
	var creep_win := BioForgeBiomePatterns.transport_falloff(
		"creeping", 8.0, 16.0, 2.0, 1.0)
	var creep_lose := BioForgeBiomePatterns.transport_falloff(
		"creeping", 8.0, 16.0, 2.0, 0.0)
	_check("fungus wins some, loses others",
		creep_win > 0.5 and creep_lose == 0.0,
		str([creep_win, creep_lose]))
	_check("border win same from both sides",
		BioForgeBiomePatterns.border_win(seed_text,
			Vector2i.ZERO, Vector2i(1, 0), "fungal")
		== BioForgeBiomePatterns.border_win(seed_text,
			Vector2i(1, 0), Vector2i.ZERO, "fungal"))
	# Border blend width is the landform's 9 m.
	_check("border blend is 9 m",
		absf(BioForgeBiomePatterns.BORDER_BLEND - 9.0) < 0.001)
	# Grove alignment: the baked tile IS the dealt
	# acceptance field at texel centres (8-bit bake,
	# so within one step), not a lookalike field.
	var tile := BioForgeBiomePatterns.grove_tile(
		seed_text, Vector2i.ZERO, home)
	_check("grove tile size",
		tile.get_width() == BioForgeBiomePatterns.GROVE_TILE
		and tile.get_height()
			== BioForgeBiomePatterns.GROVE_TILE)
	var texel := 100.0 \
		/ float(BioForgeBiomePatterns.GROVE_TILE)
	var bake_matches := true
	var bake_worst := 0.0
	for j in range(0, BioForgeBiomePatterns.GROVE_TILE, 7):
		for i in range(0, BioForgeBiomePatterns.GROVE_TILE, 5):
			var local := Vector2(
				-50.0 + (float(i) + 0.5) * texel,
				-50.0 + (float(j) + 0.5) * texel)
			var dealt: float = BioForgeWorldGen \
				.grove_acceptance_at(seed_text,
					Vector2i.ZERO, home, "bonus_flora", local)
			var baked := tile.get_pixel(i, j).r
			bake_worst = maxf(bake_worst,
				absf(baked - clampf(dealt, 0.0, 1.0)))
			if absf(baked - clampf(dealt, 0.0, 1.0)) > 0.01:
				bake_matches = false
	_check("grove bake matches dealt acceptance",
		bake_matches, str(bake_worst))
	# Gather shape: clearings shed ~nothing, grove
	# hearts shed full, monotonic between.
	_check("grove gather shape",
		BioForgeBiomePatterns.grove_litter_field(0.0) == 0.0
		and BioForgeBiomePatterns.grove_litter_field(1.0) == 1.0
		and BioForgeBiomePatterns.grove_litter_field(0.5)
			> BioForgeBiomePatterns.grove_litter_field(0.3)
		and BioForgeBiomePatterns.grove_litter_field(0.5)
			< BioForgeBiomePatterns.grove_litter_field(0.8))
	# Material binds the atlas and turns grove_mix on,
	# so in-game litter gathers on dealt groves; the
	# implied node field is fallback only.
	_check("material binds grove atlas",
		material.get_shader_parameter("grove_map") != null
		and float(material.get_shader_parameter(
			"grove_mix")) == 1.0
		and float(material.get_shader_parameter(
			"grove_span")) == 300.0)
	for marker: String in ["grove_map", "grove_acceptance",
			"grove_litter_field", "grove_mix",
			"rect_center - 48.4"]:
		_check("shader has " + marker, code.contains(marker))

	if _failures.is_empty():
		print("BIOME PATTERN TEST PASS ", _checks, "/", _checks)
		get_tree().quit(0)
	else:
		print("BIOME PATTERN TEST FAIL ", _failures)
		get_tree().quit(1)
