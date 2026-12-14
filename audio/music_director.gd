class_name BioForgeMusicDirector
extends RefCounted
## The tunes map, running — parity P6, port of web
## src/game/engine/musicDirector.ts (Adam's build
## order, 2026-10-18).
##
## The grammar, as written in the map:
##   — Place seeds the motif: a zone's phrases derive
##     from its family + coordinates, the same on every
##     visit. You can learn a place by ear.
##   — Two slow layers: a pad of long tones, and a
##     motif line that phrases and rests. (The third
##     layer — a low root drone — was RETIRED by Adam's
##     ear: "get rid of the hum; the background music
##     is OK." No drone here, ever.)
##   — Day and night are mixes, not tracks.
##   — Hybrid country blends: the secondary lends ONE
##     instrument, occasionally, at low weight.
##   — Underground is a treatment: pad falls away,
##     motif thins to single echoing notes.
##   — THE SCAR IS SILENT BY DESIGN: near it the
##     director stops scheduling and fades its bus to
##     zero. The silence is a place.
##   — The hearth warms the motif.
##   — Sky leans per family (comet/shower). Godot's sky
##     has no comet roster yet (Shelf 1 dome dressing
##     is the named follow-up), so the conductor passes
##     comet/shower false until the sky grows them; the
##     leans stand ready in the table.
##
## This module decides WHAT to sing and WHEN. The synth
## core owns how anything sounds; the conductor
## (audio/audio_engine.gd) owns the world's facts.

const LOOKAHEAD := 0.8
## Ear-tuned levels (web third pass: pads stepped back
## so motif figures stand in relief). Sparse families
## stay sparse in TIME, not loudness.
const G := {"pad": 0.055, "motif": 0.15, "glass": 0.12,
	"guest": 0.08, "hearth": 0.07}

const MAJ_PENT := [0, 2, 4, 7, 9]
const MIN_PENT := [0, 3, 5, 7, 10]
const DORIAN_MOTIF := [0, 2, 3, 7, 9]
const LYD_PENT := [0, 2, 4, 6, 9]
const MINOR := [0, 2, 3, 5, 7, 8, 10]
const MIXO := [0, 2, 4, 5, 7, 9, 10]

## The families — the map, as a table (web FAMILIES
## verbatim). root is MIDI; phrases per minute at lush
## 1, full day; night_thin/drop are the night mix.
const FAMILIES := {
	"meadow": {"root": 50, "scale": MAJ_PENT,
		"motif": "pluck", "pad": "reed", "phrases": 2.1,
		"night_thin": 0.45, "night_drop": -2.0,
		"spacing_mul": 1.0, "note_dur": 1.6,
		"comet": "glass"},
	"rootwood": {"root": 50, "scale": DORIAN_MOTIF,
		"motif": "knock", "pad": "reed", "phrases": 1.35,
		"night_thin": 0.5, "night_drop": -3.0,
		"spacing_mul": 1.45, "note_dur": 1.3,
		"comet": "none"},
	"wetland": {"root": 53, "scale": LYD_PENT,
		"motif": "pluck", "pad": "reed", "phrases": 2.0,
		"night_thin": 0.8, "night_drop": -2.0,
		"spacing_mul": 0.9, "note_dur": 1.4,
		"comet": "breath", "echo": true},
	"fungal": {"root": 48, "scale": MIN_PENT,
		"motif": "knock", "pad": "reed", "phrases": 1.6,
		"night_thin": 0.92, "night_drop": 0.0,
		"spacing_mul": 0.9, "note_dur": 0.9,
		"comet": "none", "detuned_pad": true,
		"cutoff_mul": 0.6},
	"ember": {"root": 45, "scale": MIN_PENT,
		"motif": "reed", "pad": "reed", "phrases": 1.2,
		"night_thin": 0.6, "night_drop": -2.0,
		"spacing_mul": 1.2, "note_dur": 2.2,
		"comet": "none", "cutoff_mul": 1.5,
		"glass_visits": true},
	"saltglass": {"root": 51, "scale": MAJ_PENT,
		"motif": "glass", "pad": "breath",
		"phrases": 0.55, "night_thin": 0.5,
		"night_drop": -12.0, "spacing_mul": 1.6,
		"note_dur": 3.4, "comet": "quicken"},
	"frost": {"root": 59, "scale": [0, 3, 7, 10],
		"motif": "glass", "pad": "breath",
		"phrases": 0.9, "night_thin": 1.1,
		"night_drop": 0.0, "spacing_mul": 1.5,
		"note_dur": 2.8, "comet": "bright"},
	"precursor": {"root": 55, "scale": MIXO,
		"motif": "glass", "pad": "reed", "phrases": 0.8,
		"night_thin": 0.8, "night_drop": 0.0,
		"spacing_mul": 1.1, "note_dur": 2.0,
		"comet": "figure"},
	"bone": {"root": 50, "scale": MINOR,
		"motif": "reed", "pad": "reed", "phrases": 0.7,
		"night_thin": 0.5, "night_drop": -2.0,
		"spacing_mul": 1.8, "note_dur": 2.6,
		"comet": "none", "sigh": true,
		"absent_nights": true, "cutoff_mul": 0.7},
	"storm": {"root": 52, "scale": MINOR,
		"motif": "reed", "pad": "thrum", "phrases": 1.5,
		"night_thin": 1.1, "night_drop": 0.0,
		"spacing_mul": 1.0, "note_dur": 1.5,
		"comet": "none", "cutoff_mul": 1.6,
		"pulse": true},
	"living": {"root": 48, "scale": [0],
		"motif": "reed", "pad": "reed", "phrases": 0.0,
		"night_thin": 1.0, "night_drop": 0.0,
		"spacing_mul": 1.0, "note_dur": 8.0,
		"comet": "swell"},
}

## THE FIGURE (precursor): eight composed notes. Every
## other family GROWS its motif; this one was WRITTEN.
const FIGURE_DEGREES := [0, 2, 4, 3, 5, 4, 2, 1]
const FIGURE_BEATS := [1, 1, 2, 1, 1, 2, 3, 4]

var _synth: BioForgeSynthCore
var _mc: Dictionary = {}
var _zone_key := ""
var _rng := BioForgeSynthCore.RngStream.new(1)
var _degree_idx := 0
var _next_pad := 0.0
var _next_phrase := 0.0
var _next_breath := 0.0
var _posture := "open"
var _figure_night := -1
var _swell_night := -1
var _zone_fade_until := 0.0


func _init(synth: BioForgeSynthCore) -> void:
	_synth = synth


## Context keys (web MusicContext): biome, secondary,
## world_seed, zx, zz, night (0 day..1 night),
## day_index, comet, shower, depth, in_ruin, scar,
## hearth (0..1), lush.
func set_context(mc: Dictionary, now: float) -> void:
	var key := "%s:%d,%d:%d:%s" % [
		String(mc["world_seed"]), int(mc["zx"]),
		int(mc["zz"]), int(mc["depth"]),
		"ruin" if bool(mc["in_ruin"]) else "surf",
	]
	if key != _zone_key:
		# A new place: reseed the walk from the place
		# itself and dip the bus — travel sounds like
		# weather moving.
		_zone_key = key
		_rng = BioForgeSynthCore.RngStream.new(
			BioForgeSynthCore.seed_from_text(
				"tunes:" + key))
		_degree_idx = int(_rng.next_float() * 3.0)
		_zone_fade_until = now + 2.4
		if _posture == "open":
			_synth.fade_music_bus(0.15, 0.7)
		_next_phrase = minf(_next_phrase, now + 0.4)
		if _next_phrase <= 0.0:
			_next_phrase = now + 0.4
	_mc = mc


## Called by the conductor a few times a second.
## Schedules everything due within the lookahead.
func update(now: float) -> void:
	if _mc.is_empty():
		return
	var mc := _mc
	var spec: Dictionary = FAMILIES.get(
		String(mc["biome"]), FAMILIES["meadow"])
	# Posture: the scar stops the tune; storm duck.
	var want := "open"
	if bool(mc["scar"]):
		want = "scar"
	if want == "open" and bool(mc["shower"]) \
			and bool(spec.get("pulse", false)):
		want = "duck"
	if want != _posture:
		_posture = want
		var levels := {"scar": 0.0, "duck": 0.35,
			"open": 1.0}
		var seconds := 1.4
		if want == "open":
			seconds = 2.8
		_synth.fade_music_bus(float(levels[want]), seconds)
	if _posture == "scar":
		return
	if _posture == "open" and _zone_fade_until > 0.0 \
			and now > _zone_fade_until:
		_synth.fade_music_bus(1.0, 2.4)
		_zone_fade_until = 0.0
	var horizon := now + LOOKAHEAD
	if String(mc["biome"]) == "living":
		_update_breathing(now, horizon, mc, spec)
		return
	if _next_pad == 0.0:
		_next_pad = now + 1.2
		_next_phrase = now + 2.0
	while _next_pad < horizon:
		_schedule_pad(mc, spec)
	while _next_phrase < horizon:
		_schedule_phrase(mc, spec)


func _tone(spec: Dictionary) -> void:
	var merged := {"bus": "music"}
	merged.merge(spec)
	_synth.schedule_tone(merged)


func _schedule_pad(mc: Dictionary, spec: Dictionary) -> void:
	var at := _next_pad
	if int(mc["depth"]) == 0:
		var night := float(mc["night"])
		var drop := float(spec["night_drop"]) * night
		if String(mc["biome"]) == "wetland":
			drop += -12.0 * night
		var scale: Array = spec["scale"]
		var tones := [0, 2, 4]
		# Two tones, never three, and SHORT: the pad
		# breathes in and OUT; the air between swells
		# is part of the music (web third pass).
		for i in range(2):
			var deg: int = scale[tones[i] % scale.size()]
			var freq := BioForgeSynthCore.midi_hz(
				float(spec["root"]) + 12.0 + deg + drop)
			var gain := float(G["pad"])
			if String(mc["biome"]) == "frost":
				gain *= 1.0 + night * 0.5
			_tone({
				"voice": String(spec["pad"]),
				"freq": freq, "at": at + i * 0.7,
				"dur": 9.0 + _rng.next_float() * 4.0,
				"gain": gain, "bright": 0.4,
				"cutoff_mul": float(
					spec.get("cutoff_mul", 1.0)),
			})
			if bool(spec.get("detuned_pad", false)):
				_tone({
					"voice": String(spec["pad"]),
					"freq": freq, "at": at + i * 0.7,
					"dur": 9.0, "gain": gain * 0.7,
					"bright": 0.35,
					"detune": roundi(6.0 + night * 7.0),
					"cutoff_mul": float(
						spec.get("cutoff_mul", 1.0)),
				})
		if String(mc["biome"]) == "wetland" \
				and (bool(mc["comet"])
					or bool(mc["shower"])) \
				and night > 0.3:
			_tone({
				"voice": "breath", "freq": 300.0,
				"at": at, "dur": 12.0, "gain": 0.09,
				"bright": 0.5,
			})
	_next_pad = at + 21.0 + _rng.next_float() * 9.0


func _schedule_phrase(
	mc: Dictionary, spec: Dictionary
) -> void:
	var at := _next_phrase
	var night := float(mc["night"])
	var bone_absent := bool(spec.get("absent_nights",
		false)) and night > 0.4 and BioForgeSynthCore.hash01(
			"bone-night:%s:%d,%d:%d" % [
				String(mc["world_seed"]), int(mc["zx"]),
				int(mc["zz"]), int(mc["day_index"]),
			]) < 0.35
	var whole_figure := String(spec["comet"]) == "figure" \
		and bool(mc["comet"]) and night > 0.35 \
		and _figure_night != int(mc["day_index"])
	var density := float(spec["phrases"]) \
		* float(mc["lush"])
	density *= 1.0 - night * (1.0
		- float(spec["night_thin"]))
	if String(spec["comet"]) == "quicken" \
			and bool(mc["comet"]):
		density *= 2.2
	if int(mc["depth"]) > 0:
		density /= 1.0 + int(mc["depth"])
	if bool(mc["in_ruin"]):
		density *= 0.6
	var gap := 30.0
	if density > 0.0:
		gap = (60.0 / density) \
			* (0.7 + _rng.next_float() * 0.6)
	if not bone_absent:
		if bool(spec.get("pulse", false)):
			var pulse_freq := BioForgeSynthCore.midi_hz(
				float(spec["root"]) - 12.0)
			_tone({"voice": "thrum", "freq": pulse_freq,
				"at": at, "dur": 1.1, "gain": 0.055,
				"bright": 0.2})
			_tone({"voice": "thrum", "freq": pulse_freq,
				"at": at + 1.6, "dur": 1.1,
				"gain": 0.04, "bright": 0.2})
		if String(mc["biome"]) == "precursor":
			_schedule_figure(mc, spec, at, whole_figure)
		if String(mc["biome"]) != "precursor" \
				and bool(spec.get("sigh", false)):
			_schedule_sigh(mc, spec, at)
		if String(mc["biome"]) != "precursor" \
				and not bool(spec.get("sigh", false)):
			_schedule_walk(mc, spec, at)
	if whole_figure:
		_figure_night = int(mc["day_index"])
	_next_phrase = at + gap


func _schedule_walk(
	mc: Dictionary, spec: Dictionary, at: float
) -> void:
	var night := float(mc["night"])
	var drop := float(spec["night_drop"]) * night
	var voice := String(spec["motif"])
	if String(mc["biome"]) == "meadow" and night > 0.55:
		voice = "reed"
	var base_gain := float(G["motif"])
	if voice == "glass":
		base_gain = float(G["glass"])
	var length := 2 + int(_rng.next_float() * 4.0)
	if int(mc["depth"]) > 0:
		length = 1
		if _rng.next_float() < 0.4:
			length = 2
	var spacing := (0.9 + _rng.next_float() * 1.1) \
		* float(spec["spacing_mul"])
	if int(mc["depth"]) > 0:
		spacing *= 1.6
	# A phrase has a SHAPE: accented first note, grouped
	# gaps. Figures, not fog.
	var grouping := [0.72, 1.18, 0.85, 1.35]
	var steps := [-2, -1, -1, 0, 1, 1, 2]
	var scale: Array = spec["scale"]
	var t := at
	for i in range(length):
		var step: int = steps[
			int(_rng.next_float() * 7.0) % 7]
		_degree_idx = clampi(_degree_idx + step, 0,
			scale.size() * 2 - 1)
		var octave := 0
		if _degree_idx >= scale.size():
			octave = 12
		var deg: int = scale[_degree_idx % scale.size()]
		var note_voice := voice
		if bool(spec.get("glass_visits", false)) \
				and _rng.next_float() < 0.1:
			note_voice = "glass"
		var comet_high := 0
		if String(spec["comet"]) == "bright" \
				and bool(mc["comet"]):
			comet_high = 12
		var note_dur := float(spec["note_dur"])
		if note_voice == "reed":
			note_dur = minf(note_dur, 1.15)
		var freq := BioForgeSynthCore.midi_hz(
			float(spec["root"]) + 12.0 + deg + octave
				+ drop + comet_high)
		var gain := base_gain
		if i == 0:
			gain *= 1.3
		_tone({
			"voice": note_voice, "freq": freq, "at": t,
			"dur": note_dur, "gain": gain, "bright": 0.6,
			"cutoff_mul": float(spec.get("cutoff_mul", 1.0)),
		})
		if bool(spec.get("echo", false)):
			_tone({
				"voice": note_voice, "freq": freq,
				"at": t + 0.32,
				"dur": float(spec["note_dur"]) * 0.8,
				"gain": base_gain * 0.38, "bright": 0.5,
				"cutoff_mul": float(
					spec.get("cutoff_mul", 1.0)),
			})
		if int(mc["depth"]) > 0:
			_tone({
				"voice": note_voice, "freq": freq,
				"at": t + 0.75,
				"dur": float(spec["note_dur"]),
				"gain": base_gain * 0.3, "bright": 0.35,
			})
		t += spacing * grouping[i % grouping.size()] \
			* (0.85 + _rng.next_float() * 0.3)
	if String(spec["comet"]) == "glass" \
			and bool(mc["comet"]) and night > 0.3:
		_tone({
			"voice": "glass",
			"freq": BioForgeSynthCore.midi_hz(
				float(spec["root"]) + 36.0),
			"at": t + 0.4, "dur": 2.6,
			"gain": float(G["glass"]) * 0.8,
			"bright": 0.9,
		})
	_phrase_tail(mc, spec, t)


func _schedule_sigh(
	mc: Dictionary, spec: Dictionary, at: float
) -> void:
	var drop := float(spec["night_drop"]) \
		* float(mc["night"])
	_tone({
		"voice": "reed",
		"freq": BioForgeSynthCore.midi_hz(
			float(spec["root"]) + drop),
		"at": at, "dur": 3.2,
		"gain": float(G["motif"]) * 0.8, "bright": 0.35,
		"cutoff_mul": float(spec.get("cutoff_mul", 1.0)),
	})
	if float(mc["night"]) < 0.75:
		_tone({
			"voice": "reed",
			"freq": BioForgeSynthCore.midi_hz(
				float(spec["root"]) - 2.0 + drop),
			"at": at + 3.8, "dur": 3.6,
			"gain": float(G["motif"]) * 0.7,
			"bright": 0.3,
			"cutoff_mul": float(spec.get("cutoff_mul", 1.0)),
		})
	_phrase_tail(mc, spec, at + 4.0)


func _schedule_figure(
	mc: Dictionary, spec: Dictionary, at: float,
	whole: bool
) -> void:
	var night := float(mc["night"])
	var tempo := 1.05 * (1.0 + night * 0.3)
	var detune := roundi(6.0 + night * 7.0)
	var t := at
	for i in range(FIGURE_DEGREES.size()):
		var d: int = FIGURE_DEGREES[i]
		if not whole and i > 0 and i < 7 \
				and _rng.next_float() < 0.22:
			var bend := 1
			if _rng.next_float() < 0.5:
				bend = -1
			d = clampi(d + bend, 0, MIXO.size() - 1)
		var freq := BioForgeSynthCore.midi_hz(
			float(spec["root"]) + 12.0 + MIXO[d])
		_tone({"voice": "glass", "freq": freq, "at": t,
			"dur": 2.1, "gain": float(G["glass"]),
			"bright": 0.7, "detune": -detune})
		_tone({"voice": "reed", "freq": freq, "at": t,
			"dur": 2.1,
			"gain": float(G["motif"]) * 0.55,
			"bright": 0.55, "detune": detune})
		t += FIGURE_BEATS[i] * tempo * 0.55
	_phrase_tail(mc, spec, t)


## What any phrase may end with: the hybrid's visiting
## instrument, and the hearth's warm note.
func _phrase_tail(
	mc: Dictionary, spec: Dictionary, t: float
) -> void:
	var secondary := String(mc.get("secondary", ""))
	if not secondary.is_empty() \
			and FAMILIES.has(secondary) \
			and _rng.next_float() < 0.22:
		var guest: Dictionary = FAMILIES[secondary]
		var scale: Array = spec["scale"]
		var deg: int = scale[
			int(_rng.next_float() * scale.size())
				% scale.size()]
		_tone({
			"voice": String(guest["motif"]),
			"freq": BioForgeSynthCore.midi_hz(
				float(spec["root"]) + 12.0 + deg),
			"at": t + 0.5,
			"dur": float(guest["note_dur"]),
			"gain": float(G["guest"]), "bright": 0.55,
		})
	if float(mc["hearth"]) > 0.0:
		var scale: Array = spec["scale"]
		var deg: int = scale[2 % scale.size()]
		_tone({
			"voice": String(spec["pad"]),
			"freq": BioForgeSynthCore.midi_hz(
				float(spec["root"]) + 12.0 + deg),
			"at": t + 1.1, "dur": 3.2,
			"gain": float(G["hearth"])
				* float(mc["hearth"]),
			"bright": 0.5,
		})


## Living: the breathing line (no phrases, ever).
func _update_breathing(
	now: float, horizon: float, mc: Dictionary,
	spec: Dictionary
) -> void:
	if _next_breath == 0.0:
		_next_breath = now + 0.3
	while _next_breath < horizon:
		var at := _next_breath
		var night := float(mc["night"])
		var third := 4
		if night > 0.5:
			third = 3
		var swell := String(spec["comet"]) == "swell" \
			and bool(mc["comet"]) and night > 0.35 \
			and _swell_night != int(mc["day_index"])
		var gain_mul := 1.0
		if swell:
			gain_mul = 1.6
		for deg: int in [0, 7, third]:
			_tone({
				"voice": "reed",
				"freq": BioForgeSynthCore.midi_hz(
					float(spec["root"]) + 12.0 + deg),
				"at": at, "dur": 9.5,
				"gain": 0.085 * gain_mul, "bright": 0.4,
			})
		_tone({
			"voice": "breath", "freq": 240.0,
			"at": at + 2.0, "dur": 9.0,
			"gain": 0.05 * gain_mul, "bright": 0.4,
		})
		if swell:
			_swell_night = int(mc["day_index"])
		_next_breath = at + 21.0 + night * 8.0


## Live readout (web directorDebug): a silent world
## should be able to say why.
func debug_state(now: float) -> Dictionary:
	if _mc.is_empty():
		return {}
	var next_in := -1.0
	if _next_phrase > 0.0:
		next_in = maxf(0.0, _next_phrase - now)
	return {
		"family": String(_mc["biome"]),
		"secondary": String(_mc.get("secondary", "")),
		"posture": _posture,
		"zone": "%d,%d" % [int(_mc["zx"]), int(_mc["zz"])],
		"next_phrase_in": next_in,
		"night": float(_mc["night"]),
	}
