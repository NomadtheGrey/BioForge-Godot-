class_name BioForgeHud
extends CanvasLayer
## HUD basics for conversion slice 3.
##
## The web pools are 100 health and 100 stamina
## (src/hooks/usePlayerState.ts), with green health and yellow
## stamina named in src/hooks/tutorialSteps.ts. Touch controls are
## deliberately simple DRAFT parity: drag on the open screen to
## look, hold MOVE to walk forward, tap JUMP to hop. Desktop mouse
## capture remains the more precise path, never the only path.

signal touch_move_changed(active: bool)
signal touch_look(relative: Vector2)
signal jump_requested

@onready var _status: Label = $Status
@onready var _zone_label: Label = $ZoneLabel
@onready var _health_bar: ProgressBar = $Vitals/HealthBar
@onready var _stamina_bar: ProgressBar = $Vitals/StaminaBar
@onready var _crosshair: Label = $Crosshair
@onready var _move_button: Button = $TouchMove
@onready var _jump_button: Button = $TouchJump


func _ready() -> void:
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_move_button.button_down.connect(_on_move_button_down)
	_move_button.button_up.connect(_on_move_button_up)
	_jump_button.pressed.connect(_on_jump_button_pressed)


func set_status(text: String) -> void:
	_status.text = text


func set_zone_label(text: String) -> void:
	_zone_label.text = text


func set_vitals(health: float, stamina: float) -> void:
	_health_bar.value = health
	_stamina_bar.value = stamina


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		touch_look.emit(drag.relative)


func _on_move_button_down() -> void:
	touch_move_changed.emit(true)


func _on_move_button_up() -> void:
	touch_move_changed.emit(false)


func _on_jump_button_pressed() -> void:
	jump_requested.emit()
