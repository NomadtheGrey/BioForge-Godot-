class_name BioForgeChime
extends RefCounted
## THE BONE CHIME — parity P6, port of web
## src/game/engine/chime.ts.
##
## One note — bone-and-straw, soft, unmistakably a
## warning but not an alarm: a hollow knock and a straw
## shimmer, about a second long. It sounds when a
## hunt-profile creature crosses ~25 m of a placed
## Bone Chime Sentinel (detection law already landed
## in world/base_office.gd step_chimes; this is the
## voice it was waiting for).
##
## Built from the synth's own voices:
##   knock  — the bone, pitch letting go downward;
##   glass  — ONE faint inharmonic partial: the family
##            resemblance. The sentinel SPECIES' bell
##            lives in this voice family — the chime is
##            its cousin, quieter and duller, with straw
##            on it, never its twin;
##   breath — the straw shimmer that outlasts the knock.
## It rides the PLANTS shelf: a grown thing of the
## garden, not a creature and not interface chrome.
##
## The spec is a PURE function of the chime's key (its
## structure id): two chimes in one garden do not sound
## like one chime twice. Same key, same note.


## THE PURE FUNCTION (web chimeSpecFor verbatim).
static func spec_for(chime_key: String) -> Dictionary:
	var place := BioForgeSynthCore.hash01(
		"chime-place:" + chime_key)
	var freq := 392.0 * pow(494.0 / 392.0, place)
	return {
		"freq": freq,
		"shimmer_hz": freq * 5.1,
		"detune": roundi((BioForgeSynthCore.hash01(
			"chime-detune:" + chime_key) - 0.5) * 24.0),
	}


## Distance -> loudness (web chimeGainAt): full voice
## inside its ring, gone by ~32 m. A warning you
## notice, not an alarm you flinch at.
static func gain_at(dist: float) -> float:
	var t := clampf(1.0 - dist / 32.0, 0.0, 1.0)
	return pow(t, 1.5) * 0.55


## Render the note (web playBoneChime). Fire and forget.
static func play(
	synth: BioForgeSynthCore, chime_key: String,
	at: float, gain: float, pan: float, bright: float
) -> void:
	if gain <= 0.0:
		return
	var spec := spec_for(chime_key)
	var f := float(spec["freq"])
	var base := {
		"bus": "plants",
		"detune": int(spec["detune"]),
		"pan": pan, "bright": bright,
	}
	var tones: Array[Dictionary] = [
		{"voice": "knock", "freq": f,
			"glide_to": f * 0.78, "at": at, "dur": 0.5,
			"gain": gain},
		{"voice": "glass", "freq": f * 2.76, "at": at,
			"dur": 0.85, "gain": gain * 0.16},
		{"voice": "breath",
			"freq": float(spec["shimmer_hz"]),
			"at": at + 0.03, "dur": 1.0,
			"gain": gain * 0.32},
	]
	for tone: Dictionary in tones:
		var merged := base.duplicate()
		merged.merge(tone)
		synth.schedule_tone(merged)


## THE SENTINEL BELL (Meadowback on guard). Web wired
## the callback and the text, never the sound — its
## chime module only says the bell "lives in this
## [glass] voice family". Godot voices it from the
## individual's own voice params: one low glass note,
## the herd's own pitch. Threat rings twice, the
## second strike lower; visitor rings once, unhurried.
## Numbers DRAFT for Adam's ear — no web numbers exist.
static func play_sentinel_bell(
	synth: BioForgeSynthCore, species_id: String,
	entity_id: String, threat: bool, at: float,
	gain: float, pan: float, bright: float
) -> void:
	if gain <= 0.0:
		return
	var params := BioForgeCreatureVoices.voice_params_for(
		species_id, entity_id)
	var f := float(params["freq"])
	var base := {
		"bus": "creatures",
		"detune": int(params["detune"]),
		"pan": pan, "bright": bright,
	}
	var tones: Array[Dictionary] = [
		{"voice": "glass", "freq": f, "at": at,
			"dur": 1.6, "gain": gain},
	]
	if threat:
		tones.append({
			"voice": "glass", "freq": f * 0.75,
			"at": at + 0.45, "dur": 1.8,
			"gain": gain * 0.9,
		})
	for tone: Dictionary in tones:
		var merged := base.duplicate()
		merged.merge(tone)
		synth.schedule_tone(merged)
