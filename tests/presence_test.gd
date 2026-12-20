extends Node3D
## Two-peer relay proof (parity landing 6): run twice
## with the same throwaway room code —
##   -- host ZZTEST42 / -- client ZZTEST42
## Both speak the web envelope to the live Cloudflare
## relay DO; host answers the newcomer with world_sync,
## guest must hear host law + see the host avatar, and
## a chat line must cross. Not shipped gameplay.
var presence: BioForgePresence
var role := ""
var room := ""
var elapsed := 0.0
var law_seen := false
var chat_seen := false
var started := false
var chatted := false


func _ready() -> void:
	assert(BioForgePresence.name_refusal("NomadTheGrey") != "")
	assert(BioForgePresence.name_refusal("Claire") == "")
	assert(BioForgePresence.normalize_room_code(
		" ab12cd ") == "AB12CD")
	assert(BioForgePresence.generate_room_code().length() == 6)
	var args := OS.get_cmdline_user_args()
	role = args[0]
	room = args[1]
	presence = BioForgePresence.new()
	if args.size() > 2:
		presence.relay_base_url = args[2]
	add_child(presence)
	presence.host_law.connect(
		func(seed_text: String, difficulty: String) -> void:
			law_seen = seed_text == "test-seed" \
				and difficulty == "normal")
	presence.chat_received.connect(
		func(_n: String, text: String, _c: String) -> void:
			if text == "relay hello":
				chat_seen = true)
	presence.peer_joined.connect(
		func(peer_id: String, _n: String) -> void:
			if presence.is_host:
				presence.broadcast("world_sync", {
					"targetId": peer_id,
					"worldSeed": "test-seed",
					"difficulty": "normal",
					"dayNightCycle": 0.35,
				}))
	presence.status_changed.connect(func(t: String) -> void:
		print("STATUS ", t))
	presence.local_position = Vector3(1, 0, 2)


func _process(delta: float) -> void:
	elapsed += delta
	if not started and elapsed > 0.2:
		started = true
		if role == "host":
			presence.local_name = "Hosty"
			assert(presence.host_room(
				room, "test-seed", "normal") == "")
		else:
			presence.local_name = "Guest"
			assert(presence.join_room(room) == "")
	if role == "host" and presence.peer_count() >= 1 \
			and not chatted:
		chatted = true
		presence.send_chat("relay hello")
	if role == "host" and presence.peer_count() >= 1 \
			and elapsed > 3.0:
		print("HOST PASS peers=", presence.peer_count())
		get_tree().quit(0)
	if role == "client" and law_seen and chat_seen \
			and presence.peer_count() >= 1:
		print("CLIENT PASS law+chat+avatar")
		get_tree().quit(0)
	if elapsed > 25.0:
		print(role, " TIMEOUT peers=",
			presence.peer_count(), " law=", law_seen,
			" chat=", chat_seen)
		get_tree().quit(1)
