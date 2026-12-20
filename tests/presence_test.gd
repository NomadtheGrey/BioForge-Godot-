extends Node3D
## Throwaway two-peer proof (parity landing 5): run
## twice, -- host / -- client. Not shipped gameplay.
var presence: BioForgePresence
var role := ""
var elapsed := 0.0
var law_seen := false
var started := false
func _ready() -> void:
	assert(BioForgePresence.name_refusal("NomadTheGrey") != "")
	assert(BioForgePresence.name_refusal("Claire") == "")
	role = OS.get_cmdline_user_args()[0]
	presence = BioForgePresence.new()
	add_child(presence)
	presence.host_law.connect(func(seed_text: String, difficulty: String) -> void:
		law_seen = seed_text == "test-seed" and difficulty == "normal")
	presence.status_changed.connect(func(t: String) -> void:
		print("STATUS ", t))
	presence.local_position = Vector3(1, 0, 2)
func _process(delta: float) -> void:
	elapsed += delta
	if not started and elapsed > 0.2:
		started = true
		if role == "host":
			presence.local_name = "Hosty"
			assert(presence.host(24599, "test-seed", "normal") == "")
		else:
			presence.local_name = "Guest"
			assert(presence.join("127.0.0.1", 24599) == "")
	if role == "host" and presence.peer_count() >= 1:
		print("HOST PASS peers=", presence.peer_count())
		get_tree().quit(0)
	if role == "client" and law_seen and presence.peer_count() >= 1:
		print("CLIENT PASS law+avatar")
		get_tree().quit(0)
	if elapsed > 15.0:
		print(role, " TIMEOUT peers=", presence.peer_count(), " law=", law_seen)
		get_tree().quit(1)
