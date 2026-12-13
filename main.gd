extends Node3D
## BioForge (Godot) — main scene wiring.
##
## Slice 2 wires the deterministic meadow world into the scene and
## leaves a slow orbit camera over home ground. World dealing lives
## in world/world_gen.gd, meadow tables in world/meadow_data.gd,
## and rendering/wander in world/world_view.gd. This file only
## connects those modules to the HUD (separation of concerns).
##
## The web build remains the reference implementation. Nothing
## here disturbs it.

@onready var _world: BioForgeWorldView = $World
@onready var _camera: Camera3D = $Camera3D
@onready var _status: Label = $HUD/Status
@onready var _zone_label: Label = $HUD/ZoneLabel


func _ready() -> void:
	_world.setup(BioForgeWorldGen.DEFAULT_WORLD_SEED, _camera)
	var home := _world.zone_data(Vector2i.ZERO)
	_zone_label.text = String(home["name"]) + " · Meadow · Zone 0, 0"
	_status.text = "Godot conversion — slice 2: seeded meadow, census life wandering. Neighbors are meadow placeholders."
