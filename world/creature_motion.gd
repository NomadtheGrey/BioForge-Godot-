class_name BioForgeCreatureMotion
extends RefCounted
## Creature motion flavors (parity P4 batch 1, Adam, 2026-12-13):
## the web build's generic locomotion and idle life, ported.
##
## THE WEB CENSUS (useWorldEntities.ts fauna tick at 10 Hz +
## creatureMeshes.ts updateFaunaMesh + engine/motion.ts):
## Already in Godot before this batch: per-species speed +
## jitter dealt exact (0.0-3.6 m/s over 194 species), flight
## altitude/bob/flap (58 fliers), swim depth + night rise (24),
## plunge-duck dive, land-swim surface ride, soft/rime puff hop,
## dew-gnat hover and vesper-glider glide (both ride their
## flight rows, which carry the bespoke numbers as data).
## Batch 1 (this file + world_view): the web wander model
## (re-roll chances, no invented pauses), bounded Brownian
## idle wiggle for every species, blink-hare blink, hollow
## hermit day-hold, boiler-crab steam vent, hunter alert
## regard (stop-and-face; Peaceful theater, no teeth).
## Batch 2 (landed 2026-12-13, world/social_motion.gd):
## social/species engines — valley staff, answer-deer
## mirror, heartbearer road, meadowback sentinel, moon-moth
## candle road, fall-hawk circle/stoop/climb, lodestone
## stare, hush-hound pursuit + leash latch, cave citizens
## (motion only; caves are P5).
## Batch 3 (gated): companion orders (needs taming), hunt
## chase/bite (needs difficulty modes), dissolve flight and
## flinch (need tools/weapons).
## Ghosts, census-only: PeekCycle (motion.ts utility, never
## wired — the burrow pass that would spend it does not
## exist); noise helpers serve world gen, not creature motion.
## Retired here: the DRAFT gait bob, turn lean, and idle
## breathing from slice 5 — web creatures have none of them;
## the wiggle is their idle life. (Flora sway stays: Adam
## asked for that one by name.)
##
## This module is pure math over identity and time; the view
## owns instances and records. Numbers from web where they
## exist, DRAFT where adapted, per the conversion rule.

# Web wander (useWorldEntities.ts): targets re-roll within a
# 12 m square centered on the creature, arrival at 0.4 m.
# Chances are per 10 Hz sim tick; wander_chance() converts a
# tick chance to any dt without changing the mean rate.
const WANDER_RADIUS := 12.0
const WANDER_ARRIVAL := 0.4
const WANDER_CHANCE := 0.015 # en route: a walk finishes
const WANDER_CHANCE_RESTLESS := 0.08 # at target: short pauses
const SIM_TICK_SECONDS := 0.1
# Blink hare (slice 38): on a wander re-roll it is simply
# THERE, 65% of the time; its speed is for chases.
const BLINK_CHANCE := 0.65
# Boiler crab vent (slice 42): seven-second cycle, 1.6 s of
# visible steam, offset per crab by id hash.
const STEAM_CYCLE_SECONDS := 7.0
const STEAM_VISIBLE_SECONDS := 1.6

# Idle wiggle flavors (creatureMeshes.ts FAUNA_WIGGLE_FLAVORS):
# impulse, max offset m, max rock rad, spring, damping.
# Species not named read the default. Stalker is a statue,
# puff is a fidget — personality bound to species.
const WIGGLE_FLAVORS := {
	"chitin_stalker": [0.5, 0.02, 0.06, 8.0, 4.0],
	"soft_puff": [2.0, 0.06, 0.07, 5.0, 2.2],
	"burrow_mouse": [1.6, 0.035, 0.04, 9.0, 3.5],
	"vesper_glider": [0.7, 0.05, 0.1, 3.5, 2.4],
}
const WIGGLE_DEFAULT := [1.4, 0.05, 0.05, 6.0, 3.0]

# Hunter alert ranges (species.ts/speciesLate.ts hunt specs,
# aggroRange verbatim; 38 hunters). The provoked-only tier
# (14, oversize + rootfall bear) never alerts on proximity —
# proximity is not provocation — so alert reads this table
# minus BioForgeSpeciesData's provoked kind. Chase and bite
# are difficulty-mode business (batch 3); the regard itself
# is every difficulty's tell, so it lands now.
const AGGRO_RANGE := {
	"boiler_crab": 4.5, "bonebreaker": 9.0,
	"chitin_stalker": 8.0, "cinderhound": 9.0,
	"cloud_whale": 18.0, "crown_cat": 8.0,
	"dune_whale": 16.0, "fangwolf": 10.0,
	"fen_lurker": 6.0, "feral_tender": 6.0,
	"feral_warden": 8.0, "garden_colossus": 16.0,
	"glass_behemoth": 16.0, "grass_leviathan": 16.0,
	"great_hermit": 14.0, "hollow_widow": 7.0,
	"hush_hound": 12.0, "ice_maw": 7.0,
	"ironjaw": 7.0, "lake_leviathan": 14.0,
	"lodestone_hound": 14.0, "meadow_bull": 8.0,
	"old_marrow": 14.0, "pale_eel": 6.0,
	"pool_snapper": 5.0, "prism_cat": 9.0,
	"rootfall_bear": 6.0, "salt_scorpion": 6.0,
	"scale_bear": 14.0, "slag_serpent": 8.0,
	"sleeping_mountain": 12.0, "spore_wolf": 9.0,
	"sporeback": 7.0, "storm_leviathan": 17.0,
	"tempest_worm": 17.0, "vent_drake": 10.0,
	"winter_mother": 16.0, "zot_serpent": 8.0,
}


## A web per-tick chance as a per-dt chance with the same
## mean rate: p(dt) = 1 - (1 - p)^(dt / tick).
static func wander_chance(at_target: bool, delta: float) -> float:
	var tick_chance := WANDER_CHANCE
	if at_target:
		tick_chance = WANDER_CHANCE_RESTLESS
	return 1.0 - pow(1.0 - tick_chance, delta / SIM_TICK_SECONDS)


## Alert range for one entity: table range scaled by the
## wild-country stamp when the law dealt one (web gradient,
## aggro axis only; the leash latch is batch 2). Provoked-
## only species and non-hunters answer 0: no regard.
static func alert_range(entity: Dictionary) -> float:
	var species := String(entity["species"])
	if BioForgeSpeciesData.hunt_kind(species) != "gradient":
		return 0.0
	var base := float(AGGRO_RANGE.get(species, 0.0))
	return base * float(entity.get("wild_aggro", 1.0))


## Fresh wiggle state for one creature, seeded exactly as web
## seeds it: mulberry32 over the FNV-1a hash of the entity
## id. State shape: {rng_state:int, flavor:Array,
## channels:Array of [offset, velocity] x3 (x, z, rock),
## sample:Vector3 (x, z, rock)}.
static func wiggle_new(entity_id: String, species: String) -> Dictionary:
	var flavor: Array = WIGGLE_FLAVORS.get(species, WIGGLE_DEFAULT)
	return {
		"rng_state": BioForgeWorldGen.hash_text(entity_id),
		"flavor": flavor,
		"channels": [[0.0, 0.0], [0.0, 0.0], [0.0, 0.0]],
		"sample": Vector3.ZERO,
	}


## Advance one creature's wiggle (motion.ts BrownianWiggle,
## verbatim): random impulse, spring home, damping, hard
## clamp — bounded forever, render-only, never simulated
## position. dt clamps at 0.05 like web's tab-switch guard.
static func wiggle_step(state: Dictionary, delta: float) -> Vector3:
	var step := clampf(delta, 0.0, 0.05)
	if step > 0.0:
		var flavor: Array = state["flavor"]
		var channels: Array = state["channels"]
		_wiggle_channel(state, channels[0], step, flavor, 1.0)
		_wiggle_channel(state, channels[1], step, flavor, 1.0)
		# Rock gets a gentler shove: sway, not wobble.
		_wiggle_channel(state, channels[2], step, flavor, 0.6)
		state["sample"] = Vector3(
			float(channels[0][0]), float(channels[1][0]),
			float(channels[2][0]))
	return state["sample"]


static func _wiggle_channel(
	state: Dictionary, channel: Array, step: float,
	flavor: Array, shove_scale: float
) -> void:
	var max_value := float(flavor[1])
	if shove_scale < 1.0:
		max_value = float(flavor[2])
	var impulse := float(flavor[0])
	var shove := (_mulberry32(state) * 2.0 - 1.0) * impulse * shove_scale
	var force := shove - float(flavor[3]) * float(channel[0])
	channel[1] = float(channel[1]) + force * step
	channel[1] = float(channel[1]) * exp(-float(flavor[4]) * step)
	channel[0] = clampf(
		float(channel[0]) + float(channel[1]) * step,
		-max_value, max_value)


## mulberry32 (motion.ts createSeededRandom), 32-bit exact.
static func _mulberry32(state: Dictionary) -> float:
	var s := (int(state["rng_state"]) + 0x6d2b79f5) & 0xffffffff
	state["rng_state"] = s
	var t := _imul(s ^ (s >> 15), s | 1)
	t = (t + _imul(t ^ (t >> 7), t | 61)) & 0xffffffff
	t = t ^ (t >> 14)
	return float(t & 0xffffffff) / 4294967296.0


static func _imul(a: int, b: int) -> int:
	return (a * b) & 0xffffffff


## Boiler-crab steam at anim time t (creatureMeshes.ts):
## returns {scale:Vector3, rise:float, opacity:float}; the
## vent part's rest extents are 0.18 sphere at y 0.62, and
## web scales the mesh itself (0.5 + p*1.6, taller as it
## rises) while opacity breathes 0.38*sin(pi*p).
static func steam_state(entity_id: String, anim_time: float) -> Dictionary:
	var offset := float(BioForgeWorldGen.hash_text(entity_id) % 700) / 100.0
	var t := fposmod(anim_time + offset, STEAM_CYCLE_SECONDS)
	var p := 0.0
	if t < STEAM_VISIBLE_SECONDS:
		p = t / STEAM_VISIBLE_SECONDS
	var s := 0.5 + p * 1.6
	return {
		"scale": Vector3(s, s * (1.0 + p * 0.6), s),
		"rise": p * 0.55,
		"opacity": 0.38 * sin(PI * p),
		"venting": p > 0.0,
	}


# Gait cycle (2026-12-20, Adam: animated models where we
# have them): web bodies are mostly legless grown blobs,
# so gait is whole-body stride life — bob, pitch, roll —
# scaled by ground speed, still at rest. Render-only,
# never simulated position. Numbers DRAFT.
const GAIT_FULL_SPEED := 2.2 # m/s where stride reads full
const GAIT_BOB_M := 0.045
const GAIT_PITCH_RAD := 0.05
const GAIT_ROLL_RAD := 0.04


## Stride state for one creature: {bob m, pitch rad,
## roll rad, amount 0..1}. Frequency follows speed so
## feet-less bodies still read as walking, not floating;
## phase per creature keeps a herd out of lockstep.
static func gait_state(
	speed: float, elapsed: float, phase: float
) -> Dictionary:
	var amount := clampf(speed / GAIT_FULL_SPEED, 0.0, 1.0)
	if amount <= 0.001:
		return {"bob": 0.0, "pitch": 0.0, "roll": 0.0,
			"amount": 0.0}
	var stride := elapsed * (2.0 + speed * 2.4) + phase
	return {
		"bob": absf(sin(stride)) * GAIT_BOB_M * amount,
		"pitch": sin(stride * 2.0) * GAIT_PITCH_RAD * amount,
		"roll": sin(stride) * GAIT_ROLL_RAD * amount,
		"amount": amount,
	}
