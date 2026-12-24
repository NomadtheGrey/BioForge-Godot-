class_name BioForgeMinimapPanel
extends Control
## Minimap panel — parity landing 2 (2026-12-20).
##
## Web shape (Minimap.tsx): north-up radar centred on the
## player (25 m, 40 m expanded), a world/zone survey mode,
## flora-dot toggle, expand toggle, home arrow riding the
## rim, and tiered Prismatic Radar pings — tier 1 places
## (cave mouths, ruins, descents, vine shafts), tier 2 the
## rare lives by name (chitin stalker, snap-trap). Item
## copy promised "the minimap pings…"; until now Godot had
## only a nearest-ping text label. This panel is that
## promise kept. Main feeds a plain snapshot; drawing is
## this panel's whole job (separation of concerns).
##
## Loupe pass (2026-12-22, Adam: minimap "looks techy";
## biological grammar — membranes for surfaces, veins for
## life, amber remembers): the flat cyan rings become a
## dark membrane with amber growth rings and vein spokes;
## where Jonah has walked this session stays as fading
## amber memory dots; north is an amber bone-tick + N on
## the rim (map stays north-up). Holding Tab — or pressing
## and holding the map itself — flips the goggles loupe
## down: the panel grows and sees farther until released.
## Memory is session-only; persisting it in the save is a
## separate pin (no save-format change here).
##
## Amber material pass (2026-12-22, Adam: polished amber
## is a jewel, not a colour; flow bands sell it; tiny
## floaters, not literal bugs): while the loupe is held,
## the map is seen THROUGH amber — honey-deep rim, flow
## bands curving inside the material, tiny floaters at
## two depths drifting against the north-up map as Jonah
## turns his head (near drift more than deep), and a
## specular crescent. Centre stays clear so marks read.
## Numbers are the shelved slider recipe's "Kept memory"
## preset (depth 55, polish 68, flow 46, edge 58,
## trapped 56, drift 48), DRAFT until Adam pins.

var _snapshot: Dictionary = {}
var _mode := "radar" # radar | world
var _show_flora := false
var _expanded := false
var _loupe := false # hold-to-look, release to lower
var _remembered: Array[Vector2] = [] # amber memory trail
var _header: Label
var _footer: Label
var _hover_text := ""

const HEADER_H := 34.0
const FOOTER_H := 24.0
# Adam 2026-12-23: the game stays visible through
# the minimap. Membrane is a veil, not a wall; the
# held loupe deepens it a little to read by.
const VEIL_ALPHA := 0.30
const MAP_ALPHA := 0.38
const LOUPE_VEIL_ALPHA := 0.52
const LOUPE_MAP_ALPHA := 0.62


func _ready() -> void:
	position = Vector2(24, 228)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_header = Label.new()
	_header.position = Vector2(10, 5)
	_header.add_theme_font_size_override("font_size", 15)
	add_child(_header)
	var flora_button := _mini_button("Flora", 0,
		"Show/hide flora dots")
	flora_button.pressed.connect(func() -> void:
		_show_flora = not _show_flora
		queue_redraw())
	var mode_button := _mini_button("Zone", 1,
		"Radar / zone survey")
	mode_button.pressed.connect(func() -> void:
		_mode = "world" if _mode == "radar" else "radar"
		queue_redraw())
	var expand_button := _mini_button("＋", 2,
		"Expand/minimize")
	expand_button.pressed.connect(func() -> void:
		_expanded = not _expanded
		_apply_size()
		queue_redraw())
	_footer = Label.new()
	_footer.add_theme_font_size_override("font_size", 13)
	add_child(_footer)
	_apply_size()
	visible = false


func _mini_button(text: String, slot: int,
		tip: String) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	button.custom_minimum_size = Vector2(52, 26)
	button.add_theme_font_size_override("font_size", 12)
	button.modulate.a = 0.78
	# Anchored right; slots count back from the edge.
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.offset_left = -56.0 - float(slot) * 56.0
	button.offset_right = -4.0 - float(slot) * 56.0
	button.offset_top = 4.0
	button.offset_bottom = 30.0
	add_child(button)
	return button


func _apply_size() -> void:
	var side := 372.0 if _loupe else (248.0 if _expanded else 184.0)
	size = Vector2(side, side + HEADER_H + FOOTER_H)
	if _footer != null:
		_footer.position = Vector2(10, size.y - FOOTER_H + 3.0)
		_footer.size = Vector2(size.x - 20.0, FOOTER_H)


## Main's snapshot: player_x/z, facing (Vector2), zone
## label, zone_center (Vector2), radar_tier, structures /
## fauna / flora rows {x, z, kind, label}, ping rows
## {x, z, label, color}, footer text (nearest ping).
func set_snapshot(snapshot: Dictionary) -> void:
	_snapshot = snapshot
	# Amber remembers: one memory dot per 2.5 m walked
	# (the build cell), capped so a long session stays
	# a trail, not a flood.
	if not snapshot.is_empty():
		var here := Vector2(
			float(snapshot.get("player_x", 0.0)),
			float(snapshot.get("player_z", 0.0)))
		if _remembered.is_empty() \
				or _remembered[-1].distance_to(here) >= 2.5:
			_remembered.append(here)
			if _remembered.size() > 400:
				_remembered.pop_front()
	visible = not snapshot.is_empty()
	if _header != null:
		# No tool name in the header (Adam/Buffy
		# 2026-12-22): Jonah knows he is holding the
		# loupe up because he is holding it up. A label
		# like LOUPE/RADAR is device language, not his.
		_header.text = ""
		_footer.text = _hover_text if not _hover_text.is_empty() \
			else String(snapshot.get("footer", ""))
	queue_redraw()


func _map_rect() -> Rect2:
	return Rect2(Vector2(0, HEADER_H),
		Vector2(size.x, size.y - HEADER_H - FOOTER_H))


func _radius() -> float:
	# The loupe sees farther, not just bigger.
	return 55.0 if _loupe else (40.0 if _expanded else 25.0)


## Hold-to-look: Tab held (or map pressed) flips the
## loupe down; releasing lowers it. Typing keeps Tab.
func set_loupe(on: bool) -> void:
	if on == _loupe:
		return
	_loupe = on
	_apply_size()
	if not _snapshot.is_empty():
		set_snapshot(_snapshot) # size/reach follow
	queue_redraw()


func is_loupe() -> bool:
	return _loupe


func remembered_count() -> int:
	return _remembered.size()


func _input(event: InputEvent) -> void:
	if not visible or _snapshot.is_empty():
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.keycode != KEY_TAB or key.echo:
			return
		var focus := get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit:
			return
		set_loupe(key.pressed)
		get_viewport().set_input_as_handled()


## World XZ -> map point. Radar: player-centred, radius
## metres to the rim. World: the standing zone's 100 m.
func _to_map(wx: float, wz: float) -> Vector2:
	var rect := _map_rect()
	var center := rect.get_center()
	if _mode == "world":
		var zone_center: Vector2 = _snapshot.get(
			"zone_center", Vector2.ZERO)
		var map_scale := rect.size.x / 100.0
		return center + Vector2(wx - zone_center.x,
			wz - zone_center.y) * map_scale
	var map_scale := (rect.size.x * 0.5) / _radius()
	return center + Vector2(
		wx - float(_snapshot.get("player_x", 0.0)),
		wz - float(_snapshot.get("player_z", 0.0))) * map_scale


func _draw() -> void:
	if _snapshot.is_empty():
		return
	var rect := _map_rect()
	# Membrane, not a screen: dark grown surface, amber
	# growth rings, vein spokes wandering off centre.
	# Translucent veil — country shows through.
	draw_rect(Rect2(Vector2.ZERO, size),
		Color(0.05, 0.07, 0.03,
			LOUPE_VEIL_ALPHA if _loupe else VEIL_ALPHA))
	draw_rect(rect, Color(0.09, 0.14, 0.06,
		LOUPE_MAP_ALPHA if _loupe else MAP_ALPHA))
	var center := rect.get_center()
	var amber := Color(0.98, 0.72, 0.25)
	if _mode == "radar":
		for frac: float in [0.33, 0.66, 1.0]:
			draw_arc(center, rect.size.x * 0.5 * frac,
				0.0, TAU, 64,
				Color(amber, 0.28 if frac < 1.0 else 0.55),
				1.5 if frac == 1.0 else 1.0)
		# Vein spokes: deterministic wander, twigs fainter
		# than trunks (branch-depth pulse language, still).
		for spoke: int in range(7):
			var ang := TAU * float(spoke) / 7.0 + 0.4
			var prev := center
			for step: int in range(1, 6):
				var frac := float(step) / 5.0
				var wobble := sin(float(spoke * 7 + step * 3)) \
					* 0.16 * frac
				var point := center + Vector2.from_angle(
					ang + wobble) * rect.size.x * 0.5 * frac
				draw_line(prev, point,
					Color(amber, 0.30 - 0.03 * float(step)),
					1.5)
				prev = point
	if _mode == "world":
		draw_rect(rect.grow(-2.0),
			Color(amber, 0.55), false, 1.5)
	# Amber remembers: the walked trail, older = fainter.
	for i: int in range(_remembered.size()):
		var age := float(i + 1) / float(_remembered.size())
		var point := _to_map(_remembered[i].x,
			_remembered[i].y)
		if rect.grow(2.0).has_point(point):
			draw_circle(point, 2.5,
				Color(amber, 0.15 + 0.55 * age))
	# North: amber bone-tick + N riding the top rim.
	# The map is north-up; the tick is the promise.
	var north := Vector2(center.x, rect.position.y + 4.0)
	draw_colored_polygon(PackedVector2Array([
		north + Vector2(0, -2), north + Vector2(5, 9),
		north + Vector2(-5, 9)]), amber)
	draw_string(get_theme_default_font(),
		north + Vector2(-4.5, 24.0),
		"N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, amber)
	# Dots: flora (toggle), structures, fauna.
	if _show_flora:
		for row: Dictionary in _snapshot.get("flora", []):
			_dot(row, Color(0.35, 0.90, 0.45, 0.75), 2.0)
	for row: Dictionary in _snapshot.get("structures", []):
		_dot(row, Color(0.95, 0.70, 0.30, 0.9), 3.0)
	for row: Dictionary in _snapshot.get("fauna", []):
		var color := Color(0.45, 0.95, 0.60) \
			if bool(row.get("tamed", false)) \
			else Color(0.98, 0.45, 0.55)
		_dot(row, color, 3.0)
	# Radar pings: diamonds, rim-riding when beyond scope
	# (web language — bearing survives range).
	for row: Dictionary in _snapshot.get("pings", []):
		var point := _to_map(float(row["x"]), float(row["z"]))
		var color: Color = row.get("color",
			Color(0.75, 0.45, 1.0))
		if _mode == "radar":
			var offset := point - center
			var rim := rect.size.x * 0.5 - 8.0
			if offset.length() > rim:
				point = center + offset.normalized() * rim
		_diamond(point, 6.0, color)
	# Home arrow on the rim (spawn 0,0), hidden at home.
	var px := float(_snapshot.get("player_x", 0.0))
	var pz := float(_snapshot.get("player_z", 0.0))
	if Vector2(px, pz).length() > 3.0 and _mode == "radar":
		var dir := Vector2(-px, -pz).normalized()
		var point := center + dir * (rect.size.x * 0.5 - 10.0)
		_arrow(point, dir, 8.0, Color(0.98, 0.75, 0.25))
	# The player: a plain amber dot at centre (radar)
	# or true position (world). No player arrow and no
	# screen-white (Adam/Buffy 2026-12-22): the map is
	# north-up and landmarks orient Jonah; facing only
	# drifts the amber floaters while the loupe is held.
	var facing: Vector2 = _snapshot.get("facing",
		Vector2(0, -1))
	var player_point := center if _mode == "radar" \
		else _to_map(px, pz)
	draw_circle(player_point, 3.5, amber)
	draw_arc(player_point, 5.5, 0.0, TAU, 24,
		Color(amber, 0.55), 1.0)
	if _loupe:
		_draw_amber_lens(rect, facing)


## The amber lens itself, drawn over the map only while
## the loupe is held: the map is north-up and still, the
## material over it has thickness. Deterministic layout
## (seeded by index) so floaters are the same old life
## every time Jonah looks, not fresh noise.
func _draw_amber_lens(rect: Rect2, facing: Vector2) -> void:
	var center := rect.get_center()
	var radius := rect.size.x * 0.5
	# Honey rim: concentric amber deepening to the edge,
	# clear centre (edge thickness 58, depth 55).
	for ring: int in range(6):
		var frac := 1.0 - float(ring) * 0.045
		draw_arc(center, radius * frac, 0.0, TAU, 72,
			Color(0.92, 0.60, 0.16, 0.16 - 0.02 * float(ring)),
			radius * 0.035)
	# Flow bands: resin currents curving through the
	# material (flow 46) — without these it is just a
	# yellow tint; with them, amber that flowed and set.
	for band: int in range(5):
		var seed := float(band) * 1.7
		var prev := center + Vector2(-radius, radius * (0.55 - 0.28 * float(band)))
		for step: int in range(1, 25):
			var t := float(step) / 24.0
			var point := center + Vector2(
				-radius + 2.0 * radius * t,
				radius * (0.55 - 0.28 * float(band))
					+ sin(t * 5.0 + seed) * radius * 0.10)
			if point.distance_to(center) < radius:
				draw_line(prev, point,
					Color(0.98, 0.72, 0.25, 0.07), 9.0)
				draw_line(prev, point,
					Color(0.70, 0.42, 0.08, 0.05), 3.0)
			prev = point
	# Tiny floaters at two depths (trapped 56): specks,
	# fibres, bubbles — old life sensed, not identified.
	# Head-turn parallax (drift 48): near floaters drift
	# more against the still map than deep ones.
	var drift := facing.normalized() * radius * 0.035
	for i: int in range(46):
		var ang := fmod(float(i) * 2.39996, TAU)
		var dist := radius * (0.15 + 0.78 * fmod(float(i) * 0.61803, 1.0))
		var near := i % 3 == 0
		var point := center + Vector2.from_angle(ang) * dist \
			+ drift * (1.0 if near else 0.35)
		if point.distance_to(center) > radius - 6.0:
			continue
		if near:
			draw_circle(point, 2.2, Color(0.45, 0.28, 0.06, 0.55))
			draw_line(point, point + Vector2(5, 2),
				Color(0.45, 0.28, 0.06, 0.35), 1.0)
		else:
			draw_circle(point, 1.4, Color(0.60, 0.40, 0.12, 0.35))
	# Specular crescent (polish 68): light on the jewel.
	draw_arc(center, radius * 0.92, PI * 1.05, PI * 1.45,
		32, Color(1.0, 0.95, 0.80, 0.35), 4.0)


func _dot(row: Dictionary, color: Color,
		radius: float) -> void:
	var point := _to_map(float(row["x"]), float(row["z"]))
	if not _map_rect().grow(4.0).has_point(point):
		return
	draw_circle(point, radius, color)


func _diamond(point: Vector2, half: float,
		color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		point + Vector2(0, -half), point + Vector2(half, 0),
		point + Vector2(0, half), point + Vector2(-half, 0),
	]), color)


func _arrow(point: Vector2, dir: Vector2, length: float,
		color: Color) -> void:
	if dir.length() < 0.01:
		dir = Vector2(0, -1)
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([
		point + dir * length,
		point - dir * length * 0.6 + side * length * 0.45,
		point - dir * length * 0.6 - side * length * 0.45,
	]), color)


## Hover names the nearest ping/dot (web hoveredEntity).
func _gui_input(event: InputEvent) -> void:
	# Press and hold the map: loupe down while held
	# (touch parity with holding Tab).
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			set_loupe(button.pressed)
	if event is InputEventMouseMotion:
		var mouse := (event as InputEventMouseMotion).position
		var best := ""
		var best_dist := 18.0
		for key: String in ["pings", "fauna", "structures"]:
			for row: Dictionary in _snapshot.get(key, []):
				var point := _to_map(
					float(row["x"]), float(row["z"]))
				var dist := mouse.distance_to(point)
				if dist < best_dist:
					best_dist = dist
					best = String(row.get("label", ""))
		if best != _hover_text:
			_hover_text = best
			_footer.text = best if not best.is_empty() \
				else String(_snapshot.get("footer", ""))
