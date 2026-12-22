class_name BioForgeBasePanel
extends PanelContainer
## The grown-base panel — slice 8 batch 5.
##
## One generic renderer for every buildable's screen:
## storage pod/cluster, sample rack, planter, Mycologist's
## Wall, culture vat, BioTunnel mouth. The base office
## authors a view dictionary (title, subtitle, sections
## of tappable lines, footer actions); this panel draws
## it and reports taps. Law lives in world/base_office.gd,
## never here.
##
## Web shape (StorageModal.tsx): two columns — stored on
## the left, pouch on the right, tap to move — collapsing
## to one column on narrow screens. Touch parity is the
## design: every line and action is a real Button, sized
## for thumbs, and the lists scroll.

signal line_action(action: String, item_id: String)
signal footer_action(action_id: String)
signal closed

var _title_label: Label
var _subtitle_label: Label
var _columns: HBoxContainer
var _footer_row: HFlowContainer
var _footer_label: Label


func _ready() -> void:
	anchor_left = 0.08
	anchor_right = 0.92
	anchor_top = 0.08
	anchor_bottom = 0.92
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.09, 0.07, 0.95)
	style.border_color = Color(0.45, 0.8, 0.35, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16.0)
	add_theme_stylebox_override("panel", style)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	add_child(root_box)
	var title_row := HBoxContainer.new()
	root_box.add_child(title_row)
	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_title_label)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Close (Esc)"
	close_button.text = "Close"
	close_button.icon = BioForgeHudIcons.icon(
		"close", Color(0.95, 0.65, 0.65))
	close_button.expand_icon = true
	close_button.custom_minimum_size = Vector2(96, 44)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	_subtitle_label = Label.new()
	_subtitle_label.add_theme_font_size_override("font_size", 15)
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_subtitle_label)
	_columns = HBoxContainer.new()
	_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_columns.add_theme_constant_override("separation", 14)
	root_box.add_child(_columns)
	_footer_row = HFlowContainer.new()
	_footer_row.add_theme_constant_override("h_separation", 8)
	_footer_row.add_theme_constant_override("v_separation", 8)
	root_box.add_child(_footer_row)
	_footer_label = Label.new()
	_footer_label.add_theme_font_size_override("font_size", 13)
	_footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_footer_label)
	visible = false


## Draw one base-office view. Main calls this on open and
## after every transfer/plant/mount so counts stay true.
func show_view(view: Dictionary) -> void:
	_title_label.text = String(view.get("title", ""))
	_subtitle_label.text = String(view.get("subtitle", ""))
	for child: Node in _columns.get_children():
		_columns.remove_child(child)
		child.queue_free()
	for section: Dictionary in view.get("sections", []):
		_columns.add_child(_section_column(section))
	for child: Node in _footer_row.get_children():
		_footer_row.remove_child(child)
		child.queue_free()
	for action: Dictionary in view.get("actions", []):
		var button := Button.new()
		button.text = String(action.get("label", ""))
		button.disabled = bool(action.get("disabled", false))
		button.custom_minimum_size = Vector2(0, 44)
		var action_id := String(action.get("id", ""))
		button.pressed.connect(func() -> void:
			footer_action.emit(action_id))
		_footer_row.add_child(button)
	_footer_label.text = String(view.get("footer", ""))
	visible = true


func _section_column(section: Dictionary) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	var heading := Label.new()
	heading.text = String(section.get("heading", ""))
	heading.add_theme_font_size_override("font_size", 17)
	column.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 4)
	scroll.add_child(lines)
	var entries: Array = section.get("lines", [])
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "— nothing here —"
		empty.add_theme_font_size_override("font_size", 14)
		lines.add_child(empty)
	for line: Dictionary in entries:
		# Informational lines are wrapping labels, not
		# dead buttons: long vat copy stays readable.
		if bool(line.get("disabled", false)) \
				and String(line.get("action", "")).is_empty():
			var label := Label.new()
			label.text = String(line.get("text", ""))
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.size_flags_horizontal = \
				Control.SIZE_EXPAND_FILL
			label.add_theme_font_size_override("font_size", 14)
			lines.add_child(label)
			continue
		var button := Button.new()
		button.text = String(line.get("text", ""))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = bool(line.get("disabled", false))
		button.custom_minimum_size = Vector2(0, 42)
		# Long vat lines must not widen their column off
		# the panel: fill the column, clip with ellipsis.
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		button.text_overrun_behavior = \
			TextServer.OVERRUN_TRIM_ELLIPSIS
		var action := String(line.get("action", ""))
		var item_id := String(line.get("item_id", ""))
		button.pressed.connect(func() -> void:
			line_action.emit(action, item_id))
		lines.add_child(button)
	return column


func close() -> void:
	# Idempotent: a stray second close never re-emits
	# `closed` into main's unlock/recapture handlers.
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible
