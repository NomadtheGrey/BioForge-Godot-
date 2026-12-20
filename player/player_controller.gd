class_name BioForgePlayerController
extends CharacterBody3D
## First-person player for conversion slice 3.
##
## Web grounding: eye height 1.6 m (src/game/engine/threeEngine.ts);
## movement max speed 6.4 m/s with the off-floor wilderness factor
## 0.75, giving 4.8 m/s on open ground, acceleration 28 and
## friction 16 (src/game/engine/controller.ts); sprint multiplier
## 1.6 and stamina drain/regen 18 / 8 moving / 14 still
## (src/hooks/useGameLoop.ts); health and stamina pools 100
## (src/hooks/usePlayerState.ts); jump velocity 5.4 and gravity 24
## (src/hooks/useGameInput.ts). Mouse sensitivity and touch layout
## are DRAFT. Flora remains non-solid, matching the web ruling;
## ground collision is the honest slice-3 boundary.
##
## Parity P3 water: wade/swim speed ladder by web depth
## (0.85/0.65/0.5, useGameLoop.ts bare feet — the webfoots
## ladder rides the water module in tools/crafting), lava
## burns 12 health/s (ember soles later; death/respawn rides
## the difficulty slice, so health floors at 1 as Peaceful
## does), eye ride sinks toward the surface in deep water
## the way the web eye rides the carved bowl floor. The
## liquid query is wired by main (world owns the field).
##
## Slice 8 batch 4, equipment on the body: Windlung
## factors scale every stamina drain/regen and discrete
## spend (quicksteps.ts), the water module raises the
## swim ladder and tier 2 in walk stance stands ON pond
## water (rivers never hold, rim skim is shore), Ember
## Soles negate the lava burn, the spore tax and marsh
## drag arrive from main's country read, a raised shield
## slows the stride and drains instead of regen. Main
## writes these factor fields from the equipment
## derivations; the body only spends them.
##
## Parity P5 batch 2, cavern instance: while instance_mode
## stands, zone streaming and the liquid field are surface
## offices and do not run (web instances hold no liquids;
## the surface world parks). Teleports write position only
## through teleport_to, and callers validate the destination
## against real collision first (the placement law).

signal vitals_changed(health: float, stamina: float)
signal zone_changed(coords: Vector2i)
signal died

const EYE_HEIGHT := 1.6
const WALK_SPEED := 4.8
const SPRINT_MULTIPLIER := 1.6
const ACCELERATION := 28.0
const FRICTION := 16.0
const JUMP_VELOCITY := 5.4
const JUMP_GRAVITY := 24.0
const MAX_HEALTH := 100.0
const MAX_STAMINA := 100.0
const SPRINT_STAMINA_DRAIN := 18.0
const STAMINA_REGEN_MOVING := 8.0
const STAMINA_REGEN_STILL := 14.0
const MOUSE_SENSITIVITY := 0.0025 # DRAFT radians per pixel
const TOUCH_SENSITIVITY := 0.005 # DRAFT radians per pixel
const PITCH_LIMIT := 1.45 # DRAFT radians

var health := MAX_HEALTH
var stamina := MAX_STAMINA
var current_zone := Vector2i.ZERO
var look_captured := false
## Wired by main: (world_position) -> {liquid, depth, surface_y}
## or {} on dry land (BioForgeWorldView.liquid_at_world).
var water_query: Callable
## True inside an instance (cavern): no zone streaming, no
## liquid field. Main owns the flag with the instance state.
var instance_mode := false
## True while a workstation screen stands open (forge):
## movement keys rest, mouse belongs to the panel.
var controls_locked := false
## Equipment factors (batch 4), written by main.
var stamina_drain_factor := 1.0
var stamina_regen_factor := 1.0
var water_tier := 0
var water_walk := true
var ember_soles := false
var spore_tax := false
var marsh_drag := false
var shield_raised := false
## Mouth-vine snare (parity fidelity): main writes
## BioForgeFloraHazards.SNARE_FACTOR while a constrictor
## holds the ankle, 1.0 otherwise (web 40% hold).
var snare_factor := 1.0
## Last liquid read, for main's stance hint + tests.
var liquid_now: Dictionary = {}
var on_held_water := false
var _head_y := EYE_HEIGHT

var _pitch := 0.0
var _touch_move := false
var _jump_queued := false

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D


func _ready() -> void:
	# Landform walking (parity fidelity): snap down
	# slopes instead of launching off every crest, and
	# treat the field's steep faces as walls, not floors.
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50.0)
	_register_input_actions()
	_head.position.y = EYE_HEIGHT
	current_zone = BioForgeWorldGen.zone_coords_at(global_position)
	vitals_changed.emit(health, stamina)


func camera() -> Camera3D:
	return _camera


func set_touch_move(active: bool) -> void:
	_touch_move = active


func queue_jump() -> void:
	_jump_queued = true


## Facing bearing for shield arcs (web convention:
## atan2(x, z) of the look direction, ground plane).
func facing_angle() -> float:
	var forward := -global_transform.basis.z
	return atan2(forward.x, forward.z)


## Discrete stamina spend (web spendStamina): the
## Windlung drain factor rides every spend — striker,
## braced block. All-or-nothing.
func spend_stamina(amount: float) -> bool:
	var cost := amount * stamina_drain_factor
	if stamina < cost:
		return false
	stamina -= cost
	vitals_changed.emit(health, stamina)
	return true


## Death arming (parity landing 3): Normal/Hostile beyond
## the Refuge may reach 0; Peaceful/Refuge floor at 1.
## Main writes this from the world's law each zone change.
var death_armed := false


## Health write; returns true when death lands (armed
## and health reaches 0) so main can respawn at Refuge.
func take_damage(amount: float) -> bool:
	var floor_value := 0.0 if death_armed else 1.0
	health = maxf(floor_value, health - amount)
	vitals_changed.emit(health, stamina)
	return death_armed and health <= 0.0


func apply_touch_look(relative: Vector2) -> void:
	_apply_look(relative * TOUCH_SENSITIVITY)


## Instance travel write (portal seam): position + yaw,
## velocity stilled, eye level reset. The caller has already
## validated the destination (placement law) — this only
## writes what it is handed.
func teleport_to(world_position: Vector3, yaw: float) -> void:
	global_position = world_position
	rotation.y = yaw
	velocity = Vector3.ZERO
	_head_y = EYE_HEIGHT
	_head.position.y = EYE_HEIGHT


## The Heart's sanctuary rates (web useGameLoop): health and
## stamina creep back while standing in the glow. Vitals
## stay owned here; main measures the distance.
func replenish(health_rate: float, stamina_rate: float, delta: float) -> void:
	var before_health := health
	var before_stamina := stamina
	health = clampf(health + health_rate * delta, 0.0, MAX_HEALTH)
	stamina = clampf(stamina + stamina_rate * delta, 0.0, MAX_STAMINA)
	if not is_equal_approx(before_health, health) \
			or not is_equal_approx(before_stamina, stamina):
		vitals_changed.emit(health, stamina)


## Panel mouse law: opening a screen releases capture,
## closing hands the look back on the next click (web
## modal shape — no forced recapture).
func set_look_captured(captured: bool) -> void:
	look_captured = captured
	if captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			look_captured = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE and key.pressed:
			look_captured = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and look_captured:
		var motion := event as InputEventMouseMotion
		_apply_look(motion.relative * MOUSE_SENSITIVITY)


func _physics_process(delta: float) -> void:
	var input_vector := Vector2.ZERO
	if controls_locked:
		_touch_move = false
	# CTRL is the Left Hand modifier: Ctrl+Up/Down cycles
	# the hand and must not walk (web input law).
	var ctrl_held := Input.is_key_pressed(KEY_CTRL)
	if not controls_locked and not ctrl_held \
			and (Input.is_action_pressed("move_forward") or _touch_move):
		input_vector.y -= 1.0
	if not controls_locked and _touch_move and ctrl_held:
		input_vector.y -= 1.0
	if not controls_locked and not ctrl_held \
			and Input.is_action_pressed("move_back"):
		input_vector.y += 1.0
	if not controls_locked and Input.is_action_pressed("move_left"):
		input_vector.x -= 1.0
	if not controls_locked and Input.is_action_pressed("move_right"):
		input_vector.x += 1.0
	if input_vector.length() > 1.0:
		input_vector = input_vector.normalized()

	var sprinting := Input.is_action_pressed("sprint") and stamina > 0.0 and input_vector != Vector2.ZERO
	var speed := WALK_SPEED
	if sprinting:
		speed *= SPRINT_MULTIPLIER
	# Water (P3): depth drag on the stride, lava on the skin,
	# eye sinking toward the surface as the bowl deepens.
	var liquid: Dictionary = {}
	if water_query.is_valid() and not instance_mode:
		liquid = water_query.call(global_position)
	var depth := float(liquid.get("depth", 0.0))
	liquid_now = liquid
	# The held step (stillsteps, walk stance): plain pond
	# water only, past ankle depth — rivers never hold,
	# brine/lava ponds are not plain water, rim is shore.
	on_held_water = water_tier >= 2 and water_walk \
		and String(liquid.get("liquid", "")) == "water" \
		and bool(liquid.get("pond", false)) and depth > 0.05
	if on_held_water:
		speed *= 1.0
	if not on_held_water:
		speed *= BioForgeWaterField.speed_factor(
			depth, water_tier >= 1)
	if marsh_drag and not instance_mode:
		speed *= BioForgeEquipment.MARSH_DRAG
	if shield_raised:
		speed *= BioForgeEquipment.SHIELD_BRACED_SLOW
	speed *= snare_factor
	# Ember Soles: lava contact burn negated, drag stands.
	if String(liquid.get("liquid", "")) == "lava" \
			and depth > 0.05 and not ember_soles:
		var floor_value := 0.0 if death_armed else 1.0
		health = maxf(floor_value, health - 12.0 * delta)
		vitals_changed.emit(health, stamina)
		if death_armed and health <= 0.0:
			died.emit()
	var head_target := EYE_HEIGHT
	if on_held_water:
		# The eye stands on the surface (web
		# setPlayerPosition): body rides the carved bowl
		# floor, eye lifts to water_y + eye height.
		head_target = float(liquid["water_y"]) \
			- global_position.y + EYE_HEIGHT
	if not on_held_water and depth > 0.05:
		# Wading sinks the eye toward the surface as the
		# bowl deepens (DRAFT curve on web's shape).
		head_target = EYE_HEIGHT - clampf(
			(depth - 0.3) * 0.9, 0.0, EYE_HEIGHT - 0.4)
	_head_y = lerpf(_head_y, head_target, minf(1.0, delta * 6.0))
	_head.position.y = _head_y
	var direction := (global_transform.basis * Vector3(input_vector.x, 0.0, input_vector.y))
	direction.y = 0.0
	if direction.length() > 0.001:
		direction = direction.normalized()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if direction != Vector3.ZERO:
		var target := direction * speed
		horizontal += (target - horizontal) * minf(1.0, ACCELERATION * delta)
	if direction == Vector3.ZERO:
		horizontal *= maxf(0.0, 1.0 - FRICTION * delta)
		if horizontal.length() < 0.05:
			horizontal = Vector3.ZERO
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if is_on_floor():
		velocity.y = -0.1
		if Input.is_action_just_pressed("jump") or _jump_queued:
			velocity.y = JUMP_VELOCITY
		_jump_queued = false
	if not is_on_floor():
		velocity.y -= JUMP_GRAVITY * delta
		_jump_queued = false

	move_and_slide()
	_update_stamina(delta, sprinting, direction != Vector3.ZERO)
	_update_zone()


func _apply_look(turn: Vector2) -> void:
	rotation.y -= turn.x
	_pitch = clampf(_pitch - turn.y, -PITCH_LIMIT, PITCH_LIMIT)
	_head.rotation.x = _pitch


func _update_stamina(delta: float, sprinting: bool, moving: bool) -> void:
	var before := stamina
	# Web shape: sprint drains, a raised shield suppresses
	# regen and drains its own, spore country taxes on top;
	# Windlung scales every term.
	var change := 0.0
	if sprinting:
		change -= SPRINT_STAMINA_DRAIN * stamina_drain_factor
	if not sprinting and not shield_raised and moving:
		change += STAMINA_REGEN_MOVING * stamina_regen_factor
	if not sprinting and not shield_raised and not moving:
		change += STAMINA_REGEN_STILL * stamina_regen_factor
	if shield_raised:
		change -= BioForgeEquipment.SHIELD_RAISED_DRAIN_PER_SEC \
			* stamina_drain_factor
	if spore_tax and not instance_mode:
		change -= BioForgeEquipment.SPORE_TAX_PER_SEC \
			* stamina_drain_factor
	stamina = clampf(stamina + change * delta, 0.0, MAX_STAMINA)
	if not is_equal_approx(before, stamina):
		vitals_changed.emit(health, stamina)


func _update_zone() -> void:
	if instance_mode:
		return
	var coords := BioForgeWorldGen.zone_coords_at(global_position)
	if coords == current_zone:
		return
	current_zone = coords
	zone_changed.emit(coords)


func _register_input_actions() -> void:
	_ensure_action("move_forward", [KEY_W, KEY_UP])
	_ensure_action("move_back", [KEY_S, KEY_DOWN])
	_ensure_action("move_left", [KEY_A, KEY_LEFT])
	_ensure_action("move_right", [KEY_D, KEY_RIGHT])
	_ensure_action("sprint", [KEY_SHIFT])
	_ensure_action("jump", [KEY_SPACE])
	# Portal seam until tools land (web steps through with any
	# ordinary tool click): E works the nearest doorway.
	_ensure_action("interact", [KEY_E])


func _ensure_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key: Key in keys:
		var exists := false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				var key_event := event as InputEventKey
				if key_event.physical_keycode == key:
					exists = true
		if exists:
			continue
		var input_event := InputEventKey.new()
		input_event.physical_keycode = key
		InputMap.action_add_event(action, input_event)
