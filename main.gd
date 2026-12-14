extends Node3D
## BioForge (Godot) — main scene wiring.
##
## Slice 4 connects the seeded eleven-family world, first-person player,
## and HUD; slice 5 gave all 194 species their web bodies; slice 6
## set the One Law of Life running (wandering, births, far country).
## The glow pass (2026-12-13) put a WorldEnvironment in the scene:
## ambient + bloom for emissive parts. The flora fix (same day)
## gave all 199 flora species their web bodies and painted the
## ground. Parity P2 (same day) brought the sky: binary suns, the
## ringed giant, stars, and the 600 s day/night cycle driving
## light, palette, and fog from world/sky.gd.
## Slice 8 batch 1 (same day) lays the tools foundation:
## item roster as data, the pouch with web tier caps, glove
## harvest on the E / USE seam (doorways keep priority),
## dropped items with magnet/pickup/overflow holdoff, and
## the pouch panel on I. Batch 2 (same day) lights the
## Bio-Forge: 85 recipes as data, kind spends, access
## tiers + forge tether, subgroups accordion, grow
## prerequisites, graft/lodestone stamps — B / FORGE /
## E at a station opens it. Tool slots are batch 3.
## Parity P5 batch 2 (same day) opens the cavern instance:
## main polls the nearest doorway for the HUD prompt, works it
## on E / USE, writes the validated teleport, holds the sky's
## cavern dark, and measures the Heart's sanctuary. Batch 3
## opens the ruin interior through the same office — ruin
## gloom instead of cavern dark, no sanctuary. The world
## owns instance state; the player owns vitals.
## World dealing/rendering/wander live in world/, movement
## and vitals in player/player_controller.gd, and bars/touch
## controls in hud/hud.gd. This file only wires signals and zone
## loading (separation of concerns).
##
## The web build remains the reference implementation. Nothing
## here disturbs it.

@onready var _world: BioForgeWorldView = $World
@onready var _player: BioForgePlayerController = $Player
@onready var _hud: BioForgeHud = $HUD
@onready var _sky: BioForgeSky = $Sky
@onready var _environment: WorldEnvironment = $WorldEnvironment

var _zone_coords := Vector2i.ZERO
var _clock_accum := 0.0
var _doorway: Dictionary = {}
var _harvest_target: Dictionary = {}
var _prompt_accum := 0.0
# Slice 8 batch 1: the pouch and the drops it overflows
# into. Main owns both; the world owns plants, the HUD
# renders. State shapes are save-ready (saves slice later).
var _inventory := BioForgeInventory.new()
var _drops := BioForgeDroppedItems.new()
var _forge := BioForgeForge.new()
var _forge_target: Dictionary = {}


func _ready() -> void:
	_world.orbit_enabled = false
	_world.sky = _sky
	_world.setup(BioForgeWorldGen.DEFAULT_WORLD_SEED, _player.camera())
	_player.water_query = _world.liquid_at_world
	_sky.setup(_player.camera(), _environment.environment)
	_sky.set_world_day_float(_world.world_day_float())
	_player.vitals_changed.connect(_hud.set_vitals)
	_player.zone_changed.connect(_on_player_zone_changed)
	_hud.touch_move_changed.connect(_player.set_touch_move)
	_hud.touch_look.connect(_player.apply_touch_look)
	_hud.jump_requested.connect(_player.queue_jump)
	_hud.interact_requested.connect(_work_interact)
	_hud.forge_toggled.connect(_toggle_forge)
	_hud.forge_panel.craft_committed.connect(_commit_craft)
	_hud.forge_panel.grow_requested.connect(_grow_prerequisites)
	_hud.forge_panel.closed.connect(_on_forge_closed)
	add_child(_drops)
	_refresh_pouch()
	_hud.set_vitals(_player.health, _player.stamina)
	_hud.set_status("Godot conversion — slice 8 batch 2: the Bio-Forge. Harvest with E, B opens the forge (tier 3 needs a station), I opens the pouch. Click to look, Esc releases, Shift sprints, Space jumps.")
	_update_zone_label(Vector2i.ZERO)


func _process(delta: float) -> void:
	# Hunter alert regard reads the player's position (P4).
	_world.player_position = _player.global_position
	_world.has_player = true
	# Interact prompt, polled at 10 Hz: doorways first (a
	# plant never steals a portal), then the glove's nearest
	# harvestable plant (slice 8 batch 1).
	_prompt_accum += delta
	if _prompt_accum >= 0.1:
		_prompt_accum = 0.0
		_doorway = _world.nearest_doorway(_player.global_position)
		_forge_target = {}
		_harvest_target = {}
		if _doorway.is_empty():
			_forge_target = _world.nearest_forge(
				_player.global_position)
		if _doorway.is_empty() and _forge_target.is_empty():
			_harvest_target = _world.nearest_harvestable(
				_player.global_position)
		var label := String(_doorway.get("label", ""))
		if label.is_empty():
			label = String(_forge_target.get("label", ""))
		if label.is_empty():
			label = String(_harvest_target.get("label", ""))
		if _hud.forge_panel.is_open():
			label = ""
		_hud.set_prompt(label)
	# Dropped items: magnetism + pickup (web numbers in
	# BioForgeDroppedItems). Picked-up excess overflows back
	# onto the ground with a holdoff — nothing vanishes.
	for picked: Dictionary in _drops.step(delta, _player.global_position):
		_collect(String(picked["item_id"]), int(picked["count"]),
			picked["position"])
	# The Heart's sanctuary (web useGameLoop): standing in
	# the glow replenishes health and stamina.
	if _world.in_instance():
		var heart := _world.heart_world_position()
		if not heart.is_empty():
			var heart_pos: Vector3 = heart["position"]
			var dist := Vector2(_player.global_position.x,
				_player.global_position.z).distance_to(
					Vector2(heart_pos.x, heart_pos.z))
			if dist < BioForgeCavern.HEART_RADIUS:
				_player.replenish(
					BioForgeCavern.HEART_HEALTH_RATE,
					BioForgeCavern.HEART_STAMINA_RATE, delta)
	# The world's clock (web HUD day/night row): Day is the
	# wall-clock age, the dial is the sun's phase. Refreshed on
	# the same once-a-second tick the web panel recomputes on.
	_clock_accum += delta
	if _clock_accum < 1.0:
		return
	_clock_accum = 0.0
	_sky.set_world_day_float(_world.world_day_float())
	_update_zone_label(_zone_coords)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_work_interact()
		get_viewport().set_input_as_handled()
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_I:
			_hud.toggle_pouch()
			get_viewport().set_input_as_handled()
		if key.pressed and not key.echo and key.keycode == KEY_B:
			_toggle_forge()
			get_viewport().set_input_as_handled()


## E / USE dispatch: doorway first, forge second, glove
## last (a plant never steals a portal or a workstation).
func _work_interact() -> void:
	if _hud.forge_panel.is_open():
		return
	if not _doorway.is_empty():
		_work_doorway()
		return
	if not _forge_target.is_empty():
		_open_forge()
		return
	if _harvest_target.is_empty():
		return
	var result := _world.harvest_plant(_harvest_target, _sky.phase)
	_harvest_target = {}
	_hud.set_prompt("")
	if result.is_empty():
		return
	if not bool(result.get("ok", false)):
		_hud.set_status(String(result.get("title", ""))
			+ " — " + String(result.get("body", "")))
		return
	var names: Array[String] = []
	for line: Array in result["collected"]:
		_collect(String(line[0]), int(line[1]), result["position"])
		var def := BioForgeItemData.def_of(String(line[0]))
		names.append(String(def.get("name", line[0]))
			+ " ×" + str(int(line[1])))
	_hud.set_status("Harvest Successful — Collected "
		+ ", ".join(names)
		+ " — gathered non-lethally; the plant stays rooted "
		+ "and regrows.")


## Pouch a gain; overflow falls on the ground at the given
## position with the pickup holdoff (Adam's overflow law).
func _collect(item_id: String, count: int, at: Vector3) -> void:
	var taken := _inventory.add(item_id, count)
	var overflow := count - taken
	if overflow > 0:
		_drops.spawn(item_id, overflow, at,
			BioForgeDroppedItems.OVERFLOW_HOLDOFF_SECONDS)
	_refresh_pouch()


func _refresh_pouch() -> void:
	_hud.set_pouch(
		"Pouch — " + _inventory.tier_name()
			+ " · cap " + str(_inventory.stack_cap("resin_sap")),
		_inventory.lines())


## Work the nearest doorway: the world validates and
## transitions instance state; main writes the teleport,
## sky dark, and HUD note. Refusals (sealed/unstable) read
## as status, web notification shape.
func _work_doorway() -> void:
	if _doorway.is_empty():
		return
	var workers := {
		"enter": func() -> Dictionary:
			return _world.enter_cave(_doorway),
		"exit": func() -> Dictionary:
			return _world.exit_cave(),
		"descent": func() -> Dictionary:
			return _world.descend_cave(),
		"vine": func() -> Dictionary:
			return _world.vine_climb(),
		"ruin_enter": func() -> Dictionary:
			return _world.enter_ruin(_doorway),
		"ruin_exit": func() -> Dictionary:
			return _world.exit_ruin(),
	}
	var worker: Callable = workers.get(
		String(_doorway["kind"]), Callable())
	if not worker.is_valid():
		return
	var result: Dictionary = worker.call()
	if result.is_empty():
		return
	if not bool(result.get("ok", false)):
		_hud.set_status(String(result.get("title", ""))
			+ " — " + String(result.get("body", "")))
		return
	_player.instance_mode = not bool(result["surface"])
	_player.teleport_to(result["spawn"], float(result["yaw"]))
	if bool(result["surface"]):
		_sky.clear_cavern_dark()
		_sky.clear_ruin_gloom()
		_world.ensure_zones_around(_zone_coords)
	if not bool(result["surface"]) \
			and _world.instance_kind() == "ruin":
		_sky.set_ruin_gloom()
	if not bool(result["surface"]) \
			and _world.instance_kind() == "cavern":
		_sky.set_cavern_dark(
			int(result["depth"]), result.get("tint", {}))
	_doorway = {}
	_hud.set_prompt("")
	_hud.set_status(String(result["title"]) + " — "
		+ String(result["body"]))
	_update_zone_label(_zone_coords)


func _on_player_zone_changed(coords: Vector2i) -> void:
	_zone_coords = coords
	_world.ensure_zones_around(coords)
	_update_zone_label(coords)


func _update_zone_label(coords: Vector2i) -> void:
	if _world.in_instance():
		var label := _world.instance_stratum()
		if _world.instance_kind() == "cavern":
			label += " · Depth " + str(_world.instance_depth())
		label += " · Day " \
			+ str(int(floor(_world.world_day_float())) + 1) \
			+ " · " + BioForgeSky.clock_text(_sky.phase)
		_hud.set_zone_label(label)
		return
	var data := _world.zone_data(coords)
	var display := BioForgeWorldGen.display_coords(coords)
	var label := String(data["name"]) + " · " + String(data["kind_label"]) \
		+ " · Zone " + str(display.x) + ", " + str(display.y) \
		+ " · Day " + str(int(floor(_world.world_day_float())) + 1) \
		+ " · " + BioForgeSky.clock_text(_sky.phase)
	_hud.set_zone_label(label)


## Open/close the workstation (web B key / HUD button /
## E at a station). Opening releases mouse capture and
## rests movement keys; the world keeps living.
func _toggle_forge() -> void:
	if _hud.forge_panel.is_open():
		_hud.forge_panel.close()
		return
	_open_forge()


func _open_forge() -> void:
	_hud.forge_panel.refresh(
		_forge, _inventory,
		_world.near_forge(_player.global_position))
	_hud.forge_panel.open()
	_player.controls_locked = true
	_player.set_look_captured(false)
	_hud.set_prompt("")


func _on_forge_closed() -> void:
	_player.controls_locked = false


func _refresh_forge() -> void:
	_hud.forge_panel.refresh(
		_forge, _inventory,
		_world.near_forge(_player.global_position))
	_refresh_pouch()


## Craft commit after the panel's timer deadline (web
## handleCraftRecipe): access re-checked at the
## consumption point, overflow drops at the player's feet.
func _commit_craft(recipe_id: String) -> void:
	var recipe := BioForgeRecipeData.recipe_of(recipe_id)
	if recipe.is_empty():
		return
	var near_forge := _world.near_forge(_player.global_position)
	var reason := _forge.block_reason(
		recipe, _inventory, near_forge)
	if not reason.is_empty():
		_hud.set_status("Synthesis Blocked — " + reason)
		_refresh_forge()
		return
	var result := _forge.craft(recipe, _inventory)
	if not bool(result.get("ok", false)):
		_refresh_forge()
		return
	if int(result["overflow"]) > 0:
		_drops.spawn(String(result["output_id"]),
			int(result["overflow"]), _player.global_position,
			BioForgeDroppedItems.OVERFLOW_HOLDOFF_SECONDS)
	var def := BioForgeItemData.def_of(
		String(result["output_id"]))
	_hud.set_status("Synthesis Complete — Synthesized "
		+ str(int(result["output_count"])) + "x "
		+ String(def.get("name", result["output_id"]))
		+ " in Bio-Forge.")
	_refresh_forge()


## Grow Prerequisites (web handleGrowPrerequisites): access
## gates on the parent recipe; one summary status reports
## the haul; overflow drops at the player's feet.
func _grow_prerequisites(
	recipe_id: String, ingredient_id: String
) -> void:
	var parent := BioForgeRecipeData.recipe_of(recipe_id)
	if parent.is_empty():
		return
	var need := 0
	for slot: Array in parent["ingredients"]:
		if String(slot[0]) == ingredient_id:
			need = int(slot[1])
	if need <= 0:
		return
	var near_forge := _world.near_forge(_player.global_position)
	var forge_only := _forge.access_tier(parent) >= 3
	var synthesizer := _inventory.count_of(
		BioForgeForge.SYNTHESIZER_ITEM) > 0
	if not near_forge and (forge_only or not synthesizer):
		var reason := "Too far from a bio-forge station — " \
			+ "the Field Synthesizer lets you craft in " \
			+ "the field."
		if forge_only:
			reason = "Advanced synthesis requires a " \
				+ "bio-forge station."
		_hud.set_status("Synthesis Blocked — " + reason)
		return
	var result := _forge.grow_prerequisites(
		ingredient_id, need, _inventory)
	var grown: Array = result["grown"]
	var target_def := BioForgeItemData.def_of(ingredient_id)
	var target_name := String(
		target_def.get("name", ingredient_id))
	if grown.is_empty():
		_hud.set_status("Nothing to Grow — No path to more "
			+ target_name + " — a raw ingredient is "
			+ "missing, or the pouch is full of it.")
		_refresh_forge()
		return
	for overflow: Array in result["overflows"]:
		_drops.spawn(String(overflow[0]), int(overflow[1]),
			_player.global_position,
			BioForgeDroppedItems.OVERFLOW_HOLDOFF_SECONDS)
	var names: Array[String] = []
	for line: Array in grown:
		var grown_recipe := BioForgeRecipeData.recipe_of(
			String(line[0]))
		var grown_def := BioForgeItemData.def_of(
			String(grown_recipe["output_id"]))
		names.append(str(int(line[1])
			* int(grown_recipe["output_count"])) + "× "
			+ String(grown_def.get(
				"name", grown_recipe["output_id"])))
	_hud.set_status("Prerequisites Grown — Grew "
		+ ", ".join(names) + ". " + target_name + ": "
		+ str(mini(_inventory.count_of(ingredient_id), need))
		+ "/" + str(need) + " for "
		+ String(parent["name"]) + ".")
	_refresh_forge()
