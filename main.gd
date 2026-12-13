extends Node3D
## BioForge (Godot) — main scene wiring, and nothing else.
##
## Slice 1 of the conversion (Adam, 2026-12-13): a bootable greybox
## plain, a camera, a sun, and the HUD title. No game logic lives
## here — when systems arrive (world gen first, slice 2), they land
## as their own modules and this file only wires them together
## (manifesto: separation of concerns; coordinators wire, they do
## not compute).
##
## The web build is the reference implementation for everything
## this project will grow. Nothing here disturbs it.

@onready var _status: Label = $HUD/Status


func _ready() -> void:
	# The status line states the slice honestly — a scaffold that
	# pretends to be a game teaches the wrong lesson.
	_status.text = "Godot conversion — slice 1 scaffold. The web build is the reference."
