class_name BioForgePresence
extends Node3D
## Multiplayer presence foundation (parity landing 5).
## WebSocket host/join (the web relay speaks wss;
## same family, direct address for now), avatars with name
## plates, position/yaw sync, host law (seed +
## difficulty) announced to joiners. This is the
## FOUNDATION, honestly scoped: world/entity/structure/
## inventory/quest sync and the web relay's room codes
## are the next multiplayer landings, not claimed here.
## NOMAD LAW (Adam pin 2026-10-22): no multiplayer
## callsign may contain 'nomad' in any case/position
## without his proof; refused outright, never suffixed.

signal status_changed(text: String)
signal host_law(seed_text: String, difficulty: String)
signal peer_seen(peer_name: String)
signal peer_gone(peer_name: String)

const DEFAULT_PORT := 24567
const RESERVED_WORD := "nomad"

var local_name: String = "Explorer"
var is_host: bool = false
var connected: bool = false
var host_seed: String = ""
var host_difficulty: String = ""
var _avatars: Dictionary = {}
var _names: Dictionary = {}
var _send_accum := 0.0
var local_position := Vector3.ZERO
var local_yaw := 0.0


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


func peer_count() -> int:
	return _avatars.size()


func host(port: int, seed_text: String,
		difficulty: String) -> String:
	var refusal := name_refusal(local_name)
	if not refusal.is_empty():
		return refusal
	leave()
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_server(port)
	if err != OK:
		return "Could not host on port " + str(port) \
			+ " (error " + str(err) + ")."
	multiplayer.multiplayer_peer = peer
	is_host = true
	connected = true
	host_seed = seed_text
	host_difficulty = difficulty
	status_changed.emit("Hosting on port " + str(port)
		+ " — friends join by this machine's address.")
	return ""


func join(address: String, port: int) -> String:
	var refusal := name_refusal(local_name)
	if not refusal.is_empty():
		return refusal
	leave()
	var peer := WebSocketMultiplayerPeer.new()
	var url := address
	if not url.begins_with("ws://") \
			and not url.begins_with("wss://"):
		url = "ws://" + url + ":" + str(port)
	var err := peer.create_client(url)
	if err != OK:
		return "Could not reach " + address + ":" \
			+ str(port) + " (error " + str(err) + ")."
	multiplayer.multiplayer_peer = peer
	is_host = false
	connected = false
	status_changed.emit("Joining " + address + ":"
		+ str(port) + " …")
	return ""


func leave() -> void:
	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	for id: Variant in _avatars.keys():
		(_avatars[id] as Node).queue_free()
	_avatars.clear()
	_names.clear()
	is_host = false
	connected = false


func _init() -> void:
	# Fixed name: RPC paths must match across peers.
	name = "BioForgePresence"


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(
		_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func() -> void:
		connected = true
		status_changed.emit("Joined — say hello to the host.")
		_hello.rpc_id(1, local_name))
	multiplayer.connection_failed.connect(func() -> void:
		status_changed.emit("Join failed — check the "
			+ "address, port, and that the host is hosting.")
		leave())
	multiplayer.server_disconnected.connect(func() -> void:
		status_changed.emit("The host left. Presence ended.")
		leave())


func _on_peer_connected(id: int) -> void:
	if is_host:
		# Host law first: the host's save decides
		# difficulty for everyone (web law).
		_law.rpc_id(id, host_seed, host_difficulty,
			local_name)


func _on_peer_disconnected(id: int) -> void:
	var gone_name := String(_names.get(id, "Explorer"))
	if _avatars.has(id):
		(_avatars[id] as Node).queue_free()
		_avatars.erase(id)
	_names.erase(id)
	peer_gone.emit(gone_name)


@rpc("any_peer", "call_remote", "reliable")
func _hello(peer_name: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	_names[sender] = peer_name
	_ensure_avatar(sender, peer_name)
	peer_seen.emit(peer_name)
	# Answer with our own name so the joiner sees us.
	_hello_back.rpc_id(sender, local_name)


@rpc("any_peer", "call_remote", "reliable")
func _hello_back(peer_name: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	_names[sender] = peer_name
	_ensure_avatar(sender, peer_name)
	peer_seen.emit(peer_name)


@rpc("authority", "call_remote", "reliable")
func _law(seed_text: String, difficulty: String,
		host_name: String) -> void:
	host_seed = seed_text
	host_difficulty = difficulty
	_names[1] = host_name
	_ensure_avatar(1, host_name)
	host_law.emit(seed_text, difficulty)


@rpc("any_peer", "call_remote", "unreliable")
func _presence(pos: Vector3, yaw: float) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not _avatars.has(sender):
		_ensure_avatar(sender,
			String(_names.get(sender, "Explorer")))
	var avatar := _avatars[sender] as Node3D
	avatar.position = pos
	avatar.rotation.y = yaw


func _ensure_avatar(id: int, peer_name: String) -> void:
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


func _process(delta: float) -> void:
	if multiplayer == null or multiplayer.multiplayer_peer == null or not connected:
		return
	_send_accum += delta
	if _send_accum < 0.1:
		return
	_send_accum = 0.0
	_presence.rpc(local_position, local_yaw)
