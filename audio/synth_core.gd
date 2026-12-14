class_name BioForgeSynthCore
extends Node
## The ONE synth core — parity P6, port of web
## src/game/engine/synthCore.ts (Adam's pin, 2026-10-17:
## synth-only, no audio files, ever).
##
## Everything the game sings goes through here: the
## generative music (audio/music_director.gd), the
## creature voices (audio/creature_voices.gd), the bone
## chime (audio/chime.gd), and the legacy verb one-shots
## (web src/audio/soundEngine.ts, whose ambient DRONE
## stays retired — Adam, 2026-10-18: "get rid of the
## hum"; nothing here drones).
##
## Godot shape: tones are rendered procedurally into
## AudioStreamWAV data (the web oscillators, sampled)
## and played through a pool of AudioStreamPlayers on
## AudioServer buses that mirror the SOUND shelf:
##
##   music director fader -> Music --+
##   Creatures / Plants / Interface -+-> Master -> out
##
## The shelf (saves/settings.gd) is the ONLY volume
## authority: apply_settings folds each channel through
## Master by graph construction, exactly the web
## applySettings shape, so effective_gain() is what the
## ear gets. Gains multiply, never floor: a slider at
## zero is true silence, by design.
##
## Headless-safe: with the dummy audio driver the buses
## and players still exist and scheduling still records;
## nothing here errors because no speaker answered.

const SAMPLE_RATE := 22050
const POOL_SIZE := 64
const LOG_CAP := 512
const CACHE_CAP := 256

## Shelf channel id -> AudioServer bus name. Master is
## Godot's own bus 0; the rest are built in _ready.
const CHANNEL_BUSES := {
	"master": "Master",
	"music": "Music",
	"creatures": "Creatures",
	"plants": "Plants",
	"interface": "Interface",
}
## The director's private fader bus, under Music (web
## musicBus): the shelf decides how loud music may be;
## the director decides how much of that the moment
## deserves (zone dips, the scar's silence).
const DIRECTOR_BUS := "MusicDirector"

## The six voices (web SynthVoice), as data rows: wave
## shape, envelope character, partials. Envelope kinds:
## "swell" (reed/breath trapezoid), "exp" (fast attack,
## exponential ring-out). Numbers are the web envelope
## definitions verbatim.
const VOICES := {
	"reed": {"wave": "sawtooth", "env": "swell",
		"attack_frac": 0.35, "attack_cap": 1.4},
	"glass": {"wave": "sine", "env": "exp",
		"attack": 0.006, "partial_ratio": 2.756,
		"partial_gain": 0.32},
	"thrum": {"wave": "triangle", "env": "exp",
		"attack": 0.02, "cutoff_cap": 340.0},
	"pluck": {"wave": "triangle", "env": "exp",
		"attack": 0.004},
	"knock": {"wave": "sine", "env": "exp",
		"attack": 0.003, "glide_default": 0.55,
		"click_gain": 0.4, "click_seconds": 0.03,
		"click_highpass": 1800.0},
	"breath": {"wave": "noise", "env": "swell",
		"attack_frac": 0.45, "attack_cap": 999.0,
		"bandpass_q": 0.7},
}

var _players: Array[AudioStreamPlayer] = []
var _queue: Array[Dictionary] = []
var _cache: Dictionary = {}
var _noise_seed := 1234567
## Director fader state (web musicBus gain): current
## value walks toward target with the web ramp law
## (setTargetAtTime tau = max(0.05, seconds/3)).
var _fader := 1.0
var _fader_target := 1.0
var _fader_tau := 0.05
## Every scheduled tone, newest last, capped — the
## driven test and the offline ambience render read
## this; the game never does.
var scheduled_log: Array[Dictionary] = []


func _ready() -> void:
	_ensure_buses()
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## Build the shelf buses once. Idempotent: a second
## synth core (the driven test) finds them standing.
func _ensure_buses() -> void:
	for channel_id: String in CHANNEL_BUSES:
		var bus_name := String(CHANNEL_BUSES[channel_id])
		if bus_name == "Master":
			continue
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
	if AudioServer.get_bus_index(DIRECTOR_BUS) < 0:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, DIRECTOR_BUS)
		AudioServer.set_bus_send(index, "Music")


## The audio clock, seconds. Wall time is close enough
## for scheduling lookahead (web used ctx.currentTime;
## Godot exposes no per-bus clock).
static func now_seconds() -> float:
	return float(Time.get_ticks_usec()) / 1000000.0


## Fold a settings snapshot into the bus graph (web
## applySettings): Master on its own bus, each channel
## on its bus, the fold by construction. A channel off
## or at zero mutes its bus — silence, honestly.
func apply_settings(settings: BioForgeSettings) -> void:
	_ensure_buses()
	for channel_id: String in CHANNEL_BUSES:
		var level := 0.0
		if settings.is_on(channel_id):
			level = settings.level_of(channel_id)
		_set_bus_level(String(CHANNEL_BUSES[channel_id]), level)
	_set_bus_level(DIRECTOR_BUS, _fader)


func _set_bus_level(bus_name: String, level: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, level <= 0.0)
	AudioServer.set_bus_volume_db(index,
		linear_to_db(maxf(level, 0.0001)))


## A bus's current linear level (test/readout seam).
func bus_level(bus_name: String) -> float:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return 0.0
	if AudioServer.is_bus_mute(index):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(index))


## The director's fader (web fadeMusicBus): 1 = shelf
## level, 0 = the scar's silence. Ramps, never switches.
func fade_music_bus(to: float, seconds: float) -> void:
	_fader_target = clampf(to, 0.0, 1.0)
	_fader_tau = maxf(0.05, seconds / 3.0)


func music_bus_level() -> float:
	return _fader


func _process(delta: float) -> void:
	if not is_equal_approx(_fader, _fader_target):
		var step := 1.0 - exp(-delta / _fader_tau)
		_fader += (_fader_target - _fader) * step
		if absf(_fader - _fader_target) < 0.001:
			_fader = _fader_target
		_set_bus_level(DIRECTOR_BUS, _fader)
	dispatch_due()


## Play every queued tone whose time has come, on the
## first idle player. A full pool drops the tone — the
## chorus discipline upstream keeps that rare, and a
## dropped note beats a stolen one.
func dispatch_due() -> void:
	if _players.is_empty():
		return
	var now := now_seconds()
	var remaining: Array[Dictionary] = []
	for entry: Dictionary in _queue:
		if float(entry["at"]) > now:
			remaining.append(entry)
			continue
		for player: AudioStreamPlayer in _players:
			if player.playing:
				continue
			player.stream = entry["stream"]
			player.bus = String(entry["bus"])
			player.volume_db = 0.0
			player.play()
			break
	_queue = remaining


## Schedule ONE tone — the only sound-producing entry
## (web scheduleTone). Spec keys mirror web ToneOpts:
## bus ("music" = director fader, else a shelf channel
## id), voice, freq, at (absolute seconds), dur, gain,
## detune (cents), pan (-1..1), bright (0..1),
## glide_to, cutoff_mul.
func schedule_tone(spec: Dictionary) -> void:
	var gain := float(spec.get("gain", 0.0))
	if gain <= 0.0:
		return
	var bus_id := String(spec.get("bus", "interface"))
	var bus_name := DIRECTOR_BUS
	if bus_id != "music":
		bus_name = String(CHANNEL_BUSES.get(bus_id, "Interface"))
	var at := maxf(float(spec.get("at", now_seconds())),
		now_seconds())
	scheduled_log.append({
		"bus": bus_id, "voice": String(spec["voice"]),
		"freq": float(spec["freq"]), "at": at,
		"dur": float(spec["dur"]), "gain": gain,
		"detune": int(spec.get("detune", 0)),
		"pan": float(spec.get("pan", 0.0)),
		"bright": float(spec.get("bright", 1.0)),
		"glide_to": float(spec.get("glide_to", 0.0)),
		"cutoff_mul": float(spec.get("cutoff_mul", 1.0)),
	})
	if scheduled_log.size() > LOG_CAP:
		scheduled_log.pop_front()
	_queue.append({
		"at": at, "bus": bus_name,
		"stream": _stream_for(spec),
	})
	dispatch_due()


## Queue a pre-rendered stream on a named bus (the verb
## one-shots render whole phrases, not single tones).
func queue_stream(
	at: float, bus_name: String, stream: AudioStreamWAV
) -> void:
	_queue.append({"at": at, "bus": bus_name,
		"stream": stream})
	dispatch_due()


## Append to the scheduled log (verb plays log here too,
## so one ledger reads the whole soundscape).
func log_scheduled(entry: Dictionary) -> void:
	scheduled_log.append(entry)
	if scheduled_log.size() > LOG_CAP:
		scheduled_log.pop_front()


## Render (or recall) the WAV for a tone spec. Pan and
## brightness quantize into the cache key so a herd of
## near-identical calls shares renders.
func _stream_for(spec: Dictionary) -> AudioStreamWAV:
	var key := "|".join([
		String(spec["voice"]),
		str(snappedf(float(spec["freq"]), 0.5)),
		str(snappedf(float(spec["dur"]), 0.05)),
		str(snappedf(float(spec["gain"]), 0.005)),
		str(int(spec.get("detune", 0))),
		str(snappedf(float(spec.get("pan", 0.0)), 0.1)),
		str(snappedf(float(spec.get("bright", 1.0)), 0.1)),
		str(snappedf(float(spec.get("glide_to", 0.0)), 0.5)),
		str(snappedf(float(spec.get("cutoff_mul", 1.0)), 0.05)),
	])
	if _cache.has(key):
		return _cache[key]
	if _cache.size() >= CACHE_CAP:
		_cache.clear()
	_noise_seed += 1
	var stream := render_tone(spec, _noise_seed)
	_cache[key] = stream
	return stream


## Render one tone to stereo 16-bit WAV data — the web
## oscillator/filter/envelope chain, sampled. Pure
## given the noise seed; the offline ambience render
## mixes these same samples.
static func render_tone(
	spec: Dictionary, noise_seed: int
) -> AudioStreamWAV:
	var samples := render_tone_samples(spec, noise_seed)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = true
	wav.data = encode_stereo_panned(samples,
		float(spec.get("pan", 0.0)))
	return wav


## Mono float samples for one tone, envelope and filter
## applied, pan NOT applied (the stereo encode does).
static func render_tone_samples(
	spec: Dictionary, noise_seed: int
) -> PackedFloat32Array:
	var voice: Dictionary = VOICES[String(spec["voice"])]
	var dur := float(spec["dur"])
	var gain := float(spec["gain"])
	var freq := maxf(20.0, float(spec["freq"])) \
		* pow(2.0, float(spec.get("detune", 0)) / 1200.0)
	var glide_to := float(spec.get("glide_to", 0.0))
	if glide_to <= 0.0 and voice.has("glide_default"):
		glide_to = freq * float(voice["glide_default"])
	var bright := float(spec.get("bright", 1.0))
	var cutoff := (600.0 + bright * 8400.0) \
		* float(spec.get("cutoff_mul", 1.0))
	if voice.has("cutoff_cap"):
		cutoff = minf(cutoff, float(voice["cutoff_cap"]))
	var count := int(ceil(dur * SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	var phase := 0.0
	var partial_phase := 0.0
	var lp_state := 0.0
	var click_lp := 0.0
	# State-variable filter state for the breath band-pass.
	var svf_low := 0.0
	var svf_band := 0.0
	var lp_coef := 1.0 - exp(-TAU * maxf(120.0, cutoff)
		/ SAMPLE_RATE)
	var click_coef := 1.0 - exp(-TAU * 1800.0 / SAMPLE_RATE)
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var frac := t / maxf(dur, 0.001)
		var f := freq
		if glide_to > 0.0:
			f = freq * pow(maxf(20.0, glide_to) / freq, frac)
		phase += TAU * f / SAMPLE_RATE
		var raw := 0.0
		var wave := String(voice["wave"])
		if wave == "sawtooth":
			raw = 2.0 * fposmod(phase / TAU, 1.0) - 1.0
		if wave == "triangle":
			raw = 2.0 * absf(2.0 * fposmod(phase / TAU, 1.0)
				- 1.0) - 1.0
		if wave == "sine":
			raw = sin(phase)
		if wave == "noise":
			raw = rng.randf_range(-1.0, 1.0)
		if voice.has("partial_ratio"):
			partial_phase += TAU * f \
				* float(voice["partial_ratio"]) / SAMPLE_RATE
			raw += sin(partial_phase) \
				* float(voice["partial_gain"])
		var shaped := raw
		if wave == "noise":
			# Breath: band-pass at freq, Q 0.7 (web). The
			# SVF band output is the wind/water cousin.
			var center := maxf(80.0, freq)
			var fcoef := 2.0 * sin(PI * center / SAMPLE_RATE)
			var damp := 1.0 / float(voice["bandpass_q"])
			svf_low += fcoef * svf_band
			var high := raw - svf_low - damp * svf_band
			svf_band += fcoef * high
			shaped = svf_band
		if wave != "noise":
			lp_state += lp_coef * (raw - lp_state)
			shaped = lp_state
		if voice.has("click_gain"):
			# The knock's breath of click: high-passed
			# noise at the head — wood is partly noise.
			var click_seconds := float(voice["click_seconds"])
			if t < click_seconds:
				var noise := rng.randf_range(-1.0, 1.0)
				click_lp += click_coef * (noise - click_lp)
				shaped += (noise - click_lp) \
					* float(voice["click_gain"])
		out[i] = shaped * _envelope(voice, t, dur) * gain
	return out


## Web envelope shapes. "exp" rings to 0.0001 at the
## end (the web exponentialRamp target); "swell" is
## the reed/breath trapezoid.
static func _envelope(
	voice: Dictionary, t: float, dur: float
) -> float:
	if String(voice["env"]) == "swell":
		var attack := minf(float(voice["attack_cap"]),
			dur * float(voice["attack_frac"]))
		if t < attack:
			return t / maxf(attack, 0.001)
		if t > dur - attack:
			return maxf(0.0, (dur - t) / maxf(attack, 0.001))
		return 1.0
	var attack := float(voice["attack"])
	if t < attack:
		return t / attack
	var span := maxf(dur - attack, 0.001)
	return pow(0.0001, (t - attack) / span)


## Equal-power pan (web StereoPanner law) into 16-bit
## stereo bytes; pan is baked at render time.
static func encode_stereo_panned(
	mono: PackedFloat32Array, pan: float
) -> PackedByteArray:
	var angle := (clampf(pan, -1.0, 1.0) + 1.0) * PI / 4.0
	var left := cos(angle)
	var right := sin(angle)
	var bytes := PackedByteArray()
	bytes.resize(mono.size() * 4)
	for i in range(mono.size()):
		var l := int(clampf(mono[i] * left, -1.0, 1.0)
			* 32767.0)
		var r := int(clampf(mono[i] * right, -1.0, 1.0)
			* 32767.0)
		bytes.encode_s16(i * 4, l)
		bytes.encode_s16(i * 4 + 2, r)
	return bytes


## MIDI note -> hertz (web midiHz). The family table
## speaks in MIDI.
static func midi_hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## FNV-1a string hash -> [0, 1) (web hash01). Audio
## keeps its own tiny hash: the music must never be
## coupled to how the world seeds itself.
static func hash01(text: String) -> float:
	return float(seed_from_text(text) % 100000) / 100000.0


static func seed_from_text(text: String) -> int:
	var h := 0x811c9dc5
	for byte: int in text.to_utf8_buffer():
		h = (h ^ byte) & 0xFFFFFFFF
		h = (h * 0x01000193) & 0xFFFFFFFF
	return h


## A small deterministic stream (mulberry32, web
## rngStream): the same seed sings the same family of
## phrases forever. 32-bit arithmetic masked by hand —
## GDScript ints are 64-bit and would drift otherwise.
class RngStream:
	extends RefCounted
	var _a: int

	func _init(seed_value: int) -> void:
		_a = seed_value & 0xFFFFFFFF

	func next_float() -> float:
		_a = (_a + 0x6D2B79F5) & 0xFFFFFFFF
		var t := _imul(_a ^ (_a >> 15), 1 | _a)
		t = ((_imul(t ^ (t >> 7), 61 | t) + t) & 0xFFFFFFFF) ^ t
		return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0

	func _imul(x: int, y: int) -> int:
		return (x * y) & 0xFFFFFFFF
