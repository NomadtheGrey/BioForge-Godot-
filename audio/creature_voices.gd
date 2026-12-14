class_name BioForgeCreatureVoices
extends RefCounted
## Creature voices — parity P6, port of web
## src/game/engine/creatureVoices.ts.
##
## A creature's voice is a PURE FUNCTION of its data
## record (Adam's law, pinned 2026-10-17):
## voice_params_for(species_id, entity_id) reads no
## audio state; the same species + the same individual
## produce the same voice in every world, forever.
##
##   1. TYPE sets the band (the species record's
##      profile — grazer, serpent, frog-kin...).
##   2. SPECIES sets the character: the species ID (not
##      the display name — names get renamed) hashes to
##      its place in the band, its greeting interval,
##      and its weirdness (falling greeting, grace note).
##   3. THE INDIVIDUAL detunes a few cents.
##
## Apexes carry a composed signature under the call.
##
## The occasions are the settled set (2026-10-17):
## greeting, answer, alert tell, vat imprint chirp,
## death (pinned IN by Adam). Idle calls and distress
## (flee/hurt) cries are deliberately ABSENT — the
## noise-budget pair, deferred on web to be judged by
## ear with this engine running. Not invented here.

## Layer 1 — the type's band (web PROFILE_BANDS
## verbatim). The frog law lives in a row: small body,
## deep voice, because the TYPE says so.
const PROFILE_BANDS := {
	"grazer": {"lo": 160.0, "hi": 260.0, "voice": "pluck",
		"alt": "reed", "social": 0.7, "harsh": 0.1},
	"rodent": {"lo": 620.0, "hi": 940.0, "voice": "pluck",
		"alt": "knock", "social": 0.5, "harsh": 0.15},
	"predator": {"lo": 82.0, "hi": 130.0, "voice": "thrum",
		"alt": "reed", "social": 0.15, "harsh": 0.8},
	"drifter": {"lo": 780.0, "hi": 1180.0,
		"voice": "breath", "alt": "glass",
		"social": 0.3, "harsh": 0.0},
	"glider": {"lo": 480.0, "hi": 760.0, "voice": "breath",
		"alt": "reed", "social": 0.45, "harsh": 0.1},
	"flyer": {"lo": 380.0, "hi": 640.0, "voice": "reed",
		"alt": "breath", "social": 0.5, "harsh": 0.3},
	"hare": {"lo": 700.0, "hi": 1050.0, "voice": "knock",
		"alt": "pluck", "social": 0.4, "harsh": 0.2},
	"insect": {"lo": 1250.0, "hi": 1900.0,
		"voice": "glass", "alt": "knock",
		"social": 0.2, "harsh": 0.0},
	"bird": {"lo": 520.0, "hi": 880.0, "voice": "pluck",
		"alt": "glass", "social": 0.8, "harsh": 0.25},
	"amphibian": {"lo": 110.0, "hi": 190.0,
		"voice": "knock", "alt": "thrum",
		"social": 0.6, "harsh": 0.1},
	"slug": {"lo": 140.0, "hi": 210.0, "voice": "breath",
		"alt": "thrum", "social": 0.1, "harsh": 0.0},
	"lizard": {"lo": 430.0, "hi": 650.0, "voice": "knock",
		"alt": "pluck", "social": 0.3, "harsh": 0.35},
	"turtle": {"lo": 95.0, "hi": 150.0, "voice": "thrum",
		"alt": "knock", "social": 0.35, "harsh": 0.0},
	"colony": {"lo": 280.0, "hi": 430.0, "voice": "reed",
		"alt": "pluck", "social": 0.9, "harsh": 0.1},
	"territorial": {"lo": 74.0, "hi": 118.0,
		"voice": "thrum", "alt": "reed",
		"social": 0.4, "harsh": 0.65},
	"radial": {"lo": 330.0, "hi": 500.0, "voice": "glass",
		"alt": "breath", "social": 0.25, "harsh": 0.2},
	"serpent": {"lo": 130.0, "hi": 210.0,
		"voice": "breath", "alt": "thrum",
		"social": 0.1, "harsh": 0.7},
}

## Profiles whose kinds carry the apex signature.
const APEX_PROFILES := ["territorial", "serpent",
	"predator"]
const GREETING_STEPS := [3, 4, 5, 7]


## THE PURE FUNCTION. Same inputs, same voice, every
## world. Profile comes from the species record
## (world/species_data.gd carries it, extracted).
static func voice_params_for(
	species_id: String, entity_id: String
) -> Dictionary:
	var def := BioForgeSpeciesData.fauna_def(species_id)
	var profile := String(def.get("profile", "grazer"))
	if not PROFILE_BANDS.has(profile):
		profile = "grazer"
	var band: Dictionary = PROFILE_BANDS[profile]
	# Species placement inside the band — log space,
	# because pitch is.
	var place := BioForgeSynthCore.hash01(
		"voice-place:" + species_id)
	var freq := float(band["lo"]) * pow(
		float(band["hi"]) / float(band["lo"]), place)
	# Species character: greeting figure + weirdness.
	var char_roll := BioForgeSynthCore.hash01(
		"voice-char:" + species_id)
	var step_pick: int = GREETING_STEPS[
		int(char_roll * GREETING_STEPS.size())
			% GREETING_STEPS.size()]
	var falls := BioForgeSynthCore.hash01(
		"voice-fall:" + species_id) < 0.14
	var grace := BioForgeSynthCore.hash01(
		"voice-grace:" + species_id) < 0.22
	# The individual: +-18 cents, a chorus width.
	var detune := roundi((BioForgeSynthCore.hash01(
		"voice-detune:" + entity_id) - 0.5) * 36.0)
	var step := step_pick
	if falls:
		step = -step_pick
	return {
		"freq": freq,
		"voice": String(band["voice"]),
		"alt_voice": String(band["alt"]),
		"social": float(band["social"]),
		"harsh": float(band["harsh"]),
		"detune": detune,
		"greeting_step": step,
		"grace_note": grace,
		"apex": profile in APEX_PROFILES,
		"profile": profile,
	}


static func _semis(freq: float, steps: float) -> float:
	return freq * pow(2.0, steps / 12.0)


## Render one call on the Creatures channel (web
## playCall). Chorus discipline is the caller's law.
## Call shapes are data built per kind — no switch.
static func play_call(
	synth: BioForgeSynthCore, kind: String,
	params: Dictionary, at: float, gain: float,
	pan: float, bright: float
) -> void:
	var base := {
		"bus": "creatures",
		"detune": int(params["detune"]),
		"pan": pan, "bright": bright,
	}
	var f := float(params["freq"])
	# The apex signature: a low composed figure UNDER
	# the call — the kind clearing its throat.
	if bool(params["apex"]) and kind in ["greeting",
			"alert"]:
		var apex_tone := base.duplicate()
		apex_tone.merge({
			"voice": "thrum", "freq": f / 2.0, "at": at,
			"dur": 0.9, "gain": gain * 0.8,
		})
		synth.schedule_tone(apex_tone)
	var builders := {
		"greeting": _greeting_tones,
		"answer": _answer_tones,
		"alert": _alert_tones,
		"death": _death_tones,
		"imprint": _imprint_tones,
	}
	if not builders.has(kind):
		return
	var tones: Array = builders[kind].call(
		params, at, gain)
	for tone: Dictionary in tones:
		var spec := base.duplicate()
		spec.merge(tone)
		# The alert's harsh edge carries its own detune.
		if tone.has("detune_add"):
			spec["detune"] = int(params["detune"]) \
				+ int(tone["detune_add"])
			spec.erase("detune_add")
		synth.schedule_tone(spec)


static func _greeting_tones(
	params: Dictionary, at: float, gain: float
) -> Array:
	var f := float(params["freq"])
	var step := int(params["greeting_step"])
	var tones: Array = [
		{"voice": String(params["voice"]), "freq": f,
			"at": at, "dur": 0.5, "gain": gain},
		{"voice": String(params["voice"]),
			"freq": _semis(f, step), "at": at + 0.19,
			"dur": 0.65, "gain": gain * 0.9},
	]
	if bool(params["grace_note"]):
		tones.append({
			"voice": String(params["alt_voice"]),
			"freq": _semis(f, step + 3), "at": at + 0.44,
			"dur": 0.4, "gain": gain * 0.55,
		})
	return tones


static func _answer_tones(
	params: Dictionary, at: float, gain: float
) -> Array:
	# One soft note at the interval it was greeted with
	# — the same word, said back.
	return [{
		"voice": String(params["alt_voice"]),
		"freq": _semis(float(params["freq"]),
			int(params["greeting_step"])),
		"at": at, "dur": 0.55, "gain": gain * 0.7,
	}]


static func _alert_tones(
	params: Dictionary, at: float, gain: float
) -> Array:
	var f := float(params["freq"])
	var harsh := float(params["harsh"])
	var tones: Array = []
	for i in range(3):
		tones.append({
			"voice": String(params["voice"]), "freq": f,
			"at": at + i * 0.14, "dur": 0.13,
			"gain": gain,
		})
		if harsh > 0.05:
			tones.append({
				"voice": String(params["alt_voice"]),
				"freq": f, "at": at + i * 0.14,
				"dur": 0.13, "gain": gain * 0.5 * harsh,
				"detune_add": roundi(55.0 * harsh),
			})
	return tones


static func _death_tones(
	params: Dictionary, at: float, gain: float
) -> Array:
	# Down and out: the pitch lets go, and the breath
	# leaves after it. Quiet on purpose.
	var f := float(params["freq"])
	return [
		{"voice": String(params["voice"]), "freq": f,
			"glide_to": f * 0.55, "at": at, "dur": 1.15,
			"gain": gain * 0.85},
		{"voice": "breath", "freq": f * 2.0,
			"at": at + 0.7, "dur": 0.85,
			"gain": gain * 0.45},
	]


static func _imprint_tones(
	params: Dictionary, at: float, gain: float
) -> Array:
	# The vat chirp: three bright notes climbing.
	var f := float(params["freq"])
	var voice := String(params["voice"])
	if f > 300.0:
		voice = "glass"
	var tones: Array = []
	var steps := [0, 7, 12]
	for i in range(steps.size()):
		tones.append({
			"voice": voice,
			"freq": _semis(f, steps[i]),
			"at": at + i * 0.09, "dur": 0.32,
			"gain": gain * (0.7 + i * 0.15),
		})
	return tones
