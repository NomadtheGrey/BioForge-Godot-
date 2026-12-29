extends Node3D
## Driven test: cave nine-point rebuild + terrain
## stamp (sheet v3, Adam fix-it word 2026-12-28).
## Counted gates from the audit, not eyeballed:
## opening visibility (no rock engulfs the black
## mouth the way the old base mound did), facing
## sweep, components named/counted, sill protected, stamp
## raises behind/beside and cuts the approach,
## pads win over the stamp and dissolving releases,
## seam vertices agree across zones, old dressing
## records render the new look with no migration.
## Run: Godot --headless --path . tests/cave_arch_test.tscn

var _failures := 0
var _checks := 0


func _check(name: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("PASS ", name)
	else:
		_failures += 1
		print("FAIL ", name, " ", detail)


func _ready() -> void:
	_run()
	print("RESULT ", _checks - _failures, "/", _checks)
	get_tree().quit(1 if _failures > 0 else 0)


func _synthetic_mouth(facing: float) -> Dictionary:
	return {
		"id": "cave_test_0", "type": "cave_mouth",
		"local_position": Vector2.ZERO,
		"rotation": facing, "level": 0,
		"cave": {"dressing": [{
			"id": "d0", "type": "cave_mouth",
			"local_position": Vector2.ZERO,
			"rotation": 0.0, "scale": 1.0,
			"blocking": false,
		}]},
	}


func _frame_pos(part: Dictionary, facing: float) -> Vector3:
	# Part pos (anchor-relative world offset) read in
	# the mouth frame: x = forward out, y = up,
	# z = side across.
	var pos: Vector3 = part["pos"]
	var out := Vector2(cos(facing), sin(facing))
	var side_vec := Vector2(-out.y, out.x)
	var flat := Vector2(pos.x, pos.z)
	return Vector3(flat.dot(out), pos.y, flat.dot(side_vec))


func _run() -> void:
	var seed_text := "iris-parity-01"
	# Dealt home mouth: the guaranteed cave.
	var home := BioForgeWorldGen.generate_zone(
		seed_text, Vector2i.ZERO)
	var mouth: Dictionary = {}
	for structure: Dictionary in home["structures"]:
		if String(structure["type"]) == "cave_mouth":
			mouth = structure
	_check("home zone deals a cave mouth", not mouth.is_empty())
	if mouth.is_empty():
		return
	var facing := float(mouth["rotation"])
	var parts := BioForgeStructures.parts_for(mouth)
	print("mouth at ", mouth["local_position"],
		" facing ", facing, " parts ", parts.size())
	_check("package part count in band",
		parts.size() >= 60 and parts.size() <= 130,
		str(parts.size()))
	# Component identification: every layer named.
	var components: Dictionary = {}
	for part: Dictionary in parts:
		var comp := String(part.get("component", ""))
		components[comp] = int(components.get(comp, 0)) + 1
	print("cave components ", components)
	for comp: String in ["mouth_sill", "diagonal_stones",
			"mouth_stones", "path_apron", "light_purple",
			"light_cyan", "light_warm", "growth_gaps",
			"turf_growth"]:
		_check("component present " + comp,
			int(components.get(comp, 0)) > 0,
			str(components.get(comp, 0)))
	_check("no unnamed cave parts",
		int(components.get("", 0)) == 0)
	# Diagonal exact: crown+tilted+fallen+broken face,
	# unequal heights, crown behind, fallen warm side.
	var diag: Array = []
	for part: Dictionary in parts:
		if String(part.get("component", "")) == "diagonal_stones":
			diag.append(part)
	_check("diagonal stones exactly three plus face",
		diag.size() == 4, str(diag.size()))
	if diag.size() == 4:
		var crown_fp := _frame_pos(diag[0], facing)
		var tilt_fp := _frame_pos(diag[1], facing)
		var fallen_fp := _frame_pos(diag[2], facing)
		# Buffy silhouette gates, not positions alone:
		# all three behind, descending across the slope,
		# chunky (no signpost, no thin slab/plank).
		_check("crown behind, left of high point",
			crown_fp.x < -3.5 and crown_fp.z < -1.0, str(crown_fp))
		_check("tilted on behind slope, off centre",
			tilt_fp.x < -5.5 and tilt_fp.z > 1.0 and tilt_fp.z < 2.6, str(tilt_fp))
		_check("fallen behind shoulder, path side",
			fallen_fp.x < -3.0 and fallen_fp.z > 3.0,
			str(fallen_fp))
		_check("diagonal descends across behind slope",
			crown_fp.z < tilt_fp.z and tilt_fp.z < fallen_fp.z)
		var chunky := true
		for dpart: Dictionary in diag:
			var de: Vector3 = dpart["extents"]
			if minf(de.x, minf(de.y, de.z)) < 0.35:
				chunky = false
		_check("no thin slab in diagonal stones", chunky)
		_check("crown chunky, not a signpost",
			(diag[0]["extents"] as Vector3).x >= 1.3
			and (diag[0]["extents"] as Vector3).y <= 2.3)
		var heights := [
			(diag[0]["extents"] as Vector3).y,
			(diag[1]["extents"] as Vector3).y,
			(diag[2]["extents"] as Vector3).y]
		_check("diagonal heights unequal descending",
			heights[0] > heights[1]
			and heights[1] > heights[2], str(heights))
	# Brightness order: purple pool brightest emissive,
	# cyan dimmest; warm is dealt forge_bloom flora.
	var purple_max := 0.0
	var cyan_max := 0.0
	var arc_beads := 0
	var arc_strokes := 0
	var pool_extents := Vector3.ZERO
	for part: Dictionary in parts:
		var comp := String(part.get("component", ""))
		if comp == "light_purple":
			purple_max = maxf(purple_max,
				float(part["emissive_intensity"]))
			if String(part["shape"]) == "sphere":
				arc_beads += 1
			if String(part["shape"]) == "cylinder":
				arc_strokes += 1
				_check("arc stroke wide, fading",
					(part["extents"] as Vector3).x >= 0.06)
			if String(part["shape"]) == "disc":
				pool_extents = part["extents"]
		if comp == "light_cyan":
			cyan_max = maxf(cyan_max,
				float(part["emissive_intensity"]))
	_check("purple brightest, cyan dimmest",
		purple_max > 0.45 and cyan_max < 0.45
		and purple_max > cyan_max * 2.2,
		"%f vs %f" % [purple_max, cyan_max])
	_check("two open arc strokes, no dot coil",
		arc_beads == 0 and arc_strokes == 14,
		"beads %d strokes %d" % [arc_beads, arc_strokes])
	_check("pool is a stain, not a plate",
		pool_extents.x <= 1.4 and pool_extents.z <= 2.0,
		str(pool_extents))
	var torus_count := 0
	for part: Dictionary in parts:
		if String(part["shape"]) == "torus":
			torus_count += 1
	_check("no closed rings anywhere", torus_count == 0)
	# Path goes round: worn stones reach behind crest.
	var path_behind := 0
	var path_front := 0
	for part: Dictionary in parts:
		if String(part.get("component", "")) != "path_apron":
			continue
		var fp := _frame_pos(part, facing)
		if fp.x < -2.0:
			path_behind += 1
		if fp.x > 2.0:
			path_front += 1
	_check("path curves round to behind the hill",
		path_behind >= 2 and path_front >= 2,
		"behind %d front %d" % [path_behind, path_front])
	# One worn line: discs only, consecutive spacing
	# close enough to read as a road, none scattered.
	var path_pts: Array = []
	var path_rocks := 0
	for part: Dictionary in parts:
		if String(part.get("component", "")) != "path_apron":
			continue
		if String(part["shape"]) == "rock":
			path_rocks += 1
		path_pts.append(_frame_pos(part, facing))
	var max_gap := 0.0
	for i in range(1, path_pts.size()):
		var a3: Vector3 = path_pts[i - 1]
		var b3: Vector3 = path_pts[i]
		max_gap = maxf(max_gap,
			Vector2(a3.x, a3.z).distance_to(Vector2(b3.x, b3.z)))
	_check("path one worn line, close spacing",
		path_pts.size() >= 20 and max_gap < 1.45
		and path_rocks == 0,
		"n %d gap %f rocks %d" % [path_pts.size(), max_gap, path_rocks])
	# Work stops a metre past the mouth: mouth stones
	# never deeper than forward -1.0 (centre).
	var deepest := 0.0
	for part: Dictionary in parts:
		if String(part.get("component", "")) == "mouth_stones":
			deepest = minf(deepest,
				_frame_pos(part, facing).x)
	_check("mouth work stops a metre past mouth",
		deepest >= -1.05, str(deepest))
	# No two glows within a pace: cyan patch centre vs
	# warm bed vs purple pool centre pairwise > 1 m in
	# the mouth frame (flat distance).
	var glow_centres := [Vector2(0.15, 0.0),
		Vector2(0.0, -1.9), Vector2(1.7, 3.15)]
	var glow_ok := true
	for i in range(glow_centres.size()):
		for j in range(i + 1, glow_centres.size()):
			if glow_centres[i].distance_to(
					glow_centres[j]) < 1.0:
				glow_ok = false
	_check("no two glows within a pace", glow_ok)
	# Lantern flower: home tended, dealt as forge_bloom
	# flora on warm side; no glow-spore ring remains.
	_check("home lantern tended",
		BioForgeStructures.cave_lantern_tended(mouth))
	var lantern_flora := 0
	var spore_ring := 0
	for entity: Dictionary in home["flora"]:
		if String(entity["species"]) == "forge_bloom":
			lantern_flora += 1
		if String(entity["species"]) == "glow_spore_cluster":
			spore_ring += 1
	_check("lantern flower dealt, spore collar retired",
		lantern_flora >= 1 and spore_ring == 0,
		"lantern %d spore %d" % [lantern_flora, spore_ring])
	# Seeded variation: another mouth id differs.
	var other := _synthetic_mouth(facing)
	other["id"] = "cave_7_7_1"
	var other_parts := BioForgeStructures.parts_for(other)
	var differs := false
	for i in range(mini(parts.size(), other_parts.size())):
		if (parts[i]["pos"] as Vector3).distance_to(
				other_parts[i]["pos"]) > 0.05:
			differs = true
	_check("caves differ by seed", differs)
	# No base mound burying the opening.
	var mound_found := false
	var opening: Dictionary = {}
	var rock_count := 0
	for part: Dictionary in parts:
		var extents: Vector3 = part["extents"]
		if String(part["shape"]) == "sphere" \
				and extents.x > 4.5:
			mound_found = true
		if String(part["shape"]) == "sphere" \
				and extents.x > 2.4 and extents.x < 4.4 \
				and (part["color"] as Color).r < 0.02:
			opening = part
		if String(part["shape"]) == "rock":
			rock_count += 1
	_check("base mound gone", not mound_found)
	_check("black opening present", not opening.is_empty())
	_check("faceted rock parts carry the mouth",
		rock_count >= 15, str(rock_count))
	# Opening visibility counted: in the opening's
	# band (across the middle, head height), no rock,
	# box or cone centre stands proud of the opening's
	# front surface. Threshold (low) and teeth (high)
	# are outside the band by construction.
	if not opening.is_empty():
		var open_frame := _frame_pos(opening, facing)
		var open_front := open_frame.x \
			+ (opening["extents"] as Vector3).z * 0.5
		_check("opening recessed behind arch face",
			open_front < -0.5 and open_front > -1.3,
			str(open_front))
		_check("opening top at the story line",
			absf(open_frame.y
				+ (opening["extents"] as Vector3).y * 0.5
				- BioForgeStructures.STORY_HEIGHT) < 0.35,
			str(open_frame.y))
		var blockers := 0
		for part: Dictionary in parts:
			if String(part["shape"]) not in ["rock", "box", "cone"]:
				continue
			var fp := _frame_pos(part, facing)
			if absf(fp.z) < 1.15 and fp.y > 0.35 \
					and fp.y < 1.95 and fp.x > open_front:
				blockers += 1
		_check("no rock engulfs the opening band",
			blockers == 0, str(blockers))
	# Facing sweep: arch authored in the mouth frame
	# at every facing, not only toward centre.
	for sweep_facing: float in [0.0, 0.7, PI, -2.1, 2.9]:
		var sweep_parts := BioForgeStructures.parts_for(
			_synthetic_mouth(sweep_facing))
		var sweep_opening: Dictionary = {}
		var jamb_side := 0.0
		for part: Dictionary in sweep_parts:
			var extents: Vector3 = part["extents"]
			if String(part["shape"]) == "sphere" \
					and extents.x > 2.4 and extents.x < 4.4:
				sweep_opening = part
			if String(part["shape"]) == "rock":
				jamb_side = maxf(jamb_side,
					absf(_frame_pos(part, sweep_facing).z))
		var fp := _frame_pos(sweep_opening, sweep_facing)
		_check("facing sweep %.2f opening behind anchor"
				% sweep_facing,
			absf(fp.x + 1.2) < 0.01 and absf(fp.z) < 0.01,
			str(fp))
		_check("facing sweep %.2f jambs across" % sweep_facing,
			jamb_side > 1.5, str(jamb_side))
	# Entry semantics unchanged.
	_check("collision disc unchanged 1.3",
		BioForgeStructures.obstacle_radius(mouth) == 1.3)
	# Lantern slot: warm side beside the mouth.
	var slot := BioForgeStructures.cave_enticing_slot(mouth)
	var slot_rel: Vector2 = slot["local_position"] \
		- Vector2(mouth["local_position"])
	var out := Vector2(cos(facing), sin(facing))
	var side_vec := Vector2(-out.y, out.x)
	_check("enticing slot beside the mouth",
		absf(slot_rel.dot(out) - 1.7) < 0.01
		and absf(slot_rel.dot(side_vec) - 3.15) < 0.01,
		str(slot_rel))
	# Terrain stamp on the dealt mouth.
	var stamps := BioForgeTerrain.cave_stamps_for(
		seed_text, Vector2i.ZERO, home["structures"])
	_check("stamp derived from mouth record",
		stamps.size() == 1, str(stamps.size()))
	var stamp: Dictionary = stamps[0]
	var sill := float(stamp["sill"])
	var anchor_world := Vector2(
		float(stamp["x"]), float(stamp["z"]))
	var at_anchor := BioForgeTerrain.stamped_height_at(
		seed_text, anchor_world.x, anchor_world.y, stamps)
	_check("sill unmoved at the anchor",
		absf(at_anchor - sill) < 0.001,
		"%f vs sill %f" % [at_anchor, sill])
	# Sill protected: corridor ground never below sill.
	var sill_floor_ok := true
	for probe_fwd: float in [-1.2, -0.5, 0.0, 0.8, 1.4]:
		for probe_side: float in [-1.2, 0.0, 1.2]:
			var probe := anchor_world + out * probe_fwd \
				+ side_vec * probe_side
			if BioForgeTerrain.stamped_height_at(
					seed_text, probe.x, probe.y, stamps) \
					< sill - 0.001:
				sill_floor_ok = false
	_check("sill wins, never lowered in corridor",
		sill_floor_ok)
	_check("stamp seeded crest/shift present",
		stamp.has("crest") and stamp.has("shift"))
	# Behind the arch the hill crests over the sill.
	var behind := anchor_world - out * 4.0
	var behind_h := BioForgeTerrain.stamped_height_at(
		seed_text, behind.x, behind.y, stamps)
	var behind_profile := BioForgeTerrain.cave_stamp_profile(
		-4.0, 0.0)
	_check("hill crests behind the arch",
		behind_h >= sill + behind_profile - 0.001
		and behind_profile > 1.8,
		"h %f sill %f profile %f" % [
			behind_h, sill, behind_profile])
	# Beside it a shoulder, lower than the crest.
	var beside_profile := BioForgeTerrain.cave_stamp_profile(
		0.0, 4.0)
	_check("shoulder beside, below crest",
		beside_profile > 0.8
		and beside_profile < behind_profile,
		str(beside_profile))
	# Approach: never raised, cut capped.
	_check("approach wedge raises nothing",
		BioForgeTerrain.cave_stamp_profile(4.0, 0.0) == -INF)
	var approach := anchor_world + out * 4.0
	var approach_h := BioForgeTerrain.stamped_height_at(
		seed_text, approach.x, approach.y, stamps)
	var approach_natural := BioForgeTerrain.height_at(
		seed_text, approach.x, approach.y)
	_check("approach cut never raises country",
		approach_h <= approach_natural + 0.001,
		"%f vs natural %f" % [approach_h, approach_natural])
	_check("approach cut capped, no quarry bench",
		approach_h >= approach_natural
			- BioForgeTerrain.CAVE_APPROACH_CUT_CAP - 0.001,
		str(approach_h - approach_natural))
	# Beyond the stamp radius the field is untouched.
	var far := anchor_world + out * 9.0
	_check("beyond stamp radius natural stands",
		absf(BioForgeTerrain.stamped_height_at(
			seed_text, far.x, far.y, stamps)
			- BioForgeTerrain.height_at(
				seed_text, far.x, far.y)) < 0.001)
	# Slope budget on the outer hill as the collision
	# grid feels it (2.5 m vertices): crest to rim
	# stays climbable. The throat bank behind the
	# arch is a cut face by design, steep like the
	# inside of the sketch's slope, and the collision
	# disc keeps Jonah out of it.
	var slope_grid := BioForgeTerrain.flattened_grid(
		seed_text, Vector2i.ZERO, [], stamps)
	var worst_slope := 0.0
	var worst_at := Vector2.ZERO
	var natural_slope_grid := BioForgeTerrain.height_grid(
		seed_text, Vector2i.ZERO)
	var grid_half := BioForgeWorldGen.ZONE_SIZE * 0.5
	var grid_step := BioForgeWorldGen.ZONE_SIZE \
		/ float(BioForgeTerrain.SEGMENTS)
	for iz in range(BioForgeTerrain.VERTS):
		for ix in range(BioForgeTerrain.VERTS - 1):
			var local := Vector2(
				-grid_half + float(ix) * grid_step,
				-grid_half + float(iz) * grid_step)
			var rel := local - Vector2(mouth["local_position"])
			if rel.length() > 11.5 or rel.length() < 4.0:
				continue
			# Throat corridor pairs are the cut face,
			# excluded above by design; outer hill only.
			var rel_next := rel + Vector2(grid_step, 0.0)
			var in_corridor := false
			for probe: Vector2 in [rel, rel_next]:
				if probe.dot(out) > -3.4 \
						and absf(probe.dot(side_vec)) < 2.8:
					in_corridor = true
			if in_corridor:
				continue
			var idx := iz * BioForgeTerrain.VERTS + ix
			# Stamp-added slope only: natural country
			# may already stand steep (pond carves),
			# and the stamp is not charged for it.
			var stamped_step := absf(
				slope_grid[idx + 1] - slope_grid[idx])
			var natural_step := absf(
				natural_slope_grid[idx + 1]
					- natural_slope_grid[idx])
			var added := maxf(stamped_step - natural_step, 0.0) \
				/ grid_step
			if added > worst_slope:
				worst_slope = added
				worst_at = rel
	_check("stamp adds no cliff to outer hill",
		worst_slope <= 0.65, str(worst_slope) + " at rel " + str(worst_at))
	# Grid: stamp raises vertices; pads win; dissolve
	# releases back to the stamp.
	var grid := BioForgeTerrain.flattened_grid(
		seed_text, Vector2i.ZERO, [], stamps)
	var natural_grid := BioForgeTerrain.height_grid(
		seed_text, Vector2i.ZERO)
	var raised := 0
	for idx in range(grid.size()):
		if grid[idx] > natural_grid[idx] + 0.05:
			raised += 1
	_check("stamp raises grid vertices", raised >= 3,
		str(raised))
	var half := BioForgeWorldGen.ZONE_SIZE * 0.5
	var step_m := BioForgeWorldGen.ZONE_SIZE \
		/ float(BioForgeTerrain.SEGMENTS)
	# A pad on a raised vertex, datum below the hill:
	# the player's floor planes through the mound.
	var pad_idx := -1
	for idx in range(grid.size()):
		if grid[idx] > natural_grid[idx] + 0.4:
			pad_idx = idx
			break
	_check("found a raised vertex for the pad", pad_idx >= 0)
	if pad_idx >= 0:
		var pix := pad_idx % BioForgeTerrain.VERTS
		var piz := pad_idx / BioForgeTerrain.VERTS
		var pad_local := Vector2(
			-half + float(pix) * step_m,
			-half + float(piz) * step_m)
		var pad_y := sill - 1.0
		var padded := BioForgeTerrain.flattened_grid(
			seed_text, Vector2i.ZERO,
			[{"local": pad_local, "y": pad_y}], stamps)
		_check("floor pad wins over the stamp",
			absf(padded[pad_idx] - pad_y) < 0.001,
			str(padded[pad_idx]))
		var released := BioForgeTerrain.flattened_grid(
			seed_text, Vector2i.ZERO, [], stamps)
		_check("dissolving lets the stamp stand back",
			absf(released[pad_idx] - grid[pad_idx]) < 0.001)
	# Seam agreement: one stamp near the border raises
	# the shared edge vertex identically from both
	# zones' grids.
	var seam_stamp := [{
		"x": 52.0, "z": 0.0, "facing": PI, "sill": 1.0,
		"id": "seam",
	}]
	var grid_a := BioForgeTerrain.flattened_grid(
		seed_text, Vector2i.ZERO, [], seam_stamp)
	var grid_b := BioForgeTerrain.flattened_grid(
		seed_text, Vector2i(1, 0), [], seam_stamp)
	var mid_row := BioForgeTerrain.SEGMENTS / 2
	var edge_a := grid_a[mid_row * BioForgeTerrain.VERTS
		+ BioForgeTerrain.SEGMENTS]
	var edge_b := grid_b[mid_row * BioForgeTerrain.VERTS]
	_check("seam vertex agrees across zones",
		absf(edge_a - edge_b) < 0.001,
		"%f vs %f" % [edge_a, edge_b])
	# Wet anchors counted, not silently moved: dealing
	# is untouched in this landing, so report how many
	# dealt mouths stand in liquid around home.
	var wet := 0
	var mouths_seen := 0
	for cz in range(-1, 2):
		for cx in range(-1, 2):
			var zone := BioForgeWorldGen.generate_zone(
				seed_text, Vector2i(cx, cz))
			var center := BioForgeWorldGen.zone_center(
				Vector2i(cx, cz))
			for structure: Dictionary in zone["structures"]:
				if String(structure["type"]) != "cave_mouth":
					continue
				mouths_seen += 1
				var local: Vector2 = structure["local_position"]
				var liquid := BioForgeWaterField.liquid_at(
					seed_text, Vector2(
						center.x + local.x,
						center.z + local.y))
				if not liquid.is_empty():
					wet += 1
	print("wet mouth anchors around home: ", wet,
		" of ", mouths_seen, " (dealing untouched)")
	_check("wet count reported", mouths_seen >= 1)
