extends Node
## Driven proof for terrain painting proper
## (Adam 2026-12-23): Godot ground paint is the web
## paintTerrainColors law verbatim — four dark
## quadrant sectors (violet/turquoise/amber/
## prismatic), biome tint leaned over them at the
## family's own strength, path tint last at centre.
## The old 0.85 lerp toward a pre-brightened invented
## ground colour washed the sectors to flat bright
## green; these checks pin the web numbers so it
## cannot quietly come back.
## Run: godot --headless --path . \
##   res://tests/terrain_paint_test.tscn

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


func _close(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 \
		and absf(a.g - b.g) < 0.01 \
		and absf(a.b - b.b) < 0.01


func _vertex_color(mesh: ArrayMesh, ix: int,
		iz: int) -> Color:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	return colors[iz * BioForgeTerrain.VERTS + ix]


func _ready() -> void:
	var seed_text := "iris-parity-01"
	# Meadow (web BIOME_TINTS): 3a6b35 at 0.25 — home
	# ground leans least, sectors stay readable.
	var meadow := BioForgeTerrain.ground_mesh(
		seed_text, Vector2i.ZERO,
		Color.html("3a6b35"), 0.25)
	var last := BioForgeTerrain.SEGMENTS
	_check("meadow NW is violet leaned 0.25",
		_close(_vertex_color(meadow, 0, 0),
			Color.html("1e122b").lerp(
				Color.html("3a6b35"), 0.25)),
		str(_vertex_color(meadow, 0, 0)))
	_check("meadow NE is turquoise leaned 0.25",
		_close(_vertex_color(meadow, last, 0),
			Color.html("0e2c2c").lerp(
				Color.html("3a6b35"), 0.25)))
	_check("meadow SW is amber leaned 0.25",
		_close(_vertex_color(meadow, 0, last),
			Color.html("2a1a08").lerp(
				Color.html("3a6b35"), 0.25)))
	_check("meadow SE is prismatic leaned 0.25",
		_close(_vertex_color(meadow, last, last),
			Color.html("191838").lerp(
				Color.html("3a6b35"), 0.25)))
	# Quadrant contrast survives: NW and SW differ by
	# more than a few RGB points (the washed-out bug
	# left them nearly identical bright green).
	var nw := _vertex_color(meadow, 0, 0)
	var sw := _vertex_color(meadow, 0, last)
	_check("quadrant sectors still read apart",
		absf(nw.b - sw.b) > 0.05
			or absf(nw.r - sw.r) > 0.05,
		str(nw) + " vs " + str(sw))
	# Home ground stays dark (web meadow NW #25282e),
	# not the old bright #436d3a.
	_check("meadow ground stays dark like web",
		nw.r < 0.25 and nw.g < 0.30 and nw.b < 0.30,
		str(nw))
	# Path tint last at centre: NW base leaned, then
	# 0.4 toward 273549 at dist 0.
	var mid := BioForgeTerrain.SEGMENTS / 2
	var centre_expected := Color.html("1e122b").lerp(
		Color.html("3a6b35"), 0.25).lerp(
			Color.html("273549"), 0.4)
	_check("path tint lands last at centre",
		_close(_vertex_color(meadow, mid, mid),
			centre_expected),
		str(_vertex_color(meadow, mid, mid)))
	# Frost (web cfe4f5 at 0.5): pale, but the violet
	# sector still shades it (web NW #767b90).
	var frost := BioForgeTerrain.ground_mesh(
		seed_text, Vector2i(6, -6),
		Color.html("cfe4f5"), 0.5)
	_check("frost NW is violet leaned 0.5",
		_close(_vertex_color(frost, 0, 0),
			Color.html("1e122b").lerp(
				Color.html("cfe4f5"), 0.5)),
		str(_vertex_color(frost, 0, 0)))
	# Zone info carries the paint law un-brightened:
	# tint + strength present, invented ground_color
	# gone from the dictionary.
	var info := BioForgeWorldGen.zone_info(
		seed_text, Vector2i.ZERO)
	_check("zone_info carries tint and strength",
		info.has("tint") and info.has("tint_strength"))
	_check("zone_info dropped invented ground_color",
		not info.has("ground_color"))
	var strength := float(info.get("tint_strength", -1.0))
	_check("tint strength is a family strength",
		strength >= 0.2 and strength <= 0.7,
		str(strength))
	# The mesh the view builds from zone_info matches
	# the direct web-formula mesh at the corner.
	var from_info := BioForgeTerrain.ground_mesh(
		seed_text, Vector2i.ZERO, info["tint"], strength)
	_check("zone_info paint matches web formula",
		_close(_vertex_color(from_info, 0, 0),
			Color.html("1e122b").lerp(
				Color(info["tint"]), strength)))

	if _failures.is_empty():
		print("TERRAIN PAINT TEST PASS ",
			_checks, "/", _checks)
		get_tree().quit(0)
	else:
		print("TERRAIN PAINT TEST FAIL ", _failures)
		get_tree().quit(1)
