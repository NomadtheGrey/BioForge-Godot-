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

var _snapshot: Dictionary = {}
var _mode := "radar" # radar | world
var _show_flora := false
var _expanded := false
var _header: Label
var _footer: Label
var _hover_text := ""

const HEADER_H := 34.0
const FOOTER_H := 24.0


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
	var side := 248.0 if _expanded else 184.0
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
	visible = not snapshot.is_empty()
	if _header != null:
		_header.text = "PRISMATIC RADAR" if _mode == "radar" \
			else "VERGE SURVEY"
		_footer.text = _hover_text if not _hover_text.is_empty() \
			else String(snapshot.get("footer", ""))
	queue_redraw()


func _map_rect() -> Rect2:
	return Rect2(Vector2(0, HEADER_H),
		Vector2(size.x, size.y - HEADER_H - FOOTER_H))


func _radius() -> float:
	return 40.0 if _expanded else 25.0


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
	draw_rect(Rect2(Vector2.ZERO, size),
		Color(0.02, 0.05, 0.08, 0.88))
	draw_rect(rect, Color(0.03, 0.10, 0.13, 0.95))
	var center := rect.get_center()
	# Range rings + cross (radar) / zone border (world).
	if _mode == "radar":
		for frac: float in [0.33, 0.66, 1.0]:
			draw_arc(center, rect.size.x * 0.5 * frac,
				0.0, TAU, 48, Color(0.20, 0.75, 0.85, 0.35),
				1.0)
		draw_line(Vector2(center.x, rect.position.y),
			Vector2(center.x, rect.position.y + rect.size.y),
			Color(0.20, 0.75, 0.85, 0.18), 1.0)
		draw_line(Vector2(rect.position.x, center.y),
			Vector2(rect.position.x + rect.size.x, center.y),
			Color(0.20, 0.75, 0.85, 0.18), 1.0)
	if _mode == "world":
		draw_rect(rect.grow(-2.0),
			Color(0.20, 0.75, 0.85, 0.5), false, 1.5)
	draw_string(get_theme_default_font(),
		rect.position + Vector2(rect.size.x * 0.5 - 4.0, 16.0),
		"N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
		Color(0.55, 0.95, 1.0))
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
	# The player: facing arrow at centre (radar) or true
	# position (world).
	var facing: Vector2 = _snapshot.get("facing",
		Vector2(0, -1))
	var player_point := center if _mode == "radar" \
		else _to_map(px, pz)
	_arrow(player_point, facing.normalized(), 10.0,
		Color.WHITE)
	draw_circle(player_point, 3.0, Color.WHITE)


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
