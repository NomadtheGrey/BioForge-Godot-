extends Node3D
## BioForge (Godot) — main scene wiring.
##
## Slice 4 connects the seeded eleven-family world, first-person player,
## and HUD; slice 5 gave all 194 species their web bodies; slice 6
## set the One Law of Life running (wandering, births, far country).
## The glow pass (2026-12-13) put a WorldEnvironment in the scene:
## ambient + bloom for emissive parts. The flora fix (same day)
## gave all 199 flora species their web bodies and painted the
## ground. Parity P2 (same day) brought the sky: binary suns, the
## ringed giant, stars, and the 600 s day/night cycle driving
## light, palette, and fog from world/sky.gd.
## Slice 8 batch 1 (same day) lays the tools foundation:
## item roster as data, the pouch with web tier caps, glove
## harvest on the E / USE seam (doorways keep priority),
## dropped items with magnet/pickup/overflow holdoff, and
## the pouch panel on I. Forge and tool slots are batch 2/3.
## Parity P5 batch 2 (same day) opens the cavern instance:
## main polls the nearest doorway for the HUD prompt, works it
## on E / USE, writes the validated teleport, holds the sky's
## cavern dark, and measures the Heart's sanctuary. Batch 3
## opens the ruin interior through the same office — ruin
## gloom instead of cavern dark, no sanctuary. The world
## owns instance state; the player owns vitals.
## World dealing/rendering/wander live in world/, movement
## and vitals in player/player_controller.gd, and bars/touch
## controls in hud/hud.gd. This file only wires signals and zone
## loading (separation of concerns).
##
## The web build remains the reference implementation. Nothing
## here disturbs it.

@onready var _world: BioForgeWorldView = $World
@onready var _player: BioForgePlayerController = $Player
@onready var _hud: BioForgeHud = $HUD
@onready var _sky: BioForgeSky = $Sky
@onready var _environment: WorldEnvironment = $WorldEnvironment

var _zone_coords := Vector2i.ZERO
var _clock_accum := 0.0
var _doorway: Dictionary = {}
var _harvest_target: Dictionary = {}
var _prompt_accum := 0.0
# Slice 8 batch 1: the pouch and the drops it overflows
# into. Main owns both; the world owns plants, the HUD
# renders. State shapes are save-ready (saves slice later).
var _inventory := BioForgeInventory.new()
var _drops := BioForgeDroppedItems.new()


func _ready() -> void:
	_world.orbit_enabled = false
	_world.sky = _sky
	_world.setup(BioForgeWorldGen.DEFAULT_WORLD_SEED, _player.camera())
	_player.water_query = _world.liquid_at_world
	_sky.setup(_player.camera(), _environment.environment)
	_sky.set_world_day_float(_world.world_day_float())
	_player.vitals_changed.connect(_hud.set_vitals)
	_player.zone_changed.connect(_on_player_zone_changed)
	_hud.touch_move_changed.connect(_player.set_touch_move)
	_hud.touch_look.connect(_player.apply_touch_look)
	_hud.jump_requested.connect(_player.queue_jump)
	_hud.interact_requested.connect(_work_interact)
	add_child(_drops)
	_refresh_pouch()
	_hud.set_vitals(_player.health, _player.stamina)
	_hud.set_status("Godot conversion — slice 8 batch 1: the pouch. Harvest plants with E, drops drift to you, I opens the pouch. Click to look, Esc releases, Shift sprints, Space jumps.")
	_update_zone_label(Vector2i.ZERO)


func _process(delta: float) -> void:
	# Hunter alert regard reads the player's position (P4).
	_world.player_position = _player.global_position
	_world.has_player = true
	# Interact prompt, polled at 10 Hz: doorways first (a
	# plant never steals a portal), then the glove's nearest
	# harvestable plant (slice 8 batch 1).
	_prompt_accum += delta
	if _prompt_accum >= 0.1:
		_prompt_accum = 0.0
		_doorway = _world.nearest_doorway(_player.global_position)
		_harvest_target = {}
		if _doorway.is_empty():
			_harvest_target = _world.nearest_harvestable(
				_player.global_position)
		var label := String(_doorway.get("label", ""))
		if label.is_empty():
			label = String(_harvest_target.get("label", ""))
		_hud.set_prompt(label)
	# Dropped items: magnetism + pickup (web numbers in
	# BioForgeDroppedItems). Picked-up excess overflows back
	# onto the ground with a holdoff — nothing vanishes.
	for picked: Dictionary in _drops.step(delta, _player.global_position):
		_collect(String(picked["item_id"]), int(picked["count"]),
			picked["position"])
	# The Heart's sanctuary (web useGameLoop): standing in
	# the glow replenishes health and stamina.
	if _world.in_instance():
		var heart := _world.heart_world_position()
		if not heart.is_empty():
			var heart_pos: Vector3 = heart["position"]
			var dist := Vector2(_player.global_position.x,
				_player.global_position.z).distance_to(
					Vector2(heart_pos.x, heart_pos.z))
			if dist < BioForgeCavern.HEART_RADIUS:
				_player.replenish(
					BioForgeCavern.HEART_HEALTH_RATE,
					BioForgeCavern.HEART_STAMINA_RATE, delta)
	# The world's clock (web HUD day/night row): Day is the
	# wall-clock age, the dial is the sun's phase. Refreshed on
	# the same once-a-second tick the web panel recomputes on.
	_clock_accum += delta
	if _clock_accum < 1.0:
		return
	_clock_accum = 0.0
	_sky.set_world_day_float(_world.world_day_float())
	_update_zone_label(_zone_coords)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_work_interact()
		get_viewport().set_input_as_handled()
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_I:
			_hud.toggle_pouch()
			get_viewport().set_input_as_handled()


## E / USE dispatch: doorway if one stands, else the glove.
func _work_interact() -> void:
	if not _doorway.is_empty():
		_work_doorway()
		return
	if _harvest_target.is_empty():
		return
	var result := _world.harvest_plant(_harvest_target, _sky.phase)
	_harvest_target = {}
	_hud.set_prompt("")
	if result.is_empty():
		return
	if not bool(result.get("ok", false)):
		_hud.set_status(String(result.get("title", ""))
			+ " — " + String(result.get("body", "")))
		return
	var names: Array[String] = []
	for line: Array in result["collected"]:
		_collect(String(line[0]), int(line[1]), result["position"])
		var def := BioForgeItemData.def_of(String(line[0]))
		names.append(String(def.get("name", line[0]))
			+ " ×" + str(int(line[1])))
	_hud.set_status("Harvest Successful — Collected "
		+ ", ".join(names)
		+ " — gathered non-lethally; the plant stays rooted "
		+ "and regrows.")


## Pouch a gain; overflow falls on the ground at the given
## position with the pickup holdoff (Adam's overflow law).
func _collect(item_id: String, count: int, at: Vector3) -> void:
	var taken := _inventory.add(item_id, count)
	var overflow := count - taken
	if overflow > 0:
		_drops.spawn(item_id, overflow, at,
			BioForgeDroppedItems.OVERFLOW_HOLDOFF_SECONDS)
	_refresh_pouch()


func _refresh_pouch() -> void:
	_hud.set_pouch(
		"Pouch — " + _inventory.tier_name()
			+ " · cap " + str(_inventory.stack_cap("resin_sap")),
		_inventory.lines())


## Work the nearest doorway: the world validates and
## transitions instance state; main writes the teleport,
## sky dark, and HUD note. Refusals (sealed/unstable) read
## as status, web notification shape.
func _work_doorway() -> void:
	if _doorway.is_empty():
		return
	var result: Dictionary = {}
	match String(_doorway["kind"]):
		"enter":
			result = _world.enter_cave(_doorway)
		"exit":
			result = _world.exit_cave()
		"descent":
			result = _world.descend_cave()
		"vine":
			result = _world.vine_climb()
		"ruin_enter":
			result = _world.enter_ruin(_doorway)
		"ruin_exit":
			result = _world.exit_ruin()
	if result.is_empty():
		return
	if not bool(result.get("ok", false)):
		_hud.set_status(String(result.get("title", ""))
			+ " — " + String(result.get("body", "")))
		return
	_player.instance_mode = not bool(result["surface"])
	_player.teleport_to(result["spawn"], float(result["yaw"]))
	if bool(result["surface"]):
		_sky.clear_cavern_dark()
		_sky.clear_ruin_gloom()
		_world.ensure_zones_around(_zone_coords)
	if not bool(result["surface"]) \
			and _world.instance_kind() == "ruin":
		_sky.set_ruin_gloom()
	if not bool(result["surface"]) \
			and _world.instance_kind() == "cavern":
		_sky.set_cavern_dark(
			int(result["depth"]), result.get("tint", {}))
	_doorway = {}
	_hud.set_prompt("")
	_hud.set_status(String(result["title"]) + " — "
		+ String(result["body"]))
	_update_zone_label(_zone_coords)


func _on_player_zone_changed(coords: Vector2i) -> void:
	_zone_coords = coords
	_world.ensure_zones_around(coords)
	_update_zone_label(coords)


func _update_zone_label(coords: Vector2i) -> void:
	if _world.in_instance():
		var label := _world.instance_stratum()
		if _world.instance_kind() == "cavern":
			label += " · Depth " + str(_world.instance_depth())
		label += " · Day " \
			+ str(int(floor(_world.world_day_float())) + 1) \
			+ " · " + BioForgeSky.clock_text(_sky.phase)
		_hud.set_zone_label(label)
		return
	var data := _world.zone_data(coords)
	var display := BioForgeWorldGen.display_coords(coords)
	var label := String(data["name"]) + " · " + String(data["kind_label"]) \
		+ " · Zone " + str(display.x) + ", " + str(display.y) \
		+ " · Day " + str(int(floor(_world.world_day_float())) + 1) \
		+ " · " + BioForgeSky.clock_text(_sky.phase)
	_hud.set_zone_label(label)
