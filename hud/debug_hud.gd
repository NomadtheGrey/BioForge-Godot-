class_name BioForgeDebugHud
extends PanelContainer
## Little debug HUD (Adam 2026-12-23): FPS, ping, and
## the other useful counters, F3 to show or hide.
##
## Quiet by law: hidden at rest, no traffic while
## hidden. The relay ping (an HTTPS GET of the relay
## root, timed) and the peer ping (presence debug_ping
## round trip) only run while the panel stands, so a
## normal session pays nothing for this furniture.
##
## Numbers are read, never invented: frame times from
## this panel's own delta ring, engine counters from
## Performance monitors, ping from real round trips.
## A counter with nothing behind it says so plainly
## (solo, unreachable) instead of printing a fake zero.

signal toggled(open: bool)

const RELAY_PING_URL := \
	"https://bioforge-relay.nomadthegrey71.workers.dev/"
const RELAY_PING_SECONDS := 5.0
const REFRESH_SECONDS := 0.25
const FRAME_RING := 180

var _label: Label
var _http: HTTPRequest
var _frames: Array[float] = []
var _refresh_accum := 0.0
var _relay_accum := RELAY_PING_SECONDS
var _relay_sent_msec := 0
var _relay_ping_ms := -1.0
var _relay_state := "not measured yet"
## Fed by main while the panel stands: pos, zone, day,
## seed, peers, peer_ping_ms, room. Kept a plain
## dictionary so the panel never reaches into main.
var context: Dictionary = {}


func _init() -> void:
	name = "DebugHud"
	visible = false
	# Bottom-left, clear of the toolbar row and the
	# right rail; the minimap veil owns top-left.
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = 16.0
	offset_top = -252.0
	offset_right = 332.0
	offset_bottom = -16.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.05, 0.72)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override(
		"font_color", Color(0.82, 0.95, 0.88))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_http = HTTPRequest.new()
	_http.timeout = 4.0
	add_child(_http)
	_http.request_completed.connect(_on_relay_ping_done)


## Show or hide; returns the new state. Opening
## measures the relay at once instead of making the
## reader wait out the first interval.
func toggle() -> bool:
	visible = not visible
	if visible:
		_relay_accum = RELAY_PING_SECONDS
		_refresh()
	toggled.emit(visible)
	return visible


func _process(delta: float) -> void:
	if not visible:
		return
	_frames.append(delta * 1000.0)
	if _frames.size() > FRAME_RING:
		_frames.pop_front()
	_refresh_accum += delta
	if _refresh_accum >= REFRESH_SECONDS:
		_refresh_accum = 0.0
		_refresh()
	_relay_accum += delta
	if _relay_accum >= RELAY_PING_SECONDS:
		_relay_accum = 0.0
		_ping_relay()


func _ping_relay() -> void:
	if _http.get_http_client_status() \
			!= HTTPClient.STATUS_DISCONNECTED:
		return
	_relay_sent_msec = Time.get_ticks_msec()
	var err := _http.request(RELAY_PING_URL)
	if err != OK:
		_relay_ping_ms = -1.0
		_relay_state = "unreachable (error " \
			+ str(err) + ")"


func _on_relay_ping_done(result: int,
		response_code: int, _headers: PackedStringArray,
		_body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_relay_ping_ms = -1.0
		_relay_state = "unreachable"
		return
	_relay_ping_ms = float(
		Time.get_ticks_msec() - _relay_sent_msec)
	_relay_state = "HTTP " + str(response_code)


## Frame ring reduced to avg / worst / 1% low fps.
## Static and pure so the driven test can walk it
## with a known ring instead of trusting a live one.
static func frame_stats(samples_ms: Array) -> Dictionary:
	if samples_ms.is_empty():
		return {"avg_ms": 0.0, "worst_ms": 0.0,
			"low_fps": 0.0}
	var sorted: Array[float] = []
	var total := 0.0
	for sample: Variant in samples_ms:
		var ms := float(sample)
		sorted.append(ms)
		total += ms
	sorted.sort()
	var avg := total / float(sorted.size())
	var worst := sorted[sorted.size() - 1]
	# 1% low: mean of the slowest hundredth, as fps.
	var tail := maxi(1, int(ceil(
		float(sorted.size()) * 0.01)))
	var tail_total := 0.0
	for i: int in range(tail):
		tail_total += sorted[sorted.size() - 1 - i]
	var tail_avg := tail_total / float(tail)
	return {
		"avg_ms": avg,
		"worst_ms": worst,
		"low_fps": 1000.0 / tail_avg \
			if tail_avg > 0.0 else 0.0,
	}


static func fmt_ms(ms: float) -> String:
	if ms < 0.0:
		return "—"
	return "%.1f ms" % ms


func _refresh() -> void:
	var stats := frame_stats(_frames)
	var fps := Engine.get_frames_per_second()
	var lines: Array[String] = []
	lines.append("DEBUG  (F3 hides)")
	lines.append("fps %d   frame %s avg · %s worst"
		% [fps, fmt_ms(float(stats["avg_ms"])),
			fmt_ms(float(stats["worst_ms"]))])
	lines.append("1%% low %.0f fps   process %s · physics %s"
		% [float(stats["low_fps"]),
			fmt_ms(Performance.get_monitor(
				Performance.TIME_PROCESS) * 1000.0),
			fmt_ms(Performance.get_monitor(
				Performance.TIME_PHYSICS_PROCESS)
				* 1000.0)])
	lines.append("draw calls %d   objects %d   prims %dk"
		% [int(Performance.get_monitor(
				Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(
				Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
			int(Performance.get_monitor(
				Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
				/ 1000.0)])
	lines.append("mem %.0f MB static · %.0f MB video   nodes %d"
		% [Performance.get_monitor(
				Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(
				Performance.RENDER_VIDEO_MEM_USED)
				/ 1048576.0,
			int(Performance.get_monitor(
				Performance.OBJECT_NODE_COUNT))])
	var pos: Vector3 = context.get("pos", Vector3.ZERO)
	var zone: Vector2i = context.get("zone", Vector2i.ZERO)
	lines.append("pos %.1f, %.1f, %.1f   zone %d, %d"
		% [pos.x, pos.y, pos.z, zone.x, zone.y])
	var day := String(context.get("day", ""))
	var seed_text := String(context.get("seed", ""))
	if not day.is_empty() or not seed_text.is_empty():
		lines.append((day + "   seed " + seed_text)
			.strip_edges())
	var peers := int(context.get("peers", 0))
	var peer_ping := float(context.get("peer_ping_ms", -1.0))
	var room := String(context.get("room", ""))
	if peers > 0:
		lines.append("ping peer %s   peers %d · room %s"
			% [fmt_ms(peer_ping), peers, room])
	else:
		lines.append("ping peer — (solo)")
	lines.append("ping relay %s   %s"
		% [fmt_ms(_relay_ping_ms), _relay_state])
	_label.text = "\n".join(lines)
