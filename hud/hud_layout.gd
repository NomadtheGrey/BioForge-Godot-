class_name BioForgeHudLayout
extends RefCounted
## Device-local HUD arrangement (parity landing: HUD
## finish) — port of web src/hooks/useHudLayout.ts +
## the HudPanel heal law in src/components/HudPanel.tsx.
##
## Positions are OFFSETS from each panel's default
## anchor, one per screen SHAPE (landscape / portrait):
## an offset that is a gentle nudge on a wide monitor
## is an exile on a tall phone, and rotating must swap
## arrangements wholesale instead of scrambling one.
## The store is device-local (user://hud_layout.json),
## never world data — the task pins device-local
## persistence; riding the save is a named seam.
##
## Safety law carried from the web's PR #56 wounds:
##  - sanitize: a bad offset entry is DROPPED (panel
##    falls back home), never carried; legacy flat
##    {x, y} migrates into the landscape bucket.
##  - equality bail: writing the standing value is a
##    no-op, so a measure-and-nudge caller can never
##    feed itself forever.
##  - non-finite offsets are refused outright.
##  - heal: a zero-size rect is UNMEASURABLE (hidden /
##    chipped away), not off-screen — never heal it;
##    healing from it loops forever. Heal fires at
##    most once per resize tick (the HUD owns ticks).

const DEFAULT_PATH := "user://hud_layout.json"
const ORIENTATIONS: Array[String] = ["landscape", "portrait"]
## A resting offset beyond this is poison, not taste.
const MAX_OFFSET := 4096.0
## Reachability floor (web HudPanel): at least this
## many pixels of a panel stay on screen each axis.
const MIN_VISIBLE := 56.0
const EDGE := 8.0

var _path: String = DEFAULT_PATH
## id -> {orientation -> Vector2}
var _offsets: Dictionary = {}


## `path` is injectable so the driven test never
## touches the player's real arrangement.
func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	load_layout()


## Which shape is the screen right now? Square counts
## as tall — it behaves like portrait for furniture.
static func orientation_of(viewport_size: Vector2) -> String:
	return "landscape" if viewport_size.x > viewport_size.y \
		else "portrait"


## One offset, proven safe: a Dictionary whose x and y
## are finite numbers inside the sane bound. Anything
## else is not an offset at all.
static func usable_offset(raw: Variant) -> Variant:
	if not raw is Dictionary:
		return null
	var entry: Dictionary = raw
	var x: Variant = entry.get("x")
	var y: Variant = entry.get("y")
	if not (x is float or x is int) \
			or not (y is float or y is int):
		return null
	var offset := Vector2(float(x), float(y))
	if not is_finite(offset.x) or not is_finite(offset.y):
		return null
	if absf(offset.x) > MAX_OFFSET \
			or absf(offset.y) > MAX_OFFSET:
		return null
	return offset


## Validate an arrangement from ANY source. Good
## entries pass untouched; bad buckets drop alone.
static func sanitize(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not raw is Dictionary:
		return out
	var parsed: Dictionary = raw
	var raw_offsets: Variant = parsed.get("offsets", {})
	if not raw_offsets is Dictionary:
		return out
	for id: Variant in raw_offsets:
		var entry: Variant = raw_offsets[id]
		# Legacy flat offset -> landscape bucket.
		var flat: Variant = usable_offset(entry)
		if flat != null:
			out[String(id)] = {"landscape": flat}
			continue
		if entry is Dictionary:
			var per: Dictionary = {}
			for shape: String in ORIENTATIONS:
				var bucket: Variant = usable_offset(
					entry.get(shape))
				if bucket != null:
					per[shape] = bucket
			if not per.is_empty():
				out[String(id)] = per
	return out


func load_layout() -> void:
	_offsets = {}
	if not FileAccess.file_exists(_path):
		return
	var file := FileAccess.open(_path, FileAccess.READ)
	if file == null:
		return
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		return
	_offsets = sanitize(json.data)


## Persist. A device that refuses storage just loses
## persistence; the arrangement still works live.
func save_layout() -> bool:
	var stored: Dictionary = {}
	for id: String in _offsets:
		var per: Dictionary = {}
		for shape: String in _offsets[id]:
			var offset: Vector2 = _offsets[id][shape]
			per[shape] = {"x": offset.x, "y": offset.y}
		stored[id] = per
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"offsets": stored}))
	file.close()
	return true


func offset_of(panel_id: String, orientation: String) -> Vector2:
	var per: Dictionary = _offsets.get(panel_id, {})
	return per.get(orientation, Vector2.ZERO)


## Record a drag's resting offset (called live while
## dragging). Returns true only when the value moved —
## the equality bail. Non-finite is refused.
func set_offset(panel_id: String, offset: Vector2,
		orientation: String) -> bool:
	if not is_finite(offset.x) or not is_finite(offset.y):
		return false
	offset = Vector2(
		clampf(offset.x, -MAX_OFFSET, MAX_OFFSET),
		clampf(offset.y, -MAX_OFFSET, MAX_OFFSET))
	if offset_of(panel_id, orientation) == offset:
		return false
	var per: Dictionary = _offsets.get(panel_id, {})
	per[orientation] = offset
	_offsets[panel_id] = per
	save_layout()
	return true


## Options screen: forget every drag offset, both
## shapes; panels go home.
func reset_positions() -> void:
	_offsets = {}
	save_layout()


func is_empty() -> bool:
	return _offsets.is_empty()


## The heal nudge for one panel rect (web HudPanel):
## Vector2.ZERO when reachable enough OR unmeasurable.
## A zero-size rect (hidden, chipped, display:none in
## web words) must never be healed — nudging its
## offset can never change the measurement.
static func heal_nudge(rect: Rect2,
		viewport_size: Vector2) -> Vector2:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return Vector2.ZERO
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Vector2.ZERO
	var visible_w := minf(rect.position.x + rect.size.x,
		viewport_size.x) - maxf(rect.position.x, 0.0)
	var visible_h := minf(rect.position.y + rect.size.y,
		viewport_size.y) - maxf(rect.position.y, 0.0)
	# A panel shorter than the floor (a 30 px zone
	# label, a 48 px seat) is reachable when ALL of
	# it shows — the floor is per-axis min(56, size),
	# else every label heals itself to the bottom
	# edge on the first resize. (Web panels are all
	# taller than 56; Godot labels are not.)
	var need_w := minf(MIN_VISIBLE, rect.size.x)
	var need_h := minf(MIN_VISIBLE, rect.size.y)
	if visible_w >= need_w and visible_h >= need_h:
		return Vector2.ZERO
	var nudge := Vector2.ZERO
	if visible_w < need_w:
		if rect.size.x > viewport_size.x - EDGE * 2.0 \
				or rect.position.x < 0.0:
			nudge.x = EDGE - rect.position.x
		else:
			nudge.x = viewport_size.x - EDGE \
				- (rect.position.x + rect.size.x)
	if visible_h < need_h:
		if rect.size.y > viewport_size.y - EDGE * 2.0 \
				or rect.position.y < 0.0:
			nudge.y = EDGE - rect.position.y
		else:
			nudge.y = viewport_size.y - EDGE \
				- (rect.position.y + rect.size.y)
	return nudge
