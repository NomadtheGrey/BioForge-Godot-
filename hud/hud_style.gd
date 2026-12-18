class_name BioForgeHudStyle
extends RefCounted
## Shared HUD button dress (2026-12-18, Adam: "the
## buttons need help").
##
## The web HUD's buttons are glass panels: dark slate,
## rounded, a coloured border that brightens on hover,
## the active tile lit in its tool's colour, locked
## tiles near-black with a lock face. The Godot HUD
## shipped every button in the engine's default grey
## theme, which read as placeholder next to the world.
##
## One Theme carries the dress to every button in the
## HUD and its panels (forge / base / options / start
## inherit it as children), including buttons those
## panels rebuild on the fly. Per-tile states (active /
## locked / accent) override the theme styleboxes via
## dress() — data in, no per-button hand styling.

const GLASS := Color(0.06, 0.10, 0.14, 0.88)
const GLASS_HOVER := Color(0.10, 0.16, 0.22, 0.94)
const GLASS_PRESSED := Color(0.08, 0.22, 0.26, 0.96)
const BORDER := Color(0.35, 0.50, 0.62, 0.55)
const TEXT := Color(0.92, 0.96, 1.0)
const TEXT_DIM := Color(0.55, 0.62, 0.70)

static var _theme: Theme


## The one HUD theme. Assign to any Control; its whole
## subtree (present and future children) wears it.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.set_stylebox("normal", "Button",
		_box(GLASS, BORDER, 1, 12))
	_theme.set_stylebox("hover", "Button",
		_box(GLASS_HOVER, BORDER.lightened(0.35), 1, 12))
	_theme.set_stylebox("pressed", "Button",
		_box(GLASS_PRESSED, Color(0.25, 0.85, 0.95, 0.9), 2, 12))
	_theme.set_stylebox("disabled", "Button",
		_box(Color(0.04, 0.05, 0.07, 0.80),
			Color(0.25, 0.30, 0.36, 0.4), 1, 12))
	_theme.set_stylebox("focus", "Button",
		_box(Color(0, 0, 0, 0),
			Color(0.25, 0.85, 0.95, 0.55), 1, 12))
	_theme.set_color("font_color", "Button", TEXT)
	_theme.set_color("font_hover_color", "Button", Color.WHITE)
	_theme.set_color("font_pressed_color", "Button",
		Color(0.75, 1.0, 0.95))
	_theme.set_color("font_disabled_color", "Button", TEXT_DIM)
	_theme.set_color("font_focus_color", "Button", TEXT)
	_theme.set_font_size("font_size", "Button", 16)
	_theme.set_constant("h_separation", "Button", 8)
	# Tooltips wear the descriptor panel's dress (web:
	# glass panel, cyan border) instead of the OS grey.
	_theme.set_stylebox("panel", "TooltipPanel",
		_box(Color(0.05, 0.09, 0.13, 0.96),
			Color(0.20, 0.65, 0.80, 0.65), 1, 10))
	_theme.set_color("font_color", "TooltipLabel", TEXT)
	_theme.set_font_size("font_size", "TooltipLabel", 15)
	# The rest of the furniture (gray-plain sweep,
	# 2026-12-18): labels, text fields, sliders,
	# scrollbars, separators, and panels wear the same
	# glass instead of falling back to engine grey
	# wherever a panel forgot to dress itself.
	_theme.set_color("font_color", "Label", TEXT)
	_theme.set_color("font_shadow_color", "Label",
		Color(0, 0, 0, 0.55))
	_theme.set_constant("shadow_offset_x", "Label", 1)
	_theme.set_constant("shadow_offset_y", "Label", 1)
	for field: String in ["LineEdit", "TextEdit"]:
		_theme.set_stylebox("normal", field, _box(
			Color(0.04, 0.07, 0.10, 0.92), BORDER, 1, 10))
		_theme.set_stylebox("focus", field, _box(
			Color(0.05, 0.10, 0.14, 0.96),
			Color(0.25, 0.85, 0.95, 0.9), 2, 10))
		_theme.set_stylebox("read_only", field, _box(
			Color(0.04, 0.05, 0.07, 0.85),
			Color(0.25, 0.30, 0.36, 0.4), 1, 10))
		_theme.set_color("font_color", field, TEXT)
		_theme.set_color("font_placeholder_color", field,
			TEXT_DIM)
		_theme.set_color("caret_color", field,
			Color(0.45, 0.95, 0.85))
		_theme.set_color("selection_color", field,
			Color(0.15, 0.55, 0.65, 0.65))
		_theme.set_font_size("font_size", field, 16)
	for slider: String in ["HSlider", "VSlider"]:
		_theme.set_stylebox("slider", slider, _box(
			Color(0.05, 0.08, 0.11, 0.9),
			Color(0.30, 0.45, 0.58, 0.5), 1, 6))
		_theme.set_stylebox("grabber_area", slider, _box(
			Color(0.12, 0.55, 0.60, 0.9),
			Color(0.25, 0.85, 0.95, 0.7), 1, 6))
		_theme.set_stylebox("grabber_area_highlight", slider,
			_box(Color(0.16, 0.70, 0.75, 0.95),
				Color(0.45, 1.0, 1.0, 0.9), 1, 6))
	for bar: String in ["VScrollBar", "HScrollBar"]:
		_theme.set_stylebox("scroll", bar, _box(
			Color(0.04, 0.06, 0.09, 0.65),
			Color(0, 0, 0, 0), 0, 6))
		_theme.set_stylebox("grabber", bar, _box(
			Color(0.20, 0.38, 0.48, 0.9),
			Color(0.35, 0.60, 0.72, 0.6), 1, 6))
		_theme.set_stylebox("grabber_highlight", bar, _box(
			Color(0.28, 0.55, 0.68, 0.95),
			Color(0.50, 0.85, 0.95, 0.8), 1, 6))
		_theme.set_stylebox("grabber_pressed", bar, _box(
			Color(0.16, 0.65, 0.72, 0.98),
			Color(0.45, 1.0, 1.0, 0.9), 1, 6))
	for sep: String in ["HSeparator", "VSeparator"]:
		_theme.set_stylebox("separator", sep, _box(
			Color(0.30, 0.50, 0.62, 0.45),
			Color(0, 0, 0, 0), 0, 2))
	_theme.set_stylebox("panel", "PanelContainer", _box(
		Color(0.04, 0.08, 0.11, 0.94),
		Color(0.20, 0.60, 0.72, 0.55), 1, 12))
	_theme.set_stylebox("background", "ProgressBar", _box(
		Color(0.05, 0.08, 0.09, 0.85),
		Color(0.30, 0.45, 0.55, 0.45), 1, 6))
	_theme.set_stylebox("fill", "ProgressBar", _box(
		Color(0.25, 0.85, 0.45, 0.95),
		Color(0, 0, 0, 0), 0, 6))
	_theme.set_color("font_color", "ProgressBar", TEXT)
	return _theme


## Dress one button in an accent colour: border and
## hover carry the accent, pressed fills with it. The
## gauntlet tiles and quick-nav seats use this so each
## verb keeps its web colour (forge cyan, pouch
## emerald, each tool its own).
static func dress(button: Button, accent: Color) -> void:
	button.add_theme_stylebox_override("normal", _box(
		GLASS, Color(accent.r, accent.g, accent.b, 0.55), 1, 12))
	button.add_theme_stylebox_override("hover", _box(
		GLASS_HOVER, Color(accent.r, accent.g, accent.b, 0.95),
		2, 12))
	button.add_theme_stylebox_override("pressed", _box(
		Color(accent.r * 0.35, accent.g * 0.35,
			accent.b * 0.35, 0.96), accent, 2, 12))
	button.add_theme_color_override("font_color",
		accent.lightened(0.35))
	button.add_theme_color_override("font_hover_color",
		Color.WHITE)


## Gauntlet tile states, web HUD.tsx parity: active =
## accent border lit + tinted fill (the web's cyan ring
## + coloured glow dot, folded into the tile), locked =
## near-black slate (the lock face is set by the HUD),
## idle = quiet glass with a whisper of the accent.
static func dress_tile(button: Button, accent: Color,
		active: bool, locked: bool) -> void:
	if locked:
		button.add_theme_stylebox_override("normal", _box(
			Color(0.03, 0.04, 0.06, 0.85),
			Color(0.22, 0.27, 0.33, 0.5), 1, 12))
		button.add_theme_stylebox_override("hover", _box(
			Color(0.06, 0.07, 0.10, 0.92),
			Color(0.40, 0.47, 0.55, 0.8), 1, 12))
		button.add_theme_stylebox_override("pressed", _box(
			Color(0.06, 0.07, 0.10, 0.92),
			Color(0.40, 0.47, 0.55, 0.8), 1, 12))
	elif active:
		button.add_theme_stylebox_override("normal", _box(
			Color(accent.r * 0.30, accent.g * 0.30,
				accent.b * 0.30, 0.95), accent, 2, 12))
		button.add_theme_stylebox_override("hover", _box(
			Color(accent.r * 0.38, accent.g * 0.38,
				accent.b * 0.38, 0.97),
			accent.lightened(0.3), 2, 12))
		button.add_theme_stylebox_override("pressed", _box(
			Color(accent.r * 0.38, accent.g * 0.38,
				accent.b * 0.38, 0.97),
			accent.lightened(0.3), 2, 12))
	else:
		dress(button, accent)


static func _box(bg: Color, border: Color, width: int,
		radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	# A soft drop shadow lifts tiles off the world the
	# way the web's shadow-2xl does.
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 2)
	return box


## Glass backing for floating HUD labels (prompt,
## readout, blueprint/carry bars) so words stay readable
## over bright ground — the web's glass-panel strip.
static func glass_box(accent: Color) -> StyleBoxFlat:
	return _box(GLASS, Color(accent.r, accent.g, accent.b,
		0.45), 1, 10)
