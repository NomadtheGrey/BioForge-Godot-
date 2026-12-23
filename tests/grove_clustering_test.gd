extends Node
## Driven proof for grove clustering (Adam, 2026-12-23):
## census flora/fauna deal points first from the web
## cluster field, species assign onto points by distance
## and affinity, and bonus flora gathers in the same groves
## instead of salting clearings back in. Census positions
## below are an independent transcription of the web law
## (worldGen.ts scatterClustered + assignSpecies over
## motion.ts createNoise2D) on seed iris-parity-01.
## Run: godot --headless --path . \
##   res://tests/grove_clustering_test.tscn

var _failures: Array[String] = []
var _checks: int = 0


func _check(check_name: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("ok - ", check_name)
	else:
		_failures.append(check_name + " " + detail)
		print("FAIL - ", check_name, " ", detail)


func _close(a: float, b: float, tolerance: float = 0.001) -> bool:
	return absf(a - b) <= tolerance


func _entity_matches(entity: Dictionary, species: String, pos: Vector2) -> bool:
	var dealt_pos: Vector2 = entity["local_position"]
	return String(entity["species"]) == species \
		and _close(dealt_pos.x, pos.x) and _close(dealt_pos.y, pos.y)


func _ready() -> void:
	var seed_text := "iris-parity-01"
	var home := BioForgeWorldGen.generate_zone(seed_text, Vector2i.ZERO)
	var rootwood := BioForgeWorldGen.generate_zone(seed_text, Vector2i(-1, 1))
	var fungal := BioForgeWorldGen.generate_zone(seed_text, Vector2i(-1, -1))
	var ember := BioForgeWorldGen.generate_zone(seed_text, Vector2i(2, 1))

	# Acceptance oracle: field, offsets, threshold, density.
	var home_info := BioForgeWorldGen.zone_info(seed_text, Vector2i.ZERO)
	var sample_points: Array[Vector2] = [
		Vector2(0, 0), Vector2(10, 0), Vector2(-20, 15), Vector2(35, -20)]
	var home_samples: Array[float] = [1.0, 1.0, 0.013216, 1.0]
	var samples_ok: bool = true
	for i in range(sample_points.size()):
		var value: float = BioForgeWorldGen.grove_acceptance_at(
			seed_text, Vector2i.ZERO, home_info, "flora", sample_points[i])
		if not _close(value, home_samples[i], 0.00001):
			samples_ok = false
	_check("home grove acceptance matches web field", samples_ok)

	# Census exactness: fern ring, clustered points, and
	# species-by-point order all land where the web law puts
	# them on the same seed.
	var home_flora: Array = home["flora"]
	var expected_home_flora: Array = [
		["lantern_fern", Vector2(6.069184, -1.758336)],
		["lantern_fern", Vector2(-14.016220, 2.676660)],
		["snap_trap", Vector2(-29.160832, -25.494583)],
		["sap_weaver", Vector2(-2.960750, -3.202166)],
		["petal_mill", Vector2(47.938112, -41.029192)],
		["petal_mill", Vector2(30.721268, -19.024378)],
		["bell_bloom", Vector2(36.658198, -20.949689)],
		["bell_bloom", Vector2(35.184643, -1.735175)],
	]
	var home_flora_ok: bool = home_flora.size() >= expected_home_flora.size()
	for i in range(expected_home_flora.size()):
		var row: Array = expected_home_flora[i]
		if not _entity_matches(home_flora[i], String(row[0]), row[1]):
			home_flora_ok = false
	_check("home census flora deals web grove points", home_flora_ok)

	var home_fauna: Array = home["fauna"]
	var expected_home_fauna: Array = [
		["chitin_stalker", Vector2(16.946100, -28.674462)],
		["burrow_mouse", Vector2(-44.014311, -39.140493)],
		["burrow_mouse", Vector2(25.478139, -47.678981)],
		["soft_puff", Vector2(-35.362611, -17.688494)],
		["soft_puff", Vector2(37.555172, 17.435824)],
	]
	var home_fauna_ok: bool = home_fauna.size() == expected_home_fauna.size()
	for i in range(expected_home_fauna.size()):
		var row: Array = expected_home_fauna[i]
		if not _entity_matches(home_fauna[i], String(row[0]), row[1]):
			home_fauna_ok = false
	_check("home census fauna deals web herd points", home_fauna_ok)

	var rootwood_flora: Array = rootwood["flora"]
	var expected_rootwood_flora: Array = [
		["lantern_fern", Vector2(6.596614, 6.578733)],
		["lantern_fern", Vector2(-5.350622, -8.884036)],
		["sap_weaver", Vector2(-43.911784, -35.717315)],
		["petal_mill", Vector2(-8.240804, 5.217996)],
		["petal_mill", Vector2(-18.531684, 10.933842)],
	]
	var rootwood_ok: bool = rootwood_flora.size() >= expected_rootwood_flora.size()
	for i in range(expected_rootwood_flora.size()):
		var row: Array = expected_rootwood_flora[i]
		if not _entity_matches(rootwood_flora[i], String(row[0]), row[1]):
			rootwood_ok = false
	_check("rootwood census flora deals web grove points", rootwood_ok)

	# Counts are promises: clustering moves plants, it does
	# not add or drop them on this seed.
	_check("home counts preserved",
		(home["flora"] as Array).size() == 12
		and (home["fauna"] as Array).size() == 5)
	_check("rootwood counts preserved",
		(rootwood["flora"] as Array).size() == 51
		and (rootwood["fauna"] as Array).size() == 40)
	_check("fungal counts preserved",
		(fungal["flora"] as Array).size() == 97
		and (fungal["fauna"] as Array).size() == 85)
	_check("ember counts preserved",
		(ember["flora"] as Array).size() == 32
		and (ember["fauna"] as Array).size() == 34)
	_check("no relaxed census placements on proof zones",
		int(home["relaxed_placements"]) == 0
		and int(rootwood["relaxed_placements"]) == 0
		and int(fungal["relaxed_placements"]) == 0
		and int(ember["relaxed_placements"]) == 0)

	# Census spacing and spawn clearing survive clustering.
	var spacing_ok: bool = true
	for i in range(expected_home_flora.size()):
		var pos_i: Vector2 = home_flora[i]["local_position"]
		if pos_i.length() < 2.5:
			spacing_ok = false
		for j in range(i + 1, expected_home_flora.size()):
			var pos_j: Vector2 = home_flora[j]["local_position"]
			if pos_i.distance_to(pos_j) < 1.0:
				spacing_ok = false
	for i in range(home_fauna.size()):
		var pos_i: Vector2 = home_fauna[i]["local_position"]
		if pos_i.length() < 3.0:
			spacing_ok = false
		for j in range(i + 1, home_fauna.size()):
			var pos_j: Vector2 = home_fauna[j]["local_position"]
			if pos_i.distance_to(pos_j) < 4.0:
				spacing_ok = false
	_check("census spacing and spawn clear hold", spacing_ok)

	# Affinity still gates the census cast outside home.
	var ember_census_ok: bool = true
	var ember_flora: Array = ember["flora"]
	for i in range(3):
		var species: String = String(ember_flora[i]["species"])
		if species != "lantern_fern" and species != "sap_weaver":
			ember_census_ok = false
	_check("ember census affinity gate holds", ember_census_ok)

	# Bonus flora gathers: mean bonus-grove acceptance at
	# dealt flora beats the zone's own grid mean by a real
	# margin in the three wild proof zones.
	var zones: Array = [
		[Vector2i(-1, 1), rootwood],
		[Vector2i(-1, -1), fungal],
		[Vector2i(2, 1), ember],
	]
	for zone_row: Array in zones:
		var coords: Vector2i = zone_row[0]
		var data: Dictionary = zone_row[1]
		var info := BioForgeWorldGen.zone_info(seed_text, coords)
		var grid_total: float = 0.0
		for ix in range(20):
			for iz in range(20):
				grid_total += BioForgeWorldGen.grove_acceptance_at(
					seed_text, coords, info, "bonus_flora",
					Vector2(-47.5 + 5.0 * float(ix), -47.5 + 5.0 * float(iz)))
		var grid_mean: float = grid_total / 400.0
		var flora_total: float = 0.0
		var flora_rows: Array = data["flora"]
		for entity: Dictionary in flora_rows:
			flora_total += BioForgeWorldGen.grove_acceptance_at(
				seed_text, coords, info, "bonus_flora", entity["local_position"])
		var flora_mean: float = flora_total / float(flora_rows.size())
		_check("flora gathers in groves at " + str(coords),
			flora_mean > grid_mean + 0.08,
			"flora=" + str(snappedf(flora_mean, 0.001))
			+ " grid=" + str(snappedf(grid_mean, 0.001)))


	# Grove sweep pass line (Buffy, counted 2026-12-23):
	# rootwood + fungal pair counts at 9 m / 13.5 m against
	# random >= 1.5 / 1.3, nearest-neighbour R <= 0.85,
	# flora on dark bonus-grove ground <= 16%. Census
	# exactness above is the parity half of the same claim.
	for zone_row: Array in [[Vector2i(-1, 1), rootwood],
			[Vector2i(-1, -1), fungal]]:
		var coords: Vector2i = zone_row[0]
		var data: Dictionary = zone_row[1]
		var info := BioForgeWorldGen.zone_info(seed_text, coords)
		var points: Array[Vector2] = []
		for entity: Dictionary in data["flora"]:
			points.append(entity["local_position"])
		var n: float = float(points.size())
		var pairs_9: int = 0
		var pairs_13: int = 0
		var nn_total: float = 0.0
		for i in range(points.size()):
			var nearest: float = 999.0
			for j in range(points.size()):
				if i == j:
					continue
				var dist: float = points[i].distance_to(points[j])
				nearest = minf(nearest, dist)
				if j > i and dist <= 40.0 / 4.45:
					pairs_9 += 1
				if j > i and dist <= 60.0 / 4.45:
					pairs_13 += 1
			nn_total += nearest
		var pair_9_ratio: float = float(pairs_9) / \
			(n * (n - 1.0) * 0.5 * PI * pow(40.0 / 4.45, 2.0) / 10000.0)
		var pair_13_ratio: float = float(pairs_13) / \
			(n * (n - 1.0) * 0.5 * PI * pow(60.0 / 4.45, 2.0) / 10000.0)
		var nn_r: float = (nn_total / n) / (50.0 / sqrt(n))
		var dark_count: int = 0
		for point: Vector2 in points:
			if BioForgeWorldGen.grove_acceptance_at(
					seed_text, coords, info, "bonus_flora", point) < 0.5:
				dark_count += 1
		var dark_share: float = float(dark_count) / n
		_check("grove sweep pass line at " + str(coords),
			pair_9_ratio >= 1.5 and pair_13_ratio >= 1.3
			and nn_r <= 0.85 and dark_share <= 0.16,
			"pair9=" + str(snappedf(pair_9_ratio, 0.01))
			+ " pair13=" + str(snappedf(pair_13_ratio, 0.01))
			+ " R=" + str(snappedf(nn_r, 0.01))
			+ " dark=" + str(snappedf(dark_share, 0.01))
			+ " bonus_relaxed="
			+ str(int(data.get("bonus_relaxed_placements", -1))))

	# Rootwood chain break (Buffy, counted 2026-12-23):
	# at 9 m single link the biggest group must be at
	# most 45% of the zone flora, no group box longer
	# than 40 m, and at least 3 groups of 4+ -- stands,
	# not one chain with beads.
	var chain_points: Array[Vector2] = []
	for entity: Dictionary in rootwood["flora"]:
		chain_points.append(entity["local_position"])
	var parent: Array[int] = []
	for i in range(chain_points.size()):
		parent.append(i)
	for i in range(chain_points.size()):
		for j in range(i + 1, chain_points.size()):
			if chain_points[i].distance_to(chain_points[j]) <= 9.0:
				var root_i: int = i
				while parent[root_i] != root_i:
					root_i = parent[root_i]
				var root_j: int = j
				while parent[root_j] != root_j:
					root_j = parent[root_j]
				parent[root_i] = root_j
	var groups: Dictionary = {}
	for i in range(chain_points.size()):
		var root: int = i
		while parent[root] != root:
			root = parent[root]
		if not groups.has(root):
			groups[root] = []
		(groups[root] as Array).append(chain_points[i])
	var largest_share: float = 0.0
	var longest_box: float = 0.0
	var stands: int = 0
	for members: Array in groups.values():
		largest_share = maxf(largest_share,
			float(members.size()) / float(chain_points.size()))
		if members.size() >= 4:
			stands += 1
		var min_x: float = 999.0
		var max_x: float = -999.0
		var min_y: float = 999.0
		var max_y: float = -999.0
		for point: Vector2 in members:
			min_x = minf(min_x, point.x)
			max_x = maxf(max_x, point.x)
			min_y = minf(min_y, point.y)
			max_y = maxf(max_y, point.y)
		longest_box = maxf(longest_box,
			maxf(max_x - min_x, max_y - min_y))
	_check("rootwood reads as stands, not a chain",
		largest_share <= 0.45 and longest_box <= 40.0
			and stands >= 3,
		"largest=" + str(snappedf(largest_share, 0.01))
		+ " box=" + str(snappedf(longest_box, 0.1))
		+ " stands=" + str(stands))

	# Determinism: same seed, same groves, every visit.
	var rootwood_again := BioForgeWorldGen.generate_zone(seed_text, Vector2i(-1, 1))
	var deterministic: bool = true
	var again_flora: Array = rootwood_again["flora"]
	if again_flora.size() != rootwood_flora.size():
		deterministic = false
	for i in range(mini(again_flora.size(), rootwood_flora.size())):
		if not _entity_matches(
				again_flora[i],
				String(rootwood_flora[i]["species"]),
				rootwood_flora[i]["local_position"]):
			deterministic = false
	_check("grove dealing is deterministic", deterministic)

	print("grove_clustering_test: ", _checks - _failures.size(),
		"/", _checks, " checks passed")
	if _failures.is_empty():
		get_tree().quit(0)
		return
	for failure: String in _failures:
		print("FAILED: ", failure)
	get_tree().quit(1)
