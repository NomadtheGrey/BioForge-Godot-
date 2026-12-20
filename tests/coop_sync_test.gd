extends Node3D
## Shared-sync proof (parity landing 6): host fires
## build_placed / flora_harvested / fauna_tamed /
## day_night / player_hit through the relay stand-in;
## guest asserts each lands. Parked wire round-trip
## asserted locally. Run like presence_test.
var presence: BioForgePresence
var role := ""
var room := ""
var elapsed := 0.0
var started := false
var fired := false
var seen: Dictionary = {}


func _ready() -> void:
	# Parked wire form round-trips vectors + state.
	var wire := BioForgeParkedSnapshots.wire_structure({
		"id": "struct_1", "type": "root_floor",
		"local_position": Vector2(2.0, -4.0),
		"grid": Vector2i(1, -2), "rotation": 1.5,
		"level": 0, "player_placed": true,
		"storage": {"items": {"soft_fiber": 3}},
	})
	assert(wire["local_position"] == [2.0, -4.0])
	var back := BioForgeParkedSnapshots \
		.unwire_structure(wire)
	assert(back["local_position"] == Vector2(2.0, -4.0))
	assert(back["grid"] == Vector2i(1, -2))
	assert(int(back["storage"]["items"]["soft_fiber"]) == 3)
	var args := OS.get_cmdline_user_args()
	role = args[0]
	room = args[1]
	presence = BioForgePresence.new()
	if args.size() > 2:
		presence.relay_base_url = args[2]
	add_child(presence)
	presence.sync_event.connect(
		func(type: String, _p: Dictionary,
				_n: String) -> void:
			seen[type] = true)
	presence.player_hit_received.connect(
		func(_n: String, damage: float,
				_x: float, _z: float) -> void:
			if damage == 7.0:
				seen["player_hit"] = true)
	presence.status_changed.connect(func(t: String) -> void:
		print("STATUS ", t))
	presence.peer_joined.connect(
		func(peer_id: String, _n: String) -> void:
			if presence.is_host:
				presence.send_player_hit(
					peer_id, 7.0, 1.0, 2.0))


func _process(delta: float) -> void:
	elapsed += delta
	if not started and elapsed > 0.2:
		started = true
		if role == "host":
			presence.local_name = "Hosty"
			assert(presence.host_room(
				room, "test-seed", "hostile") == "")
		else:
			presence.local_name = "Guest"
			assert(presence.join_room(room) == "")
	if role == "host" and presence.peer_count() >= 1 \
			and not fired:
		fired = true
		presence.broadcast("build_placed", {
			"structure": {"id": "struct_1",
				"type": "root_floor",
				"local_position": [2.0, -4.0],
				"grid": [1, -2]},
			"zoneCoords": [0, 0]})
		presence.broadcast("flora_harvested", {
			"floraId": "fern_1", "zoneCoords": [0, 0]})
		presence.broadcast("fauna_tamed", {
			"faunaId": "hare@0,0#1",
			"customName": "Pip", "tamedBy": "Hosty"})
		presence.broadcast("day_night", {"value": 0.5})
	if role == "host" and fired and elapsed > 4.0:
		print("HOST PASS sync fired")
		get_tree().quit(0)
	if role == "client" and seen.has("build_placed") \
			and seen.has("flora_harvested") \
			and seen.has("fauna_tamed") \
			and seen.has("day_night") \
			and seen.has("player_hit"):
		print("CLIENT PASS sync events ", seen.keys())
		get_tree().quit(0)
	if elapsed > 25.0:
		print(role, " TIMEOUT seen=", seen.keys())
		get_tree().quit(1)
