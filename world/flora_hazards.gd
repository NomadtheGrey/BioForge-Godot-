class_name BioForgeFloraHazards
extends RefCounted
## Flora hazards (parity fidelity, 2026-12-20) — web
## src/game/flora/floraHazards.ts, ported whole.
##
## The hazardous flag's promise, wired: mouth_vine
## constricts, snap_trap bites, gulp_lily deliberately
## absent (its pad grabs fauna, not the delver — arming
## it would make its codex false). Danger doctrine holds:
## every bite is preceded by a readable WIND-UP tell
## (step out and it never fires), Peaceful is warnings
## and theater only (armed=false: warn still fires, no
## snare, no bite), and the bite is an ankle bite — it
## goes around a held shield, main applies it directly.
##
## Pure step function, web shape: the caller (world view)
## owns the clock, the distances, and the consequences.
## Specs are data rows; a new hazardous species is a row,
## not a branch.

## Seconds a fed mouth-vine stays slack (web pacify:
## Sweet Nectar buys a minute).
const PACIFY_SECONDS := 60.0
## Snare hold: 40% speed while the constrictor
## heartbeats (web grabSnare deadline, +350 ms a beat).
const SNARE_FACTOR := 0.4
const SNARE_BEAT_SECONDS := 0.35

const SPECS := {
	"mouth_vine": {
		"radius": 2.2, "windup": 0.8, "bite": 8.0,
		"bite_cooldown": 2.5, "constrict": true,
	},
	"snap_trap": {
		"radius": 1.6, "windup": 0.5, "bite": 10.0,
		"bite_cooldown": 3.0, "constrict": false,
	},
}


static func spec_for(species: String) -> Dictionary:
	return SPECS.get(species, {})


static func is_hazardous(species: String) -> bool:
	return SPECS.has(species)


static func rest_state() -> Dictionary:
	return {"windup": 0.0, "cooldown": 0.0}


## One plant, one tick (web stepFloraHazard verbatim).
## state: {windup, cooldown}; input keys: dt, dist,
## pacified, armed. Returns {state, events} where events
## holds any of "warn" (once per wind-up, the tell),
## "snare" (heartbeat while a constrictor holds),
## "bite" (damage lands; caller reads spec bite).
static func step(
	state: Dictionary, spec: Dictionary, input: Dictionary
) -> Dictionary:
	var dt := float(input["dt"])
	var cooldown := maxf(0.0, float(state["cooldown"]) - dt)
	if bool(input["pacified"]) \
			or float(input["dist"]) > float(spec["radius"]):
		# Out of reach (or fed): the tell is honest —
		# leaving is always a full answer.
		return {
			"state": {"windup": 0.0, "cooldown": cooldown},
			"events": [],
		}
	var events: Array = []
	var windup := float(state["windup"]) + dt
	if float(state["windup"]) == 0.0:
		events.append("warn")
	if windup >= float(spec["windup"]):
		windup = float(spec["windup"])
		if bool(input["armed"]):
			if bool(spec["constrict"]):
				events.append("snare")
			if cooldown <= 0.0:
				events.append("bite")
				return {
					"state": {
						"windup": windup,
						"cooldown": float(spec["bite_cooldown"]),
					},
					"events": events,
				}
	return {
		"state": {"windup": windup, "cooldown": cooldown},
		"events": events,
	}


## The warn tell's words (web useGameLoop notification).
static func warn_text(species: String) -> Dictionary:
	if species == "mouth_vine":
		return {
			"title": "Tendrils Tense",
			"body": "The vine underfoot is tensing around "
				+ "your ankles — step clear of its reach, "
				+ "or feed it Sweet Nectar and take your time.",
		}
	return {
		"title": "Jaws Lift",
		"body": "The snap-trap at your feet is lifting its "
			+ "jaws — step clear of its reach.",
	}
