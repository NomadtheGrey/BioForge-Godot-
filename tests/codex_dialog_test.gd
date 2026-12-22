extends Node
## Driven proof for the Codex dialog knowing states
## (2026-12-22, after the immersion landing): entries
## carry scanned vs known-by-hand state, a used entry
## never leaks the real name, state filter toggles
## show one state at a time, scanned entries seat an
## amber-framed portrait (by-hand stays grey, no scan
## count anywhere), and the dialog toggles shut by
## its own door plus Close X / Esc law.
## Run: godot --headless --path . \
##   res://tests/codex_dialog_test.tscn

var _failures: Array[String] = []
var _checks: int = 0


func _check(check_name: String, ok: bool,
		detail: String = "") -> void:
	_checks += 1
	if ok:
		print("ok - ", check_name)
	else:
		_failures.append(check_name + " " + detail)
		print("FAIL - ", check_name, " ", detail)


func _find_button(root: Node,
		button_name: String) -> Button:
	for child: Node in root.get_children():
		if child is Button and child.name == button_name:
			return child as Button
		var found: Button = _find_button(child, button_name)
		if found != null:
			return found
	return null


func _label_texts(root: Node) -> Array[String]:
	var texts: Array[String] = []
	for child: Node in root.get_children():
		if child is Label:
			texts.append((child as Label).text)
		texts.append_array(_label_texts(child))
	return texts


func _portrait_count(root: Node) -> int:
	var found := 0
	for child: Node in root.get_children():
		if child.name == "CodexPortrait":
			found += 1
		found += _portrait_count(child)
	return found


func _ready() -> void:
	var panel := BioForgeCodexPanel.new()
	add_child(panel)
	await get_tree().process_frame

	# Empty book: no entries, teaching empty state.
	panel.refresh({}, {})
	panel.open()
	_check("empty book has no entries",
		panel.entries().is_empty())
	_check("empty book teaches handling first",
		"\n".join(_label_texts(panel))
			.contains("Nothing known yet"))

	# One scanned, one used-only, one both (scanned page
	# carries it, no duplicate used row), one structure.
	# Portraits pre-seeded so the seat check is exact;
	# the structure has no body and keeps its icon, the
	# by-hand entry earns no portrait.
	var shot := ImageTexture.create_from_image(
		Image.create(8, 8, false, Image.FORMAT_RGBA8))
	panel.portraits["lantern_fern"] = shot
	panel.portraits["ribbon_moss"] = shot
	panel.refresh(
		{"lantern_fern": 2, "ribbon_moss": 1,
			"iris_slit_door": 1},
		{"meadow_clover": true, "ribbon_moss": true})
	var rows: Array[Dictionary] = panel.entries()
	_check("entries = scanned + used, no duplicates",
		rows.size() == 4, str(rows.size()))
	var by_id: Dictionary = {}
	for row: Dictionary in rows:
		by_id[String(row["id"])] = row
	var scanned_row: Dictionary = by_id["lantern_fern"]
	_check("scanned entry reads real name",
		String(scanned_row["state"]) == "scanned"
			and String(scanned_row["name"])
				== "Lantern Fern",
		String(scanned_row["name"]))
	_check("scanned entry keeps first name + line",
		String(scanned_row["first_name"])
				.contains("pale bulb")
			and String(scanned_row["line"])
				.contains("lit bulb"))
	_check("scanned entry carries no count",
		not scanned_row.has("count"))
	var used_row: Dictionary = by_id["meadow_clover"]
	_check("used entry is known by hand",
		String(used_row["state"]) == "used"
			and String(used_row["kind"])
				== "known by hand")
	_check("used entry title is the grey first name",
		String(used_row["name"]).contains("soft green"),
		String(used_row["name"]))
	_check("used entry never carries the real name",
		not str(used_row).contains("Meadow Clover"))
	_check("used entry line is what it does in hand",
		String(used_row["line"]).contains("fold"))
	_check("both-state species has one scanned page",
		String(by_id["ribbon_moss"]["state"]) == "scanned")
	_check("structure scan still gets a page",
		String(by_id["iris_slit_door"]["kind"])
			== "structure")
	_check("scanned pages sort before by-hand",
		String(rows[rows.size() - 1]["state"]) == "used")

	# Rendered page: real name + first called for scanned,
	# grey title + known by hand for used, no leak.
	var page: String = "\n".join(_label_texts(panel))
	_check("page shows first called under real name",
		page.contains("Lantern Fern")
			and page.contains("first called:"))
	_check("page shows by-hand entry grey",
		page.contains("known by hand"))
	_check("page never leaks used real name",
		not page.contains("Meadow Clover"))
	_check("page shows no scan count",
		not page.contains("scanned 2")
			and not page.contains("×"))
	await get_tree().process_frame
	await get_tree().process_frame
	_check("scanned entries seat portraits, by-hand grey",
		_portrait_count(panel) == 2,
		str(_portrait_count(panel)))

	# State filter toggles.
	var used_button: Button = _find_button(
		panel, "CodexFilter_used")
	var scanned_button: Button = _find_button(
		panel, "CodexFilter_scanned")
	var all_button: Button = _find_button(
		panel, "CodexFilter_all")
	_check("filter toggles exist thumb-sized",
		used_button != null and scanned_button != null
			and all_button != null
			and used_button.custom_minimum_size.y >= 44.0)
	used_button.pressed.emit()
	await get_tree().process_frame
	page = "\n".join(_label_texts(panel))
	_check("By hand toggle shows only used entries",
		panel.state_filter() == "used"
			and page.contains("known by hand")
			and not page.contains("Lantern Fern"))
	scanned_button.pressed.emit()
	await get_tree().process_frame
	page = "\n".join(_label_texts(panel))
	_check("Scanned toggle shows only scanned entries",
		panel.state_filter() == "scanned"
			and page.contains("Lantern Fern")
			and not page.contains("· known by hand"))
	all_button.pressed.emit()
	await get_tree().process_frame
	page = "\n".join(_label_texts(panel))
	_check("All toggle restores the whole book",
		panel.state_filter() == "all"
			and page.contains("Lantern Fern")
			and page.contains("known by hand"))
	# Denominators live on the back page only: the
	# front summary shows earned counts, never totals.
	var flora_total: int = \
		BioForgeSpeciesData.flora_defs().size()
	var fauna_total: int = \
		BioForgeSpeciesData.fauna_defs().size()
	_check("front page carries no denominator",
		not page.contains("of %d" % flora_total)
			and not page.contains("of %d" % fauna_total),
		page)
	var back_button: Button = _find_button(
		panel, "CodexFilter_back")
	_check("back page toggle exists thumb-sized",
		back_button != null
			and back_button.custom_minimum_size.y >= 44.0)
	back_button.pressed.emit()
	await get_tree().process_frame
	page = "\n".join(_label_texts(panel))
	_check("back page carries the census denominators",
		panel.state_filter() == "back"
			and page.contains("of %d" % flora_total)
			and page.contains("of %d" % fauna_total)
			and not page.contains("Lantern Fern"),
		page)
	all_button.pressed.emit()
	await get_tree().process_frame
	page = "\n".join(_label_texts(panel))
	_check("leaving back page drops denominators again",
		not page.contains("of %d" % flora_total)
			and page.contains("Lantern Fern"))
	panel.set_state_filter("nonsense")
	_check("unknown filter falls back to all",
		panel.state_filter() == "all")

	# Toggle door + Close X law.
	_check("panel open before toggle", panel.is_open())
	panel.toggle()
	_check("toggle shuts the dialog", not panel.is_open())
	panel.toggle()
	_check("toggle reopens the dialog", panel.is_open())
	var close_button: Button = _find_button(
		panel, "CloseButton")
	_check("close X present with Esc tooltip",
		close_button != null
			and close_button.tooltip_text == "Close (Esc)"
			and close_button.custom_minimum_size.y >= 44.0)
	close_button.pressed.emit()
	_check("close X shuts the dialog", not panel.is_open())

	print("codex_dialog_test: %d/%d" % [
		_checks - _failures.size(), _checks])
	if _failures.is_empty():
		print("CODEX DIALOG ALL PASS")
		get_tree().quit(0)
	else:
		for failure: String in _failures:
			print("FAILURE: ", failure)
		get_tree().quit(1)
