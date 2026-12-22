class_name BioForgeForgePanel
extends PanelContainer

## Shelf tab faces (hud_icons.gd), one per forge tab —
## the gauntlet tab wears the glove's sparkles, seeds
## the sprout, storage the box, and so on.
const TAB_FACES := {
	"all": "sparkles", "gauntlet": "hand",
	"helmet": "helmet", "boots": "boots",
	"shield": "shield", "storage": "box",
	"seeds": "sprout", "fertilizers": "droplet",
	"composites": "leaf", "base": "hammer",
}
## The Bio-Forge Workstation screen — slice 8 batch 2.
##
## Web shape (BioForgeModal.tsx), Godot dress: title +
## access line, search (3+ letters searches everything),
## category/gear tabs, tier filter row, recipe list with
## READY/blocked states, detail pane with description,
## ingredient have/need rows (kind slots preview the exact
## resolver lines the craft will burn), block reason in
## web's words, craft button with the web timer
## (craftTimeMs * 0.4, held as a timestamp deadline —
## compare, never tick-accumulate), and Grow Prerequisites
## buttons on short craftable ingredients.
##
## The Structures (Base Supplies) tab shelves recipes under
## accordion subgroups (Adam's ruling 2026-10-19): a
## partition, defenses among the families, default open =
## first shelf holding a craftable-now recipe. Accordion
## state is session-only, never persisted (web law).
##
## This panel renders and asks; main owns the pouch, the
## forge law (items/forge.gd), and the craft commit.
## Touch parity: every control is a real Button/LineEdit,
## opened by FORGE touch button or E at a station, B on
## desktop (web HUD "Bio-Forge [B]").

signal craft_committed(recipe_id: String)
signal blueprint_selected(item_id: String)
signal grow_requested(recipe_id: String, ingredient_id: String)
signal closed

var _forge: BioForgeForge
var _inventory: BioForgeInventory
var _near_forge := false

var _tab_id := "all"
var _tier_filter := "all"
var _search := ""
var _selected_id := ""
var _open_groups: Dictionary = {}
var _groups_touched := false
var _craft_deadline_msec := 0
var _craft_pending_id := ""

var _access_label: Label
var _search_edit: LineEdit
var _tab_row: HFlowContainer
var _tier_row: HBoxContainer
var _list_box: VBoxContainer
var _detail_box: VBoxContainer


func _ready() -> void:
	anchor_left = 0.06
	anchor_right = 0.94
	anchor_top = 0.06
	anchor_bottom = 0.94
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.11, 0.94)
	style.border_color = Color(0.13, 0.65, 0.75, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16.0)
	add_theme_stylebox_override("panel", style)
	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	add_child(root_box)
	var title_row := HBoxContainer.new()
	root_box.add_child(title_row)
	var title := Label.new()
	title.text = "BIO-FORGE WORKSTATION"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_button := Button.new()
	close_button.name = "CloseButton"
	close_button.tooltip_text = "Close (Esc)"
	close_button.text = "Close [B]"
	close_button.icon = BioForgeHudIcons.icon(
		"close", Color(0.95, 0.65, 0.65))
	close_button.expand_icon = true
	close_button.custom_minimum_size = Vector2(110, 44)
	close_button.pressed.connect(close)
	title_row.add_child(close_button)
	_access_label = Label.new()
	_access_label.add_theme_font_size_override("font_size", 15)
	root_box.add_child(_access_label)
	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Search recipes… (3+ letters)"
	_search_edit.text_changed.connect(_on_search_changed)
	root_box.add_child(_search_edit)
	_tab_row = HFlowContainer.new()
	root_box.add_child(_tab_row)
	_tier_row = HBoxContainer.new()
	root_box.add_child(_tier_row)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	root_box.add_child(split)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list_box)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.custom_minimum_size.x = 340.0
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(detail_scroll)
	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 6)
	detail_scroll.add_child(_detail_box)
	visible = false


## Feed current law state and re-render. Main calls this on
## open and after every craft/grow/pouch change.
func refresh(
	forge: BioForgeForge, inventory: BioForgeInventory,
	near_forge: bool
) -> void:
	_forge = forge
	_inventory = inventory
	_near_forge = near_forge
	if _selected_id.is_empty():
		var first: Array = BioForgeRecipeData.recipes()
		if not first.is_empty():
			_selected_id = String(first[0]["id"])
	_render()


func open() -> void:
	visible = true
	if _forge != null:
		_render()


func close() -> void:
	# Idempotent: a stray second close never re-emits
	# `closed` into main's unlock/recapture handlers.
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func _process(_delta: float) -> void:
	if _craft_pending_id.is_empty():
		return
	if Time.get_ticks_msec() < _craft_deadline_msec:
		return
	var recipe_id := _craft_pending_id
	_craft_pending_id = ""
	craft_committed.emit(recipe_id)


func _on_search_changed(text: String) -> void:
	_search = text
	_render()


func _visible_recipes() -> Array:
	if _search.strip_edges().length() >= 3:
		return _forge.search_recipes(_search)
	var out: Array = []
	for recipe: Dictionary in _forge.tab_recipes(_tab_id):
		if _forge.tier_holds(_tier_filter, recipe):
			out.append(recipe)
	return out


func _render() -> void:
	if _forge == null:
		return
	_render_access()
	_render_tabs()
	_render_tiers()
	_render_list()
	_render_detail()


func _render_access() -> void:
	var synthesizer := _inventory.count_of(
		BioForgeForge.SYNTHESIZER_ITEM) > 0
	var text := "Too far from a bio-forge — the Field " \
		+ "Synthesizer lets you craft in the field"
	if synthesizer:
		text = "Field Synthesizer grafted — tier 1–2 " \
			+ "crafts anywhere; tier 3 needs a station"
	if _near_forge:
		text = "At a bio-forge station — every tier crafts here"
	_access_label.text = text


func _render_tabs() -> void:
	for child: Node in _tab_row.get_children():
		child.queue_free()
	for tab: Array in BioForgeForge.TABS:
		var tab_id := String(tab[0])
		var button := Button.new()
		button.text = String(tab[1])
		button.icon = BioForgeHudIcons.icon(
			String(TAB_FACES.get(tab_id, "sparkles")),
			Color(0.55, 0.90, 1.0))
		button.expand_icon = true
		button.toggle_mode = true
		button.button_pressed = tab_id == _tab_id
		button.pressed.connect(func() -> void:
			_tab_id = tab_id
			_render()
		)
		_tab_row.add_child(button)


func _render_tiers() -> void:
	for child: Node in _tier_row.get_children():
		child.queue_free()
	var label := Label.new()
	label.text = "Tier:"
	_tier_row.add_child(label)
	for tier: Array in [["all", "All"], ["raw", "Raw"],
			["1", "Tier 1"], ["2", "Tier 2"], ["3", "Tier 3"]]:
		var tier_id := String(tier[0])
		var button := Button.new()
		button.text = String(tier[1])
		button.toggle_mode = true
		button.button_pressed = tier_id == _tier_filter
		button.pressed.connect(func() -> void:
			_tier_filter = tier_id
			_render()
		)
		_tier_row.add_child(button)


func _render_list() -> void:
	for child: Node in _list_box.get_children():
		child.queue_free()
	var recipes := _visible_recipes()
	var searching := _search.strip_edges().length() >= 3
	if searching or _tab_id != "base":
		for recipe: Dictionary in recipes:
			_list_box.add_child(_recipe_button(recipe))
		if recipes.is_empty():
			_list_box.add_child(_note_label(
				"Nothing on this shelf."))
		return
	# Structures view: accordion subgroups, partition law.
	var shelves := _forge.partition_subgroups(recipes)
	if not _groups_touched:
		var default_open := _forge.default_open_subgroup(
			shelves, _inventory, _near_forge)
		_open_groups = {}
		if not default_open.is_empty():
			_open_groups[default_open] = true
	for shelf: Dictionary in shelves:
		var shelf_id := String(shelf["id"])
		var open_now := bool(_open_groups.get(shelf_id, false))
		var heading := Button.new()
		heading.alignment = HORIZONTAL_ALIGNMENT_LEFT
		heading.text = ("▾ " if open_now else "▸ ") \
			+ String(shelf["label"]) + "  (" \
			+ str(shelf["recipes"].size()) + ")"
		heading.pressed.connect(func() -> void:
			_groups_touched = true
			_open_groups[shelf_id] = not bool(
				_open_groups.get(shelf_id, false))
			_render()
		)
		_list_box.add_child(heading)
		if not open_now:
			continue
		for recipe: Dictionary in shelf["recipes"]:
			_list_box.add_child(_recipe_button(recipe))


func _recipe_button(recipe: Dictionary) -> Button:
	var recipe_id := String(recipe["id"])
	var reason := _forge.block_reason(
		recipe, _inventory, _near_forge)
	var state := "READY"
	if not reason.is_empty():
		state = "—"
	var button := Button.new()
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.toggle_mode = true
	button.button_pressed = recipe_id == _selected_id
	button.text = String(recipe["name"]) + "  ·  Tier " \
		+ str(_forge.access_tier(recipe)) + "  ·  " + state
	var def := BioForgeItemData.def_of(
		String(recipe["output_id"]))
	button.icon = BioForgeHudIcons.icon(
		"box" if String(def.get("category", "")) == "structure"
		else "sprout" if String(def.get("category", "")) == "seed"
		else "leaf", def.get("color", Color.WHITE))
	button.expand_icon = true
	button.add_theme_color_override(
		"font_color", def.get("color", Color.WHITE))
	button.pressed.connect(func() -> void:
		_selected_id = recipe_id
		_render()
	)
	return button


func _note_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _render_detail() -> void:
	for child: Node in _detail_box.get_children():
		child.queue_free()
	var recipe := BioForgeRecipeData.recipe_of(_selected_id)
	if recipe.is_empty():
		_detail_box.add_child(_note_label("Pick a recipe."))
		return
	var def := BioForgeItemData.def_of(
		String(recipe["output_id"]))
	var name_label := Label.new()
	name_label.text = String(recipe["name"]) + "  ×" \
		+ str(int(recipe["output_count"]))
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override(
		"font_color", def.get("color", Color.WHITE))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_box.add_child(name_label)
	_detail_box.add_child(_note_label(
		"Tier " + str(_forge.access_tier(recipe)) + " · "
		+ String(recipe["category"]) + " · makes "
		+ String(def.get("name", recipe["output_id"]))))
	_detail_box.add_child(_note_label(
		String(recipe["description"])))
	_detail_box.add_child(_note_label("Ingredients:"))
	for slot: Array in recipe["ingredients"]:
		var item_id := String(slot[0])
		var need := int(slot[1])
		var have := _inventory.count_of(item_id)
		var item_def := BioForgeItemData.def_of(item_id)
		var line := Label.new()
		line.text = "  " + String(item_def.get("name", item_id)) \
			+ "  " + str(have) + "/" + str(need)
		line.add_theme_color_override("font_color",
			Color(0.55, 0.95, 0.6) if have >= need
			else Color(0.98, 0.55, 0.45))
		_detail_box.add_child(line)
		_maybe_grow_button(recipe, item_id, have, need)
	for slot: Array in recipe["kind_ingredients"]:
		var kind := String(slot[0])
		var need := int(slot[1])
		var held := _forge.kind_held(_inventory, kind)
		var line := Label.new()
		line.text = "  " + BioForgeRecipeData.kind_label(kind) \
			+ "  " + str(held) + "/" + str(need)
		line.add_theme_color_override("font_color",
			Color(0.55, 0.95, 0.6) if held >= need
			else Color(0.98, 0.55, 0.45))
		_detail_box.add_child(line)
		# Pick transparency: the preview shows the exact
		# items the craft will take, from the same resolver.
		var plan := _forge.resolve_kind_spend(
			_inventory, kind, need)
		for spend: Array in plan["lines"]:
			var spend_def := BioForgeItemData.def_of(
				String(spend[0]))
			_detail_box.add_child(_note_label(
				"      spends " + str(int(spend[1])) + "× "
				+ String(spend_def.get("name", spend[0]))))
	var reason := _forge.block_reason(
		recipe, _inventory, _near_forge)
	if not reason.is_empty():
		var reason_label := _note_label(reason)
		reason_label.add_theme_color_override(
			"font_color", Color(0.98, 0.75, 0.4))
		_detail_box.add_child(reason_label)
	var craft_button := Button.new()
	var crafting := not _craft_pending_id.is_empty()
	craft_button.text = "Synthesizing…" if crafting \
		else "Synthesize"
	craft_button.icon = BioForgeHudIcons.icon(
		"sparkles", Color(0.55, 1.0, 0.85))
	craft_button.expand_icon = true
	BioForgeHudStyle.dress(craft_button, Color(0.25, 0.85, 0.60))
	craft_button.disabled = not reason.is_empty() or crafting
	craft_button.custom_minimum_size.y = 48.0
	var recipe_id := String(recipe["id"])
	var craft_ms := int(recipe["craft_ms"])
	craft_button.pressed.connect(func() -> void:
		_craft_pending_id = recipe_id
		_craft_deadline_msec = Time.get_ticks_msec() + int(
			float(craft_ms) * BioForgeForge.CRAFT_TIME_FACTOR)
		_render()
	)
	_detail_box.add_child(craft_button)
	# Blueprint select (batch 5, web forge click): a
	# structure output can load the builder straight from
	# its recipe; main switches tools and closes us.
	if String(def.get("category", "")) == "structure":
		var blueprint_button := Button.new()
		blueprint_button.text = "Select blueprint — " \
			+ String(def.get("name", recipe["output_id"]))
		blueprint_button.icon = BioForgeHudIcons.icon(
			"hammer", Color(0.75, 0.60, 1.0))
		blueprint_button.expand_icon = true
		blueprint_button.custom_minimum_size.y = 48.0
		var output_id := String(recipe["output_id"])
		blueprint_button.pressed.connect(func() -> void:
			blueprint_selected.emit(output_id))
		_detail_box.add_child(blueprint_button)


## Grow Prerequisites offer (web reagent rows): a short
## ingredient with its own recipe gets a one-click chain
## grow. Kind slots are leaf needs — no button.
func _maybe_grow_button(
	recipe: Dictionary, item_id: String, have: int, need: int
) -> void:
	if have >= need:
		return
	var producer_exists := false
	for candidate: Dictionary in BioForgeRecipeData.recipes():
		if String(candidate["output_id"]) == item_id:
			producer_exists = true
	if not producer_exists:
		return
	var item_def := BioForgeItemData.def_of(item_id)
	var button := Button.new()
	button.text = "Grow prerequisites for " \
		+ String(item_def.get("name", item_id))
	button.icon = BioForgeHudIcons.icon(
		"sprout", item_def.get("color", Color.WHITE))
	button.expand_icon = true
	var recipe_id := String(recipe["id"])
	button.pressed.connect(func() -> void:
		grow_requested.emit(recipe_id, item_id)
	)
	_detail_box.add_child(button)
