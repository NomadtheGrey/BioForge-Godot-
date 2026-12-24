class_name BioForgeHudIcons
extends RefCounted
## Procedural HUD icons (2026-12-18, Adam: "we lost our
## gauntlet icons in Godot").
##
## Provenance: web HUD.tsx tool tiles wear emoji faces
## (sparkles / magnifier / sprout / droplet / honey pot /
## crane / dagger-or-target, lock when the module is not
## grafted) and the quick-nav / Left Hand tiles wear
## lucide line icons. The Godot conversion kept the icon
## NAMES as item data (items/item_data.gd) but never drew
## a face, so the gauntlet bar shipped as bare text.
##
## Why drawn, not emoji text: Godot's default font has no
## colour-emoji glyphs, so the web's emoji would render
## as boxes or monochrome outlines depending on platform.
## These are the same faces redrawn as small vector-ish
## shapes into ImageTextures at first use — no asset
## files, no font gamble, tinted per tool in the web's
## own colours. Cached by name + colour; a locked tile
## asks for the lock in slate, an active tile for its
## tool colour, and both are just cache entries.

const SIZE := 96

static var _cache: Dictionary = {}


## The icon texture for a face name, drawn in `color`
## (accent details derive from it). Unknown names get a
## plain disc — a missing face must never crash the HUD.
static func icon(face: String, color: Color) -> Texture2D:
	var key := face + "|" + color.to_html()
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_draw(img, face, color)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _draw(img: Image, face: String, c: Color) -> void:
	var light := c.lightened(0.45)
	var dark := c.darkened(0.35)
	match face:
		"sparkles": # Harvest Glove (web ✨)
			_poly(img, _star(Vector2(42, 46), 30.0, 11.0), c)
			_poly(img, _star(Vector2(72, 24), 13.0, 5.0), light)
			_poly(img, _star(Vector2(74, 70), 10.0, 4.0), light)
		"scan": # Bio-Scanner (web 🔍)
			_ring(img, Vector2(42, 42), 24.0, 9.0, c)
			_seg(img, Vector2(60, 60), Vector2(80, 80), 11.0, c)
			_disc(img, Vector2(42, 42), 7.0, light)
		"sprout": # Planter Trowel (web 🌱)
			_seg(img, Vector2(48, 84), Vector2(48, 46), 8.0, dark)
			_ellipse(img, Vector2(33, 34), Vector2(19, 10), -0.7, dark)
			_ellipse(img, Vector2(63, 30), Vector2(19, 10), 0.7, c)
			_seg(img, Vector2(26, 86), Vector2(70, 86), 7.0, dark)
		"droplet": # Solvent Sprayer (web 💧)
			_poly(img, PackedVector2Array([
				Vector2(48, 8), Vector2(64, 44),
				Vector2(48, 58), Vector2(32, 44)]), c)
			_disc(img, Vector2(48, 60), 21.0, c)
			_disc(img, Vector2(40, 56), 6.0, light)
		"honey": # Taming Lure (web 🍯)
			_rrect(img, Rect2(28, 34, 40, 48), 12.0, c)
			_rrect(img, Rect2(24, 26, 48, 14), 6.0, dark)
			_disc(img, Vector2(48, 58), 11.0, light)
			_seg(img, Vector2(60, 40), Vector2(60, 56), 7.0, light)
		"hammer": # Bio-Builder (web 🏗️) + Forge quick-nav
			_seg(img, Vector2(30, 78), Vector2(58, 42), 11.0, dark)
			_poly(img, PackedVector2Array([
				Vector2(34, 30), Vector2(72, 12),
				Vector2(84, 32), Vector2(60, 48),
				Vector2(48, 36), Vector2(40, 44)]), c)
		"dagger": # Striker, close draw (web 🗡️)
			_poly(img, PackedVector2Array([
				Vector2(76, 12), Vector2(62, 50),
				Vector2(48, 56), Vector2(54, 40)]), light)
			_seg(img, Vector2(40, 44), Vector2(58, 62), 9.0, c)
			_seg(img, Vector2(50, 56), Vector2(28, 78), 11.0, dark)
			_disc(img, Vector2(25, 81), 7.0, c)
		"target": # Striker, ranged draw (web 🎯)
			_ring(img, Vector2(48, 48), 32.0, 10.0, c)
			_ring(img, Vector2(48, 48), 18.0, 9.0, light)
			_disc(img, Vector2(48, 48), 7.0, c)
		"lock": # Module not grafted yet (web 🔒)
			_arc(img, Vector2(48, 42), 17.0, 9.0, PI, TAU, c)
			_rrect(img, Rect2(26, 42, 44, 40), 8.0, c)
			_disc(img, Vector2(48, 58), 7.0, dark)
			_seg(img, Vector2(48, 60), Vector2(48, 72), 7.0, dark)
		"shield": # Left Hand shield / BRACE (web Shield)
			_poly(img, PackedVector2Array([
				Vector2(48, 10), Vector2(76, 20),
				Vector2(76, 48), Vector2(48, 86),
				Vector2(20, 48), Vector2(20, 20)]), c)
			_poly(img, PackedVector2Array([
				Vector2(48, 22), Vector2(65, 28),
				Vector2(65, 47), Vector2(48, 72),
				Vector2(31, 47), Vector2(31, 28)]), light)
		"lantern": # Left Hand lantern — a hanging lantern,
			# not the web's flashlight (Adam, 2026-12-23:
			# "should we make that more lantern-ey?").
			# Ring and bail to hang it by, cap roof, glass
			# cage with the flame inside, base tray.
			_ring(img, Vector2(48, 13), 7.0, 5.0, dark)
			_seg(img, Vector2(43, 18), Vector2(34, 31), 5.0, dark)
			_seg(img, Vector2(53, 18), Vector2(62, 31), 5.0, dark)
			_poly(img, PackedVector2Array([
				Vector2(36, 42), Vector2(60, 42),
				Vector2(64, 72), Vector2(32, 72)]), light)
			_poly(img, PackedVector2Array([
				Vector2(48, 45), Vector2(57, 60),
				Vector2(48, 71), Vector2(39, 60)]), dark)
			_poly(img, PackedVector2Array([
				Vector2(48, 51), Vector2(54, 61),
				Vector2(48, 69), Vector2(42, 61)]), c)
			_disc(img, Vector2(48, 63), 3.5, light)
			_seg(img, Vector2(36, 42), Vector2(32, 72), 6.0, dark)
			_seg(img, Vector2(60, 42), Vector2(64, 72), 6.0, dark)
			_seg(img, Vector2(42, 42), Vector2(41, 72), 4.0, dark)
			_seg(img, Vector2(54, 42), Vector2(55, 72), 4.0, dark)
			_poly(img, PackedVector2Array([
				Vector2(29, 38), Vector2(67, 38),
				Vector2(58, 27), Vector2(38, 27)]), c)
			_seg(img, Vector2(28, 39), Vector2(68, 39), 6.0, dark)
			_rrect(img, Rect2(28, 72, 40, 10), 4.0, c)
			_seg(img, Vector2(37, 87), Vector2(59, 87), 6.0, dark)
		"hand": # Left Hand empty / USE (web ✋)
			_rrect(img, Rect2(30, 42, 38, 42), 14.0, c)
			for i in range(4):
				var x := 36.0 + float(i) * 9.5
				_seg(img, Vector2(x, 46), Vector2(x, 20.0
					+ (6.0 if i == 0 or i == 3 else 0.0)),
					8.5, c)
			_seg(img, Vector2(32, 62), Vector2(16, 50), 9.0, c)
		"backpack": # Pouch quick-nav (web Backpack)
			_rrect(img, Rect2(26, 24, 44, 60), 16.0, c)
			_rrect(img, Rect2(36, 52, 24, 22), 8.0, light)
			_arc(img, Vector2(48, 26), 13.0, 7.0, PI, TAU, dark)
		"save": # Session SAVE (web Save)
			_rrect(img, Rect2(20, 18, 56, 60), 8.0, c)
			_rrect(img, Rect2(34, 18, 28, 24), 4.0, light)
			_rrect(img, Rect2(32, 54, 32, 24), 4.0, dark)
		"gear": # OPTIONS (web Settings2)
			for i in range(8):
				var a := TAU * float(i) / 8.0
				_seg(img, Vector2(48, 48) + Vector2(cos(a),
					sin(a)) * 24.0, Vector2(48, 48)
					+ Vector2(cos(a), sin(a)) * 36.0, 11.0, c)
			_ring(img, Vector2(48, 48), 24.0, 13.0, c)
			_disc(img, Vector2(48, 48), 9.0, light)
		"chevron_left":
			_seg(img, Vector2(62, 22), Vector2(36, 48), 12.0, c)
			_seg(img, Vector2(36, 48), Vector2(62, 74), 12.0, c)
		"chevron_right":
			_seg(img, Vector2(34, 22), Vector2(60, 48), 12.0, c)
			_seg(img, Vector2(60, 48), Vector2(34, 74), 12.0, c)
		"move": # Touch MOVE — footprints (web Footprints)
			_ellipse(img, Vector2(36, 34), Vector2(11, 17), 0.25, c)
			_ellipse(img, Vector2(62, 62), Vector2(11, 17), 0.25, light)
		"jump": # Touch JUMP — up arrow
			_poly(img, PackedVector2Array([
				Vector2(48, 14), Vector2(72, 44),
				Vector2(57, 44), Vector2(57, 72),
				Vector2(39, 72), Vector2(39, 44),
				Vector2(24, 44)]), c)
			_seg(img, Vector2(26, 84), Vector2(70, 84), 7.0, dark)
		"leaf": # Generic pouch row face
			_ellipse(img, Vector2(48, 48), Vector2(30, 16), -0.8, c)
			_seg(img, Vector2(28, 68), Vector2(68, 28), 5.0, dark)
		"play":
			_poly(img, PackedVector2Array([
				Vector2(34, 22), Vector2(74, 48),
				Vector2(34, 74)]), c)
		"dice": # Seed roll (web Dices)
			_rrect(img, Rect2(22, 22, 52, 52), 12.0, c)
			for dot: Vector2 in [Vector2(36, 36),
					Vector2(60, 36), Vector2(48, 48),
					Vector2(36, 60), Vector2(60, 60)]:
				_disc(img, dot, 6.0, dark)
		"trash": # Delete / remove (web Trash2)
			_seg(img, Vector2(24, 30), Vector2(72, 30), 8.0, c)
			_seg(img, Vector2(40, 30), Vector2(40, 20), 8.0, c)
			_seg(img, Vector2(40, 20), Vector2(56, 20), 8.0, c)
			_seg(img, Vector2(56, 20), Vector2(56, 30), 8.0, c)
			_poly(img, PackedVector2Array([
				Vector2(32, 34), Vector2(64, 34),
				Vector2(60, 80), Vector2(36, 80)]), c)
			_seg(img, Vector2(44, 44), Vector2(45, 70), 6.0, dark)
			_seg(img, Vector2(54, 44), Vector2(53, 70), 6.0, dark)
		"cloud": # Cloud saves door (web Cloud)
			_disc(img, Vector2(38, 58), 17.0, c)
			_disc(img, Vector2(58, 48), 21.0, c)
			_rrect(img, Rect2(24, 52, 52, 24), 12.0, c)
		"download": # Bring a cloud world down
			_seg(img, Vector2(48, 18), Vector2(48, 56), 10.0, c)
			_poly(img, PackedVector2Array([
				Vector2(28, 44), Vector2(68, 44),
				Vector2(48, 70)]), c)
			_seg(img, Vector2(26, 82), Vector2(70, 82), 8.0, dark)
		"close": # Panel close (web X)
			_seg(img, Vector2(30, 30), Vector2(66, 66), 11.0, c)
			_seg(img, Vector2(66, 30), Vector2(30, 66), 11.0, c)
		"check": # ON / ready state
			_seg(img, Vector2(24, 52), Vector2(42, 70), 12.0, c)
			_seg(img, Vector2(42, 70), Vector2(74, 28), 12.0, c)
		"book": # Codex / knowledge seats
			_poly(img, PackedVector2Array([
				Vector2(48, 30), Vector2(30, 22),
				Vector2(24, 26), Vector2(24, 74),
				Vector2(42, 68), Vector2(48, 72)]), c)
			_poly(img, PackedVector2Array([
				Vector2(48, 30), Vector2(66, 22),
				Vector2(72, 26), Vector2(72, 74),
				Vector2(54, 68), Vector2(48, 72)]), light)
		"volume": # Sound shelf rows
			_poly(img, PackedVector2Array([
				Vector2(22, 40), Vector2(36, 40),
				Vector2(54, 24), Vector2(54, 72),
				Vector2(36, 56), Vector2(22, 56)]), c)
			_arc(img, Vector2(56, 48), 16.0, 7.0,
				-1.1, 1.1, light)
			_arc(img, Vector2(56, 48), 27.0, 7.0,
				-1.1, 1.1, c)
		"helmet": # Forge helmet tab / KNOW gear
			_arc(img, Vector2(48, 52), 28.0, 13.0, PI, TAU, c)
			_seg(img, Vector2(20, 52), Vector2(76, 52), 10.0, c)
			_seg(img, Vector2(34, 66), Vector2(62, 66), 8.0, light)
		"boots": # Quicksteps tab / MOVE gear
			_poly(img, PackedVector2Array([
				Vector2(34, 16), Vector2(52, 16),
				Vector2(52, 52), Vector2(74, 62),
				Vector2(74, 76), Vector2(34, 76)]), c)
			_seg(img, Vector2(34, 76), Vector2(74, 76), 8.0, dark)
		"question": # HOW door — a plain question mark
			_arc(img, Vector2(48, 38), 17.0, 11.0,
				PI * 0.95, TAU * 1.08, c)
			_seg(img, Vector2(63, 46), Vector2(48, 58),
				11.0, c)
			_disc(img, Vector2(48, 76), 6.5, light)
		"scroll": # QUESTS door — a rolled list
			_rrect(img, Rect2(28, 20, 40, 56), 6.0, c)
			_seg(img, Vector2(36, 36), Vector2(60, 36),
				6.0, dark)
			_seg(img, Vector2(36, 48), Vector2(60, 48),
				6.0, dark)
			_seg(img, Vector2(36, 60), Vector2(52, 60),
				6.0, dark)
		"people": # ONLINE door — two heads, presence
			_disc(img, Vector2(36, 38), 13.0, c)
			_disc(img, Vector2(62, 38), 13.0, light)
			_arc(img, Vector2(36, 78), 17.0, 11.0,
				PI, TAU, c)
			_arc(img, Vector2(62, 78), 17.0, 11.0,
				PI, TAU, light)
		"box": # Generic structure/storage row face
			_rrect(img, Rect2(22, 30, 52, 46), 7.0, c)
			_seg(img, Vector2(22, 46), Vector2(74, 46), 6.0, dark)
			_seg(img, Vector2(48, 30), Vector2(48, 46), 6.0, dark)
		_:
			_disc(img, Vector2(48, 48), 26.0, c)


## Four-point sparkle star points around a centre.
static func _star(centre: Vector2, outer: float,
		inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(8):
		var a := -PI / 2.0 + TAU * float(i) / 8.0
		var r := outer if i % 2 == 0 else inner
		pts.append(centre + Vector2(cos(a), sin(a)) * r)
	return pts


# --- Shape primitives: each blends its colour over the
# image with a 1px anti-aliased edge (signed distance). ---

static func _blend(img: Image, x: int, y: int,
		col: Color, coverage: float) -> void:
	if coverage <= 0.0 or x < 0 or y < 0 \
			or x >= SIZE or y >= SIZE:
		return
	var src := Color(col.r, col.g, col.b,
		col.a * clampf(coverage, 0.0, 1.0))
	var dst := img.get_pixel(x, y)
	var out_a := src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.0:
		return
	img.set_pixel(x, y, Color(
		(src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / out_a,
		(src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / out_a,
		(src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / out_a,
		out_a))


static func _disc(img: Image, centre: Vector2,
		radius: float, col: Color) -> void:
	var lo := (centre - Vector2(radius + 2, radius + 2)).floor()
	var hi := (centre + Vector2(radius + 2, radius + 2)).ceil()
	for y in range(int(lo.y), int(hi.y) + 1):
		for x in range(int(lo.x), int(hi.x) + 1):
			var d := Vector2(x, y).distance_to(centre) - radius
			_blend(img, x, y, col, 0.5 - d)


static func _ring(img: Image, centre: Vector2, radius: float,
		width: float, col: Color) -> void:
	var ext := radius + width
	var lo := (centre - Vector2(ext + 2, ext + 2)).floor()
	var hi := (centre + Vector2(ext + 2, ext + 2)).ceil()
	for y in range(int(lo.y), int(hi.y) + 1):
		for x in range(int(lo.x), int(hi.x) + 1):
			var d := absf(Vector2(x, y).distance_to(centre)
				- radius) - width * 0.5
			_blend(img, x, y, col, 0.5 - d)


## Ring segment between two angles (radians, screen
## space: PI..TAU is the top half — a lock shackle).
static func _arc(img: Image, centre: Vector2, radius: float,
		width: float, from_a: float, to_a: float,
		col: Color) -> void:
	var ext := radius + width
	var lo := (centre - Vector2(ext + 2, ext + 2)).floor()
	var hi := (centre + Vector2(ext + 2, ext + 2)).ceil()
	var end_a := centre + Vector2(cos(from_a), sin(from_a)) * radius
	var end_b := centre + Vector2(cos(to_a), sin(to_a)) * radius
	for y in range(int(lo.y), int(hi.y) + 1):
		for x in range(int(lo.x), int(hi.x) + 1):
			var p := Vector2(x, y)
			var a := (p - centre).angle()
			if a < 0.0:
				a += TAU
			var d: float
			if a >= from_a and a <= to_a:
				d = absf(p.distance_to(centre) - radius) \
					- width * 0.5
			else:
				d = minf(p.distance_to(end_a),
					p.distance_to(end_b)) - width * 0.5
			_blend(img, x, y, col, 0.5 - d)


static func _seg(img: Image, a: Vector2, b: Vector2,
		width: float, col: Color) -> void:
	var pad := width * 0.5 + 2.0
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) \
		- Vector2(pad, pad)
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) \
		+ Vector2(pad, pad)
	for y in range(int(floor(lo.y)), int(ceil(hi.y)) + 1):
		for x in range(int(floor(lo.x)), int(ceil(hi.x)) + 1):
			var p := Vector2(x, y)
			var ab := b - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(),
				0.0, 1.0)
			var d := p.distance_to(a + ab * t) - width * 0.5
			_blend(img, x, y, col, 0.5 - d)


static func _poly(img: Image, pts: PackedVector2Array,
		col: Color) -> void:
	var lo := pts[0]
	var hi := pts[0]
	for p: Vector2 in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for y in range(int(floor(lo.y)) - 2, int(ceil(hi.y)) + 3):
		for x in range(int(floor(lo.x)) - 2, int(ceil(hi.x)) + 3):
			var p := Vector2(x, y)
			var edge := INF
			for i in range(pts.size()):
				var a := pts[i]
				var b := pts[(i + 1) % pts.size()]
				var ab := b - a
				var t := clampf((p - a).dot(ab)
					/ ab.length_squared(), 0.0, 1.0)
				edge = minf(edge, p.distance_to(a + ab * t))
			var inside := Geometry2D.is_point_in_polygon(p, pts)
			_blend(img, x, y, col, 0.5 + edge if inside
				else 0.5 - edge)


static func _rrect(img: Image, rect: Rect2, radius: float,
		col: Color) -> void:
	var centre := rect.get_center()
	var half := rect.size * 0.5 - Vector2(radius, radius)
	for y in range(int(floor(rect.position.y)) - 2,
			int(ceil(rect.end.y)) + 3):
		for x in range(int(floor(rect.position.x)) - 2,
				int(ceil(rect.end.x)) + 3):
			var q := (Vector2(x, y) - centre).abs() - half
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)) \
				.length() + minf(maxf(q.x, q.y), 0.0) - radius
			_blend(img, x, y, col, 0.5 - d)


static func _ellipse(img: Image, centre: Vector2,
		radii: Vector2, angle: float, col: Color) -> void:
	var ext := maxf(radii.x, radii.y) + 2.0
	var rot := Vector2(cos(-angle), sin(-angle))
	for y in range(int(floor(centre.y - ext)),
			int(ceil(centre.y + ext)) + 1):
		for x in range(int(floor(centre.x - ext)),
				int(ceil(centre.x + ext)) + 1):
			var p := Vector2(x, y) - centre
			var local := Vector2(
				p.x * rot.x - p.y * rot.y,
				p.x * rot.y + p.y * rot.x)
			var k := Vector2(local.x / radii.x,
				local.y / radii.y).length()
			var d := (k - 1.0) * minf(radii.x, radii.y)
			_blend(img, x, y, col, 0.5 - d)
