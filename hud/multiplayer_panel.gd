class_name BioForgeMultiplayerPanel
extends PanelContainer
## Online panel (parity landing 6): shared co-op by
## room code over the web relay, callsign under
## NOMAD LAW, host law shown, room chat. The host's
## world is the shared world; guests adopt its seed,
## difficulty, and parked country on join.

signal host_requested(peer_name: String, room_code: String)
signal join_requested(peer_name: String, room_code: String)
signal leave_requested
signal chat_submitted(text: String)
signal closed

var _name_field: LineEdit
var _code_field: LineEdit
var _chat_field: LineEdit
var _chat_log: RichTextLabel
var _status: Label
var _law: Label


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -320.0
	offset_right = 320.0
	offset_top = -300.0
	offset_bottom = 300.0
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	column.add_child(title_row)
	var title := Label.new()
	title.text = "ONLINE — shared co-op"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	# The close X rides the title row, top-right like
	# every other dialog — never buried in the action
	# row between Host / Join / Leave. Esc closes too
	# (main's dialog law).
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.text = "✕"
	close_button.tooltip_text = "Close (Esc)"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 20)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	var scope := Label.new()
	scope.text = "Host a room and share the code, or join " \
		+ "with a friend's code. The host's world — seed, " \
		+ "difficulty, buildings — is the country everyone " \
		+ "stands in. Your own save waits untouched."
	scope.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(scope)
	_name_field = _field(column, "Callsign", "Explorer")
	_code_field = _field(column,
		"Room code (blank to roll one when hosting)", "")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var host_button := Button.new()
	host_button.text = "Host room"
	host_button.pressed.connect(func() -> void:
		host_requested.emit(_name_field.text,
			_code_field.text))
	row.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "Join room"
	join_button.pressed.connect(func() -> void:
		join_requested.emit(_name_field.text,
			_code_field.text))
	row.add_child(join_button)
	var leave_button := Button.new()
	leave_button.text = "Leave"
	leave_button.pressed.connect(func() -> void:
		leave_requested.emit())
	row.add_child(leave_button)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)
	_law = Label.new()
	_law.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_law)
	var chat_title := Label.new()
	chat_title.text = "Room chat"
	column.add_child(chat_title)
	_chat_log = RichTextLabel.new()
	_chat_log.custom_minimum_size = Vector2(0, 110)
	_chat_log.scroll_following = true
	_chat_log.bbcode_enabled = true
	column.add_child(_chat_log)
	var chat_row := HBoxContainer.new()
	chat_row.add_theme_constant_override("separation", 8)
	column.add_child(chat_row)
	_chat_field = LineEdit.new()
	_chat_field.placeholder_text = "Say something…"
	_chat_field.size_flags_horizontal = \
		Control.SIZE_EXPAND_FILL
	_chat_field.text_submitted.connect(
		func(_text: String) -> void: _submit_chat())
	chat_row.add_child(_chat_field)
	var send_button := Button.new()
	send_button.text = "Send"
	send_button.pressed.connect(_submit_chat)
	chat_row.add_child(send_button)


func _submit_chat() -> void:
	var text := _chat_field.text.strip_edges()
	if text.is_empty():
		return
	_chat_field.clear()
	chat_submitted.emit(text)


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
	# Idempotent: a stray second close never re-emits
	# `closed` into main's unlock/recapture handlers.
	if not visible:
		return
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


func set_room_code(code: String) -> void:
	_code_field.text = code


func append_chat(sender_name: String, text: String,
		color: String) -> void:
	var safe_name := sender_name.replace("[", "(") \
		.replace("]", ")")
	var safe_text := text.replace("[", "(").replace("]", ")")
	_chat_log.append_text("[color=" + color + "]"
		+ safe_name + "[/color]: " + safe_text + "\n")
