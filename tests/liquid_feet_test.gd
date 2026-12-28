extends Node3D
## Driven test: feet-aware liquid (Adam 2026-12-27,
## "if we're, say, hovering we're not wading").
## The player read is depth over the FEET, not over
## the carved basin floor: deck/jump/upper story over
## liquid is dry, submerged deck reads depth over the
## deck, feet on the basin floor read as before.
## Plus the terrace cap: a pad in a pond seats its
## terrain vertex at the surface, never poking a dirt
## island through the disc; shore pads unchanged;
## dissolving releases. Pond found by searching dealt
## ponds, not hardcoded, so the test survives dealing
## changes as long as ponds exist.
## Run: Godot --headless --path . tests/liquid_feet_test.tscn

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


func _run() -> void:
	var seed_text := "iris-parity-01"
	# Find a dealt pond with real depth at its centre.
	var pond: Dictionary = {}
	var pond_coords := Vector2i.ZERO
	var xz := Vector2.ZERO
	var basin: Dictionary = {}
	for cz in range(-3, 4):
		for cx in range(-3, 4):
			if not pond.is_empty():
				continue
			for cand: Dictionary in BioForgeWaterField.ponds_at(
					seed_text, Vector2i(cx, cz)):
				var at := Vector2(
					float(cand["cx"]), float(cand["cz"]))
				var read := BioForgeWaterField.liquid_at(
					seed_text, at)
				if not read.is_empty() \
						and float(read["depth"]) >= 0.4 \
						and float(cand["radius"]) >= 6.0:
					pond = cand
					pond_coords = Vector2i(cx, cz)
					xz = at
					basin = read
	_check("found a dealt pond with depth",
		not pond.is_empty())
	if pond.is_empty():
		return
	var water_y := float(basin["water_y"])
	var depth := float(basin["depth"])
	var floor_y := water_y - depth
	print("pond ", pond["liquid"], " at ", xz,
		" water_y ", water_y, " basin depth ", depth)

	# Feet on the basin floor: plain wading unchanged.
	var wading := BioForgeWaterField.liquid_at_feet(
		seed_text, Vector3(xz.x, floor_y, xz.y))
	_check("feet on basin floor wade as before",
		not wading.is_empty()
		and absf(float(wading["depth"]) - depth) < 0.001,
		str(wading))
	_check("liquid kind preserved",
		String(wading.get("liquid", ""))
		== String(basin["liquid"]))
	# Hovering / deck / jump / upper story: dry.
	_check("feet above surface are dry (hover/deck/jump)",
		BioForgeWaterField.liquid_at_feet(seed_text,
			Vector3(xz.x, water_y + 0.5, xz.y)).is_empty())
	_check("feet exactly at surface are dry",
		BioForgeWaterField.liquid_at_feet(seed_text,
			Vector3(xz.x, water_y, xz.y)).is_empty())
	_check("upper story over pond is dry",
		BioForgeWaterField.liquid_at_feet(seed_text,
			Vector3(xz.x, floor_y + 2.5, xz.y)).is_empty())
	# Submerged deck: depth over the deck, not the basin.
	var deck_y := water_y - 0.2
	var on_deck := BioForgeWaterField.liquid_at_feet(
		seed_text, Vector3(xz.x, deck_y, xz.y))
	_check("submerged deck depth is over the deck",
		not on_deck.is_empty()
		and absf(float(on_deck["depth"]) - 0.2) < 0.001,
		str(on_deck))
	# Feet pressed under the carved floor invent nothing.
	var pressed := BioForgeWaterField.liquid_at_feet(
		seed_text, Vector3(xz.x, floor_y - 0.3, xz.y))
	_check("feet under basin floor clamp to basin depth",
		not pressed.is_empty()
		and absf(float(pressed["depth"]) - depth) < 0.001,
		str(pressed))
	# Dry land stays dry at any feet height. Search a
	# dry point near the pond rather than assuming one.
	var dry_xz := Vector2.INF
	for step in range(1, 40):
		var probe := xz + Vector2(float(step) * 5.0, 0.0)
		if BioForgeWaterField.liquid_at(
				seed_text, probe).is_empty():
			dry_xz = probe
			break
	_check("found dry land", dry_xz != Vector2.INF)
	if dry_xz != Vector2.INF:
		_check("dry land dry at feet",
			BioForgeWaterField.liquid_at_feet(seed_text,
				Vector3(dry_xz.x, floor_y, dry_xz.y)).is_empty())

	# Terrace cap: pad at the pond centre seating above
	# the surface caps its vertex AT the surface.
	var center := BioForgeWorldGen.zone_center(pond_coords)
	var local := xz - Vector2(center.x, center.z)
	var half := BioForgeWorldGen.ZONE_SIZE * 0.5
	var step_m := BioForgeWorldGen.ZONE_SIZE \
		/ float(BioForgeTerrain.SEGMENTS)
	var ix := clampi(roundi((local.x + half) / step_m),
		0, BioForgeTerrain.SEGMENTS)
	var iz := clampi(roundi((local.y + half) / step_m),
		0, BioForgeTerrain.SEGMENTS)
	var idx := iz * BioForgeTerrain.VERTS + ix
	var natural := BioForgeTerrain.height_grid(
		seed_text, pond_coords)[idx]
	var vertex_xz := Vector2(
		center.x - half + float(ix) * step_m,
		center.z - half + float(iz) * step_m)
	var vertex_liquid := BioForgeWaterField.liquid_at(
		seed_text, vertex_xz)
	_check("pad vertex stands in the pond",
		not vertex_liquid.is_empty()
		and natural < float(vertex_liquid["water_y"]),
		"natural %f liquid %s" % [natural, vertex_liquid])
	var capped := BioForgeTerrain.flattened_grid(
		seed_text, pond_coords,
		[{"local": local, "y": water_y + 1.0}])
	_check("terrace caps at the surface, no dirt island",
		absf(capped[idx]
			- float(vertex_liquid["water_y"])) < 0.001,
		"vertex %f water_y %f" % [
			capped[idx], float(vertex_liquid["water_y"])])
	# Submerged pad terraces to its datum as before.
	var submerged := BioForgeTerrain.flattened_grid(
		seed_text, pond_coords,
		[{"local": local, "y": water_y - 0.2}])
	_check("submerged pad terraces to datum",
		absf(submerged[idx] - (water_y - 0.2)) < 0.001,
		str(submerged[idx]))
	# Dissolving releases: no pads, natural grid back,
	# and the cached natural grid was never mutated.
	var released := BioForgeTerrain.flattened_grid(
		seed_text, pond_coords, [])
	_check("dissolve releases the terrace",
		absf(released[idx] - natural) < 0.001)
	_check("natural grid cache unmutated",
		absf(BioForgeTerrain.height_grid(
			seed_text, pond_coords)[idx] - natural) < 0.001)
	# Shore pad: dry vertex pulled up terraces uncapped.
	if dry_xz != Vector2.INF:
		var dry_coords := Vector2i(
			floori((dry_xz.x + half)
				/ BioForgeWorldGen.ZONE_SIZE),
			floori((dry_xz.y + half)
				/ BioForgeWorldGen.ZONE_SIZE))
		var dry_center := BioForgeWorldGen.zone_center(
			dry_coords)
		var dry_local := dry_xz \
			- Vector2(dry_center.x, dry_center.z)
		var dix := clampi(
			roundi((dry_local.x + half) / step_m),
			0, BioForgeTerrain.SEGMENTS)
		var diz := clampi(
			roundi((dry_local.y + half) / step_m),
			0, BioForgeTerrain.SEGMENTS)
		var didx := diz * BioForgeTerrain.VERTS + dix
		var dry_natural := BioForgeTerrain.height_grid(
			seed_text, dry_coords)[didx]
		var shore := BioForgeTerrain.flattened_grid(
			seed_text, dry_coords,
			[{"local": dry_local, "y": dry_natural + 0.7}])
		_check("shore pad terraces uncapped",
			absf(shore[didx] - (dry_natural + 0.7)) < 0.001,
			str(shore[didx]))
