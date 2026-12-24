extends Node
## Driven proof for the KV coalesce law (2026-12-23):
## the cloud mirror rides the 30 s autosave at most once
## per 5 minutes per world; manual / quit / first save
## force an immediate trip. No main scene, no network —
## the gate is walked with an injected clock off-tree.
## Run: godot --headless --path . \
##   res://tests/cloud_mirror_test.tscn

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
	_check("coalesce window is five minutes",
		BioForgeCloudSaves.MIRROR_COALESCE_MS == 300_000,
		str(BioForgeCloudSaves.MIRROR_COALESCE_MS))

	var cloud := BioForgeCloudSaves.new(
		"user://cloud_mirror_test_words.json")
	var t0 := 1_700_000_000_000

	# A world's first mirror is always due, forced or not.
	_check("first offer due",
		cloud.mirror_gate("world-a", false, t0))
	# The 30 s autosave drum is coalesced inside the window.
	_check("offer at +30s coalesced",
		not cloud.mirror_gate("world-a", false, t0 + 30_000))
	_check("offer at +299s coalesced",
		not cloud.mirror_gate("world-a", false, t0 + 299_000))
	# First offer past the window goes up and re-stamps.
	_check("offer at +300s due",
		cloud.mirror_gate("world-a", false, t0 + 300_000))
	_check("window measured from the attempt",
		not cloud.mirror_gate("world-a", false, t0 + 330_000))
	# Manual / quit / first-save force jumps the gate and
	# re-stamps, so the drum stays quiet after a force.
	_check("force inside window due",
		cloud.mirror_gate("world-a", true, t0 + 360_000))
	_check("force re-stamps the window",
		not cloud.mirror_gate("world-a", false, t0 + 390_000))
	_check("due again five minutes after the force",
		cloud.mirror_gate("world-a", false, t0 + 660_000))
	# The gate is per world: another slot's first mirror
	# is due inside the first slot's window.
	_check("other slot due inside first slot window",
		cloud.mirror_gate("world-b", false, t0 + 390_000))
	_check("other slot then coalesces on its own clock",
		not cloud.mirror_gate("world-b", false, t0 + 420_000))

	# cloud_put_save itself: a coalesced offer answers an
	# honest false at once and enqueues nothing. (The due
	# path would need the network, so it is not walked
	# here; the gate checks above carry that law.)
	var answers: Array = []
	cloud.cloud_put_save("oak fern star",
		{"id": "world-a", "name": "A", "world_seed": "s",
			"saved_at": t0},
		func(ok: Variant) -> void: answers.append(bool(ok)),
		false, t0 + 400_000)
	_check("coalesced put answers false, queues nothing",
		answers == [false] and cloud._queue.is_empty(),
		str(answers))

	cloud.free()
	print("CLOUD MIRROR TEST: ", _checks - _failures.size(),
		"/", _checks, " passed")
	if _failures.is_empty():
		print("CLOUD MIRROR PASS")
		get_tree().quit(0)
	else:
		for failure: String in _failures:
			print("FAILED: ", failure)
		get_tree().quit(1)
