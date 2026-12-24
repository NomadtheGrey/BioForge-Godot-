class_name BioForgePresence
extends Node3D
## Shared co-op transport (parity landing 6): the web
## relay protocol, spoken whole. One Cloudflare
## Durable Object per room code
## (wss://bioforge-relay.nomadthegrey71.workers.dev/
## room/<CODE>, relay/worker.js in the web repo)
## broadcasts each JSON envelope to everyone else in
## the room; authority and filtering live here, same
## as the web MultiplayerManager. Envelope:
## {type, id, senderId, senderName, senderColor,
## roomCode, payload, timestamp}. Message types are
## the web set: peer_join/leave/move, build_placed/
## removed, flora_harvested, fauna_tamed, world_sync,
## chat_message, entity_upsert/remove, zone_request/
## snapshot, tunnel_pair, player_hit, day_night.
## NOMAD LAW (Adam pin 2026-10-22): no multiplayer
## callsign may contain 'nomad' in any case/position
## without his proof; refused outright, never suffixed.

signal status_changed(text: String)
signal host_law(seed_text: String, difficulty: String)
signal peer_seen(peer_name: String)
signal peer_gone(peer_name: String)
## A newcomer the host must answer with world_sync.
signal peer_joined(peer_id: String, peer_name: String)
signal world_sync_received(payload: Dictionary)
signal sync_event(type: String, payload: Dictionary,
	sender_name: String)
signal chat_received(sender_name: String, text: String,
	color: String)
signal player_hit_received(sender_name: String,
	damage: float, x: float, z: float)

const RELAY_BASE_URL := \
	"wss://bioforge-relay.nomadthegrey71.workers.dev"
const DEFAULT_PORT := 24567
const RESERVED_WORD := "nomad"
const ROOM_CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
## Seat colors dealt by sorted roster, web palette;
## sky/amber stay reserved for SYSTEM/ADMIN voices.
const PLAYER_COLORS: Array[String] = [
	"#a855f7", "#34d399", "#ec4899",
	"#06b6d4", "#a3e635", "#fb7185",
]
const RECONNECT_SECONDS := 3.0
const MOVE_SECONDS := 0.1
## Debug HUD peer ping (Adam 2026-12-23): only while
## the panel stands, so normal play sends nothing.
## The relay never echoes the sender, so the round
## trip is peer to peer: debug_ping out, the first
## debug_pong back is the number.
const PING_SECONDS := 2.0

var local_name: String = "Explorer"
var peer_id: String = ""
var player_color: String = PLAYER_COLORS[0]
var room_code: String = ""
var is_host: bool = false
var connected: bool = false
var host_seed: String = ""
var host_difficulty: String = ""
var local_position := Vector3.ZERO
var local_yaw := 0.0
var local_tool: String = "harvest_glove"
var local_zone: String = "surface"
## Test seam: point at a local relay stand-in.
var relay_base_url: String = RELAY_BASE_URL

var _socket: WebSocketPeer = null
var _want_connected := false
var _reconnect_accum := 0.0
var _send_accum := 0.0
var ping_enabled := false
var last_peer_ping_ms := -1.0
var _ping_accum := PING_SECONDS
var _avatars: Dictionary = {}
var _names: Dictionary = {}
var _seen_ids: Dictionary = {}


## NOMAD LAW gate. Returns "" when the name may pass,
## else the refusal words.
static func name_refusal(candidate: String) -> String:
	var trimmed := candidate.strip_edges()
	if trimmed.is_empty():
		return "A callsign needs at least one letter."
	if trimmed.to_lower().contains(RESERVED_WORD):
		return "That callsign is reserved. " \
			+ "Choose another name for multiplayer."
	return ""


static func generate_room_code() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var code := ""
	for i: int in 6:
		code += ROOM_CODE_CHARS[
			rng.randi_range(0, ROOM_CODE_CHARS.length() - 1)]
	return code


static func normalize_room_code(raw: String) -> String:
	return raw.strip_edges().to_upper()


func peer_count() -> int:
	return _avatars.size()


func _init() -> void:
	name = "BioForgePresence"
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	peer_id = "bio_" + str(rng.randi_range(1000000, 9999999))


## Host a room. Empty code rolls a fresh one (web
## hostSession). The host's seed + difficulty are
## the law guests adopt from world_sync.
func host_room(code: String, seed_text: String,
		difficulty: String) -> String:
	var refusal := name_refusal(local_name)
	if not refusal.is_empty():
		return refusal
	leave()
	is_host = true
	room_code = normalize_room_code(code)
	if room_code.is_empty():
		room_code = generate_room_code()
	host_seed = seed_text
	host_difficulty = difficulty
	_want_connected = true
	_connect_socket()
	status_changed.emit("Hosting room " + room_code
		+ " — friends join with that code.")
	return ""


func join_room(code: String) -> String:
	var refusal := name_refusal(local_name)
	if not refusal.is_empty():
		return refusal
	var normalized := normalize_room_code(code)
	if normalized.is_empty():
		return "A room code is needed to join."
	leave()
	is_host = false
	room_code = normalized
	_want_connected = true
	_connect_socket()
	status_changed.emit("Joining room " + room_code + " …")
	return ""


func leave() -> void:
	if _socket != null and connected:
		broadcast("peer_leave", {"peerId": peer_id})
	_want_connected = false
	if _socket != null:
		_socket.close()
		_socket = null
	for id: Variant in _avatars.keys():
		(_avatars[id] as Node).queue_free()
	_avatars.clear()
	_names.clear()
	_seen_ids.clear()
	is_host = false
	connected = false
	room_code = ""
	_refresh_seat_color()


func _connect_socket() -> void:
	_socket = WebSocketPeer.new()
	# world_sync carries a whole parked country; the
	# default buffers are far too small for it.
	_socket.inbound_buffer_size = 16 * 1024 * 1024
	_socket.outbound_buffer_size = 16 * 1024 * 1024
	var url := relay_base_url + "/room/" + room_code
	var err := _socket.connect_to_url(url)
	if err != OK:
		_socket = null
		status_changed.emit("Could not reach the relay (error "
			+ str(err) + "). Retrying…")
		_reconnect_accum = 0.0


func _process(delta: float) -> void:
	if _socket != null:
		_socket.poll()
		var state := _socket.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN:
			if not connected:
				connected = true
				status_changed.emit(
					"Connected to room " + room_code + ".")
				broadcast("peer_join", {
					"name": local_name,
					"color": player_color,
					"host": is_host,
				})
			while _socket.get_available_packet_count() > 0:
				var packet := _socket.get_packet()
				_handle_text(packet.get_string_from_utf8())
		elif state == WebSocketPeer.STATE_CLOSED:
			_socket = null
			connected = false
			if _want_connected:
				status_changed.emit(
					"Relay connection lost — reconnecting…")
				_reconnect_accum = 0.0
	if _want_connected and _socket == null:
		_reconnect_accum += delta
		if _reconnect_accum >= RECONNECT_SECONDS:
			_reconnect_accum = 0.0
			_connect_socket()
	if not connected:
		return
	if ping_enabled and peer_count() > 0:
		_ping_accum += delta
		if _ping_accum >= PING_SECONDS:
			_ping_accum = 0.0
			broadcast("debug_ping",
				{"t": Time.get_ticks_msec()})
	_send_accum += delta
	if _send_accum < MOVE_SECONDS:
		return
	_send_accum = 0.0
	broadcast("peer_move", {
		"x": local_position.x,
		"y": local_position.y,
		"z": local_position.z,
		"rotation": local_yaw,
		"tool": local_tool,
		"level": 0,
		"zone": local_zone,
	})


## One envelope on the wire, web shape exactly.
func build_envelope(type: String,
		payload: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return {
		"type": type,
		"id": peer_id + "_" + str(rng.randi()),
		"senderId": peer_id,
		"senderName": local_name,
		"senderColor": player_color,
		"roomCode": room_code,
		"payload": payload,
		"timestamp": int(Time.get_unix_time_from_system()
			* 1000.0),
	}


func broadcast(type: String, payload: Dictionary) -> void:
	if _socket == null or not connected:
		return
	_socket.send_text(JSON.stringify(
		build_envelope(type, payload)))


func send_chat(text: String) -> void:
	broadcast("chat_message", {"text": text})


func send_player_hit(target_id: String, damage: float,
		x: float, z: float) -> void:
	broadcast("player_hit", {
		"targetId": target_id, "damage": damage,
		"x": x, "z": z,
	})


func _handle_text(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var msg: Dictionary = parsed
	var sender_id := String(msg.get("senderId", ""))
	if sender_id.is_empty() or sender_id == peer_id:
		return
	var msg_id := String(msg.get("id", ""))
	if not msg_id.is_empty():
		if _seen_ids.has(msg_id):
			return
		_seen_ids[msg_id] = true
		if _seen_ids.size() > 1000:
			_seen_ids.clear()
	var type := String(msg.get("type", ""))
	var sender_name := String(msg.get("senderName", "Explorer"))
	var payload: Dictionary = {}
	if msg.get("payload", {}) is Dictionary:
		payload = msg["payload"]
	match type:
		"peer_join":
			var already := _names.has(sender_id)
			_names[sender_id] = String(
				payload.get("name", sender_name))
			_ensure_avatar(sender_id,
				String(_names[sender_id]))
			_refresh_seat_color()
			if already:
				return
			peer_seen.emit(String(_names[sender_id]))
			peer_joined.emit(sender_id,
				String(_names[sender_id]))
			# Answer so the newcomer learns I exist too;
			# only for newly learned peers, so it cannot
			# loop (web law).
			broadcast("peer_join", {
				"name": local_name,
				"color": player_color,
				"host": is_host,
			})
		"peer_leave":
			var gone := String(_names.get(sender_id,
				sender_name))
			if _avatars.has(sender_id):
				(_avatars[sender_id] as Node).queue_free()
				_avatars.erase(sender_id)
			_names.erase(sender_id)
			_refresh_seat_color()
			peer_gone.emit(gone)
		"peer_move":
			if not _names.has(sender_id):
				_names[sender_id] = sender_name
				_ensure_avatar(sender_id, sender_name)
				_refresh_seat_color()
			var avatar := _avatars[sender_id] as Node3D
			avatar.position = Vector3(
				float(payload.get("x", 0.0)),
				float(payload.get("y", 0.0)),
				float(payload.get("z", 0.0)))
			avatar.rotation.y = float(
				payload.get("rotation", 0.0))
		"world_sync":
			# Host law rides here; hosts never apply it,
			# and a sync addressed to one newcomer is
			# not re-applied by everyone else.
			if is_host:
				return
			var target := String(payload.get("targetId", ""))
			if not target.is_empty() and target != peer_id:
				return
			host_seed = String(payload.get("worldSeed", ""))
			host_difficulty = String(
				payload.get("difficulty", ""))
			host_law.emit(host_seed, host_difficulty)
			world_sync_received.emit(payload)
		"chat_message":
			chat_received.emit(sender_name,
				String(payload.get("text", "")),
				String(msg.get("senderColor", "#ffffff")))
		"player_hit":
			if String(payload.get("targetId", "")) != peer_id:
				return
			player_hit_received.emit(sender_name,
				float(payload.get("damage", 0.0)),
				float(payload.get("x", 0.0)),
				float(payload.get("z", 0.0)))
		"debug_ping":
			# Answer whoever asked, addressed back to
			# them; web peers ignore the unknown type.
			broadcast("debug_pong", {
				"t": int(payload.get("t", 0)),
				"targetId": sender_id,
			})
		"debug_pong":
			if String(payload.get("targetId", "")) \
					!= peer_id:
				return
			var sent := int(payload.get("t", 0))
			if sent > 0:
				last_peer_ping_ms = float(
					Time.get_ticks_msec() - sent)
		"zone_request":
			if is_host:
				sync_event.emit(type, payload, sender_name)
		"zone_snapshot", "tunnel_pair":
			if not is_host:
				sync_event.emit(type, payload, sender_name)
		_:
			sync_event.emit(type, payload, sender_name)


func _refresh_seat_color() -> void:
	var ids: Array[String] = [peer_id]
	for id: Variant in _names.keys():
		ids.append(String(id))
	ids.sort()
	var seat := maxi(0, ids.find(peer_id))
	player_color = PLAYER_COLORS[seat % PLAYER_COLORS.size()]


func _ensure_avatar(id: String, peer_name: String) -> void:
	if _avatars.has(id):
		return
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	body.mesh = capsule
	body.position.y = 0.85
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.85, 0.95)
	material.emission_enabled = true
	material.emission = Color(0.10, 0.35, 0.45)
	body.material_override = material
	root.add_child(body)
	# Keeper goggles worn (Adam 2026-12-21: accepted
	# models show in-game). True wearable scale would
	# vanish on the 0.7 m capsule, so scale 2.6 DRAFT
	# for readability until avatars get a real body;
	# lenses face -z (avatar forward), strap wraps back.
	var goggles := BioForgeModelLibrary.instantiate_worn(
		"weird_goggles")
	if goggles != null:
		goggles.scale = Vector3.ONE * 2.6
		goggles.position = Vector3(0.0, 1.45, -0.32)
		root.add_child(goggles)
	var plate := Label3D.new()
	plate.text = peer_name
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.position.y = 2.05
	plate.font_size = 64
	plate.pixel_size = 0.004
	root.add_child(plate)
	add_child(root)
	_avatars[id] = root
	_names[id] = peer_name
