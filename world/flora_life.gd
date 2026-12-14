class_name BioForgeFloraLife
extends RefCounted
## Flora cheap-life (parity P2b, Adam, 2026-12-13): the web
## build's plant motion flavors, ported, plus the sway Adam
## asked for by name.
##
## THE WEB CENSUS (floraMeshes.ts updateFloraMeshImpl is the
## only flora animation site in the web build):
## - petal_mill hub spin: petalHub.rotation.y += 0.03 per
##   update call — frame-rate dependent in web; here 1.8 rad/s
##   (0.03 at 60 fps), the honest translation.
## - puffbell hour: swell through the last quarter of each
##   hour (bell scale 1 -> 1.3), puff ring on the hour (scale
##   1 -> 3.4, opacity 0.5 -> 0 over the first 15%), read off
##   the shared day phase so a grove breathes together —
##   synchronization is the design, so puffbells get NO
##   per-plant phase. Web gates it at growthStage >= 4; census
##   flora deals at stage 3 and bonus flora at 3-4, so only
##   mature bells puff. Godot flora carries no growth stage
##   yet, so maturity is a deterministic hash coin — half the
##   bells keep the hour, as the web's bonus dealing deals it.
##   DRAFT until growth lands.
## - tumble_sage roll: sim-driven (roll velocity on the
##   entity); deferred until flora has a sim to loose it.
## - bounce_shroom cap: named in web for a squash no code
##   performs; deferred until player interaction exists.
## - sway: the web deals every plant a swayOffset and never
##   spends it — a ghost field. Adam asked for sway by name,
##   so it lands here as DRAFT cheap-life (the fauna bob/lean
##   precedent), per-plant phased so a field is not a chorus
##   line. Web flora motion does not change at night (spin
##   and puff run all hours), so neither does this.
##
## This module is pure math over time and identity; the view
## owns instances. Numbers from web where they exist, DRAFT
## where adapted, per the conversion rule.

# Web petalHub spin, translated: 0.03 rad/frame at 60 fps.
const SPIN_RATE := 1.8
# Hub center height in petal_mill plant space (floraMeshes.ts:
# petalHub.position.y = 1.8; hub parts sit at that height).
const PETAL_HUB_Y := 1.8
# DRAFT sway: tilt amplitude at ground-hugging height, easing
# with plant height so trees nod where ferns lean; rate near
# the fauna breathing tempo, jittered per plant.
const SWAY_AMP := 0.03
const SWAY_RATE := 0.9


## Per-plant phase, deterministic from identity: the same
## plant sways the same way every visit, neighbors differ.
## (Web fauna phase is rng-dealt per load; flora identity is
## stable in the dealt cast, so hash it.)
static func phase_for(world_seed: String, coords: Vector2i, entity_id: String) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = BioForgeWorldGen.hash_text(
		world_seed + ":flora-life:" + str(coords.x) + "," + str(coords.y)
		+ ":" + entity_id)
	return rng.randf_range(0.0, TAU)


## The maturity coin for puffbells (see header): stable per
## plant, half the bells mature.
static func puffbell_mature(world_seed: String, coords: Vector2i, entity_id: String) -> bool:
	var hash_value := BioForgeWorldGen.hash_text(
		world_seed + ":puffbell:" + str(coords.x) + "," + str(coords.y)
		+ ":" + entity_id)
	return hash_value % 2 == 0


## Sway tilt basis for one plant at time t. Two-axis sine at
## incommensurate rates so the lean wanders instead of
## metronoming; amplitude bounded by SWAY_AMP eased by height.
static func sway_basis(t: float, phase: float, height: float) -> Basis:
	var amp := SWAY_AMP / (1.0 + maxf(0.0, height) * 0.35)
	var rate := SWAY_RATE * (0.85 + 0.3 * fmod(phase / TAU, 1.0))
	var tilt_x := sin(t * rate + phase) * amp
	var tilt_z := cos(t * rate * 0.83 + phase * 1.7) * amp * 0.8
	return Basis(Vector3.RIGHT, tilt_x) * Basis(Vector3.BACK, tilt_z)


## Hub spin angle at time t, per-plant phased (web starts
## every hub at zero and accumulates in lockstep; the phase
## offset is the field-not-chorus adaptation).
static func spin_angle(t: float, phase: float) -> float:
	return t * SPIN_RATE + phase


## Puffbell hour state from the sky phase (web verbatim):
## hourCycle is the fraction of the current hour on the
## 24-hour dial the phase carries. Returns bell swell scale,
## ring scale, ring opacity.
static func puff_state(day_phase: float) -> Dictionary:
	var hour_cycle := fposmod(day_phase * 24.0, 1.0)
	var swell := 0.0
	if hour_cycle > 0.75:
		swell = (hour_cycle - 0.75) / 0.25
	var ring_scale := 1.0
	var ring_opacity := 0.0
	if hour_cycle < 0.15:
		var p := hour_cycle / 0.15
		ring_scale = 1.0 + p * 2.4
		ring_opacity = 0.5 * (1.0 - p)
	return {
		"bell_scale": 1.0 + swell * 0.3,
		"ring_scale": ring_scale,
		"ring_opacity": ring_opacity,
		"hour_cycle": hour_cycle,
	}


## Species body height in plant space (topmost part reach),
## for sway easing. Cached by the caller per species.
static func body_height(body: Dictionary) -> float:
	var top := 0.0
	for part: Dictionary in body.get("parts", []):
		var pos: Vector3 = part["pos"]
		var extents: Vector3 = part["extents"]
		top = maxf(top, pos.y + extents.y * 0.5)
	return top
