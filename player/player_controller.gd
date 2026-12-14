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
## Parity P5 batch 2, cavern instance: while instance_mode
## stands, zone streaming and the liquid field are surface
## offices and do not run (web instances hold no liquids;
## the surface world parks). Teleports write position only
## through teleport_to, and callers validate the destination
## against real collision first (the placement law).

signal vitals_changed(health: float, stamina: float)
signal zone_changed(coords: Vector2i)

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
var _head_y := EYE_HEIGHT

var _pitch := 0.0
var _touch_move := false
var _jump_queued := false

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D


func _ready() -> void:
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
	if not controls_locked and (Input.is_action_pressed("move_forward") or _touch_move):
		input_vector.y -= 1.0
	if not controls_locked and Input.is_action_pressed("move_back"):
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
	speed *= BioForgeWaterField.speed_factor(depth)
	if String(liquid.get("liquid", "")) == "lava" and depth > 0.05:
		health = maxf(1.0, health - 12.0 * delta)
		vitals_changed.emit(health, stamina)
	var head_target := EYE_HEIGHT
	if depth > 0.05:
		head_target = clampf(
			float(liquid["surface_y"]) + EYE_HEIGHT - depth, 0.4, EYE_HEIGHT)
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
	if sprinting:
		stamina -= SPRINT_STAMINA_DRAIN * delta
	if not sprinting and moving:
		stamina += STAMINA_REGEN_MOVING * delta
	if not sprinting and not moving:
		stamina += STAMINA_REGEN_STILL * delta
	stamina = clampf(stamina, 0.0, MAX_STAMINA)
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
