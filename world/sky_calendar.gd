class_name BioForgeSkyCalendar
extends RefCounted
## The seeded calendar of sky phenomena (Shelf 1 dome
## dressing, Adam 2026-10-17 web / 2026-12-22 Godot:
## "Guess we can fix that while we're here?") — ported
## from web skyCalendar.ts, numbers verbatim.
##
## WHAT THIS FILE IS: a pure almanac. Given a world seed
## and a day count it answers, with no state and no
## randomness beyond the seeded kind: which comets are
## in the sky and where, what tonight's meteors are
## (baseline drift plus a shower calendar), whether the
## aurora is up, and which moon alignments fall today.
## world/sky.gd renders what this file predicts; nothing
## here is ever saved — the calendar is derived from
## the seed afresh, forever, like the weather.
##
## THE CLOCK: one game day is one full day/night cycle
## (600 s), and the day count runs on WALL CLOCK from
## the world's creation — the world keeps its own time,
## with or without a witness. A comet can pass while
## you are away. Hosts and guests share the parked
## record's created_at, so every client computes the
## same sky. sky.gd is fed the day float through
## set_world_day_float (main's once-a-second tick).
##
## COMETS ARE A ROSTER (Adam, 2026-10-17: "It would be
## weird to have only one."): five seeded members with
## staggered periods from about a week to about half a
## year of game days. The longest-period member is the
## great visitor; the rest are smaller, more frequent
## callers.

const SHOWER_BLOCK_DAYS := 23

const COMET_HUES: Array[String] = [
	"cfe6ff", "ffe9c4", "d9ffd2", "ffd2e0", "e6dcff"]
# Period bands, shortest to longest — one comet per band.
const COMET_PERIOD_BANDS: Array[Vector2] = [
	Vector2(7.0, 13.0), Vector2(17.0, 29.0), Vector2(37.0, 61.0),
	Vector2(79.0, 113.0), Vector2(149.0, 211.0),
]
const METEOR_HUES: Array[String] = [
	"ffffff", "ffeec9", "d7ecff", "eaffea"]

# The moons' table, MIRRORED from sky.gd's moon defs —
# the calendar predicts with the same numbers the rig
# renders with. Moon 0 never drifts: it is the
# metronome the others wander against. Without drift
# the configuration repeats at midnight exactly and no
# alignment could ever be an EVENT.
const MOON_ORBITS_PER_CYCLE: Array[int] = [5, 3, 2]
const MOON_PHASE: Array[float] = [0.12, 0.55, 0.83]
const MOON_DRIFT_PER_DAY: Array[float] = [0.0, 0.017, 0.029]

# THE CALLED SHOWER (Playtest Kit): the panel can call
# a shower for tonight — but it deals the world's OWN
# seeded event, never a fake one: the current 23-day
# block's shower def, merely dealt on the called night
# instead of the block's chosen one. Session-only —
# nothing here is saved, a reload forgets the call.
static var _called_shower_day := -1
static var _shower_call_serial := 0


static func call_shower_on(day_index: int) -> void:
	_called_shower_day = day_index
	_shower_call_serial += 1


static func shower_call_serial() -> int:
	return _shower_call_serial


static func _rng(stream: String) -> BioForgeWorldGen.WebRng:
	return BioForgeWorldGen.WebRng.new(
		BioForgeWorldGen.hash_text(stream))


# ---------------------------------------------------------------------------
# The comet roster (derived once per world seed)
# ---------------------------------------------------------------------------

static func comet_roster(world_seed: String) -> Array[Dictionary]:
	var rng := _rng(world_seed + "|sky-comets")
	var comets: Array[Dictionary] = []
	for index in range(COMET_PERIOD_BANDS.size()):
		var band := COMET_PERIOD_BANDS[index]
		var period_days := band.x + rng.next_float() * (band.y - band.x)
		var azimuth_start := rng.next_float() * 360.0
		# Draw order is the web's own, so the same seed
		# deals the same roster on both builds.
		var phase := rng.next_float()
		var hue := COMET_HUES[int(floor(
			rng.next_float() * float(COMET_HUES.size())))]
		var azimuth_end := azimuth_start \
			+ (40.0 + rng.next_float() * 100.0) \
			* (-1.0 if rng.next_float() < 0.5 else 1.0)
		comets.append({
			"index": index,
			"period_days": period_days,
			"phase": phase,
			"window_days": minf(14.0, maxf(2.5, period_days * 0.09)),
			"size_class": 3 if index == 4 else (2 if index == 3 else 1),
			"hue": hue,
			"azimuth_start_deg": azimuth_start,
			"azimuth_end_deg": azimuth_end,
			"peak_elevation_deg": 28.0 + rng.next_float() * 36.0,
		})
	return comets


## Each roster member's state at a moment: visible only
## inside its window (the first window_days of each
## period), brightness rising and falling across it.
static func comet_states_at(
		roster: Array[Dictionary], t_days: float) -> Array[Dictionary]:
	var states: Array[Dictionary] = []
	for def: Dictionary in roster:
		var period := float(def["period_days"])
		var local := fposmod(t_days / period + float(def["phase"]), 1.0)
		var window_fraction := float(def["window_days"]) / period
		var visible := local < window_fraction
		var progress := local / window_fraction if visible else 0.0
		states.append({
			"def": def,
			"visible": visible,
			"progress": progress,
			"brightness": pow(sin(PI * progress), 0.8) if visible else 0.0,
			"azimuth_deg": lerpf(float(def["azimuth_start_deg"]),
				float(def["azimuth_end_deg"]), progress),
			"elevation_deg": float(def["peak_elevation_deg"])
				* sin(PI * progress),
		})
	return states


# ---------------------------------------------------------------------------
# One night's sky: baseline meteors, the shower calendar, aurora
# ---------------------------------------------------------------------------

static func _meteors_for_night(
		world_seed: String, day_index: int, stream: String,
		count: int, hue: String, bolide_chance: float,
		radiant_azimuth_deg: float = -1.0,
		radiant_elevation_deg: float = 0.0) -> Array[Dictionary]:
	var rng := _rng(world_seed + "|" + stream + "|" + str(day_index))
	var clustered := radiant_azimuth_deg >= 0.0
	var out: Array[Dictionary] = []
	for i in range(count):
		var bolide := rng.next_float() < bolide_chance
		# Shower meteors cluster around the radiant and
		# around the night's peak hour; baseline meteors
		# fall anywhere. Draw order is the web's.
		var night_t: float
		if clustered:
			night_t = clampf(0.52 + ((rng.next_float()
				+ rng.next_float()) / 2.0 - 0.5) * 1.25, 0.03, 0.97)
		else:
			night_t = 0.04 + rng.next_float() * 0.92
		var azimuth_deg: float
		var elevation_deg: float
		if clustered:
			azimuth_deg = fposmod(radiant_azimuth_deg
				+ (rng.next_float() - 0.5) * 55.0, 360.0)
			elevation_deg = clampf(radiant_elevation_deg
				+ (rng.next_float() - 0.5) * 36.0, 18.0, 82.0)
		else:
			azimuth_deg = rng.next_float() * 360.0
			elevation_deg = 26.0 + rng.next_float() * 46.0
		out.append({
			"night_t": night_t,
			"azimuth_deg": azimuth_deg,
			"elevation_deg": elevation_deg,
			"drop_deg": 16.0 + rng.next_float() * 26.0,
			"size": (2.2 + rng.next_float() * 0.9) if bolide
				else (0.5 + rng.next_float() * (1.0 if clustered else 0.6)),
			"hue": hue,
			"bolide": bolide,
		})
	# Chronological through the night, so the rig can
	# consume the list with a single walking pointer.
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["night_t"]) < float(b["night_t"]))
	return out


## Tonight's whole deal: baseline lone stars, the
## shower when the calendar deals one (exactly one
## night per 23-day block), and the aurora before
## geography — sky.gd still gates aurora visibility by
## the country under it.
static func night_sky_at(world_seed: String, day_index: int) -> Dictionary:
	# Baseline: 3..7 lone stars, seeded per night.
	var base_rng := _rng(world_seed + "|night|" + str(day_index))
	var baseline_count := 3 + int(floor(base_rng.next_float() * 5.0))
	var baseline := _meteors_for_night(
		world_seed, day_index, "baseline", baseline_count,
		METEOR_HUES[int(floor(base_rng.next_float()
			* float(METEOR_HUES.size())))], 0.1)

	# Shower: exactly one night per 23-day block deals
	# one. The block rng's first draw picks the night —
	# the same draw One Law's absence check reads.
	var block_index := int(floor(float(day_index) / SHOWER_BLOCK_DAYS))
	var block_rng := _rng(world_seed + "|shower-block|" + str(block_index))
	var shower_day := block_index * SHOWER_BLOCK_DAYS + 2 \
		+ int(floor(block_rng.next_float() * float(SHOWER_BLOCK_DAYS - 4)))
	var shower: Dictionary = {}
	if day_index == shower_day or day_index == _called_shower_day:
		var intensities: Array[float] = [0.6, 1.0, 1.0, 1.5]
		var intensity := intensities[int(floor(block_rng.next_float() * 4.0))]
		var def := {
			"block_index": block_index,
			"day_index": day_index,
			"intensity": intensity,
			"radiant_azimuth_deg": block_rng.next_float() * 360.0,
			"radiant_elevation_deg": 34.0 + block_rng.next_float() * 30.0,
			"hue": METEOR_HUES[int(floor(block_rng.next_float()
				* float(METEOR_HUES.size())))],
		}
		var count := int(round(26.0 * intensity
			* (0.8 + block_rng.next_float() * 0.4)))
		shower = {
			"def": def,
			"meteors": _meteors_for_night(
				world_seed, day_index, "shower", count,
				String(def["hue"]), 0.06,
				float(def["radiant_azimuth_deg"]),
				float(def["radiant_elevation_deg"])),
		}

	# Aurora: storms run in 3-day blocks; inside a storm
	# most nights are up. Outside one, a rare faint solo.
	var aurora_block := int(floor(float(day_index) / 3.0))
	var storm_rng := _rng(world_seed + "|aurora-block|" + str(aurora_block))
	var storm := storm_rng.next_float() < 0.38
	var night_rng := _rng(world_seed + "|aurora|" + str(day_index))
	var aurora := {"active": false, "intensity": 0.0}
	if storm:
		aurora = {"active": true,
			"intensity": 0.45 + night_rng.next_float() * 0.55}
	elif night_rng.next_float() < 0.05:
		aurora = {"active": true,
			"intensity": 0.25 + night_rng.next_float() * 0.2}

	return {
		"day_index": day_index,
		"baseline": baseline,
		"shower": shower,
		"aurora": aurora,
	}


# ---------------------------------------------------------------------------
# Moon alignments on a day
# ---------------------------------------------------------------------------

## A moon's orbital angle (radians), the rig's own
## formula plus drift. A moon crosses the giant's face
## center when the angle is a quarter turn.
static func moon_angle_at(
		moon_index: int, cycle: float, t_days: float) -> float:
	return TAU * (cycle * float(MOON_ORBITS_PER_CYCLE[moon_index])
		+ MOON_PHASE[moon_index]
		+ MOON_DRIFT_PER_DAY[moon_index] * t_days)


static func _transit_centers_at(
		moon_index: int, t_days: float) -> Array[float]:
	var orbits := MOON_ORBITS_PER_CYCLE[moon_index]
	var target := fposmod(0.25 - MOON_PHASE[moon_index]
		- MOON_DRIFT_PER_DAY[moon_index] * t_days, 1.0)
	var centers: Array[float] = []
	for k in range(orbits):
		var cycle := (target + float(k)) / float(orbits)
		if cycle >= 0.75 or cycle < 0.25:
			centers.append(cycle)
	centers.sort()
	return centers


## The day's alignment events. Double transits are
## defined NARROWLY, on purpose: only the two DRIFTING
## moons, centers within 0.006 of cycle (the discs
## genuinely share the face), shared center in the
## giant's high band. A loose definition fires most
## nights, and an alignment that happens most nights
## is not an alignment. High transits are the commoner
## listing, worth keeping for the Field Notes shelf.
static func alignments_on(day_index: int) -> Array[Dictionary]:
	var per_moon: Array = [
		_transit_centers_at(0, float(day_index)),
		_transit_centers_at(1, float(day_index)),
		_transit_centers_at(2, float(day_index)),
	]
	var events: Array[Dictionary] = []
	for ca: float in per_moon[1]:
		for cb: float in per_moon[2]:
			var gap := minf(absf(ca - cb), 1.0 - absf(ca - cb))
			if gap >= 0.006:
				continue
			var at := maxf(ca, cb) if (ca >= 0.75 or cb >= 0.75) else ca
			var planet_t := (at - 0.75) / 0.5 if at >= 0.75 \
				else (at + 0.25) / 0.5
			if planet_t >= 0.3 and planet_t <= 0.7:
				events.append({"kind": "double_transit",
					"at_cycle": at, "moon_indices": [1, 2]})
	for m in range(3):
		for c: float in per_moon[m]:
			var planet_t := (c - 0.75) / 0.5 if c >= 0.75 \
				else (c + 0.25) / 0.5
			var is_double := false
			for event: Dictionary in events:
				if absf(float(event["at_cycle"]) - c) < 0.02:
					is_double = true
			if planet_t >= 0.35 and planet_t <= 0.65 and not is_double:
				events.append({"kind": "high_transit",
					"at_cycle": c, "moon_indices": [m]})
	events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["at_cycle"]) < float(b["at_cycle"]))
	return events
