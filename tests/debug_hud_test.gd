extends Node
## Driven proof for the debug HUD (Adam 2026-12-23):
## F3 panel hidden at rest, frame stats honest on a
## known ring, peer ping round trip measured from a
## real pong envelope, solo says solo. No network:
## the relay ping is not fired here.
## Run: godot --headless --path . \
##   res://tests/debug_hud_test.tscn

var _failures: Array[String] = []
var _checks := 0


func _check(name: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("ok - ", name)
	else:
		_failures.append(name + " " + detail)
		print("FAIL - ", name, " ", detail)


func _ready() -> void:
	# Frame stats on a known ring: 99 frames at 10 ms
	# and one 100 ms hitch.
	var ring: Array[float] = []
	for i: int in range(99):
		ring.append(10.0)
	ring.append(100.0)
	var stats := BioForgeDebugHud.frame_stats(ring)
	_check("avg frame honest",
		absf(float(stats["avg_ms"]) - 10.9) < 0.01,
		str(stats["avg_ms"]))
	_check("worst frame is the hitch",
		float(stats["worst_ms"]) == 100.0,
		str(stats["worst_ms"]))
	_check("1% low reads the hitch as 10 fps",
		absf(float(stats["low_fps"]) - 10.0) < 0.01,
		str(stats["low_fps"]))
	var empty := BioForgeDebugHud.frame_stats([])
	_check("empty ring reads zero, not a crash",
		float(empty["avg_ms"]) == 0.0)
	_check("missing ping prints a dash",
		BioForgeDebugHud.fmt_ms(-1.0) == "—")
	_check("real ping prints ms",
		BioForgeDebugHud.fmt_ms(12.34) == "12.3 ms")

	# Panel: hidden at rest, toggle speaks.
	var panel := BioForgeDebugHud.new()
	add_child(panel)
	_check("hidden at rest", not panel.visible)
	var heard: Array[bool] = []
	panel.toggled.connect(
		func(open: bool) -> void: heard.append(open))
	_check("toggle opens", panel.toggle() and panel.visible)
	_check("toggle signal heard", heard == [true])
	panel.context = {"peers": 0}
	panel._refresh()
	_check("solo ping says solo",
		panel._label.text.contains("ping peer — (solo)"),
		panel._label.text)
	_check("fps line stands",
		panel._label.text.contains("fps "))
	panel.context = {"peers": 2, "peer_ping_ms": 41.0,
		"room": "TEST42"}
	panel._refresh()
	_check("peer ping prints with room",
		panel._label.text.contains("ping peer 41.0 ms")
			and panel._label.text.contains("TEST42"),
		panel._label.text)
	_check("toggle hides", not panel.toggle()
		and not panel.visible)

	# Presence pong: addressed to me measures, addressed
	# elsewhere is ignored.
	var presence := BioForgePresence.new()
	add_child(presence)
	presence.peer_id = "bio_me"
	var sent := Time.get_ticks_msec() - 50
	presence._handle_text(JSON.stringify({
		"type": "debug_pong", "id": "x1",
		"senderId": "bio_peer", "senderName": "Peer",
		"payload": {"t": sent, "targetId": "bio_me"},
	}))
	_check("pong measures the round trip",
		presence.last_peer_ping_ms >= 50.0
			and presence.last_peer_ping_ms < 5000.0,
		str(presence.last_peer_ping_ms))
	var before := presence.last_peer_ping_ms
	presence._handle_text(JSON.stringify({
		"type": "debug_pong", "id": "x2",
		"senderId": "bio_peer", "senderName": "Peer",
		"payload": {"t": sent - 9000,
			"targetId": "bio_someone_else"},
	}))
	_check("pong for someone else ignored",
		presence.last_peer_ping_ms == before)
	_check("ping rests off until the panel stands",
		not presence.ping_enabled)

	print("debug_hud: %d/%d" % [
		_checks - _failures.size(), _checks])
	get_tree().quit(1 if not _failures.is_empty() else 0)
