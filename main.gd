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
	_hud.set_vitals(_player.health, _player.stamina)
	_hud.set_status("Godot conversion — parity P4 batch 2: social motion. Valley staff escort and taste, answer deer mirror your pace, heartbearers walk their road, meadowbacks keep sentinel watch, fall hawks stoop, hush hounds pursue. Click to look, Esc releases, Shift sprints, Space jumps.")
	_update_zone_label(Vector2i.ZERO)


func _process(delta: float) -> void:
	# Hunter alert regard reads the player's position (P4).
	_world.player_position = _player.global_position
	_world.has_player = true
	# The world's clock (web HUD day/night row): Day is the
	# wall-clock age, the dial is the sun's phase. Refreshed on
	# the same once-a-second tick the web panel recomputes on.
	_clock_accum += delta
	if _clock_accum < 1.0:
		return
	_clock_accum = 0.0
	_sky.set_world_day_float(_world.world_day_float())
	_update_zone_label(_zone_coords)


func _on_player_zone_changed(coords: Vector2i) -> void:
	_zone_coords = coords
	_world.ensure_zones_around(coords)
	_update_zone_label(coords)


func _update_zone_label(coords: Vector2i) -> void:
	var data := _world.zone_data(coords)
	var display := BioForgeWorldGen.display_coords(coords)
	var label := String(data["name"]) + " · " + String(data["kind_label"]) \
		+ " · Zone " + str(display.x) + ", " + str(display.y) \
		+ " · Day " + str(int(floor(_world.world_day_float())) + 1) \
		+ " · " + BioForgeSky.clock_text(_sky.phase)
	_hud.set_zone_label(label)
