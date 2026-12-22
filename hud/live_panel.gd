class_name BioForgeLivePanel
extends PanelContainer
## The live doors — parity landing: NEWS / FEEDBACK /
## CREDITS / DONATE in one plain-word accordion, ported
## from web NewsModal + FeedbackModal + CreditsModal +
## DonateModal. Seats: the start screen header and the
## HUD's left stack; every seat opens this panel at its
## own section.
##
## News reads the existing feed Worker (live_surfaces.gd
## carries the contract): fetch on open + every 5 minutes
## while the game runs, failure is silence, seen-state is
## device-local. Feedback composes and hands the note to
## the player's own mail program (web's live door; no
## EmailJS config exists in the web build — the payload
## shape stands ready in live_surfaces.gd). Donate doors
## open the OS browser. Credits tell the Godot truth.
##
## Accordion/plain-word/glass: one section open at a
## time, big obvious buttons, every control a real
## Button/LineEdit/TextEdit for touch parity.

signal closed
signal unread_changed(count: int)

const POLL_SECONDS := 300.0
const SECTIONS: Array[String] = [
	"news", "feedback", "credits", "donate"]
const SECTION_TITLES := {
	"news": "NEWS — word from the grower",
	"feedback": "FEEDBACK — tell the grower",
	"credits": "CREDITS — who grew this",
	"donate": "DONATE — support BioForge",
}

var _feed: Dictionary = {}
var _seen: Dictionary = {}
var _seen_path := BioForgeLiveSurfaces.SEEN_PATH
var _context_line := ""
var _open_section := "news"
var _bodies: Dictionary = {}
var _headers: Dictionary = {}
var _news_box: VBoxContainer
var _http: HTTPRequest
var _poll: Timer
var _kind := "issue"
var _kind_buttons: Dictionary = {}
var _message_edit: TextEdit
var _context_check: CheckBox
var _feedback_status: Label
var _send_button: Button


func _ready() -> void:
	anchor_left = 0.16
	anchor_right = 0.84
	anchor_top = 0.05
	anchor_bottom = 0.95
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.11, 0.96)
	style.border_color = Color(0.35, 0.75, 0.85, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(16.0)
	add_theme_stylebox_override("panel", style)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	add_child(root_box)
	var title_row := HBoxContainer.new()
	root_box.add_child(title_row)
	var title := Label.new()
	title.text = "BioForge — the live doors"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Close (Esc)"
	close_button.text = "Close"
	close_button.icon = BioForgeHudIcons.icon(
		"close", Color(0.95, 0.65, 0.65))
	close_button.expand_icon = true
	close_button.custom_minimum_size = Vector2(110, 44)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = \
		ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	for section: String in SECTIONS:
		var header := Button.new()
		header.text = SECTION_TITLES[section]
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT
		header.custom_minimum_size = Vector2(0, 48)
		header.add_theme_font_size_override("font_size", 18)
		BioForgeHudStyle.dress(header, Color(0.30, 0.75, 0.85))
		var captured := section
		header.pressed.connect(func() -> void:
			_show_section(captured))
		column.add_child(header)
		_headers[section] = header
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 8)
		column.add_child(body)
		_bodies[section] = body
	_build_news(_bodies["news"])
	_build_feedback(_bodies["feedback"])
	_build_credits(_bodies["credits"])
	_build_donate(_bodies["donate"])
	_http = HTTPRequest.new()
	_http.timeout = 4.0
	_http.request_completed.connect(_on_feed_completed)
	add_child(_http)
	_poll = Timer.new()
	_poll.wait_time = POLL_SECONDS
	_poll.timeout.connect(fetch_feed)
	add_child(_poll)
	_seen = BioForgeLiveSurfaces.load_seen(_seen_path)
	visible = false
	_show_section(_open_section)
	# First pull + the 5-minute poll (web useSystemFeed).
	# Failure at any point is silence, never a blocker.
	fetch_feed()
	_poll.start()
	_emit_unread()


## Main tells the panel where the player stands, for the
## feedback note's footer (zone · biome · build rides
## along only when the player leaves the box ticked).
func set_context_line(line: String) -> void:
	_context_line = line


## Test seam: seen-state path is injectable so the driven
## test never touches the player's real device store.
func set_seen_path(path: String) -> void:
	_seen_path = path
	_seen = BioForgeLiveSurfaces.load_seen(_seen_path)
	_emit_unread()


func open(section: String = "news") -> void:
	visible = true
	_show_section(section)
	fetch_feed()


func close() -> void:
	# Idempotent: a stray second close never re-emits
	# `closed` into main's unlock/recapture handlers.
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func open_section() -> String:
	return _open_section


func unread() -> int:
	return BioForgeLiveSurfaces.unread_count(
		_feed, _seen, BioForgeLiveSurfaces.today_iso())


## One feed pull. Any failure — offline, garbled, HTTP
## error — leaves the last good document standing.
func fetch_feed() -> void:
	if _http == null:
		return
	if _http.get_http_client_status() \
			!= HTTPClient.STATUS_DISCONNECTED:
		return
	_http.request(BioForgeLiveSurfaces.SYSTEM_FEED_URL)


## Fold a fetched document in (also the driven test's
## door: synthetic feeds, no network).
func apply_feed(raw: Variant) -> void:
	var parsed := BioForgeLiveSurfaces.parse_feed(raw)
	if parsed.is_empty():
		return
	_feed = parsed
	_render_news()
	_emit_unread()
	if visible and _open_section == "news":
		_mark_news_seen()


func _on_feed_completed(
		result: int, response_code: int,
		_headers_in: PackedStringArray,
		body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS \
			or response_code < 200 or response_code >= 300:
		return # silence, by law
	apply_feed(JSON.parse_string(body.get_string_from_utf8()))


func _show_section(section: String) -> void:
	if not SECTIONS.has(section):
		section = "news"
	_open_section = section
	for section_id: String in SECTIONS:
		(_bodies[section_id] as Control).visible = section_id == section
		var header := _headers[section_id] as Button
		header.text = ("▾ " if section_id == section else "▸ ") \
			+ String(SECTION_TITLES[section_id])
	if section == "news" and visible:
		_mark_news_seen()


func _mark_news_seen() -> void:
	_seen = BioForgeLiveSurfaces.mark_seen(
		_feed, _seen, BioForgeLiveSurfaces.today_iso())
	BioForgeLiveSurfaces.save_seen(_seen, _seen_path)
	_emit_unread()


func _emit_unread() -> void:
	unread_changed.emit(unread())


# --- News (web NewsModal: two voices, kept apart) ---

func _build_news(body: VBoxContainer) -> void:
	var blurb := _label(
		"Word from the grower, and from the build itself.")
	body.add_child(blurb)
	_news_box = VBoxContainer.new()
	_news_box.add_theme_constant_override("separation", 8)
	body.add_child(_news_box)
	var refresh := Button.new()
	refresh.text = "Check for word again"
	refresh.custom_minimum_size = Vector2(0, 44)
	BioForgeHudStyle.dress(refresh, Color(0.35, 0.80, 0.55))
	refresh.pressed.connect(fetch_feed)
	body.add_child(refresh)
	_render_news()


func _render_news() -> void:
	if _news_box == null:
		return
	for child: Node in _news_box.get_children():
		_news_box.remove_child(child)
		child.queue_free()
	_news_box.add_child(_heading(
		"WHILE YOU WERE AWAY — "
		+ BioForgeLiveSurfaces.BUILD_NOTES_TITLE))
	for line: String in BioForgeLiveSurfaces.BUILD_NOTES_LINES:
		_news_box.add_child(_label("•  " + line))
	var stale := BioForgeLiveSurfaces.stale_build_line(_feed)
	if not stale.is_empty():
		_news_box.add_child(_label(stale))
	_news_box.add_child(_heading("WORD FROM THE GROWER"))
	var broadcasts := BioForgeLiveSurfaces.active_broadcasts(
		_feed, BioForgeLiveSurfaces.today_iso())
	if broadcasts.is_empty():
		_news_box.add_child(_label(
			"Nothing posted right now. When there is word "
			+ "— a new build worth your attention, a note "
			+ "from Adam — it will arrive here."))
	for b: Dictionary in broadcasts:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel",
			BioForgeHudStyle.glass_box(Color(0.35, 0.85, 0.55)))
		var card_box := VBoxContainer.new()
		card.add_child(card_box)
		var head := String(b["title"])
		if not String(b.get("date", "")).is_empty():
			head += "   ·   " + String(b["date"])
		card_box.add_child(_heading(head))
		card_box.add_child(_label(String(b["body"])))
		_news_box.add_child(card)
	_news_box.add_child(_label(
		"Build " + BioForgeLiveSurfaces.BUILD_ID))


# --- Feedback (web FeedbackModal) ---

func _build_feedback(body: VBoxContainer) -> void:
	body.add_child(_label(
		"Tell the grower what broke — or what you'd grow next."))
	var kind_row := HBoxContainer.new()
	kind_row.add_theme_constant_override("separation", 8)
	body.add_child(kind_row)
	for row: Array in [["issue", "REPORT AN ISSUE"],
			["recommendation", "RECOMMENDATION"]]:
		var button := Button.new()
		button.text = String(row[1])
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(0, 48)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var captured := String(row[0])
		button.pressed.connect(func() -> void:
			_set_kind(captured))
		kind_row.add_child(button)
		_kind_buttons[captured] = button
	_message_edit = TextEdit.new()
	_message_edit.placeholder_text = \
		"What happened? What were you doing when it happened?"
	_message_edit.custom_minimum_size = Vector2(0, 150)
	_message_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_message_edit.text_changed.connect(_refresh_send_state)
	body.add_child(_message_edit)
	_context_check = CheckBox.new()
	_context_check.text = "Include where I am and which " \
		+ "build I'm on — it helps fix things."
	_context_check.button_pressed = true
	body.add_child(_context_check)
	_send_button = Button.new()
	_send_button.text = "OPEN IN MY MAIL APP"
	_send_button.custom_minimum_size = Vector2(0, 52)
	_send_button.add_theme_font_size_override("font_size", 18)
	BioForgeHudStyle.dress(_send_button, Color(0.65, 0.45, 0.95))
	_send_button.pressed.connect(_send_feedback)
	body.add_child(_send_button)
	_feedback_status = _label(
		"This opens your own mail program with the note "
		+ "addressed to us. No mail program set up? Copy "
		+ "the address and write from anywhere:")
	body.add_child(_feedback_status)
	var address_row := HBoxContainer.new()
	address_row.add_theme_constant_override("separation", 8)
	body.add_child(address_row)
	var address := LineEdit.new()
	address.text = BioForgeLiveSurfaces.FEEDBACK_EMAIL
	address.editable = false
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address.custom_minimum_size = Vector2(0, 44)
	address_row.add_child(address)
	var copy_button := Button.new()
	copy_button.text = "COPY ADDRESS"
	copy_button.custom_minimum_size = Vector2(160, 44)
	copy_button.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(
			BioForgeLiveSurfaces.FEEDBACK_EMAIL)
		_feedback_status.text = "Address copied — " \
			+ BioForgeLiveSurfaces.FEEDBACK_EMAIL)
	address_row.add_child(copy_button)
	_set_kind("issue")
	_refresh_send_state()


func _set_kind(kind: String) -> void:
	_kind = kind
	for kind_id: String in _kind_buttons:
		(_kind_buttons[kind_id] as Button).button_pressed = \
			kind_id == kind
	if _message_edit != null:
		_message_edit.placeholder_text = \
			"What happened? What were you doing when it happened?" \
			if kind == "issue" \
			else "What would make the world better?"


func _refresh_send_state() -> void:
	if _send_button != null and _message_edit != null:
		_send_button.disabled = \
			_message_edit.text.strip_edges().is_empty()


## The composed note, exactly as it would travel. The
## driven test reads this; sending is the button below.
func composed_note() -> Dictionary:
	return BioForgeLiveSurfaces.feedback_note(
		_kind, _message_edit.text,
		_context_check.button_pressed, _context_line)


func _send_feedback() -> void:
	var note := composed_note()
	if BioForgeLiveSurfaces.emailjs_configured():
		_send_via_emailjs(note)
		return
	OS.shell_open(BioForgeLiveSurfaces.feedback_mailto(note))
	_feedback_status.text = "Your mail app should be " \
		+ "opening with the note addressed and written — " \
		+ "just press send there. Nothing arrived? Write " \
		+ "us directly: " + BioForgeLiveSurfaces.FEEDBACK_EMAIL


## Only reachable the day public EmailJS IDs land in
## live_surfaces.gd. Never exercised by tests.
func _send_via_emailjs(note: Dictionary) -> void:
	var payload := BioForgeLiveSurfaces.emailjs_payload(
		note, BioForgeLiveSurfaces.EMAILJS_SERVICE_ID,
		BioForgeLiveSurfaces.EMAILJS_TEMPLATE_ID,
		BioForgeLiveSurfaces.EMAILJS_PUBLIC_KEY)
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(
		func(result: int, code: int,
				_h: PackedStringArray,
				_b: PackedByteArray) -> void:
			_feedback_status.text = \
				"Sent — thank you. The grower reads these." \
				if result == HTTPRequest.RESULT_SUCCESS \
					and code >= 200 and code < 300 \
				else "That didn't travel. Copy the address " \
					+ "below and write from anywhere."
			http.queue_free())
	http.request(BioForgeLiveSurfaces.EMAILJS_ENDPOINT,
		PackedStringArray(["Content-Type: application/json"]),
		HTTPClient.METHOD_POST, JSON.stringify(payload))
	_feedback_status.text = "Sending…"


# --- Credits (web CreditsModal, Godot truth) ---

func _build_credits(body: VBoxContainer) -> void:
	body.add_child(_label("Who and what BioForge stands on."))
	var blocks: Array = [
		["DESIGN & DEVELOPMENT",
			"Adam Bailey — a.k.a. Nomad the Grey"],
		["AI ASSISTANCE",
			"Marlowe · Google AI Studio\nBioForge was " \
			+ "designed by a person and built with AI " \
			+ "help, openly — design, writing, and code " \
			+ "reviewed and directed by its developer."],
		["BUILT WITH",
			"Godot 4.8 · Cloudflare Workers (the feed, " \
			+ "the co-op relay, and cloud saves)"],
		["PLAYTESTERS",
			"Clarissa — first through the door, and the " \
			+ "first to break it honestly\n…and every " \
			+ "friend and family member who has walked a " \
			+ "world and said what they found."],
	]
	for block: Array in blocks:
		body.add_child(_heading(String(block[0])))
		body.add_child(_label(String(block[1])))
	body.add_child(_label(
		"Thank you for playing in a grown world."))


# --- Donate (web DonateModal: two doors) ---

func _build_donate(body: VBoxContainer) -> void:
	body.add_child(_label(
		"Everything is free — support keeps it growing."))
	var kofi := Button.new()
	kofi.text = "KO-FI — tip the maker\n" \
		+ "One coffee keeps the world growing. " \
		+ "(Opens your browser.)"
	kofi.alignment = HORIZONTAL_ALIGNMENT_LEFT
	kofi.custom_minimum_size = Vector2(0, 64)
	kofi.add_theme_font_size_override("font_size", 18)
	BioForgeHudStyle.dress(kofi, Color(0.95, 0.45, 0.55))
	kofi.pressed.connect(func() -> void:
		OS.shell_open(BioForgeLiveSurfaces.KOFI_URL))
	body.add_child(kofi)
	var itch := Button.new()
	itch.alignment = HORIZONTAL_ALIGNMENT_LEFT
	itch.custom_minimum_size = Vector2(0, 64)
	itch.add_theme_font_size_override("font_size", 18)
	if BioForgeLiveSurfaces.DONATE_URL.is_empty():
		itch.text = "ITCH.IO — the game's own page\n" \
			+ "The page stands at launch — this door " \
			+ "lights when it does."
		itch.disabled = true
	else:
		itch.text = "ITCH.IO — the game's own page\n" \
			+ "Downloads, devlogs, and its jar. " \
			+ "(Opens your browser.)"
		BioForgeHudStyle.dress(itch, Color(0.35, 0.75, 0.90))
		itch.pressed.connect(func() -> void:
			OS.shell_open(BioForgeLiveSurfaces.DONATE_URL))
	body.add_child(itch)
	body.add_child(_label(
		"Either door, or neither — the world stays free."))


# --- Small furniture ---

func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override(
		"font_color", Color(0.55, 0.90, 0.95))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
