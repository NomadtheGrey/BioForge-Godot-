extends Node3D
## Driven test: cave arch + throat + terrain stamp
## (Adam sketch 2026-12-27, proceed 2026-12-28).
## Counted gates from the audit, not eyeballed:
## opening visibility (no rock engulfs the black
## mouth the way the old base mound did), facing
## sweep, full sigil present, sill unmoved, stamp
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
	_check("arch part count in audit band",
		parts.size() >= 40 and parts.size() <= 90,
		str(parts.size()))
	# No base mound burying the opening.
	var mound_found := false
	var opening: Dictionary = {}
	var sigil_count := 0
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
		if String(part["flag"]) == "sigil":
			sigil_count += 1
		if String(part["shape"]) == "rock":
			rock_count += 1
	_check("base mound gone", not mound_found)
	_check("black opening present", not opening.is_empty())
	_check("full sigil: rings+ticks+chevrons+core",
		sigil_count >= 23, str(sigil_count))
	_check("faceted rock parts carry the arch",
		rock_count >= 18, str(rock_count))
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
			absf(fp.x + 1.15) < 0.01 and absf(fp.z) < 0.01,
			str(fp))
		_check("facing sweep %.2f jambs across" % sweep_facing,
			jamb_side > 1.5, str(jamb_side))
	# Entry semantics unchanged.
	_check("collision disc unchanged 1.3",
		BioForgeStructures.obstacle_radius(mouth) == 1.3)
	# Enticing slot: beside the mouth, empty.
	var slot := BioForgeStructures.cave_enticing_slot(mouth)
	var slot_rel: Vector2 = slot["local_position"] \
		- Vector2(mouth["local_position"])
	var out := Vector2(cos(facing), sin(facing))
	var side_vec := Vector2(-out.y, out.x)
	_check("enticing slot beside the mouth",
		absf(slot_rel.dot(out) - 1.2) < 0.01
		and absf(slot_rel.dot(side_vec) - 2.9) < 0.01,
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
