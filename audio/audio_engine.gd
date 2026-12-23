class_name BioForgeAudioEngine
extends Node
## The audio program's conductor — parity P6, port of
## web src/hooks/useAudioEngine.ts.
##
## Main hands it a snapshot of world facts each frame;
## four times a second the conductor:
##   1. Keeps the bus graph honest to the SOUND shelf
##      (a slider moved in Options lands live).
##   2. Tells the music director where the player is
##      standing and lets it schedule.
##   3. Watches the fauna for the SETTLED occasions
##      under CHORUS DISCIPLINE: at most three voices
##      at once, nearest first — a herd is a chorus,
##      never a crowd. Every occasion is an OBSERVED
##      transition; this module is a listener, never a
##      participant in game logic.
##
## Idle calls and flee/hurt cries stay ABSENT (web's
## deferred noise-budget pair). Light gestures are
## visual-only on web (no audio in lightGestures.ts);
## nothing to port there.
##
## Snapshot shape (built by main):
## {world_seed, zx, zz, biome, secondary, phase,
##  day_index, depth, in_ruin, player_x, player_z,
##  player_rotation, fauna: [{id, species, state,
##  alert, x, z, is_tamed, health, max_health}],
##  flora_count, structures: [{type, x, z}]}
## An empty snapshot means no world open (start
## screen): the shelf still applies, nothing sings.

const BEAT_SECONDS := 0.25

var synth := BioForgeSynthCore.new()
var verbs: BioForgeVerbSounds
var director: BioForgeMusicDirector

var _settings: BioForgeSettings
var _beat_accum := 0.0
var _seen: Dictionary = {}
var _zone_key := ""
var _active_calls: Array[float] = []
var _last_death := -1000.0
var _settings_signature := ""


func _init() -> void:
	# Verbs/director only need the synth reference;
	# building them here means main can ring a verb the
	# same frame it adds the engine.
	verbs = BioForgeVerbSounds.new(synth)
	director = BioForgeMusicDirector.new(synth)


func _ready() -> void:
	add_child(synth)
	if _settings != null:
		apply_settings_now()


func setup(settings: BioForgeSettings) -> void:
	_settings = settings
	if is_inside_tree():
		apply_settings_now()


## Push the shelf into the graph immediately (M mute,
## options edits) instead of waiting for the beat.
func apply_settings_now() -> void:
	if _settings == null:
		return
	synth.apply_settings(_settings)
	_settings_signature = _signature()


func _signature() -> String:
	var parts: Array[String] = []
	for channel: Dictionary in BioForgeSettings.AUDIO_CHANNELS:
		var id := String(channel["id"])
		parts.append(id + ":" + str(_settings.is_on(id))
			+ ":" + str(_settings.level_of(id)))
	return "|".join(parts)


## Phase -> nightness (web nightness verbatim): dawn
## and dusk are crossfades, not switches.
static func nightness(phase: float) -> float:
	var d := absf(phase - 0.5)
	var wrapped := minf(d, 1.0 - d)
	var t := clampf((wrapped - 0.16) / 0.24, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## Call loudness by distance (web gainAt/brightAt).
static func gain_at(dist: float) -> float:
	return 0.21 * pow(clampf(1.0 - dist / 40.0, 0.0, 1.0),
		1.4)


static func bright_at(dist: float) -> float:
	return maxf(0.15, clampf(1.0 - dist / 45.0, 0.0, 1.0))


## Main calls this every frame with the snapshot (or {}
## on the start screen); the beat runs at 4 Hz.
func tick(delta: float, snapshot: Dictionary) -> void:
	_beat_accum += delta
	if _beat_accum < BEAT_SECONDS:
		return
	_beat_accum = 0.0
	_beat(snapshot)


func _beat(snapshot: Dictionary) -> void:
	if _settings != null \
			and _signature() != _settings_signature:
		apply_settings_now()
	if snapshot.is_empty():
		return
	var now := BioForgeSynthCore.now_seconds()
	var night := nightness(float(snapshot["phase"]))
	var player_x := float(snapshot["player_x"])
	var player_z := float(snapshot["player_z"])
	# The scar and the hearth, by proximity (web radii).
	var scar := false
	var hearth := 0.0
	for structure: Dictionary in snapshot["structures"]:
		var d := Vector2(float(structure["x"]),
			float(structure["z"])).distance_to(
				Vector2(player_x, player_z))
		if String(structure["type"]) == "the_scar" \
				and d < 15.0:
			scar = true
		if String(structure["type"]) == "hearthpod":
			hearth = maxf(hearth,
				clampf(1.0 - d / 20.0, 0.0, 1.0))
	director.set_context({
		"biome": String(snapshot["biome"]),
		"secondary": String(snapshot.get("secondary", "")),
		"world_seed": String(snapshot["world_seed"]),
		"zx": int(snapshot["zx"]), "zz": int(snapshot["zz"]),
		"night": night,
		"day_index": int(snapshot["day_index"]),
		# Comet/shower ride the sky calendar (Shelf 1
		# dome dressing, landed 2026-12-22).
		"comet": bool(snapshot.get("comet", false)),
		"shower": bool(snapshot.get("shower", false)),
		"depth": int(snapshot["depth"]),
		"in_ruin": bool(snapshot["in_ruin"]),
		"scar": scar, "hearth": hearth,
		"lush": clampf(
			float(snapshot["flora_count"]) / 110.0,
			0.55, 1.3),
	}, now)
	director.update(now)
	_watch_creatures(snapshot, now)


func _pan_for(
	snapshot: Dictionary, x: float, z: float
) -> float:
	var ang := atan2(x - float(snapshot["player_x"]),
		z - float(snapshot["player_z"])) \
		- float(snapshot["player_rotation"])
	return clampf(sin(ang), -1.0, 1.0)


func _watch_creatures(
	snapshot: Dictionary, now: float
) -> void:
	if _settings == null or not _settings.is_on("master") \
			or not _settings.is_on("creatures"):
		return
	var zone_key := "%d,%d|%d|%s" % [
		int(snapshot["zx"]), int(snapshot["zz"]),
		int(snapshot["depth"]),
		"ruin" if bool(snapshot["in_ruin"]) else "surf",
	]
	if zone_key != _zone_key:
		# Travel is not death: a fresh watch, and
		# nothing that vanished across the border is
		# mourned.
		_zone_key = zone_key
		_seen.clear()
	var kept: Array[float] = []
	for end: float in _active_calls:
		if end > now:
			kept.append(end)
	_active_calls = kept
	var player := Vector2(float(snapshot["player_x"]),
		float(snapshot["player_z"]))
	var current: Dictionary = {}
	for entity: Dictionary in snapshot["fauna"]:
		current[String(entity["id"])] = entity
	# Deaths first (they read the OLD seen entries).
	var vanished: Array[String] = []
	for id: String in _seen:
		if not current.has(id):
			vanished.append(id)
	for id: String in vanished:
		var prev: Dictionary = _seen[id]
		var died_hurt := float(prev["health"]) \
			<= float(prev["max_health"]) * 0.3 \
			or String(prev["state"]) == "attacking"
		if died_hurt and float(prev["dist"]) < 40.0 \
				and now - _last_death > 5.0 \
				and _active_calls.size() < 3:
			var params := BioForgeCreatureVoices \
				.voice_params_for(
					String(prev["species"]), id)
			BioForgeCreatureVoices.play_call(
				synth, "death", params, now + 0.05,
				gain_at(float(prev["dist"])),
				_pan_for(snapshot, float(prev["x"]),
					float(prev["z"])),
				bright_at(float(prev["dist"])))
			_active_calls.append(now + 1.6)
			_last_death = now
		_seen.erase(id)
	for entity: Dictionary in snapshot["fauna"]:
		var id := String(entity["id"])
		var pos := Vector2(float(entity["x"]),
			float(entity["z"]))
		var dist := pos.distance_to(player)
		var prev: Dictionary = _seen.get(id, {})
		var params := BioForgeCreatureVoices \
			.voice_params_for(String(entity["species"]), id)
		var at := now + 0.05
		if prev.is_empty():
			# First sight, already tame, near its person:
			# very likely vat-born a moment ago — the
			# imprint chirp is its hello.
			if bool(entity["is_tamed"]) and dist < 22.0 \
					and _active_calls.size() < 3:
				BioForgeCreatureVoices.play_call(
					synth, "imprint", params, at,
					gain_at(dist) * 1.1,
					_pan_for(snapshot, pos.x, pos.y),
					bright_at(dist))
				_active_calls.append(now + 0.6)
		if not prev.is_empty():
			var last_greet := float(prev["last_greet"])
			var last_alert := float(prev["last_alert"])
			# Greeting: a companion crossing into
			# earshot. The wild are not wired with one
			# (settled occasion set).
			var entering := float(prev["dist"]) >= 14.0 \
				and dist < 14.0
			if entering and (bool(entity["is_tamed"]) \
					or String(entity["state"])
						== "following") \
					and now - last_greet > 45.0 \
					and _active_calls.size() < 3:
				BioForgeCreatureVoices.play_call(
					synth, "greeting", params, at,
					gain_at(dist),
					_pan_for(snapshot, pos.x, pos.y),
					bright_at(dist))
				_active_calls.append(now + 1.1)
				last_greet = now
				_answer(snapshot, entity, params, at, now)
			# The alert tell: the flip into alert or
			# attack IS the information. Godot carries
			# alert as a flag beside state (hunter
			# regard); either edge counts.
			var alerting := bool(entity.get("alert", false)) \
				or String(entity["state"]) == "attacking"
			var was_alerting := bool(
				prev.get("alert", false)) \
				or String(prev["state"]) == "attacking"
			if alerting and not was_alerting \
					and dist < 34.0 \
					and now - last_alert > 20.0 \
					and _active_calls.size() < 3:
				BioForgeCreatureVoices.play_call(
					synth, "alert", params, at,
					gain_at(dist),
					_pan_for(snapshot, pos.x, pos.y),
					bright_at(dist))
				_active_calls.append(now + 0.5)
				last_alert = now
			prev["last_greet"] = last_greet
			prev["last_alert"] = last_alert
		_seen[id] = {
			"species": String(entity["species"]),
			"state": String(entity["state"]),
			"alert": bool(entity.get("alert", false)),
			"x": pos.x, "z": pos.y, "dist": dist,
			"health": float(entity["health"]),
			"max_health": float(entity["max_health"]),
			# -1000, not web's 0: Godot's clock starts
			# at engine boot, so 0 would mute greetings
			# for the first 45 s of every session.
			"last_greet": float(prev.get(
				"last_greet", -1000.0)),
			"last_alert": float(prev.get(
				"last_alert", -1000.0)),
		}


## The Answer: one social neighbor says the word back.
func _answer(
	snapshot: Dictionary, greeter: Dictionary,
	greeter_params: Dictionary, at: float, now: float
) -> void:
	if float(greeter_params["social"]) <= 0.3:
		return
	var greeter_pos := Vector2(float(greeter["x"]),
		float(greeter["z"]))
	var player := Vector2(float(snapshot["player_x"]),
		float(snapshot["player_z"]))
	for other: Dictionary in snapshot["fauna"]:
		if String(other["id"]) == String(greeter["id"]):
			continue
		var other_pos := Vector2(float(other["x"]),
			float(other["z"]))
		if other_pos.distance_to(greeter_pos) >= 20.0:
			continue
		var other_params := BioForgeCreatureVoices \
			.voice_params_for(String(other["species"]),
				String(other["id"]))
		if float(other_params["social"]) <= 0.3:
			continue
		var other_dist := other_pos.distance_to(player)
		var offset := float(
			(String(greeter["id"]).unicode_at(0)
				+ String(other["id"]).unicode_at(0))
				% 60) / 100.0
		BioForgeCreatureVoices.play_call(
			synth, "answer", other_params,
			at + 0.55 + offset, gain_at(other_dist),
			_pan_for(snapshot, other_pos.x, other_pos.y),
			bright_at(other_dist))
		_active_calls.append(now + 0.6)
		return
