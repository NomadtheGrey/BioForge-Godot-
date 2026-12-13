extends Node3D
## BioForge (Godot) — main scene wiring.
##
## Slice 4 connects the seeded eleven-family world, first-person player,
## and HUD; slice 5 gave all 194 species their web bodies; slice 6
## set the One Law of Life running (wandering, births, far country).
## The glow pass (2026-12-13) put a WorldEnvironment in the scene:
## sky + ambient + bloom for emissive parts. Numbers DRAFT; no day
## cycle yet, so bloom is always on. The flora fix (same day) gave
## all 199 flora species their web bodies and painted the ground.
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


func _ready() -> void:
	_world.orbit_enabled = false
	_world.setup(BioForgeWorldGen.DEFAULT_WORLD_SEED, _player.camera())
	_player.vitals_changed.connect(_hud.set_vitals)
	_player.zone_changed.connect(_on_player_zone_changed)
	_hud.touch_move_changed.connect(_player.set_touch_move)
	_hud.touch_look.connect(_player.apply_touch_look)
	_hud.jump_requested.connect(_player.queue_jump)
	_hud.set_vitals(_player.health, _player.stamina)
	_hud.set_status("Godot conversion — slice 6 done, glow pass in, flora wearing real bodies: the One Law of Life runs and bioluminescence blooms. Zones you leave refill by wandering, births, and the far country. Walk out and the land changes. Click to look, Esc releases, Shift sprints, Space jumps.")
	_update_zone_label(Vector2i.ZERO)


func _on_player_zone_changed(coords: Vector2i) -> void:
	_world.ensure_zones_around(coords)
	_update_zone_label(coords)


func _update_zone_label(coords: Vector2i) -> void:
	var data := _world.zone_data(coords)
	var display := BioForgeWorldGen.display_coords(coords)
	var label := String(data["name"]) + " · " + String(data["kind_label"]) \
		+ " · Zone " + str(display.x) + ", " + str(display.y)
	_hud.set_zone_label(label)
