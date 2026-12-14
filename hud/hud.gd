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
signal interact_requested

@onready var _status: Label = $Status
@onready var _zone_label: Label = $ZoneLabel
@onready var _health_bar: ProgressBar = $Vitals/HealthBar
@onready var _stamina_bar: ProgressBar = $Vitals/StaminaBar
@onready var _crosshair: Label = $Crosshair
@onready var _move_button: Button = $TouchMove
@onready var _jump_button: Button = $TouchJump
var _prompt: Label
var _use_button: Button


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
	# Portal prompt (P5 batch 2): the doorway seam until tools
	# land — web steps through on a tool click; here E (or the
	# USE touch button, shown only while a prompt stands)
	# works the nearest doorway. Desktop never the only path.
	_prompt = Label.new()
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -300.0
	_prompt.offset_right = 300.0
	_prompt.offset_top = -150.0
	_prompt.offset_bottom = -118.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 20)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	add_child(_prompt)
	_use_button = Button.new()
	_use_button.text = "USE"
	_use_button.anchor_left = 1.0
	_use_button.anchor_right = 1.0
	_use_button.anchor_top = 1.0
	_use_button.anchor_bottom = 1.0
	_use_button.offset_left = -154.0
	_use_button.offset_right = -24.0
	_use_button.offset_top = -196.0
	_use_button.offset_bottom = -132.0
	_use_button.add_theme_font_size_override("font_size", 20)
	_use_button.visible = false
	_use_button.pressed.connect(_on_use_button_pressed)
	add_child(_use_button)


func set_status(text: String) -> void:
	_status.text = text


func set_zone_label(text: String) -> void:
	_zone_label.text = text


func set_vitals(health: float, stamina: float) -> void:
	_health_bar.value = health
	_stamina_bar.value = stamina


## Doorway prompt text, or "" to hide prompt + USE button.
func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = not text.is_empty()
	_use_button.visible = not text.is_empty()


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


func _on_use_button_pressed() -> void:
	interact_requested.emit()
