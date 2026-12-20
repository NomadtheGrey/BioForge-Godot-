class_name BioForgeSocialMotion
extends RefCounted
## Social / species motion engines (parity P4 batch 2, Adam,
## 2026-12-13): the web build's named offices, ported from
## useWorldEntities.ts. Batch 1 (BioForgeCreatureMotion) owns
## the generic wander/wiggle/regard census; this module owns
## the species whose locomotion IS a social act:
##
## - THE VALLEY STAFF (slice 47): gladhand escort-in,
##   threshold hound escort in/out by the staff it stands
##   among, taster tasting -> verdict (hash-seeded per
##   taster) -> shadowing a hundred paces or withdrawing.
## - THE MIRROR (slice 48): answer deer stills / grazes a
##   ring / startles by the visitor's pace; calm regard
##   accrues on the entity (the lure's courtship clock,
##   capped 150). Hungry country (a taster on the roster)
##   mirrors nothing and keeps 17 m.
## - THE ROAD (slice 48): heartbearer walks heart <-> its
##   remembered edge post, resting 6 s at each end. Cargo
##   delivery clears the load at the heart and drops the
##   heart's answering sap (batch 6); witness is a
##   field-note seam, named, not faked.
## - THE SENTINEL ROTATION (slice 49): a wild meadowback
##   herd (2+) keeps one head up, 240 s a watch, id order;
##   facing (nearest hunter in 40 m, else slow sweep) is
##   the view's, it owns the creature list.
## - THE FALL HAWK (slice 51): circle a 10 m wheel over its
##   anchor, stoop at a player in the open within 16 m
##   (speed x2.6), climb 8 s. Cover (canopy flora scale
##   >= 1.5 within 4 m; structures are P5) breaks the
##   stoop. Talons are armed-mode business (batch 3): the
##   stoop lands, the damage does not — Peaceful theater,
##   web's own doctrine.
## - THE STARE (slice 51): lodestone hound stops and faces
##   for 2 s before its first charge of an encounter;
##   break past 2.2x aggro and the encounter resets. The
##   charge itself is armed-mode business; here the stare
##   gates the regard, exactly web's Peaceful shape.
## - THE LONG PURSUIT (slice 51): hush hound, once alerted,
##   holds at any range and pursues (speed x1.35, web's
##   attacking multiplier; bite is batch 3). The heart
##   clearing (player within 12 m of the heart) is
##   sanctuary: no commit, no latch.
## - LEASH LATCH (slice 50, deferred from batch 1): a
##   gradient hunter stamped wild_aggro > 1 holds its
##   regard out to aggro x wild_aggro once alerted. Web
##   latches the chase; until modes land it latches the
##   regard — DRAFT adaptation, same numbers.
## - THE CANDLE ROAD (slice 42): moon moth night re-rolls
##   mostly (60%) make for the nearest night candle within
##   35 m. Rides the wander re-roll in the view.
## - CAVE CITIZENS (Part 7 C1): gloom skitter light-shy
##   dart to the roam point farthest from the player
##   (speed x1.7; calm drift between roam points), spore
##   husk dormant -> swelling 1.2 s -> burst -> spent 45 s.
##   Caves are P5 structures: neither species deals until
##   then, roam points arrive with the cavern dealing, and
##   the husk's burst harm/drop are armed/item seams. The
##   motion is ported and code-path verified; say so.
##
## Coordinates are zone-local (-50..50); web's 0..100 frame
## shifts by -50 (heart fallback 50,50 -> 0,0; escort edge
## 3/97 -> -47/47; bearer post 4/96 -> -46/46). Social
## state rides the entity (social_state/timer/travel,
## calm_regard, route_x/z) as web persists it on the fauna;
## stare/pursuit clocks are session-transient, as web's
## refs are. Witness/field-note stamps have no sink yet —
## named seams, not invented systems.
##
## Performance shape: the view builds one context per zone
## at load (staff flags, heart, candle list, cover list,
## herd ids), so no engine scans the 3x3. The only scans
## left are bounded lists: candles on a moth re-roll,
## cover flora for a hawk, hunters for the one sentinel.

# Valley staff (slice 47).
const STAFF_ENGAGE_RANGE := 30.0
const TASTING_HOLD_RANGE := 3.5
const TASTING_COUNT_RANGE := 5.5
const SHADOW_RANGE := 4.5
const SHADOW_PACES := 100.0
const WITHDRAW_RANGE := 24.0
const ESCORT_LEAD := 7.0
const ESCORT_CATCHUP_RANGE := 16.0
const STAFF_HURRY_MULT := 1.7 # engaged and > 10 m out
# Answer deer (slice 48).
const DEER_RANGE := 22.0
const DEER_STARTLE_SPEED := 3.2
const DEER_STILL_SPEED := 0.15
const DEER_CALM_SPEED := 0.6
const DEER_RING := 7.0
const DEER_HUNGRY_KEEP := 14.0
const DEER_HUNGRY_RING := 17.0
const CALM_CAP := 150.0
const CALM_MIN_RANGE := 3.5
# Heartbearer road (slice 48).
const BEARER_ARRIVAL := 2.5
const BEARER_REST_SECONDS := 6.0
# Meadowback sentinel (slice 49).
const SENTINEL_WATCH_SECONDS := 240.0
const SENTINEL_REGARD_RANGE := 40.0
# Fall hawk (slice 51).
const HAWK_CIRCLE_RADIUS := 10.0
const HAWK_CIRCLE_RATE := 0.45
const HAWK_STOOP_RANGE := 16.0
const HAWK_STOOP_SECONDS := 3.5
const HAWK_STOOP_REACH := 2.6
const HAWK_CLIMB_SECONDS := 8.0
const HAWK_STOOP_MULT := 2.6
const COVER_FLORA_RANGE := 4.0
const COVER_FLORA_SCALE := 1.5
# Lodestone stare / hush pursuit / leash (slices 50-51).
const STARE_SECONDS := 2.0
const STARE_RESET_MULT := 2.2
const HEART_CLEAR_RANGE := 12.0
const PURSUIT_MULT := 1.35 # web attacking multiplier
# Moon moth candle road (slice 42).
const CANDLE_RANGE := 35.0
const CANDLE_CHANCE := 0.6
# Cave citizens (Part 7 C1). Skitter dealt speed 2.6 lives
# in cavernFauna.ts; the species row carries 0 until P5
# dealing stamps it, so the dart reads entity speed.
const SKITTER_SHY_RANGE := 6.0
const SKITTER_DART_MULT := 1.7
const SKITTER_DRIFT_CHANCE := 0.01 # per 10 Hz tick, at rest
const HUSK_TRIGGER_RANGE := 3.2
const HUSK_BURST_RANGE := 4.5
const HUSK_SWELL_SECONDS := 1.2
const HUSK_SPENT_SECONDS := 45.0


## One creature's social decision for this step. Returns a
## directive: {engaged, hold, face_player, sentinel,
## target, speed_mult}. Not engaged = generic wander owns
## the creature (batch 1). Mutates entity social fields
## and the creature's stare clock, web-shaped.
static func step(
	creature: Dictionary, ctx: Dictionary, position: Vector2,
	player_local: Vector2, has_player: bool, player_speed: float,
	delta: float, sim_clock: float, armed: bool = false
) -> Dictionary:
	var entity: Dictionary = creature["entity"]
	var species := String(creature["species"])
	var directive := {
		"engaged": false, "hold": false, "face_player": false,
		"sentinel": false, "target": position, "speed_mult": 1.0,
		"alert": false,
	}
	if bool(entity.get("is_tamed", false)):
		return directive # companion office owns tamed orders
	var dist := 1.0e9
	if has_player:
		dist = position.distance_to(player_local)
	# Hunters first, web order: alert regard, stare gate,
	# hush pursuit, leash latch. Staff/deer/etc. carry no
	# hunt spec, so the offices never fight the regard.
	if float(creature["alert_range"]) > 0.0:
		return _hunter_step(creature, ctx, position, player_local,
			has_player, dist, delta, directive, armed)
	if species == "gladhand" or species == "threshold_hound" \
			or species == "taster":
		return _staff_step(entity, species, ctx, position,
			player_local, has_player, dist, player_speed,
			delta, directive)
	if species == "answer_deer":
		return _deer_step(entity, ctx, position, player_local,
			has_player, dist, player_speed, delta, directive)
	if species == "heartbearer":
		return _bearer_step(entity, ctx, position, delta, directive)
	if species == "meadowback":
		return _sentinel_step(creature, ctx, position, sim_clock,
			directive)
	if species == "fall_hawk":
		return _hawk_step(entity, ctx, position, player_local,
			has_player, dist, delta, directive, armed)
	if species == "gloom_skitter":
		return _skitter_step(creature, position, player_local,
			has_player, dist, delta, directive)
	if species == "spore_husk":
		return _husk_step(entity, position, dist, delta, directive,
			armed)
	return directive


## Alert regard with its latches. Web: hunterAlert =
## in aggro, or latched (gradient stamp), or hush-latched;
## heartClear vetoes the hush hound outright. Peaceful
## regard stops and faces; the hush hound's pursuit is
## its bespoke engine and moves (bite waits for modes).
static func _hunter_step(
	creature: Dictionary, ctx: Dictionary, position: Vector2,
	player_local: Vector2, has_player: bool, dist: float,
	delta: float, directive: Dictionary, armed: bool = false
) -> Dictionary:
	var entity: Dictionary = creature["entity"]
	var species := String(creature["species"])
	var aggro := float(creature["alert_range"])
	var wild_aggro := float(entity.get("wild_aggro", 1.0))
	var heart_clear := false
	if species == "hush_hound" and has_player \
			and bool(ctx.get("has_heart", false)):
		heart_clear = player_local.distance_to(ctx["heart"]) \
			<= HEART_CLEAR_RANGE
	var was_alert := bool(creature["alert"])
	var latched := was_alert and wild_aggro > 1.0 \
		and dist <= aggro * wild_aggro
	var hush_latched := species == "hush_hound" and was_alert \
		and not heart_clear
	# Provoked-only giants (web slice 32): proximity never
	# alerts them; the provocation clock does. Broth-gentle
	# hatchlings read the same way back in the wild.
	var hunt_def := BioForgeSpeciesInteractionData.def_of(species)
	var provoked := not (bool(hunt_def.get(
		"hunt_provoked_only", false))
		or bool(entity.get("broth_gentle", false))) \
		or float(entity.get("provoked_timer", 0.0)) > 0.0
	var alert := has_player and provoked and not heart_clear \
		and (dist <= aggro or latched or hush_latched)
	# The stare: lodestone stops and faces for 2 s before
	# the encounter commits; past 2.2x aggro unalerted, the
	# encounter resets and the next meeting stares again.
	if species == "lodestone_hound":
		if not alert and dist > aggro * STARE_RESET_MULT:
			creature["stare_t"] = 0.0
			creature["stare_committed"] = false
		if alert and not bool(creature["stare_committed"]):
			creature["stare_t"] = float(creature["stare_t"]) + delta
			if float(creature["stare_t"]) >= STARE_SECONDS:
				creature["stare_committed"] = true
	creature["alert"] = alert
	directive["alert"] = alert
	# Bite clock ticks whether or not the hunt stands.
	entity["bite_timer"] = maxf(0.0,
		float(entity.get("bite_timer", 0.0)) - delta)
	if not alert:
		return directive
	directive["engaged"] = true
	directive["face_player"] = true
	# The stare gate: lodestone holds the Peaceful move
	# until its 2 s commit, at every difficulty.
	var stare_gate := species == "lodestone_hound" \
		and not bool(creature["stare_committed"])
	if armed and not stare_gate:
		# THE HUNT (web slice 5): chase at the attacking
		# multiplier; inside bite range, bite on the table
		# cooldown for table damage (wild stamp scales it).
		# Main resolves the shield at the bite site.
		directive["attacking"] = true
		directive["target"] = player_local
		directive["speed_mult"] = PURSUIT_MULT
		var bite_range := float(hunt_def.get(
			"hunt_bite_range", 0.0))
		if dist <= bite_range \
				and float(entity["bite_timer"]) <= 0.0:
			directive["player_damage"] = roundf(
				float(hunt_def.get("hunt_damage", 0.0))
				* float(entity.get("wild_dmg", 1.0)))
			entity["bite_timer"] = float(hunt_def.get(
				"hunt_bite_cooldown", 1.5))
		return directive
	if species == "hush_hound" and not armed:
		# Peaceful pursuit theater: it comes, it does not bite.
		directive["target"] = player_local
		directive["speed_mult"] = PURSUIT_MULT
		return directive
	directive["hold"] = true
	directive["target"] = position
	return directive


## Valley staff: tasting / escorts. Engages within 30 m;
## the office lapses when the visitor walks away.
static func _staff_step(
	entity: Dictionary, species: String, ctx: Dictionary,
	position: Vector2, player_local: Vector2, has_player: bool,
	dist: float, player_speed: float, delta: float,
	directive: Dictionary
) -> Dictionary:
	if not has_player or dist > STAFF_ENGAGE_RANGE:
		_clear_social(entity)
		return directive
	directive["engaged"] = true
	if species == "taster":
		return _taster_step(entity, position, player_local, dist,
			player_speed, delta, directive)
	return _escort_step(entity, species, ctx, position,
		player_local, dist, delta, directive)


static func _taster_step(
	entity: Dictionary, position: Vector2, player_local: Vector2,
	dist: float, player_speed: float, delta: float,
	directive: Dictionary
) -> Dictionary:
	var state := String(entity.get("social_state", ""))
	if state.is_empty():
		state = "tasting"
		entity["social_timer"] = 0.0
		entity["social_travel"] = 0.0
	var away := _away_angle(position, player_local)
	var entered := state
	if entered == "tasting":
		directive["target"] = player_local \
			+ _dir(away) * TASTING_HOLD_RANGE
		if dist <= TASTING_COUNT_RANGE:
			entity["social_timer"] = \
				float(entity.get("social_timer", 0.0)) + delta
		# Deliberation is hash-seeded per taster (web
		# verbatim): last id char, 18..31 s.
		var id_text := String(entity["id"])
		var last_code := id_text.unicode_at(id_text.length() - 1)
		var deliberation := 18.0 + float((last_code * 29) % 14)
		if float(entity.get("social_timer", 0.0)) >= deliberation:
			var id_hash := 0
			for i in range(id_text.length()):
				id_hash += id_text.unicode_at(i)
			state = "withdrawing"
			if id_hash % 2 != 0:
				state = "shadowing"
			entity["social_timer"] = 0.0
			entity["social_travel"] = 0.0
	if entered == "shadowing":
		directive["target"] = player_local + _dir(away) * SHADOW_RANGE
		entity["social_travel"] = \
			float(entity.get("social_travel", 0.0)) \
			+ player_speed * delta
		if float(entity["social_travel"]) >= SHADOW_PACES:
			state = "withdrawing"
			entity["social_timer"] = 0.0
	if entered == "withdrawing":
		directive["target"] = position + _dir(away) * 10.0
		entity["social_timer"] = \
			float(entity.get("social_timer", 0.0)) + delta
		if float(entity["social_timer"]) > 4.0 \
				or dist > WITHDRAW_RANGE:
			state = ""
			entity["social_timer"] = 0.0
	entity["social_state"] = state
	_staff_hurry(directive, dist)
	return directive


## Escorts: gladhand walks the visitor IN to the heart;
## threshold hound walks IN or OUT by the staff present
## (taster without gladhand = hungry country = out). A
## guide walks AHEAD on the route, hurries back to heel
## past 16 m, settles on delivery.
static func _escort_step(
	entity: Dictionary, species: String, ctx: Dictionary,
	position: Vector2, player_local: Vector2, dist: float,
	delta: float, directive: Dictionary
) -> Dictionary:
	var escort_out := species == "threshold_hound" \
		and bool(ctx.get("has_taster", false)) \
		and not bool(ctx.get("has_gladhand", false))
	var dest: Vector2 = ctx.get("heart", Vector2.ZERO)
	if escort_out:
		dest = _nearest_edge(player_local, 47.0)
	var state := String(entity.get("social_state", ""))
	if state.is_empty():
		state = "escort-out"
		if not escort_out:
			state = "escort-in"
		entity["social_timer"] = 0.0
	entity["social_state"] = state
	entity["social_timer"] = \
		float(entity.get("social_timer", 0.0)) + delta
	var dest_dist := player_local.distance_to(dest)
	var arrive_range := 6.5
	if escort_out:
		arrive_range = 5.0
	if dest_dist <= arrive_range \
			and float(entity["social_timer"]) >= 5.0:
		# Delivered. The office settles; witness is a seam.
		_clear_social(entity)
		directive["hold"] = true
		directive["target"] = position
		return directive
	if dist > ESCORT_CATCHUP_RANGE:
		directive["target"] = player_local
		_staff_hurry(directive, dist)
		return directive
	var dir_angle := atan2(dest.x - player_local.x,
		dest.y - player_local.y)
	var lead := minf(ESCORT_LEAD, maxf(0.0, dest_dist - 2.0))
	directive["target"] = player_local + _dir(dir_angle) * lead
	_staff_hurry(directive, dist)
	return directive


## Staff hurry back to heel: web speed x1.7 while engaged
## and more than 10 m from the visitor.
static func _staff_hurry(directive: Dictionary, dist: float) -> void:
	if dist > 10.0:
		directive["speed_mult"] = STAFF_HURRY_MULT


## The mirror: pace in, pace answered. Calm regard is the
## courtship clock the lure reads (taming, batch 3); it
## accrues here exactly as web accrues it.
static func _deer_step(
	entity: Dictionary, ctx: Dictionary, position: Vector2,
	player_local: Vector2, has_player: bool, dist: float,
	player_speed: float, delta: float, directive: Dictionary
) -> Dictionary:
	var calm := float(entity.get("calm_regard", 0.0))
	var state := String(entity.get("social_state", ""))
	if bool(ctx.get("has_taster", false)):
		# Hungry country mirrors nothing.
		calm = maxf(0.0, calm - delta * 4.0)
		if state == "startled":
			state = ""
			entity["social_timer"] = 0.0
		entity["social_state"] = state
		entity["calm_regard"] = calm
		if has_player and dist < DEER_HUNGRY_KEEP:
			directive["engaged"] = true
			directive["target"] = player_local \
				+ _dir(_away_angle(position, player_local)) \
				* DEER_HUNGRY_RING
		return directive
	if state == "startled":
		directive["engaged"] = true
		entity["social_timer"] = \
			float(entity.get("social_timer", 0.0)) + delta
		calm = maxf(0.0, calm - delta * 10.0)
		directive["target"] = position \
			+ _dir(_away_angle(position, player_local)) * 8.0
		if float(entity["social_timer"]) >= 2.5:
			state = ""
			entity["social_timer"] = 0.0
		entity["social_state"] = state
		entity["calm_regard"] = calm
		return directive
	if not has_player or dist > DEER_RANGE:
		entity["calm_regard"] = calm
		return directive
	if player_speed > DEER_STARTLE_SPEED:
		entity["social_state"] = "startled"
		entity["social_timer"] = 0.0
		entity["calm_regard"] = calm
		directive["engaged"] = true
		directive["target"] = position \
			+ _dir(_away_angle(position, player_local)) * 8.0
		return directive
	if player_speed < DEER_STILL_SPEED:
		directive["engaged"] = true
		directive["hold"] = true
		directive["face_player"] = true
		directive["target"] = position
		if dist >= CALM_MIN_RANGE:
			calm = minf(CALM_CAP, calm + delta)
		entity["calm_regard"] = calm
		return directive
	if player_speed < DEER_CALM_SPEED:
		directive["engaged"] = true
		directive["target"] = player_local \
			+ _dir(_away_angle(position, player_local)) * DEER_RING
		if dist >= CALM_MIN_RANGE:
			calm = minf(CALM_CAP, calm + delta)
		entity["calm_regard"] = calm
		return directive
	entity["calm_regard"] = maxf(0.0, calm - delta * 2.0)
	return directive


## The road: heart <-> remembered edge post, 6 s rest at
## each end, forever, in all weathers. Runs whether or
## not a visitor watches (web: bearerBusy unconditional).
static func _bearer_step(
	entity: Dictionary, ctx: Dictionary, position: Vector2,
	delta: float, directive: Dictionary
) -> Dictionary:
	directive["engaged"] = true
	var heart: Vector2 = ctx.get("heart", Vector2.ZERO)
	if not bool(entity.get("has_route", false)):
		var post := _nearest_edge(position, 46.0)
		entity["route_x"] = post.x
		entity["route_z"] = post.y
		entity["has_route"] = true
	var route := Vector2(float(entity["route_x"]),
		float(entity["route_z"]))
	var state := String(entity.get("social_state", ""))
	if state.is_empty():
		state = "to-heart"
	if state == "resting":
		directive["hold"] = true
		directive["target"] = position
		entity["social_timer"] = \
			float(entity.get("social_timer", 0.0)) + delta
		if float(entity["social_timer"]) >= BEARER_REST_SECONDS:
			entity["social_timer"] = 0.0
			state = "to-heart"
			if float(entity.get("social_travel", 0.0)) == 1.0:
				state = "to-edge"
		entity["social_state"] = state
		return directive
	var dest := route
	if state == "to-heart":
		dest = heart
	directive["target"] = dest
	if position.distance_to(dest) <= BEARER_ARRIVAL:
		if state == "to-heart":
			# Delivery: the load is consumed by the
			# country, and a fed heart answers with its
			# sap beside the heart (batch 6 wires the
			# drop; the witness note is a field-note seam).
			var cargo: Array = entity.get("cargo_items", [])
			if not cargo.is_empty():
				entity["cargo_items"] = []
				directive["drop_item"] = "heart_sap"
				directive["drop_local"] = heart + Vector2(1.2, 0.8)
			entity["social_travel"] = 1.0
		if state == "to-edge":
			entity["social_travel"] = 0.0
		state = "resting"
		entity["social_timer"] = 0.0
	entity["social_state"] = state
	return directive


## Sentinel rotation: herd of 2+, one watch at a time,
## 240 s each, members in id order (ctx herd_ids sorted
## at zone load). The sentinel stands; the view turns
## its head.
static func _sentinel_step(
	creature: Dictionary, ctx: Dictionary, position: Vector2,
	sim_clock: float, directive: Dictionary
) -> Dictionary:
	var herd: Array = ctx.get("herd_ids", [])
	if herd.size() <= 1:
		return directive
	var watch := int(sim_clock / SENTINEL_WATCH_SECONDS) % herd.size()
	if String(herd[watch]) != String(creature["entity"]["id"]):
		return directive
	directive["engaged"] = true
	directive["hold"] = true
	directive["sentinel"] = true
	directive["target"] = position
	return directive


## Fall hawk: circle / stoop / climb on the social slots.
## Anchor remembered on the entity route fields, web
## shape. Cover list is pre-filtered canopy flora.
static func _hawk_step(
	entity: Dictionary, ctx: Dictionary, position: Vector2,
	player_local: Vector2, has_player: bool, dist: float,
	delta: float, directive: Dictionary, armed: bool = false
) -> Dictionary:
	directive["engaged"] = true
	if not bool(entity.get("has_route", false)):
		entity["route_x"] = position.x
		entity["route_z"] = position.y
		entity["has_route"] = true
	var anchor := Vector2(float(entity["route_x"]),
		float(entity["route_z"]))
	var state := String(entity.get("social_state", ""))
	if state.is_empty():
		state = "circling"
		entity["social_timer"] = 0.0
	var under_cover := false
	if has_player:
		for cover_pos: Vector2 in ctx.get("cover", []):
			if cover_pos.distance_to(player_local) \
					<= COVER_FLORA_RANGE:
				under_cover = true
				break
	var entered := state
	if entered == "circling":
		var id_text := String(entity["id"])
		var id_hash := 0
		for i in range(id_text.length()):
			id_hash += id_text.unicode_at(i)
		var ang := float(entity.get("social_timer", 0.0)) \
			* HAWK_CIRCLE_RATE + float(id_hash % 6)
		directive["target"] = anchor + Vector2(
			cos(ang), sin(ang)) * HAWK_CIRCLE_RADIUS
		entity["social_timer"] = \
			float(entity.get("social_timer", 0.0)) + delta
		if has_player and dist <= HAWK_STOOP_RANGE \
				and not under_cover:
			state = "stooping"
			entity["social_timer"] = 0.0
	if entered == "stooping":
		directive["target"] = player_local
		directive["speed_mult"] = HAWK_STOOP_MULT
		entity["social_timer"] = \
			float(entity.get("social_timer", 0.0)) + delta
		if under_cover \
				or float(entity["social_timer"]) > HAWK_STOOP_SECONDS:
			state = "climbing"
			entity["social_timer"] = 0.0
		if state == "stooping" and dist <= HAWK_STOOP_REACH:
			# Talons land only where difficulty arms them;
			# the climb-out is unconditional. Web stoop bite
			# feeds the same shield consumer as the bite line.
			if armed:
				var hawk_def := BioForgeSpeciesInteractionData \
					.def_of("fall_hawk")
				directive["player_damage"] = float(
					hawk_def.get("hunt_damage", 11.0))
				directive["attacking"] = true
			state = "climbing"
			entity["social_timer"] = 0.0
	if entered == "climbing":
		directive["target"] = position \
			+ _dir(_away_angle(position, player_local)) * 12.0
		entity["social_timer"] = \
			float(entity.get("social_timer", 0.0)) + delta
		if float(entity["social_timer"]) >= HAWK_CLIMB_SECONDS:
			state = "circling"
			entity["social_timer"] = 0.0
	entity["social_state"] = state
	return directive


## Gloom skitter: light-shy dart to the roam point
## farthest from the player; calm drift between roam
## points. Roam arrives with cavern dealing (P5) as
## entity cavern_roam [[x, z], ...]; without it the
## skitter cowers, web's nowhere-to-run shape.
static func _skitter_step(
	creature: Dictionary, position: Vector2,
	player_local: Vector2, has_player: bool, dist: float,
	delta: float, directive: Dictionary
) -> Dictionary:
	directive["engaged"] = true
	var entity: Dictionary = creature["entity"]
	var roam: Array = entity.get("cavern_roam", [])
	if has_player and dist < SKITTER_SHY_RANGE:
		var best := Vector2.ZERO
		var best_dist := -1.0
		for point: Array in roam:
			var candidate := Vector2(float(point[0]), float(point[1]))
			var d := candidate.distance_to(player_local)
			if d > best_dist:
				best_dist = d
				best = candidate
		if best_dist >= 0.0 and best.distance_to(position) > 0.5:
			directive["target"] = best
			directive["speed_mult"] = SKITTER_DART_MULT
			return directive
		directive["hold"] = true
		directive["face_player"] = true
		directive["target"] = position
		return directive
	# Calm: at rest, now and then drift to another roam
	# point (web 0.01 per 10 Hz tick, dt-converted).
	var current_target: Vector2 = creature["target"]
	if current_target.distance_to(position) <= 0.4 \
			and roam.size() > 1:
		var rng: RandomNumberGenerator = creature["rng"]
		var chance := 1.0 - pow(1.0 - SKITTER_DRIFT_CHANCE,
			delta / BioForgeCreatureMotion.SIM_TICK_SECONDS)
		if rng.randf() < chance:
			var next: Array = roam[rng.randi_range(0, roam.size() - 1)]
			directive["target"] = Vector2(
				float(next[0]), float(next[1]))
			return directive
	directive["target"] = current_target
	return directive


## Spore husk burst cycle. Sessile always; swelling is
## the tell (alert facing), stepping out subsides it,
## burst pays harm/drop only through seams not yet built,
## spent is 45 s of harmless deflation.
static func _husk_step(
	entity: Dictionary, position: Vector2, dist: float,
	delta: float, directive: Dictionary, armed: bool = false
) -> Dictionary:
	directive["engaged"] = true
	directive["hold"] = true
	directive["target"] = position
	var state := String(entity.get("social_state", ""))
	var entered := state
	entity["social_timer"] = \
		float(entity.get("social_timer", 0.0)) + delta
	if entered == "swelling":
		directive["face_player"] = true
		if dist > HUSK_TRIGGER_RANGE:
			state = ""
			entity["social_timer"] = 0.0
		if state == "swelling" \
				and float(entity["social_timer"]) \
					>= HUSK_SWELL_SECONDS:
			# Burst: armed harm inside burst range (web
			# husk 12); the husk_spore drop rides sheds.
			if armed and dist <= HUSK_BURST_RANGE:
				directive["player_damage"] = 12.0
				directive["attacking"] = true
			state = "spent"
			entity["social_timer"] = 0.0
	if entered == "spent" \
			and float(entity["social_timer"]) >= HUSK_SPENT_SECONDS:
		state = ""
		entity["social_timer"] = 0.0
	if entered.is_empty() and dist <= HUSK_TRIGGER_RANGE:
		state = "swelling"
		entity["social_timer"] = 0.0
	entity["social_state"] = state
	return directive


## Candle road target for a moth re-roll: nearest night
## candle strictly inside 35 m, jittered +-2 m (web).
## Returns the moth's position when no candle is in range
## (caller keeps its wander target then).
static func candle_target(
	ctx: Dictionary, position: Vector2,
	rng: RandomNumberGenerator
) -> Dictionary:
	var best := Vector2.ZERO
	var best_dist := CANDLE_RANGE
	for candle: Vector2 in ctx.get("candles", []):
		var d := candle.distance_to(position)
		if d < best_dist:
			best_dist = d
			best = candle
	if best_dist >= CANDLE_RANGE:
		return {"found": false, "target": position}
	return {"found": true, "target": best + Vector2(
		rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0))}


## Zone context, built once at zone load: the bounded
## lists and flags every engine reads. Heart is the
## valley_heart / heartbloom flora, else the heart tile,
## else zone middle (web order; tile landed P5 batch 1).
static func zone_context(data: Dictionary) -> Dictionary:
	var ctx := {
		"has_gladhand": false, "has_taster": false,
		"heart": Vector2.ZERO, "has_heart": false,
		"candles": [], "cover": [], "herd_ids": [],
	}
	for entity: Dictionary in data["fauna"]:
		var species := String(entity["species"])
		if species == "gladhand":
			ctx["has_gladhand"] = true
		if species == "taster":
			ctx["has_taster"] = true
		if species == "meadowback" \
				and not bool(entity.get("is_tamed", false)):
			ctx["herd_ids"].append(String(entity["id"]))
	ctx["herd_ids"].sort()
	for entity: Dictionary in data["flora"]:
		var species := String(entity["species"])
		var pos: Vector2 = entity["local_position"]
		if (species == "valley_heart" or species == "heartbloom") \
				and not bool(ctx["has_heart"]):
			ctx["heart"] = pos
			ctx["has_heart"] = true
		if species == "night_candle":
			ctx["candles"].append(pos)
		if float(entity.get("scale", 0.0)) >= COVER_FLORA_SCALE:
			ctx["cover"].append(pos)
	if not bool(ctx["has_heart"]):
		for structure: Dictionary in data.get("structures", []):
			if String(structure["type"]) == "heart_tile":
				ctx["heart"] = structure["local_position"]
				ctx["has_heart"] = true
				break
	return ctx


static func _clear_social(entity: Dictionary) -> void:
	entity["social_state"] = ""
	entity["social_timer"] = 0.0
	entity["social_travel"] = 0.0


## Web away angle: atan2(dx, dz) from player to creature;
## _dir reads it back as (sin, cos), web's own pairing.
static func _away_angle(position: Vector2, player: Vector2) -> float:
	return atan2(position.x - player.x, position.y - player.y)


static func _dir(angle: float) -> Vector2:
	return Vector2(sin(angle), cos(angle))


## Nearest zone edge point at the given inset, web order
## (north, south, west, east), first wins ties as JS sort
## stability gave web.
static func _nearest_edge(point: Vector2, inset: float) -> Vector2:
	var best := Vector2(point.x, -inset)
	var best_d := point.y + 50.0
	if 50.0 - point.y < best_d:
		best_d = 50.0 - point.y
		best = Vector2(point.x, inset)
	if point.x + 50.0 < best_d:
		best_d = point.x + 50.0
		best = Vector2(-inset, point.y)
	if 50.0 - point.x < best_d:
		best = Vector2(inset, point.y)
	return best
