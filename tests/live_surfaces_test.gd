extends Node
## Driven proof for the live-surfaces parity landing:
## feed parse/seen/unread, feedback payload construction
## (nothing is ever sent), search ranking, kit lock
## fingerprint + remember flag, broadcast envelope,
## panel open/close/accordion, playtest action signals,
## debug-kit ids all real. Run:
##   Godot --headless --path . tests/live_surfaces_test.tscn

var _failures := 0


func _check(condition: bool, label: String) -> void:
	if condition:
		print("ok - ", label)
	else:
		_failures += 1
		printerr("FAIL - ", label)


func _ready() -> void:
	# --- Feed parse: defensive, silence on garbage ---
	_check(BioForgeLiveSurfaces.parse_feed(null).is_empty(),
		"null feed parses to silence")
	_check(BioForgeLiveSurfaces.parse_feed("junk").is_empty(),
		"string feed parses to silence")
	var feed := BioForgeLiveSurfaces.parse_feed({
		"latestBuild": "2026-12-20T10:00Z",
		"action": "refresh",
		"broadcasts": [
			{"id": "a", "date": "2026-12-20",
				"title": "Hello", "body": "Word.",
				"priority": "notice"},
			{"id": "b", "title": "Old", "body": "Gone.",
				"expires": "2026-12-19"},
			{"title": "No id", "body": "Dropped."},
			"garbage",
			{"id": "c", "title": "Through today",
				"body": "Last day.", "expires": "2026-12-20"},
		]})
	_check(feed["broadcasts"].size() == 3,
		"malformed broadcasts dropped, good kept")
	_check(String(feed["broadcasts"][0]["priority"]) == "notice",
		"notice priority survives parse")
	var active := BioForgeLiveSurfaces.active_broadcasts(
		feed, "2026-12-20")
	_check(active.size() == 2,
		"expiry: through the day, gone after")
	var bad_action := BioForgeLiveSurfaces.parse_feed(
		{"action": "explode", "broadcasts": []})
	_check(String(bad_action["action"]) == "none",
		"unknown action degrades to none")
	_check(BioForgeLiveSurfaces.stale_build_line(feed) == "",
		"godot-dev never calls itself stale")
	_check(BioForgeLiveSurfaces.stale_build_line(
		feed, "2026-12-19T09:00Z") != "",
		"older build hears the refresh line")

	# --- Seen-state: device file roundtrip + unread ---
	var seen_path := "user://live_surfaces_test_seen.json"
	var seen := {"last_seen_build": "", "seen_broadcasts": []}
	_check(BioForgeLiveSurfaces.unread_count(
		feed, seen, "2026-12-20") == 3,
		"unread = greeting + 2 live broadcasts")
	seen = BioForgeLiveSurfaces.mark_seen(
		feed, seen, "2026-12-20")
	_check(BioForgeLiveSurfaces.unread_count(
		feed, seen, "2026-12-20") == 0,
		"mark_seen clears unread")
	_check(BioForgeLiveSurfaces.save_seen(seen, seen_path),
		"seen file writes")
	var loaded := BioForgeLiveSurfaces.load_seen(seen_path)
	_check(String(loaded["last_seen_build"])
		== BioForgeLiveSurfaces.BUILD_ID
		and loaded["seen_broadcasts"].size() == 2,
		"seen file roundtrips")
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(seen_path))

	# --- Feedback payload: constructed, never sent ---
	var note := BioForgeLiveSurfaces.feedback_note(
		"issue", "The fern ate my hat.\nSecond line.",
		true, "Meadow · Zone 0, 0")
	_check(String(note["subject"])
		== "BioForge — Issue: The fern ate my hat.",
		"subject from kind + first line")
	_check(String(note["body"]).contains("Build: godot-dev")
		and String(note["body"]).contains("Zone 0, 0"),
		"footer carries build + where")
	var bare := BioForgeLiveSurfaces.feedback_note(
		"recommendation", "More frogs.", false, "")
	_check(not String(bare["body"]).contains("Build:"),
		"context opt-out drops the footer")
	var mailto := BioForgeLiveSurfaces.feedback_mailto(note)
	_check(mailto.begins_with(
		"mailto:bioforge.game@gmail.com?subject=")
		and not mailto.contains(" "),
		"mailto addressed + encoded")
	var payload := BioForgeLiveSurfaces.emailjs_payload(
		note, "svc_test", "tpl_test", "pub_test")
	_check(String(payload["service_id"]) == "svc_test"
		and String(payload["template_params"]["to_email"])
			== "bioforge.game@gmail.com"
		and String(payload["template_params"]["message"])
			== String(note["body"]),
		"emailjs payload shape (injected test IDs, unsent)")
	_check(not BioForgeLiveSurfaces.emailjs_configured(),
		"no EmailJS config in web build — mailto is live")

	# --- Search ranking (web playtestSearch) ---
	var rows: Array = [
		{"id": "lantern_shield", "name": "Lantern Shield"},
		{"id": "shield_lantern", "name": "Aegis"},
		{"id": "glow_lantern", "name": "Glow Lantern"},
		{"id": "rock", "name": "Rock"},
	]
	var found := BioForgeLiveSurfaces.filter_search_rows(
		rows, "lantern")
	_check(found.size() == 3
		and String(found[0]["id"]) == "lantern_shield"
		and String(found[1]["id"]) == "glow_lantern"
		and String(found[2]["id"]) == "shield_lantern",
		"search bands: prefix, contains, id-only")
	_check(BioForgeLiveSurfaces.filter_search_rows(
		rows, "lantern shield").size() == 1,
		"underscores read as spaces")
	_check(BioForgeLiveSurfaces.filter_search_rows(
		rows, "", 2).size() == 2,
		"empty query returns first rows to limit")

	# --- Kit lock: fingerprint only, no code anywhere ---
	_check(BioForgeLiveSurfaces.kit_code_fingerprint("x")
		== BioForgeLiveSurfaces.kit_code_fingerprint("x")
		and BioForgeLiveSurfaces.kit_code_fingerprint("x")
			!= BioForgeLiveSurfaces.kit_code_fingerprint("y"),
		"fingerprint deterministic + distinct")
	_check(not BioForgeLiveSurfaces.kit_unlocks(""),
		"empty code never unlocks")
	_check(not BioForgeLiveSurfaces.kit_unlocks(
		"definitely-not-the-code"),
		"wrong code stays locked")
	var remember_path := "user://live_surfaces_test_kit.txt"
	BioForgeLiveSurfaces.save_kit_remembered(
		true, remember_path)
	_check(BioForgeLiveSurfaces.load_kit_remembered(
		remember_path), "remember flag roundtrips")
	BioForgeLiveSurfaces.save_kit_remembered(
		false, remember_path)
	_check(not BioForgeLiveSurfaces.load_kit_remembered(
		remember_path), "remember flag clears")
	var envelope := BioForgeLiveSurfaces.publish_body(
		"typed-code", "  Title  ", " Body ", "notice")
	_check(String(envelope["title"]) == "Title"
		and String(envelope["priority"]) == "notice",
		"broadcast envelope trims + carries priority")

	# --- Debug kit: every id real in this build ---
	var missing := 0
	for item_id: String in BioForgeDebugKitData.KIT:
		if not BioForgeItemData.has_item(item_id):
			missing += 1
	_check(missing == 0 and BioForgeDebugKitData.KIT.size() > 100,
		"debug kit ids all exist ("
		+ str(BioForgeDebugKitData.KIT.size()) + " rows)")

	# --- Panels: open/close/accordion/actions ---
	var live := BioForgeLivePanel.new()
	add_child(live)
	live.set_seen_path(seen_path)
	live.open("news")
	_check(live.is_open() and live.open_section() == "news",
		"live panel opens at news")
	live.apply_feed({
		"latestBuild": "", "action": "none",
		"broadcasts": [{"id": "t1", "title": "Test word",
			"body": "Hello from the test."}]})
	_check(live.unread() == 0,
		"reading news marks it seen")
	live.open("feedback")
	_check(live.open_section() == "feedback",
		"accordion switches to feedback")
	live.open("credits")
	live.open("donate")
	_check(live.open_section() == "donate",
		"accordion reaches donate")
	live.close()
	_check(not live.is_open(), "live panel closes")
	DirAccess.remove_absolute(
		ProjectSettings.globalize_path(seen_path))

	var kit := BioForgePlaytestPanel.new()
	add_child(kit)
	kit.set_remember_path(remember_path)
	kit.open()
	_check(kit.is_open() and not kit.is_unlocked(),
		"kit opens locked (no remembered device)")
	kit.show_section("give")
	_check(kit.section_open("give"),
		"kit accordion opens give")
	var given: Array = []
	kit.give_requested.connect(
		func(item_id: String, count: int) -> void:
			given.append([item_id, count]))
	kit.select_item("resin_sap")
	kit.press_add()
	_check(given.size() == 1
		and String(given[0][0]) == "resin_sap",
		"give action fires with selected item")
	var spawned: Array = []
	kit.spawn_requested.connect(
		func(species_id: String) -> void:
			spawned.append(species_id))
	kit.spawn_requested.emit("soft_puff")
	var phases: Array = []
	kit.phase_requested.connect(
		func(phase: float) -> void: phases.append(phase))
	kit.phase_requested.emit(0.5)
	var travels: Array = []
	kit.travel_zone_requested.connect(
		func(coords: Vector2i) -> void:
			travels.append(coords))
	kit.travel_zone_requested.emit(Vector2i(2, -3))
	_check(spawned.size() == 1 and phases.size() == 1
		and travels.size() == 1,
		"spawn/phase/travel actions fire")
	var body := kit.composed_publish_body("typed-code")
	_check(String(body["code"]) == "typed-code",
		"publish envelope constructs without sending")
	kit.close()
	_check(not kit.is_open(), "kit closes")

	if _failures == 0:
		print("LIVE SURFACES TEST PASS")
		get_tree().quit(0)
	else:
		printerr("LIVE SURFACES TEST FAIL x", _failures)
		get_tree().quit(1)
