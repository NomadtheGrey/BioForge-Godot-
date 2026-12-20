class_name BioForgeMultiplayerPanel
extends PanelContainer
## Online panel (parity landing 5): host/join by
## address, callsign under NOMAD LAW, host law shown.
## Scope stated on the panel itself — presence now,
## shared world next; nobody is sold a co-op that
## is not there yet.

signal host_requested(peer_name: String, port: int)
signal join_requested(peer_name: String,
	address: String, port: int)
signal leave_requested
signal closed

var _name_field: LineEdit
var _address_field: LineEdit
var _port_field: LineEdit
var _status: Label
var _law: Label


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -300.0
	offset_right = 300.0
	offset_top = -260.0
	offset_bottom = 260.0
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var title := Label.new()
	title.text = "ONLINE — presence"
	title.add_theme_font_size_override("font_size", 22)
	column.add_child(title)
	var scope := Label.new()
	scope.text = "Host or join to stand in the same " \
		+ "country and see each other. Shared world, " \
		+ "creatures, and room codes are the next " \
		+ "landings — this one is presence, honestly."
	scope.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(scope)
	_name_field = _field(column, "Callsign", "Explorer")
	_address_field = _field(column, "Host address",
		"127.0.0.1")
	_port_field = _field(column, "Port",
		str(BioForgePresence.DEFAULT_PORT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var host_button := Button.new()
	host_button.text = "Host"
	host_button.pressed.connect(func() -> void:
		host_requested.emit(_name_field.text,
			int(_port_field.text)))
	row.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "Join"
	join_button.pressed.connect(func() -> void:
		join_requested.emit(_name_field.text,
			_address_field.text.strip_edges(),
			int(_port_field.text)))
	row.add_child(join_button)
	var leave_button := Button.new()
	leave_button.text = "Leave"
	leave_button.pressed.connect(func() -> void:
		leave_requested.emit())
	row.add_child(leave_button)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.pressed.connect(close)
	row.add_child(close_button)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)
	_law = Label.new()
	_law.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_law)


func _field(parent: Container, label_text: String,
		placeholder: String) -> LineEdit:
	var label := Label.new()
	label.text = label_text
	parent.add_child(label)
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.text = placeholder
	parent.add_child(field)
	return field


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func toggle() -> void:
	if visible:
		close()
		return
	open()


func set_status(text: String) -> void:
	_status.text = text


func set_law(text: String) -> void:
	_law.text = text
