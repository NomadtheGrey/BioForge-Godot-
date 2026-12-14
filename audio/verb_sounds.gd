class_name BioForgeVerbSounds
extends RefCounted
## The legacy verb one-shots — parity P6, port of web
## src/audio/soundEngine.ts.
##
## These predate the SOUND shelf on web (their own
## context, gated only by the HUD mute). In Godot they
## ride the Interface shelf channel instead: the shelf
## is the only volume authority (synthCore's law), and
## the web bypass was a historical accident its own
## comments name. Gains and pitches are web-verbatim;
## the routing is the one deliberate divergence, named
## for Adam's ear.
##
## THE AMBIENT DRONE IS RETIRED (Adam, 2026-10-18:
## "get rid of the hum"). Web startAmbient only tears
## down; nothing here starts a bed. The music director
## is the ambience.
##
## Each verb is a row of note rows: wave, freq, glide,
## offset, dur, gain, envelope kind. "exp" is the web
## shape (peak at once, exponential to 0.001); "window"
## is the swing's sine window; noise rows carry a
## band-pass sweep (from -> to, Q).

const VERBS := {
	# Harvest: non-lethal flora chime, C5 -> C6 shimmer.
	"harvest": [
		{"wave": "sine", "freq": 523.25, "glide": 1046.5,
			"glide_dur": 0.15, "at": 0.0, "dur": 0.3,
			"gain": 0.12, "env": "exp"},
	],
	# Solvent sprayer: enzymatic dissolve hiss, band
	# sweeping down, decay baked into the noise.
	"solvent": [
		{"wave": "noise", "band_from": 1800.0,
			"band_to": 600.0, "band_dur": 0.35, "q": 5.0,
			"at": 0.0, "dur": 0.38, "gain": 0.12,
			"env": "exp", "noise_decay": 0.15},
	],
	# Striker swing: whoosh, band sweeping down, sine
	# window. Every close strike, hit or whiff.
	"strike_swing": [
		{"wave": "noise", "band_from": 2400.0,
			"band_to": 500.0, "band_dur": 0.16, "q": 2.0,
			"at": 0.0, "dur": 0.18, "gain": 0.10,
			"env": "window"},
	],
	# Striker hit: low woody thock, fast pitch drop.
	"strike_hit": [
		{"wave": "sine", "freq": 160.0, "glide": 55.0,
			"glide_dur": 0.12, "at": 0.0, "dur": 0.14,
			"gain": 0.22, "env": "exp"},
	],
	# Striker shot: the pod's puff — square blip, grown
	# not gunfire.
	"strike_shot": [
		{"wave": "square", "freq": 320.0, "glide": 90.0,
			"glide_dur": 0.09, "at": 0.0, "dur": 0.1,
			"gain": 0.08, "env": "exp"},
	],
	# Structure placement click / snap.
	"build_place": [
		{"wave": "triangle", "freq": 220.0, "glide": 440.0,
			"glide_dur": 0.08, "at": 0.0, "dur": 0.12,
			"gain": 0.15, "env": "exp"},
	],
	# Iris door whoosh. Web defined this and never wired
	# it (no call site in the reference); Godot wires it
	# to the door's own opening — named divergence, the
	# sound itself is web's.
	"door_open": [
		{"wave": "sine", "freq": 180.0, "glide": 320.0,
			"glide_dur": 0.25, "at": 0.0, "dur": 0.28,
			"gain": 0.08, "env": "exp"},
	],
	# Plant / fertilize nourishing chime (A major triad).
	"fertilize": [
		{"wave": "sine", "freq": 440.0, "at": 0.0,
			"dur": 0.3, "gain": 0.07, "env": "exp"},
		{"wave": "sine", "freq": 554.37, "at": 0.06,
			"dur": 0.3, "gain": 0.07, "env": "exp"},
		{"wave": "sine", "freq": 659.25, "at": 0.12,
			"dur": 0.3, "gain": 0.07, "env": "exp"},
	],
	# Taming delight chirp, D5 -> A5 -> D6.
	"tame": [
		{"wave": "sine", "freq": 587.33, "glide": 880.0,
			"glide_dur": 0.1, "at": 0.0, "dur": 0.35,
			"gain": 0.12, "env": "exp",
			"glide2": 1174.66, "glide2_at": 0.22},
	],
	# Codex scanner ping, two square steps.
	"scan": [
		{"wave": "square", "freq": 880.0, "at": 0.0,
			"dur": 0.2, "gain": 0.06, "env": "exp",
			"step_freq": 1320.0, "step_at": 0.08},
	],
	# Crafting complete bloom (E A C E arpeggio).
	"craft": [
		{"wave": "triangle", "freq": 329.63, "at": 0.0,
			"dur": 0.4, "gain": 0.08, "env": "exp"},
		{"wave": "triangle", "freq": 440.0, "at": 0.07,
			"dur": 0.4, "gain": 0.08, "env": "exp"},
		{"wave": "triangle", "freq": 523.25, "at": 0.14,
			"dur": 0.4, "gain": 0.08, "env": "exp"},
		{"wave": "triangle", "freq": 659.25, "at": 0.21,
			"dur": 0.4, "gain": 0.08, "env": "exp"},
	],
}

var _synth: BioForgeSynthCore
var _cache: Dictionary = {}
var _noise_seed := 987654
## Verb plays, newest last — test seam.
var played_log: Array[String] = []


func _init(synth: BioForgeSynthCore) -> void:
	_synth = synth


## Play one verb on the Interface channel, now.
func play(verb: String) -> void:
	if not VERBS.has(verb):
		return
	played_log.append(verb)
	if played_log.size() > 128:
		played_log.pop_front()
	_synth.log_scheduled({
		"bus": "interface", "voice": "verb:" + verb,
		"freq": 0.0, "at": BioForgeSynthCore.now_seconds(),
		"dur": verb_duration(verb), "gain": 1.0,
	})
	_synth.queue_stream(BioForgeSynthCore.now_seconds(),
		"Interface", _stream_for(verb))


static func verb_duration(verb: String) -> float:
	var longest := 0.0
	for note: Dictionary in VERBS.get(verb, []):
		longest = maxf(longest,
			float(note["at"]) + float(note["dur"]))
	return longest


func _stream_for(verb: String) -> AudioStreamWAV:
	if _cache.has(verb):
		return _cache[verb]
	_noise_seed += 1
	var samples := render_verb_samples(verb, _noise_seed)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = BioForgeSynthCore.SAMPLE_RATE
	wav.stereo = true
	wav.data = BioForgeSynthCore.encode_stereo_panned(
		samples, 0.0)
	_cache[verb] = wav
	return wav


## Mix a verb's note rows into mono samples. Pure given
## the noise seed.
static func render_verb_samples(
	verb: String, noise_seed: int
) -> PackedFloat32Array:
	var rate := BioForgeSynthCore.SAMPLE_RATE
	var count := int(ceil(verb_duration(verb) * rate)) + 1
	var out := PackedFloat32Array()
	out.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	for note: Dictionary in VERBS.get(verb, []):
		_render_note(out, note, rng)
	return out


static func _render_note(
	out: PackedFloat32Array, note: Dictionary,
	rng: RandomNumberGenerator
) -> void:
	var rate := BioForgeSynthCore.SAMPLE_RATE
	var start := int(float(note["at"]) * rate)
	var count := int(float(note["dur"]) * rate)
	var gain := float(note["gain"])
	var phase := 0.0
	var svf_low := 0.0
	var svf_band := 0.0
	for i in range(count):
		var index := start + i
		if index >= out.size():
			break
		var t := float(i) / rate
		var env := 1.0
		if String(note["env"]) == "exp":
			env = pow(0.001 / gain, t / float(note["dur"])) \
				if gain > 0.001 else 1.0
			env = clampf(env, 0.0, 1.0)
		if String(note["env"]) == "window":
			env = sin(PI * float(i) / maxf(count, 1))
		var raw := 0.0
		var wave := String(note["wave"])
		if wave == "noise":
			var noise := rng.randf_range(-1.0, 1.0)
			if note.has("noise_decay"):
				noise *= exp(-t / float(note["noise_decay"]))
			var frac := clampf(t / float(note["band_dur"]),
				0.0, 1.0)
			var center := float(note["band_from"]) * pow(
				float(note["band_to"])
					/ float(note["band_from"]), frac)
			var fcoef := 2.0 * sin(PI * center / rate)
			var damp := 1.0 / float(note["q"])
			svf_low += fcoef * svf_band
			var high := noise - svf_low - damp * svf_band
			svf_band += fcoef * high
			raw = svf_band
		if wave != "noise":
			var freq := float(note["freq"])
			if note.has("step_freq") \
					and t >= float(note["step_at"]):
				freq = float(note["step_freq"])
			if note.has("glide"):
				var glide_frac := clampf(
					t / float(note["glide_dur"]), 0.0, 1.0)
				freq = freq * pow(
					float(note["glide"]) / freq, glide_frac)
			if note.has("glide2") \
					and t >= float(note["glide2_at"]):
				var second_frac := clampf(
					(t - float(note["glide2_at"]))
						/ maxf(float(note["dur"])
							- float(note["glide2_at"]), 0.01),
					0.0, 1.0)
				freq = float(note["glide"]) * pow(
					float(note["glide2"])
						/ float(note["glide"]), second_frac)
			phase += TAU * freq / rate
			if wave == "sine":
				raw = sin(phase)
			if wave == "triangle":
				raw = 2.0 * absf(2.0
					* fposmod(phase / TAU, 1.0) - 1.0) - 1.0
			if wave == "square":
				raw = 1.0
				if fposmod(phase / TAU, 1.0) >= 0.5:
					raw = -1.0
		out[index] += raw * env * gain
