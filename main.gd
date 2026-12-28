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
## E at a station opens it. Batch 3 (same day) wakes the
## gauntlet slots: keys 1-7 / touch bar, module unlocks
## by ownership, scanner codex, trowel planting +
## fertilizer, solvent dissolve; lure/builder/striker
## stand as named seams for batches 6/5/4. Batch 4
## (same day) grows the equipment: gauntlet/helmet/
## Quicksteps/shield ladders with per-piece state in
## items/equipment.gd, the Left Hand law (auto-fill,
## never stows, CTRL cycles, lantern light only from
## the hand), visor treatments, water stance, and the
## striker verb (harm modes-gated, Peaceful default).
## Batch 6 (2026-12-14) wakes taming/companions,
## byproduct + sample sheds, kill loot, and the Culture
## Vat's soup/gestation/broth/hatching. Batch 5 (same
## day) grows the base: builder placement
## with ghost/validity, blueprint select + forge
## auto-select, storage clusters + sample rack, the
## buildables wave (walls/floors/doors, hearthpod,
## planter, sentinel, Mycologist's Wall, slumber husk),
## movable vaults, structure dissolve reclaim, Culture
## Vat body/placement (gestation wakes in batch 6).
## BioTunnel mouths place (one pair); travel is the
## Departure seam. Pens are Clarissa's, behind parity.
## Slice 9 (2026-12-14) gives the world a memory: local
## saves (one JSON per world, version 1 forever, imports
## land as new), the start screen library + new-game
## door, difficulty as the world's law (Refuge excepted),
## autosave 30 s + save-on-quit + F5, device settings
## (SOUND mix shelf + PANELS), and the cloud mirror
## client — three words, local master, mirror rides
## every save when opted in. Export presets ride along.
## Parity P6 (2026-12-14) gives the world its voice:
## the synth core + six voices, the music director
## (family tunes, pad + motif, scar silence — NO drone,
## Adam retired the hum), creature occasions under
## chorus discipline, the bone chime and sentinel bell,
## and the legacy verb one-shots on the Interface shelf.
## Idle/distress cries stay deferred, as web left them.
## Main builds the conductor's snapshot; audio/ listens.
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
# Slice 8 batch 3: gauntlet tool slots. Main owns slot
# state + pouch spends; the world owns targets and verbs.
var _tools := BioForgeTools.new()
var _tool_target: Dictionary = {}
# Slice 8 batch 5: base targets. The base office owns
# placement/storage/verbs; main owns prompt priority,
# aim, panels, and pouch collects.
var _base_target: Dictionary = {}
var _builder_special: Dictionary = {}
var _panel_target: Dictionary = {}
# Batch 6: companion whose RELEASE is being confirmed.
var _release_target: Dictionary = {}
# Slice 8 batch 4: equipment state + held lights. Main
# wires derivations onto player/sky/drops; the piece
# owns its state (items/equipment.gd).
var _equipment := BioForgeEquipment.new()
# Pooled dynamic lighting (Adam 2026-12-22 rebuild):
# flora/structure light plus the held lantern and
# visor brow-glow, merged into cells feeding twelve
# real lights (world/light_pool.gd). The lantern and
# brow no longer own private OmniLights — they are
# pool sources, as the web always had them.
var _light_pool := BioForgeLightPool.new()
# Focused beam half of the Left Hand lamp (Adam
# 2026-12-23: glow plus beam, both). The glow stays
# a pool source; the beam is a spot aimed at the
# look, tightening when braced (player/lantern_beam.gd).
var _lantern_beam := BioForgeLanternBeam.new()
var _glyph_markers: Node3D
var _glyph_key := ""
var _charge_rings: Array[MeshInstance3D] = []
# Slice 9: the save session. _meta is the attached
# world's metadata; empty means no save attached (start
# screen up) and save_now simply never writes (web law).
var _saves := BioForgeSaveSystem.new()
var _settings := BioForgeSettings.new()
var _cloud := BioForgeCloudSaves.new()
var _start_screen := BioForgeStartScreen.new()
var _options_panel := BioForgeOptionsPanel.new()
# Parity landing: the live doors + Playtest Kit. Main
# owns both panels (added after the start screen so
# they stand over it) and every action seam they call.
var _live_panel := BioForgeLivePanel.new()
var _playtest_panel := BioForgePlaytestPanel.new()
var _kit_stash: Dictionary = {}
var _kit_swapped := false
var _meta: Dictionary = {}
var _started := false
var _autosave_accum := 0.0
# P6: the audio conductor + its beat/door watch state.
var _audio := BioForgeAudioEngine.new()
var _audio_accum := 0.0
var _door_seen: Dictionary = {}
# Parity landing 1: tutorial state, persisted as an
# optional save field (no version bump, ever).
var _tutorial_state: Dictionary = {}
var _minimap_accum := 0.0
var _quests := BioForgeQuestOffice.new()
var _quest_accum := 0.0
# Asks Back + Departure (parity landing): saga office
# + road office, persisted as optional save fields
# (`asksBack` / `questSignals`, format stays v1).
# Mutated in place on load/create so the world's
# asks_back reference never dangles.
var _asks := BioForgeAsksBack.new()
var _departure := BioForgeDeparture.new()
var _asks_day := -1
var _asks_space := ""
var _scar_choice_pending := false
var _presence := BioForgePresence.new()
# Debug HUD (Adam 2026-12-23): F3, hidden at rest,
# FPS / ping / counters while it stands.
var _debug_hud := BioForgeDebugHud.new()
# Parity fidelity: first-person gauntlet/Left Hand
# viewmodel, camera-riding; main syncs tool, held piece,
# menus, and use thrusts (player/viewmodel.gd).
var _viewmodel := BioForgeViewmodel.new()
# Visible weather + pollen (2026-12-22): the zone's sky
# rendered at last, with the web build's ambient air.
# Main feeds it the country on zone change; the field
# itself lives in world/weather_field.gd.
var _weather := BioForgeWeatherField.new()
var _prev_cam_yaw := 0.0
var _prev_cam_pitch := 0.0
# Shared co-op guest state: while visiting a host's
# world, saves are suppressed and the guest's own
# record is re-applied on leave, untouched.
var _guest_session := false
var _own_save_id := ""
var _coop_accum := 0.0


func _ready() -> void:
	_world.orbit_enabled = false
	_world.sky = _sky
	_world.setup(BioForgeWorldGen.DEFAULT_WORLD_SEED, _player.camera())
	_player.water_query = _world.liquid_at_world
	_player.camera().add_child(_viewmodel)
	_viewmodel.set_color_scheme(_settings.gauntlet_color_scheme())
	_viewmodel.set_menu_hidden(true)
	_sky.setup(_player.camera(), _environment.environment)
	_sky.set_sky_world(_world.world_seed)
	_sky.set_world_day_float(_world.world_day_float())
	add_child(_weather)
	_weather.setup(_player.camera(), _sky)
	add_child(_light_pool)
	_light_pool.setup(_world)
	add_child(_lantern_beam)
	_player.vitals_changed.connect(_hud.set_vitals)
	_player.zone_changed.connect(_on_player_zone_changed)
	_player.died.connect(_respawn_at_refuge)
	_hud.touch_move_changed.connect(_player.set_touch_move)
	_hud.touch_look.connect(_player.apply_touch_look)
	_hud.jump_requested.connect(_player.queue_jump)
	_hud.interact_requested.connect(_work_interact)
	_hud.forge_toggled.connect(_toggle_forge)
	_hud.codex_toggled.connect(_toggle_codex)
	_hud.tutorial_toggled.connect(_toggle_tutorial)
	_hud.quest_toggled.connect(_toggle_quests)
	_hud.quest_panel.track_requested.connect(_on_quest_track)
	_hud.quest_panel.dismiss_requested.connect(_on_quest_dismiss)
	_hud.quest_panel.show_hud_changed.connect(_on_quest_show_hud)
	_hud.quest_panel.closed.connect(_on_quest_closed)
	_hud.quest_panel.accept_requested.connect(_on_saga_accept)
	_hud.quest_panel.saga_track_requested.connect(
		_on_saga_track)
	_hud.quest_panel.choice_requested.connect(_on_saga_choice)
	_hud.quest_panel.scar_motive_requested.connect(
		_on_scar_motive)
	_hud.quest_panel.line_track_requested.connect(
		_on_line_track)
	_world.asks_back = _asks
	_hud.online_toggled.connect(_toggle_online)
	_hud.multiplayer_panel.host_requested.connect(_on_host_requested)
	_hud.multiplayer_panel.join_requested.connect(_on_join_requested)
	_hud.multiplayer_panel.leave_requested.connect(_on_leave_requested)
	_hud.multiplayer_panel.chat_submitted.connect(_on_chat_submitted)
	_presence.peer_joined.connect(_on_peer_joined)
	_presence.chat_received.connect(_on_chat_received)
	_presence.world_sync_received.connect(_on_world_sync)
	_presence.sync_event.connect(_on_sync_event)
	_presence.player_hit_received.connect(
		_on_player_hit_received)
	_hud.multiplayer_panel.closed.connect(_on_quest_closed)
	_presence.status_changed.connect(_on_presence_status)
	_presence.host_law.connect(_on_host_law)
	_presence.peer_seen.connect(func(peer_name: String) -> void:
		_hud.set_status(peer_name + " is here — presence shared."))
	_presence.peer_gone.connect(func(peer_name: String) -> void:
		_hud.set_status(peer_name + " left."))
	add_child(_presence)
	_hud.add_child(_debug_hud)
	_debug_hud.toggled.connect(func(open: bool) -> void:
		_presence.ping_enabled = open)
	_hud.pouch_toggled.connect(func(open: bool) -> void:
		if open:
			_hud.tutorial_panel.note_fact("openPouch"))
	_hud.tutorial_panel.state_changed.connect(
		func(state: Dictionary) -> void:
			_tutorial_state = state)
	_hud.codex_panel.closed.connect(_on_codex_closed)
	_hud.forge_panel.craft_committed.connect(_commit_craft)
	_hud.forge_panel.grow_requested.connect(_grow_prerequisites)
	_hud.forge_panel.closed.connect(_on_forge_closed)
	_hud.forge_panel.blueprint_selected.connect(
		_select_blueprint)
	_hud.base_panel.line_action.connect(_on_base_line)
	_hud.base_panel.footer_action.connect(_on_base_footer)
	_hud.base_panel.closed.connect(_on_base_panel_closed)
	_hud.blueprint_cycle.connect(_cycle_blueprint)
	_hud.blueprint_selected.connect(_select_blueprint)
	_hud.carry_cancelled.connect(_cancel_carry)
	_hud.tool_selected.connect(_select_tool_index)
	_hud.left_hand_tapped.connect(func() -> void:
		_cycle_left_hand(1))
	_hud.brace_changed.connect(_on_brace_changed)
	_hud.stance_tapped.connect(_toggle_stance)
	_forge.equipment = _equipment
	_build_charge_rings()
	add_child(_drops)
	_world.drop_source = _drops
	_equipment.auto_fill(_inventory)
	_refresh_equipment()
	_refresh_pouch()
	_refresh_tools()
	_refresh_quests(false)
	_hud.set_vitals(_player.health, _player.stamina)
	_hud.set_status("Parity P6: sound. Pick a world, or start a new one.")
	add_child(_audio)
	_audio.setup(_settings)
	_refresh_blueprint()
	_refresh_carry()
	_update_zone_label(Vector2i.ZERO)
	# Slice 9 boot gate: the start screen stands over the
	# backdrop world until a save is picked or created.
	# The player is locked; no save attached, no writes.
	add_child(_cloud)
	_hud.add_child(_start_screen)
	_hud.add_child(_options_panel)
	_hud.add_child(_live_panel)
	_hud.add_child(_playtest_panel)
	_start_screen.select_save.connect(_select_save)
	_start_screen.create_save.connect(_create_save)
	_start_screen.delete_save.connect(_delete_save)
	_start_screen.cloud_import.connect(_cloud_import)
	_start_screen.options_requested.connect(_open_options)
	_start_screen.live_requested.connect(_open_live)
	_hud.live_requested.connect(_open_live)
	_live_panel.closed.connect(_on_live_closed)
	_live_panel.unread_changed.connect(func(count: int) -> void:
		_hud.set_news_unread(count)
		_start_screen.set_news_unread(count))
	_hud.set_news_unread(_live_panel.unread())
	_start_screen.set_news_unread(_live_panel.unread())
	_playtest_panel.closed.connect(_on_live_closed)
	_playtest_panel.kit_swap_requested.connect(
		_toggle_debug_kit)
	_playtest_panel.give_requested.connect(_playtest_give)
	_playtest_panel.spawn_requested.connect(_playtest_spawn)
	_playtest_panel.phase_requested.connect(
		func(phase: float) -> void:
			_sky.set_phase(phase)
			_update_zone_label(_zone_coords))
	_playtest_panel.shower_requested.connect(func() -> void:
		_sky.call_shower_tonight()
		_sky.set_phase(0.0)
		_update_zone_label(_zone_coords)
		_hud.set_status("Playtest — Nightfall called for "
			+ "the shower watch. This block's own seeded "
			+ "shower is dealt tonight."))
	_playtest_panel.heal_requested.connect(func() -> void:
		_player.health = BioForgePlayerController.MAX_HEALTH
		_player.stamina = BioForgePlayerController.MAX_STAMINA
		_hud.set_vitals(_player.health, _player.stamina)
		_hud.set_status("Playtest — Restored: health and "
			+ "stamina full, through the normal writers."))
	_playtest_panel.travel_home_requested.connect(
		func() -> void: _playtest_travel(Vector2i.ZERO))
	_playtest_panel.travel_zone_requested.connect(
		func(coords: Vector2i) -> void:
			# Display coords in, engine coords out
			# (displayZ law, world_gen.gd).
			_playtest_travel(Vector2i(coords.x, -coords.y)))
	_options_panel.closed.connect(_on_options_closed)
	_options_panel.panels_changed.connect(_apply_panel_settings)
	_options_panel.gauntlet_color_changed.connect(func() -> void:
		_viewmodel.set_color_scheme(_settings.gauntlet_color_scheme())
		_hud.set_status("Gauntlet colour — "
			+ String(_settings.gauntlet_color_row()["label"]) + "."))
	_options_panel.layout_reset_requested.connect(func() -> void:
		_hud.reset_layout()
		_hud.set_status("HUD Layout — every panel is home."))
	_options_panel.show_all_requested.connect(func() -> void:
		_settings.show_all_panels())
	_hud.panel_hide_requested.connect(func(panel_id: String) -> void:
		_settings.set_panel_hidden(panel_id, true)
		_apply_panel_settings())
	_hud.save_requested.connect(func() -> void:
		_manual_save())
	_hud.options_requested.connect(_open_options)
	_apply_panel_settings()
	_hud.set_session_visible(false)
	_player.controls_locked = true
	_start_screen.refresh(_saves.list_metadata(), _cloud)


func _process(delta: float) -> void:
	# Autosave while a world is open (web 30 s interval).
	if _started and not _meta.is_empty():
		_autosave_accum += delta
		if _autosave_accum >= BioForgeSaveSystem.AUTOSAVE_SECONDS:
			_autosave_accum = 0.0
			_save_now()
	# Hunter alert regard reads the player's position (P4).
	_world.player_position = _player.global_position
	_world.has_player = true
	# Interact prompt, polled at 10 Hz: doorways first (a
	# plant never steals a portal), then the glove's nearest
	# harvestable plant (slice 8 batch 1).
	_prompt_accum += delta
	if _prompt_accum >= 0.1:
		_prompt_accum = 0.0
		_poll_prompt()
	# Minimap follows the feet at 4 Hz (web continuous;
	# snapshot is nearby-filtered, so this stays cheap).
	_minimap_accum += delta
	if _started and _minimap_accum >= 0.25:
		_minimap_accum = 0.0
		_hud.set_minimap(_minimap_snapshot())
	if _debug_hud.visible:
		_debug_hud.context = {
			"pos": _player.global_position,
			"zone": _zone_coords,
			"day": "Day " + str(int(floor(
				_world.world_day_float())) + 1)
				+ " · " + BioForgeSky.clock_text(
					_sky.phase),
			"seed": _world.world_seed,
			"peers": _presence.peer_count(),
			"peer_ping_ms": _presence.last_peer_ping_ms,
			"room": _presence.room_code,
		}
	_presence.local_position = _player.global_position
	_presence.local_yaw = _player.facing_angle()
	_presence.local_tool = _tools.active_tool
	_presence.local_zone = "zone:" + str(_zone_coords.x) \
		+ "," + str(_zone_coords.y)
	_coop_accum += delta
	if _coop_accum >= 10.0:
		_coop_accum = 0.0
		if _presence.connected and _presence.is_host:
			_presence.broadcast("day_night",
				{"value": _sky.phase})
	_quest_accum += delta
	if _started and _quest_accum >= 1.0:
		_quest_accum = 0.0
		_refresh_quests(true)
	# Chime warnings the world queued (batch 5; P6
	# gives them voice — bone chime on Plants, sentinel
	# bell in the individual's glass voice).
	for warning: Dictionary in _world.pending_chime_warnings:
		_hud.set_status(String(warning.get("title", ""))
			+ " — " + String(warning.get("body", "")))
		_voice_warning(warning)
	_world.pending_chime_warnings.clear()
	# Pen births (Clarissa's pens): the managed layer
	# is taught, so a birth is announced — unlike the
	# wild layers, which stay silent weather.
	for birth: Dictionary in _world.pending_pen_births:
		_hud.set_status(String(birth.get("title", ""))
			+ " — " + String(birth.get("body", "")))
		_audio.verbs.play("tame")
	_world.pending_pen_births.clear()
	# Bites (parity landing 3): the shield resolves at
	# this one consumer, web shape — reflect/burst queue
	# back into the world, death respawns at the Refuge.
	for hit: Dictionary in _world.pending_player_hits:
		_resolve_player_hit(hit)
	_world.pending_player_hits.clear()
	# Flora hazard tells (parity fidelity): the wind-up
	# warning is the readable tell — surface it at once.
	for warning: Dictionary in _world.pending_flora_warnings:
		_hud.set_status(String(warning["title"]) + " — "
			+ String(warning["body"]))
	_world.pending_flora_warnings.clear()
	_player.snare_factor = BioForgeFloraHazards.SNARE_FACTOR \
		if _world.flora_snare_active() else 1.0
	_step_viewmodel(delta)
	# Audio conductor beat (P6): snapshot at 4 Hz, only
	# while a world is open; the shelf applies either way.
	_audio_accum += delta
	if _audio_accum >= BioForgeAudioEngine.BEAT_SECONDS:
		_audio_accum = 0.0
		_audio.tick(BioForgeAudioEngine.BEAT_SECONDS,
			_audio_snapshot())
	_update_ghost()
	# Dropped items: magnetism + pickup (web numbers in
	# BioForgeDroppedItems). Picked-up excess overflows back
	# onto the ground with a holdoff — nothing vanishes.
	for picked: Dictionary in _drops.step(delta, _player.global_position):
		_collect(String(picked["item_id"]), int(picked["count"]),
			picked["position"])
	# Death drops the world queued (solvent sweep samples).
	for drop: Dictionary in _world.pending_drops:
		_drops.spawn(String(drop["item_id"]),
			int(drop["count"]), drop["position"], 0.0)
	_world.pending_drops.clear()
	# Guard-collectors' fetches credit through the pouch.
	for taken: Dictionary in _world.pending_collected:
		_collect(String(taken["item_id"]),
			int(taken["count"]), taken["position"])
	_world.pending_collected.clear()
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
	# Equipment clocks + held lights (batch 4): raise
	# drain can break the guard; projectiles land.
	_equipment.tick(delta)
	if _equipment.raised and _player.stamina <= 0.0:
		var note := _equipment.break_guard()
		_hud.set_status(String(note["title"]) + " — "
			+ String(note["body"]))
		_refresh_equipment()
	_player.shield_raised = _equipment.raised
	for hit: Dictionary in _world.tool_office.step_projectiles(delta):
		var species_name := String(hit["species"]).replace("_", " ")
		if bool(hit["died"]):
			_asks.record_event("cull",
				{"species": String(hit["species"])},
				_now_ms())
			_hud.set_status("Striker — the " + species_name
				+ " falls; its sample drops where it stood.")
		if not bool(hit["died"]):
			_hud.set_status("Striker — the shot lands on the "
				+ species_name + ".")
	_feed_light_pool()
	_step_lantern_beam(delta)
	# The world's clock (web HUD day/night row): Day is the
	# wall-clock age, the dial is the sun's phase. Refreshed on
	# the same once-a-second tick the web panel recomputes on.
	_clock_accum += delta
	if _clock_accum < 1.0:
		return
	_clock_accum = 0.0
	# Vat panel heartbeat (web VatModal 1 s): gestation and
	# broth reads are pure-effective; re-read while open.
	if _hud.base_panel.is_open() and not _panel_target.is_empty() \
			and String(_panel_target["structure"]["type"]) \
				in ["culture_vat", "holding_pen"]:
		_refresh_base_panel()
	_sky.set_sky_world(_world.world_seed)
	_sky.set_world_day_float(_world.world_day_float())
	_update_zone_label(_zone_coords)
	# Visor dark-gate + radar follow the sky/country.
	_refresh_equipment()


## Viewmodel sync (parity fidelity): drawn tool + striker
## face, Left Hand dress, menu hiding, bob/sway/use.
## Cheap reads every frame; the viewmodel guards rebuilds.
func _step_viewmodel(delta: float) -> void:
	var menu_open := not _started \
		or _hud.forge_panel.is_open() \
		or _hud.base_panel.is_open() \
		or _hud.codex_panel.is_open() \
		or _hud.tutorial_panel.is_open() \
		or _hud.quest_panel.is_open() \
		or _hud.multiplayer_panel.is_open() \
		or _options_panel.is_open() \
		or _live_panel.is_open() \
		or _playtest_panel.is_open()
	_viewmodel.set_menu_hidden(menu_open)
	if menu_open:
		return
	_viewmodel.set_tool(_tools.active_tool)
	if _tools.active_tool == "striker":
		var drawn := _equipment.drawn_weapon(_inventory)
		_viewmodel.set_striker_weapon(
			String(drawn.get("item_id", "briar_barb")))
	var held := _equipment.held_item_id
	var shield := _equipment.held_shield()
	_viewmodel.set_left_hand(held,
		int(shield.get("tier", 0)),
		not _equipment.graft_of(held).is_empty())
	var cam := _player.camera()
	var yaw := _player.rotation.y
	var pitch := cam.rotation.x
	var look_delta := Vector2(
		angle_difference(_prev_cam_yaw, yaw),
		angle_difference(_prev_cam_pitch, pitch))
	_prev_cam_yaw = yaw
	_prev_cam_pitch = pitch
	var moving := Vector2(_player.velocity.x,
		_player.velocity.z).length() > 0.4
	_viewmodel.step(delta, moving, _equipment.raised,
		look_delta)


## The conductor's snapshot (P6, web AudioSnapshot):
## world facts only — audio/ decides what sings. Empty
## while no world is open. Also watches iris doors:
## web defined the door whoosh and never wired it;
## Godot rings it as a door starts to open nearby.
func _audio_snapshot() -> Dictionary:
	if not _started or _meta.is_empty():
		return {}
	var facts := _world.audio_facts(_zone_coords)
	_watch_doors(facts["structures"])
	var info := BioForgeWorldGen.zone_info(
		_world.world_seed, _zone_coords)
	var hybrid: Dictionary = info.get("hybrid", {})
	return {
		"world_seed": _world.world_seed,
		"zx": _zone_coords.x, "zz": _zone_coords.y,
		"biome": String(info["family"]),
		"secondary": String(hybrid.get("secondary", "")),
		"phase": _sky.phase,
		"day_index": int(floor(_world.world_day_float())),
		"comet": _sky.comet_visible(),
		"shower": _sky.shower_tonight(),
		"depth": _world.instance_depth(),
		"in_ruin": _world.instance_kind() == "ruin",
		"player_x": _player.global_position.x,
		"player_z": _player.global_position.z,
		"player_rotation": _player.rotation.y,
		"fauna": facts["fauna"],
		"flora_count": int(facts["flora_count"]),
		"structures": facts["structures"],
	}


func _watch_doors(structures: Array) -> void:
	for structure: Dictionary in structures:
		if String(structure["type"]) != "iris_slit_door":
			continue
		var id := String(structure["id"])
		var openness := float(structure["door_open"])
		var was := float(_door_seen.get(id, 0.0))
		_door_seen[id] = openness
		var dist := Vector2(float(structure["x"]),
			float(structure["z"])).distance_to(Vector2(
				_player.global_position.x,
				_player.global_position.z))
		if was <= 0.1 and openness > 0.1 and dist < 6.0:
			_audio.verbs.play("door_open")
		# Arrival iris: closed, not locked (Adam pin).
		if id == "struct_start_door" and dist < 2.5:
			_immersion_toast("iris")


## Ring a queued warning (P6): distance/pan/brightness
## from the player, web chime law for the bone chime,
## creature-call law for the sentinel bell.
func _voice_warning(warning: Dictionary) -> void:
	var kind := String(warning.get("kind", ""))
	if kind.is_empty():
		return
	var pos := Vector2(float(warning["x"]),
		float(warning["z"]))
	var player := Vector2(_player.global_position.x,
		_player.global_position.z)
	var dist := pos.distance_to(player)
	var ang := atan2(pos.x - player.x, pos.y - player.y) \
		- _player.rotation.y
	var pan := clampf(sin(ang), -1.0, 1.0)
	var now := BioForgeSynthCore.now_seconds()
	if kind == "bone_chime":
		BioForgeChime.play(_audio.synth,
			String(warning["key"]), now,
			BioForgeChime.gain_at(dist), pan,
			BioForgeAudioEngine.bright_at(dist))
	if kind == "sentinel_bell":
		BioForgeChime.play_sentinel_bell(_audio.synth,
			String(warning["species"]),
			String(warning["key"]),
			bool(warning["threat"]), now,
			BioForgeAudioEngine.gain_at(dist) * 1.4, pan,
			BioForgeAudioEngine.bright_at(dist))


## Dialog Esc law: one press closes exactly one dialog,
## the topmost one, even while a text field inside it has
## focus (co-op callsign/chat, Codex/forge search). This
## runs in _input, ahead of GUI focus handling, so a
## LineEdit can never swallow the close. With no dialog
## open Esc falls through untouched: it still releases
## the mouse / puts a carried structure back below.
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo \
				and key.keycode == KEY_ESCAPE \
				and _close_top_dialog():
			get_viewport().set_input_as_handled()


## Every dialog the player can open over the world.
## The start screen is deliberately absent: it is the
## front door, not a dialog, and Esc must not dismiss it.
func _any_dialog_open() -> bool:
	return _playtest_panel.is_open() \
		or _live_panel.is_open() \
		or _options_panel.is_open() \
		or _hud.multiplayer_panel.is_open() \
		or _hud.quest_panel.is_open() \
		or _hud.tutorial_panel.is_open() \
		or _hud.codex_panel.is_open() \
		or _hud.forge_panel.is_open() \
		or _hud.base_panel.is_open() \
		or _hud.pouch_open()


## The control-locking subset: while one of these stands,
## closing another dialog must not hand movement back.
## Tutorial (gated steps are done with it up) and pouch
## (a glance card) are the deliberate non-modals; every
## other dialog locks movement while it stands, so WASD
## never walks the player while typing in its fields.
func _modal_dialog_open() -> bool:
	return _playtest_panel.is_open() \
		or _live_panel.is_open() \
		or _options_panel.is_open() \
		or _hud.multiplayer_panel.is_open() \
		or _hud.quest_panel.is_open() \
		or _hud.codex_panel.is_open() \
		or _hud.forge_panel.is_open() \
		or _hud.base_panel.is_open()


## Close the topmost open dialog; true when one closed.
## Priority follows stacking: the live doors stand over
## the start screen and HUD panels, co-op over the quest
## log, the pouch (a glance card) last.
func _close_top_dialog() -> bool:
	if _playtest_panel.is_open():
		_playtest_panel.close()
		return true
	if _live_panel.is_open():
		_live_panel.close()
		return true
	if _options_panel.is_open():
		_options_panel.close()
		return true
	if _hud.multiplayer_panel.is_open():
		_hud.multiplayer_panel.close()
		return true
	if _hud.quest_panel.is_open():
		_hud.quest_panel.close()
		return true
	if _hud.tutorial_panel.is_open():
		_hud.tutorial_panel.close()
		return true
	if _hud.codex_panel.is_open():
		_hud.codex_panel.close()
		return true
	if _hud.base_panel.is_open():
		_hud.base_panel.close()
		return true
	if _hud.forge_panel.is_open():
		_hud.forge_panel.close()
		return true
	if _hud.pouch_open():
		_hud.close_pouch()
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_work_interact()
		get_viewport().set_input_as_handled()
	if event is InputEventKey:
		var key := event as InputEventKey
		# Slice 9 session keys — never while typing in a
		# field (the start screen owns its letters).
		var focus_owner := get_viewport().gui_get_focus_owner()
		var typing := focus_owner is LineEdit \
			or focus_owner is TextEdit
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_F5:
			_manual_save()
			get_viewport().set_input_as_handled()
		# F3: the little debug HUD (FPS, ping, counters).
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_F3:
			_debug_hud.toggle()
			get_viewport().set_input_as_handled()
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_O:
			_open_options()
			get_viewport().set_input_as_handled()
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_M:
			var master_on := _settings.toggle_master()
			_audio.apply_settings_now()
			_hud.set_status("Sound — Master " \
				+ ("on." if master_on else "off. Silence, whole."))
			get_viewport().set_input_as_handled()
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_I \
				and (_started or _hud.pouch_open()):
			_hud.toggle_pouch()
			get_viewport().set_input_as_handled()
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_Q:
			_toggle_quests()
			get_viewport().set_input_as_handled()
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_B:
			_toggle_forge()
			get_viewport().set_input_as_handled()
		# C opens the Codex (web useGameInput); the scanner
		# has promised this door since batch 3.
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_C:
			_toggle_codex()
			get_viewport().set_input_as_handled()
		# ? opens How to Play / Controls (web Controls
		# Guide door); Shift+/ and the HOW button agree.
		if key.pressed and not key.echo and not typing \
				and key.keycode in [KEY_QUESTION, KEY_SLASH]:
			_toggle_tutorial()
			get_viewport().set_input_as_handled()
		# Backquote opens the Playtest Kit (web App
		# input layer); never while typing.
		if key.pressed and not key.echo and not typing \
				and key.keycode == KEY_QUOTELEFT:
			_toggle_playtest()
			get_viewport().set_input_as_handled()
		# Tools 1-7: keys follow need (Adam 2026-12-21) —
		# a key wakes only what the hand has grown into;
		# locked slots have no key and no refusal card.
		if key.pressed and not key.echo \
				and key.keycode >= KEY_1 and key.keycode <= KEY_7:
			var woken := BioForgeImmersion.tool_for_key(
				key.keycode - KEY_1 + 1, _tools, _inventory)
			if not woken.is_empty():
				_select_tool_index(
					BioForgeTools.SLOTS.find(
						BioForgeTools.SLOTS.filter(
							func(slot: Array) -> bool:
								return String(slot[0]) == woken)[0]))
			get_viewport().set_input_as_handled()
		# CTRL+Up/Down cycles the Left Hand (web; Down
		# forward, Up back) and never walks or loads.
		if key.pressed and not key.echo and key.ctrl_pressed \
				and key.keycode in [KEY_UP, KEY_DOWN]:
			var cycle_dir := 1
			if key.keycode == KEY_UP:
				cycle_dir = -1
			_cycle_left_hand(cycle_dir)
			get_viewport().set_input_as_handled()
		# F flips the water stance (tier 2 only; CTRL+F
		# never flips — the browser's find stays find).
		if key.pressed and not key.echo \
				and key.keycode == KEY_F and not key.ctrl_pressed:
			_toggle_stance()
			get_viewport().set_input_as_handled()
		# Builder arrows cycle the blueprint (web);
		# Esc puts a carried structure back.
		if key.pressed and not key.echo and not key.ctrl_pressed \
				and _tools.active_tool == "builder" \
				and key.keycode in [KEY_UP, KEY_DOWN]:
			var direction := 1
			if key.keycode == KEY_UP:
				direction = -1
			_cycle_blueprint(direction)
			get_viewport().set_input_as_handled()
		# Esc with a dialog open is handled in _input
		# (topmost dialog closes, focus or no focus).
		# Reaching here means no dialog stood: Esc puts
		# a carried structure back instead.
		if key.pressed and not key.echo \
				and key.keycode == KEY_ESCAPE \
				and _world.base_office.carrying():
			_cancel_carry()
			get_viewport().set_input_as_handled()
		# Trowel arrows load fertilizer instead of walking
		# (web); WASD still moves.
		if key.pressed and not key.echo and not key.ctrl_pressed \
				and _tools.active_tool == "planter_trowel" \
				and key.keycode in [KEY_UP, KEY_DOWN]:
			var direction := 1
			if key.keycode == KEY_UP:
				direction = -1
			_tools.cycle_fertilizer(direction)
			_refresh_tools()
			get_viewport().set_input_as_handled()
	# Wheel: CTRL cycles the Left Hand, plain wheel cycles
	# the trowel seed or swaps the striker draw (web).
	# Right-hold braces the held shield; left click with
	# the look captured strikes (E / USE is the same verb).
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_RIGHT \
				and button.pressed \
				and _world.base_office.carrying():
			_cancel_carry()
			get_viewport().set_input_as_handled()
		if button.button_index == MOUSE_BUTTON_RIGHT \
				and not _world.base_office.carrying() \
				and not _hud.forge_panel.is_open():
			_on_brace_changed(button.pressed)
			get_viewport().set_input_as_handled()
		if button.button_index == MOUSE_BUTTON_LEFT \
				and button.pressed and _player.look_captured \
				and _tools.active_tool == "striker" \
				and not _hud.forge_panel.is_open():
			_work_striker()
			get_viewport().set_input_as_handled()
		# Left click grows/sets down while the ghost stands
		# (web builder click; E / USE is the same verb).
		if button.button_index == MOUSE_BUTTON_LEFT \
				and button.pressed and _player.look_captured \
				and not _hud.forge_panel.is_open() \
				and not _hud.base_panel.is_open() \
				and (_world.base_office.carrying()
					or _tools.active_tool == "builder"
					or (_tools.active_tool == "harvest_glove"
						and _blueprint_active())):
			_work_interact()
			get_viewport().set_input_as_handled()
		if button.pressed and button.ctrl_pressed \
				and button.button_index in [
					MOUSE_BUTTON_WHEEL_UP,
					MOUSE_BUTTON_WHEEL_DOWN]:
			var cycle_dir := 1
			if button.button_index == MOUSE_BUTTON_WHEEL_UP:
				cycle_dir = -1
			_cycle_left_hand(cycle_dir)
			get_viewport().set_input_as_handled()
		if button.pressed and not button.ctrl_pressed \
				and _tools.active_tool == "striker" \
				and button.button_index in [
					MOUSE_BUTTON_WHEEL_UP,
					MOUSE_BUTTON_WHEEL_DOWN]:
			_equipment.toggle_draw()
			_refresh_tools()
			get_viewport().set_input_as_handled()
		if button.pressed and not button.ctrl_pressed \
				and _tools.active_tool == "builder" \
				and button.button_index in [
					MOUSE_BUTTON_WHEEL_UP,
					MOUSE_BUTTON_WHEEL_DOWN]:
			var direction := 1
			if button.button_index == MOUSE_BUTTON_WHEEL_UP:
				direction = -1
			_cycle_blueprint(direction)
			get_viewport().set_input_as_handled()
		if button.pressed and not button.ctrl_pressed \
				and _tools.active_tool == "planter_trowel" \
				and button.button_index in [
					MOUSE_BUTTON_WHEEL_UP,
					MOUSE_BUTTON_WHEEL_DOWN]:
			var direction := 1
			if button.button_index == MOUSE_BUTTON_WHEEL_UP:
				direction = -1
			_tools.cycle_seed(_inventory, direction)
			_refresh_tools()
			get_viewport().set_input_as_handled()



# --- Base office wiring (slice 8 batch 5) ---
#
# Prompt priority: carry put-down, doorway, forge, base
# interactable / builder, then glove/tool. A plant never
# steals a portal; storage never steals a doorway.

## Camera aim on the player's story floor: the snapped
## story increment the player's floor seats on (Adam
## 2026-12-27; web ground ray shape). Touch fallback:
## a point in
## front, so USE can always place (desktop never the
## only path).
func _aim_point() -> Vector3:
	var camera := _player.camera()
	var origin := camera.global_position
	var direction := -camera.global_transform.basis.z
	var ground_y := 0.0
	if not _world.in_instance():
		ground_y = _world.ground_height_at_world(
			_player.global_position)
	var story := roundi((_player.global_position.y - ground_y)
		/ BioForgeStructures.STORY_HEIGHT)
	var floor_y := BioForgeStructures.seat_y_for_placement(
		ground_y, story)
	if direction.y < -0.05:
		var t := (floor_y - origin.y) / direction.y
		if t > 0.0 and t <= 12.0:
			var point := origin + direction * t
			if Vector2(point.x, point.z).distance_to(Vector2(
					_player.global_position.x,
					_player.global_position.z)) <= 7.5:
				if _world.in_instance():
					return Vector3(point.x, floor_y, point.z)
				return Vector3(point.x,
					BioForgeStructures.seat_y_for_placement(
						_world.ground_height_at_world(point),
						story),
					point.z)
	var forward := -_player.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var fallback := _player.global_position + forward * 2.2
	if _world.in_instance():
		return Vector3(fallback.x, floor_y, fallback.z)
	return Vector3(fallback.x,
		BioForgeStructures.seat_y_for_placement(
			_world.ground_height_at_world(fallback), story),
		fallback.z)


func _facing() -> Vector2:
	var forward := -_player.camera().global_transform.basis.z
	var flat := Vector2(forward.x, forward.z)
	if flat.length() < 0.01:
		var body := -_player.global_transform.basis.z
		flat = Vector2(body.x, body.z)
	return flat.normalized()


func _blueprint_active() -> bool:
	if _tools.active_tool == "builder":
		return true
	return _tools.active_tool == "harvest_glove" \
		and _world.base_office.is_hand_placeable(
			_world.base_office.selected_blueprint)


func _ground_verdict() -> Dictionary:
	return _world.base_office.ground_verdict(
		_world.base_office.selected_blueprint,
		_aim_point(), _facing(), _inventory)


func _poll_prompt() -> void:
	_doorway = {}
	_forge_target = {}
	_harvest_target = {}
	_tool_target = {}
	_base_target = {}
	_builder_special = {}
	var label := ""
	if _world.base_office.carrying():
		var verdict := _world.base_office.carry_verdict(
			_aim_point(), _facing())
		var entity: Dictionary = _world.base_office.carry["entity"]
		var item_name := String(BioForgeItemData.def_of(
			String(entity["type"])).get("name", entity["type"]))
		label = "E — Set down the " + item_name
		if not bool(verdict.get("ghost_valid", false)):
			label += " (" + String(verdict.get("reason", "")) + ")"
		_hud.set_prompt(label)
		_update_stance_hint()
		return
	_doorway = _world.nearest_doorway(_player.global_position)
	if _doorway.is_empty():
		_forge_target = _world.nearest_forge(
			_player.global_position)
	if _doorway.is_empty() and _forge_target.is_empty():
		_base_target = _world.base_office.nearest_interactable(
			_player.global_position, _tools.active_tool)
		if _tools.active_tool == "harvest_glove":
			_harvest_target = _world.nearest_harvestable(
				_player.global_position)
		if _tools.active_tool == "striker":
			var weapon := _equipment.drawn_weapon(_inventory)
			if not weapon.is_empty():
				_tool_target = _world.tool_office.striker_target(
					_player.global_position, weapon)
		if _tools.active_tool not in ["harvest_glove", "striker",
				"builder"]:
			_tool_target = _world.tool_office.nearest_tool_target(
				_player.global_position, _tools.active_tool)
		if _tools.active_tool == "builder":
			var camera := _player.camera()
			_builder_special = _world.base_office.builder_target(
				_player.global_position, camera.global_position,
				-camera.global_transform.basis.z, _facing(),
				_inventory)
	label = String(_doorway.get("label", ""))
	if label.is_empty():
		label = String(_forge_target.get("label", ""))
	if label.is_empty() and not _base_target.is_empty():
		# A close plant keeps the glove; storage a step
		# farther does not steal the harvest.
		var harvest_wins := not _harvest_target.is_empty() \
			and float(_base_target.get("distance", 99.0)) > 1.6
		if not harvest_wins:
			label = String(_base_target.get("label", ""))
	if label.is_empty() and _tools.active_tool == "builder":
		if not _builder_special.is_empty():
			label = String(_builder_special.get("label", ""))
		if label.is_empty():
			var verdict := _ground_verdict()
			var item_name := String(BioForgeItemData.def_of(
				_world.base_office.selected_blueprint)
				.get("name", ""))
			label = "E — Grow " + item_name
			if BioForgeHandOffice.is_dial_type(
					_world.base_office.selected_blueprint):
				# Placement preview teaches the dial
				# before commit, refusal included.
				label += " · " + BioForgeHandOffice \
					.preview_text(
						_world.base_office.selected_blueprint)
			if _world.base_office.selected_blueprint \
					== BioForgePenOffice.PEN_TYPE:
				# Placement preview teaches (Adam's UI
				# law): the yard this pen would join,
				# and what it would hold, before commit.
				label += " · " + _world.pen_office \
					.preview_text(Vector2(
						verdict["world_position"].x,
						verdict["world_position"].z))
			if not bool(verdict.get("ghost_valid", false)):
				label += " (" + String(
					verdict.get("reason", "")) + ")"
	if label.is_empty() and _blueprint_active() \
			and _tools.active_tool == "harvest_glove" \
			and _inventory.has(
				_world.base_office.selected_blueprint):
		var verdict := _ground_verdict()
		if bool(verdict.get("ghost_valid", false)):
			var item_name := String(BioForgeItemData.def_of(
				_world.base_office.selected_blueprint)
				.get("name", ""))
			label = "E — Set down " + item_name + " (by hand)"
	if label.is_empty():
		label = String(_harvest_target.get("label", ""))
	if label.is_empty():
		label = String(_tool_target.get("label", ""))
	if _hud.forge_panel.is_open() or _hud.base_panel.is_open():
		label = ""
	_hud.set_prompt(label)
	_update_stance_hint()
	_refresh_blueprint()


## Ghost follows the same verdict the click will use.
func _update_ghost() -> void:
	if _hud.forge_panel.is_open() or _hud.base_panel.is_open():
		_world.clear_ghost()
		return
	if _world.base_office.carrying():
		var carry_result := _world.base_office.carry_verdict(
			_aim_point(), _facing())
		var entity: Dictionary = _world.base_office.carry["entity"]
		_world.set_ghost(String(entity["type"]),
			carry_result["world_position"],
			float(carry_result["rotation"]),
			bool(carry_result["ghost_valid"]))
		return
	if not _blueprint_active():
		_world.clear_ghost()
		return
	if _tools.active_tool == "builder" \
			and not _builder_special.is_empty():
		var spot: Dictionary = _builder_special["spot"]
		_world.set_ghost(
			_world.base_office.selected_blueprint,
			spot["world_position"], float(spot["rotation"]),
			bool(_builder_special["ghost_valid"]))
		return
	var verdict := _ground_verdict()
	var rings: Array = []
	if _world.base_office.selected_blueprint \
			== BioForgePenOffice.PEN_TYPE:
		rings = _world.pen_office.preview_join_centers(
			Vector2(verdict["world_position"].x,
				verdict["world_position"].z))
	_world.set_ghost(_world.base_office.selected_blueprint,
		verdict["world_position"], float(verdict["rotation"]),
		bool(verdict["ghost_valid"]), rings)


func _refresh_blueprint() -> void:
	var type := _world.base_office.selected_blueprint
	var item_name := String(BioForgeItemData.def_of(type)
		.get("name", type))
	var text := "Blueprint: " + item_name + " ×" \
		+ str(_inventory.count_of(type))
	if _tools.active_tool == "harvest_glove" \
			and _world.base_office.is_hand_placeable(type):
		text += " · by hand"
	_hud.set_blueprint(text, _blueprint_active()
		and not _world.base_office.carrying())


func _refresh_carry() -> void:
	if not _world.base_office.carrying():
		_hud.set_carry("")
		return
	var entity: Dictionary = _world.base_office.carry["entity"]
	var item_name := String(BioForgeItemData.def_of(
		String(entity["type"])).get("name", entity["type"]))
	_hud.set_carry("Carrying the " + item_name
		+ " — E sets it down")


func _cycle_blueprint(direction: int) -> void:
	if _world.base_office.carrying():
		return
	_world.base_office.cycle_blueprint(direction)
	_refresh_blueprint()
	_refresh_tools()


## Blueprint select (forge/pouch click, web law): load
## the builder, or the glove for hand-placeables.
func _select_blueprint(item_id: String) -> void:
	if _world.base_office.carrying():
		return
	if not _world.base_office.select_blueprint(item_id):
		_hud.set_status("No Blueprint — " + item_id
			+ " is not a grown structure.")
		return
	if _hud.forge_panel.is_open():
		_hud.forge_panel.close()
	var item_name := String(BioForgeItemData.def_of(item_id)
		.get("name", item_id))
	if _tools.unlocked(_inventory).has("builder"):
		_tools.select("builder", _inventory)
		_hud.set_status("Blueprint Loaded — " + item_name
			+ " on the Bio-Builder. Aim the ghost, E grows it.")
	if not _tools.unlocked(_inventory).has("builder"):
		if _world.base_office.is_hand_placeable(item_id):
			_tools.select("harvest_glove", _inventory)
			_hud.set_status("Blueprint Loaded — " + item_name
				+ " sets down by hand, no builder needed.")
		if not _world.base_office.is_hand_placeable(item_id):
			_hud.set_status("Blueprint Loaded — " + item_name
				+ " waits for the Bio-Builder module.")
	_refresh_blueprint()
	_refresh_tools()


func _place_blueprint() -> void:
	var result := _world.base_office.place_selected(
		_inventory, _aim_point(), _player.global_position,
		_facing(), _builder_special)
	if bool(result.get("ok", false)):
		_audio.verbs.play("build_place")
		_asks.record_event("build", {
			"itemId": String(result["structure"]["type"])},
			_now_ms())
		var coords: Vector2i = result["record"]["data"]["coords"]
		_coop_broadcast("build_placed", {
			"structure": BioForgeParkedSnapshots
				.wire_structure(result["structure"]),
			"zoneCoords": [coords.x, coords.y],
		})
	_hud.set_status(String(result.get("title", "")) + " — "
		+ String(result.get("body", "")))
	_refresh_pouch()
	_refresh_blueprint()


func _put_down_carry() -> void:
	var result := _world.base_office.put_down_carry(
		_aim_point(), _facing())
	if bool(result.get("ok", false)):
		_audio.verbs.play("build_place")
		if result.has("structure") and result.has("record"):
			var coords: Vector2i = \
				result["record"]["data"]["coords"]
			_coop_broadcast("build_placed", {
				"structure": BioForgeParkedSnapshots
					.wire_structure(result["structure"]),
				"zoneCoords": [coords.x, coords.y],
			})
	_hud.set_status(String(result.get("title", "")) + " — "
		+ String(result.get("body", "")))
	_refresh_carry()
	_refresh_blueprint()


func _cancel_carry() -> void:
	if not _world.base_office.carrying():
		return
	var result := _world.base_office.cancel_carry()
	_hud.set_status(String(result.get("title", "")) + " — "
		+ String(result.get("body", "")))
	_refresh_carry()
	_refresh_blueprint()


## Base interactable dispatch: panels open, immediate
## verbs work in place.
func _work_base_target() -> void:
	var verb := String(_base_target.get("verb", ""))
	if verb == "open_panel":
		_panel_target = _base_target
		_hud.base_panel.show_view(_world.base_office.panel_view(
			_panel_target, _inventory))
		_player.controls_locked = true
		_player.set_look_captured(false)
		_hud.set_prompt("")
		return
	var structure: Dictionary = _base_target["structure"]
	if verb == "sleep":
		if not BioForgeBaseOffice.is_sleep_hour(_sky.phase):
			_hud.set_status("Slumber Husk — Sleep comes at "
				+ "dusk or in the night. The husk waits, "
				+ "breathing slow.")
			return
		_sky.set_phase(BioForgeBaseOffice.SLUMBER_DAWN_PHASE)
		_player.stamina = BioForgePlayerController.MAX_STAMINA
		_hud.set_vitals(_player.health, _player.stamina)
		_hud.set_status("Slumber — You fold into the husk "
			+ "and the night passes over the camp. You wake "
			+ "at first light, stamina whole.")
		_update_zone_label(_zone_coords)
		return
	if verb == "dye":
		var result := _world.base_office.dye_banner(
			_base_target, _inventory)
		_hud.set_status(String(result["title"]) + " — "
			+ String(result["body"]))
		_refresh_pouch()
		return
	if verb == "tend_mound":
		var result := _world.base_office.tend_mound(
			_base_target, _inventory)
		for line: Array in result.get("lines", []):
			_collect(String(line[0]), int(line[1]),
				_player.global_position)
		_hud.set_status(String(result["title"]) + " — "
			+ String(result["body"]))
		_refresh_pouch()
		return
	if verb == "climb":
		var result := _world.base_office.climb_ladder(
			_base_target, _player.global_position,
			roundi((_player.global_position.y
				- BioForgeStructures.snapped_story_y(
					_world.ground_height_at_world(
						_player.global_position)))
				/ BioForgeStructures.STORY_HEIGHT))
		if not bool(result.get("ok", false)):
			_hud.set_status(String(result["title"]) + " — "
				+ String(result["body"]))
			return
		_player.teleport_to(result["position"],
			_player.rotation.y)
		_hud.set_status("Vine Ladder — Hand over hand, "
			+ "the grown rungs hold.")
		return
	if verb == "warm":
		_hud.set_status("Hearthpod — Warmth without flame. "
			+ "The pod breathes heat into your hands; camp "
			+ "feels like a place.")
		return
	if verb == "listen":
		_hud.set_status("Bone Chime Sentinel — Hollow straw "
			+ "on silk, still. It will ring if hunters "
			+ "cross within 25 m.")
		return
	if verb == "tunnel":
		# Parity fidelity: pairing derived, travel real.
		var coords: Vector2i = _base_target["record"]["data"]["coords"]
		var result := _world.travel_through_tunnel(
			structure, coords)
		_hud.set_status(String(result["title"]) + " — "
			+ String(result["body"]))
		if not bool(result.get("ok", false)):
			return
		_viewmodel.trigger_use()
		_player.instance_mode = false
		_player.teleport_to(result["spawn"],
			float(result["yaw"]))
		_zone_coords = result["coords"]
		_world.ensure_zones_around(_zone_coords)
		_world.set_difficulty(_world.difficulty, _zone_coords)
		_player.death_armed = _world.combat_armed
		_hud.tutorial_panel.note_fact("zoneCross")
		_update_zone_label(_zone_coords)
		_save_now()
		return
	if verb == "departure":
		_work_departure(structure)
		return
	if verb == "ruin_loot":
		_work_ruin_loot(structure)
		return
	if verb == "glyph":
		_work_glyph(structure)
		return


## The Departure roads, addressed in the world: ring,
## Presence, memorial, deep mouth, scar. Executors in
## the office decide; main voices and refreshes. The
## scar's choice opens the quest log's stance buttons.
func _work_departure(structure: Dictionary) -> void:
	var type := String(structure["type"])
	var result: Dictionary = {}
	if type == "portal_ring":
		result = _departure.address_portal(_inventory)
	if type == "the_presence":
		result = _departure.address_presence()
		_forge.finale_visit = _departure.finale_visit()
	if type == "deep_biotunnel_mouth":
		result = _departure.address_deep_tunnel()
	if type == "memorial":
		result = _departure.address_memorial(structure,
			_inventory,
			int(floor(_world.world_day_float())))
	if type == "the_scar":
		result = _departure.address_scar(_inventory)
	_refresh_pouch()
	_hud.set_status(String(result.get("title", "")) + " — "
		+ String(result.get("body", "")))
	if bool(result.get("choose_scar", false)):
		_scar_choice_pending = true
		_refresh_quests(false)
		_hud.quest_panel.open()
		_player.set_look_captured(false)
		return
	_refresh_quests(false)


## Ruin heart/cache (web useToolInteractions): the
## glove opens precursor work; other tools refuse.
## One-shot per entry — the structure is consumed.
func _work_ruin_loot(structure: Dictionary) -> void:
	var type := String(structure["type"])
	if _tools.active_tool != "harvest_glove":
		_hud.set_status("Precursor Work — It wants the "
			+ "harvest glove, gently. Other tools it "
			+ "refuses.")
		return
	var feature: Dictionary = structure.get("ruin_feature", {})
	var fate := String(feature.get("fate",
		BioForgeStructures.fate_for_world(_world.world_seed)))
	var lines: Array = []
	if type == "artifact_heart":
		lines = BioForgeDeparture.heart_loot(
			String(feature.get("tier", "")))
		_departure.note_heart()
	if type == "precursor_cache":
		lines = BioForgeDeparture.cache_loot(
			String(structure["id"]),
			String(feature.get("band", "shallow")))
	var names: Array[String] = []
	for line: Array in lines:
		_collect(String(line[0]), int(line[1]),
			_player.global_position)
		names.append(String(BioForgeItemData.def_of(
			String(line[0])).get("name", line[0]))
			+ " ×" + str(int(line[1])))
	_world.consume_structure(_base_target["record"], structure)
	_base_target = {}
	_hud.set_prompt("")
	_audio.verbs.play("harvest")
	if type == "artifact_heart":
		_hud.set_status("The Heart — "
			+ BioForgeDeparture.lore_line(fate, "heart")
			+ " (" + ", ".join(names) + ")")
	else:
		_hud.set_status("Precursor Cache — "
			+ ", ".join(names)
			+ ", kept all this time for whoever came.")
	_refresh_quests(true)


## Glyphs read repeatably; the distinct ruin counts
## once toward glyphRuins. A Glyph Lens reads the
## deep line first (web); without one, band decides.
func _work_glyph(structure: Dictionary) -> void:
	var feature: Dictionary = structure.get("ruin_feature", {})
	var fate := String(feature.get("fate",
		BioForgeStructures.fate_for_world(_world.world_seed)))
	var band := String(feature.get("band", "shallow"))
	if _inventory.has("glyph_lens"):
		band = "deep"
	_departure.note_glyph_read(_world.instance_id())
	_hud.set_status("Glyph — "
		+ BioForgeDeparture.lore_line(fate, band))
	_refresh_quests(false)


func _refresh_base_panel() -> void:
	if _panel_target.is_empty():
		return
	_hud.base_panel.show_view(_world.base_office.panel_view(
		_panel_target, _inventory))


func _on_base_panel_closed() -> void:
	_panel_target = {}
	_release_target = {}
	if _started and not _modal_dialog_open():
		_player.controls_locked = false


func _on_base_line(action: String, item_id: String) -> void:
	if action in ["release_confirm", "release_cancel"]:
		_answer_release(action == "release_confirm")
		return
	if _panel_target.is_empty():
		return
	var result: Dictionary = {}
	var workers := {
		"deposit": func() -> Dictionary:
			return _world.base_office.deposit(
				_panel_target, item_id, _inventory),
		"withdraw": func() -> Dictionary:
			return _world.base_office.withdraw(
				_panel_target, item_id, _inventory),
		"plant": func() -> Dictionary:
			return _world.base_office.plant_in_planter(
				_panel_target, item_id, _inventory),
		"take_tenant": func() -> Dictionary:
			return _world.base_office.take_from_planter(
				_panel_target),
		"mount": func() -> Dictionary:
			return _world.base_office.mount_cap(
				_panel_target, item_id, _inventory),
		"unmount": func() -> Dictionary:
			return _world.base_office.unmount_cap(
				_panel_target, item_id),
		"vat_start": func() -> Dictionary:
			return _world.base_office.vat_start(
				_panel_target, item_id, _inventory),
		"vat_broth_load": func() -> Dictionary:
			return _world.base_office.vat_broth_load(
				_panel_target, item_id, _inventory),
		"vat_broth_remove": func() -> Dictionary:
			return _world.base_office.vat_broth_remove(
				_panel_target, _inventory),
		"pen_deposit": func() -> Dictionary:
			return _world.pen_office.deposit(
				_panel_target, _inventory, int(item_id)),
	}
	var worker: Callable = workers.get(action, Callable())
	if not worker.is_valid():
		return
	result = worker.call()
	for line: Array in result.get("lines", []):
		_collect(String(line[0]), int(line[1]),
			_player.global_position)
	if not String(result.get("title", "")).is_empty():
		_hud.set_status(String(result["title"]) + " — "
			+ String(result["body"]))
	if not String(result.get("extra_title", "")).is_empty():
		_hud.set_status(String(result["extra_title"]) + " — "
			+ String(result["extra_body"]))
	_refresh_pouch()
	_refresh_base_panel()


func _on_base_footer(action_id: String) -> void:
	if _panel_target.is_empty():
		return
	if action_id == "move":
		var lift_result := _world.base_office.lift_carry(
			_panel_target)
		_hud.base_panel.close()
		_hud.set_status(String(lift_result["title"]) + " — "
			+ String(lift_result["body"]))
		_refresh_carry()
		_refresh_blueprint()
		return
	var result: Dictionary = {}
	if action_id == "upgrade":
		result = _world.base_office.upgrade_storage(
			_panel_target, _inventory)
	if action_id == "feed_bin":
		result = _world.base_office.feed_wall_bin(
			_panel_target, _inventory)
	if action_id == "harvest_bin":
		result = _world.base_office.harvest_wall_bin(
			_panel_target)
	if action_id == "vat_upgrade":
		result = _world.base_office.vat_upgrade(
			_panel_target, _inventory)
	if action_id == "vat_hatch":
		result = _world.base_office.vat_hatch(_panel_target)
		if bool(result.get("ok", false)):
			_audio.verbs.play("tame")
	if action_id == "pen_deposit_all":
		result = _world.pen_office.deposit(
			_panel_target, _inventory, 0)
	for line: Array in result.get("lines", []):
		_collect(String(line[0]), int(line[1]),
			_player.global_position)
	if not String(result.get("title", "")).is_empty():
		_hud.set_status(String(result["title"]) + " — "
			+ String(result["body"]))
	_refresh_pouch()
	_refresh_base_panel()


## Solvent on a structure: reclaim ledger through the
## pouch, overflow at the feet (web law).
func _dissolve_target_structure() -> void:
	var gone: Dictionary = _tool_target.get("structure", {})
	var gone_record: Dictionary = _tool_target.get(
		"record", {})
	var result := _world.base_office.dissolve_structure(
		_tool_target)
	if bool(result.get("ok", false)) \
			and not gone.is_empty() \
			and not gone_record.is_empty():
		var coords: Vector2i = \
			gone_record["data"]["coords"]
		_coop_broadcast("build_removed", {
			"id": String(gone.get("id", "")),
			"playerPlaced": bool(
				gone.get("player_placed", false)),
			"zoneCoords": [coords.x, coords.y],
		})
	_tool_target = {}
	_hud.set_prompt("")
	if not bool(result.get("ok", false)):
		_hud.set_status(String(result.get("title", ""))
			+ " — " + String(result.get("body", "")))
		return
	_audio.verbs.play("solvent")
	var names: Array[String] = []
	for line: Array in result["lines"]:
		_collect(String(line[0]), int(line[1]),
			_player.global_position)
		names.append(String(BioForgeItemData.def_of(
			String(line[0])).get("name", line[0]))
			+ " ×" + str(int(line[1])))
	_hud.set_status("Dissolved — The " + String(result["name"])
		+ " returns to the pouch: " + ", ".join(names) + ".")
	_refresh_pouch()
	_refresh_blueprint()


## E / USE dispatch: doorway first, forge second, glove
## last (a plant never steals a portal or a workstation).
func _work_interact() -> void:
	if _hud.forge_panel.is_open() or _hud.base_panel.is_open():
		return
	if _world.base_office.carrying():
		_put_down_carry()
		return
	if not _doorway.is_empty():
		_work_doorway()
		return
	if not _forge_target.is_empty():
		_open_forge()
		return
	if not _base_target.is_empty():
		var harvest_wins := not _harvest_target.is_empty() \
			and float(_base_target.get("distance", 99.0)) > 1.6
		if not harvest_wins:
			_work_base_target()
			return
	if _tools.active_tool == "builder":
		_place_blueprint()
		return
	if _tools.active_tool == "harvest_glove" \
			and _blueprint_active() \
			and _inventory.has(
				_world.base_office.selected_blueprint) \
			and bool(_ground_verdict().get("ghost_valid", false)) \
			and (_harvest_target.is_empty()
				or float(_harvest_target.get(
					"distance", 0.0)) > 1.6):
		_place_blueprint()
		return
	if _tools.active_tool != "harvest_glove":
		_work_tool()
		return
	if _harvest_target.is_empty():
		return
	var harvested_id := String(_harvest_target.get(
		"plant", {}).get("entity", {}).get("id", ""))
	var harvested_coords: Vector2i = _harvest_target.get(
		"record", {}).get("data", {}).get(
		"coords", _zone_coords)
	_viewmodel.trigger_use()
	var result := _world.harvest_plant(_harvest_target, _sky.phase)
	_harvest_target = {}
	if bool(result.get("ok", false)) \
			and not harvested_id.is_empty():
		_coop_broadcast("flora_harvested", {
			"floraId": harvested_id,
			"zoneCoords": [harvested_coords.x,
				harvested_coords.y],
		})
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
	_audio.verbs.play("harvest")
	_asks.record_event("harvest",
		{"flora": String(result.get("species", ""))},
		_now_ms())
	_hud.tutorial_panel.note_fact("harvest")
	# Used tier: learned by hand (Adam 2026-12-21).
	_tools.used[String(result.get("species", ""))] = true
	# The Codex page for it changes state with the hand.
	_hud.codex_panel.refresh(_tools.codex, _tools.used)
	_hud.set_status("Harvest Successful — Collected "
		+ ", ".join(names)
		+ " — gathered non-lethally; the plant stays rooted "
		+ "and regrows.")


## Select a gauntlet slot by index (keys 1-7 / touch
## tiles): locked slots refuse in the web's words.
func _select_tool_index(index: int) -> void:
	if _world.base_office.carrying():
		_hud.set_status("Hands Full — Set the carried "
			+ "structure down (or put it back) first.")
		return
	var tool_id := BioForgeTools.tool_at(index)
	if tool_id.is_empty():
		return
	# Re-tapping 7 swaps the striker draw (web); the touch
	# tile re-tap is the same verb.
	if tool_id == "striker" and _tools.active_tool == "striker":
		_equipment.toggle_draw()
		_refresh_tools()
		return
	var refusal := _tools.select(tool_id, _inventory)
	if not refusal.is_empty():
		_hud.set_status(String(refusal["title"]) + " — "
			+ String(refusal["body"]))
		return
	_tool_target = {}
	_harvest_target = {}
	_base_target = {}
	_builder_special = {}
	_refresh_tools()
	_refresh_blueprint()


## Hand-sensation toasts (Adam 2026-12-21): need
## moments the body can feel, retiring per module.
## Checked on tool refresh; each speaks once a world.
func _immersion_toast(need: String) -> void:
	var line := BioForgeImmersion.toast_for(
		need, _tools, _inventory, _tools.toasts_seen)
	if line.is_empty():
		return
	_tools.toasts_seen[need] = true
	_hud.show_toast(line)


## Garment failure (Adam 2026-12-21): when a grown
## piece answers a need, the Earth garment it replaces
## fails once, in words, no timer or checklist.
func _garment_fails(need: String) -> void:
	var line := BioForgeImmersion.fail_garment(
		need, _equipment.garments)
	if not line.is_empty():
		_hud.show_toast(line)


## Tool bar render: active lit, locked dimmed, readout
## names loaded stock or the seam batch.
func _refresh_tools() -> void:
	var unlocked_indices: Array = []
	var unlocked := _tools.unlocked(_inventory)
	for index in range(BioForgeTools.SLOTS.size()):
		if unlocked.has(BioForgeTools.tool_at(index)):
			unlocked_indices.append(index)
	var active_index := 0
	for index in range(BioForgeTools.SLOTS.size()):
		if BioForgeTools.tool_at(index) == _tools.active_tool:
			active_index = index
	var readout := BioForgeTools.tool_name(_tools.active_tool)
	if _tools.active_tool == "planter_trowel":
		var seed_id := _tools.loaded_seed(_inventory)
		var seed_name := "no planting stock"
		if not seed_id.is_empty():
			seed_name = String(BioForgeItemData.def_of(seed_id)
				.get("name", seed_id)) + " ×" \
				+ str(_inventory.count_of(seed_id))
		readout += " — seed: " + seed_name + " (wheel) · " \
			+ String(BioForgeItemData.def_of(
				_tools.selected_fertilizer_id).get(
					"name", _tools.selected_fertilizer_id)) \
			+ " loaded (↑/↓)"
	if _tools.active_tool == "striker":
		var weapon := _equipment.drawn_weapon(_inventory)
		if not weapon.is_empty():
			readout += " — " + String(BioForgeItemData.def_of(
				String(weapon["item_id"])).get(
					"name", weapon["item_id"])) \
				+ " (" + String(weapon["kind"]) + " drawn; " \
				+ "7/wheel swaps)"
	if _tools.active_tool == "taming_lure":
		readout += " — nectar ×" \
			+ str(_inventory.count_of("sweet_nectar")) \
			+ " (E offers / commands)"
	if _tools.active_tool == "builder":
		var type := _world.base_office.selected_blueprint
		readout += " — " + String(BioForgeItemData.def_of(type)
			.get("name", type)) + " ×" \
			+ str(_inventory.count_of(type)) \
			+ " (wheel/↑↓ cycles blueprint)"
	if _tools.active_tool == "harvest_glove" \
			and _blueprint_active():
		var type := _world.base_office.selected_blueprint
		readout += " — " + String(BioForgeItemData.def_of(type)
			.get("name", type)) + " sets down by hand"
	# Slot 7 wears the drawn weapon's face (web): target
	# for a ranged draw, dagger for close.
	var drawn := _equipment.drawn_weapon(_inventory)
	_hud.set_tools(active_index, unlocked_indices, readout,
		not drawn.is_empty()
		and String(drawn.get("kind", "")) == "ranged",
		_hud_tool_info(drawn))


## Descriptor + badge facts for the HUD (web HUD.tsx
## tileBadgeCount / descriptorExtra / tier line), read
## from live pouch counts at refresh time: anything a
## tool SPENDS shows how many are left — seed on the
## trowel, nectar on the lure, blueprint on the builder
## (and the glove while a hand-placeable is selected).
func _hud_tool_info(drawn: Dictionary) -> Dictionary:
	var blueprint := _world.base_office.selected_blueprint
	var blueprint_name := String(BioForgeItemData
		.def_of(blueprint).get("name", blueprint))
	var blueprint_count := _inventory.count_of(blueprint)
	var seed_id := _tools.loaded_seed(_inventory)
	var seed_name := String(BioForgeItemData.def_of(seed_id)
		.get("name", seed_id)) if not seed_id.is_empty() \
		else "no planting stock"
	var fertilizer_name := String(BioForgeItemData
		.def_of(_tools.selected_fertilizer_id)
		.get("name", _tools.selected_fertilizer_id))
	var badges := {
		2: _inventory.count_of(seed_id) \
			if not seed_id.is_empty() else 0,
		4: _inventory.count_of("sweet_nectar"),
		5: blueprint_count,
	}
	var extras := {
		2: "Selected Planting: " + seed_name + " — ×" \
			+ str(badges[2]) + " · Loaded Fertilizer: " \
			+ fertilizer_name + " — ×" + str(_inventory
				.count_of(_tools.selected_fertilizer_id)),
		4: "Bait: Sweet Nectar ×" \
			+ str(_inventory.count_of("sweet_nectar")) \
			+ " · Carapace Scale ×" \
			+ str(_inventory.count_of("carapace_scale")),
		5: "Selected Blueprint: " + blueprint_name \
			+ " — ×" + str(blueprint_count) + " in pouch",
	}
	if _world.base_office.is_hand_placeable(blueprint):
		badges[0] = blueprint_count
		extras[0] = "Selected Blueprint: " + blueprint_name \
			+ " — ×" + str(blueprint_count) \
			+ " in pouch · Click the ground to set it " \
			+ "down by hand"
	var tiers := {}
	for index in range(BioForgeTools.SLOTS.size()):
		var module_id := String(BioForgeTools.SLOTS[index][2])
		if not module_id.is_empty() \
				and _inventory.has(module_id):
			tiers[index] = "Gauntlet module · Tier 1"
	var info := {"badges": badges, "extras": extras,
		"tiers": tiers}
	# Immersion: wake order + need keys for the hotbar.
	var visible_order: Array = []
	var keys := {}
	for tool_id: String in BioForgeImmersion.visible_tools(
			_tools, _inventory):
		for index in range(BioForgeTools.SLOTS.size()):
			if BioForgeTools.tool_at(index) == tool_id:
				visible_order.append(index)
				keys[index] = BioForgeImmersion.key_for(
					tool_id, _tools, _inventory)
	# Need moments, felt not listed: seed in hand with
	# no planter, unnamed life near with no scanner.
	if not _inventory.has("gauntlet_planter_module") \
			and not _tools.seed_stock(_inventory).is_empty():
		_immersion_toast("planter")
	if not _harvest_target.is_empty():
		_immersion_toast("scanner")
	# Garments fail when the grown answer exists.
	if _inventory.has("gauntlet_scanner_module"):
		_garment_fails("know")
	if _inventory.has("quicksteps"):
		_garment_fails("move")
	if not _equipment.held_shield().is_empty():
		_garment_fails("ward")
	info["visible_order"] = visible_order
	info["keys"] = keys
	# Hand-name knowing state for harvest labels.
	_world.knowing_codex = _tools.codex
	_world.knowing_used = _tools.used
	_world.scanner_owned = _inventory.has(
		"gauntlet_scanner_module")
	if not drawn.is_empty():
		var weapon_name := String(BioForgeItemData
			.def_of(String(drawn["item_id"]))
			.get("name", drawn["item_id"]))
		info["striker_label"] = weapon_name
		info["striker_desc"] = "In hand: " + weapon_name \
			+ " (" + String(drawn["kind"]) \
			+ ") — tap 7 or scroll to swap the draw"
	return info


## Work the active non-glove tool on its target. Scanner
## logs the codex; trowel fertilizes or plants; solvent
## dissolves flora/fauna; striker strikes (batch 4);
## lure offers/commands (batch 6); builder places.
func _work_tool() -> void:
	_viewmodel.trigger_use()
	var tool_id := _tools.active_tool
	if tool_id == "striker":
		_work_striker()
		return
	if tool_id == "builder":
		_place_blueprint()
		return
	if tool_id == "taming_lure":
		_work_lure()
		return
	if _tool_target.is_empty():
		if tool_id == "planter_trowel":
			_plant_loaded_seed()
		return
	var kind := String(_tool_target.get("kind", ""))
	if tool_id == "bio_scanner":
		_scan_target(kind)
		return
	if tool_id == "planter_trowel":
		if kind == "flora":
			_apply_fertilizer()
			return
		_plant_loaded_seed()
		return
	if tool_id == "solvent_sprayer":
		if kind == "flora":
			_dissolve_target_plant()
			return
		if kind == "fauna":
			_dissolve_target_creature()
			return
		if kind == "structure":
			_dissolve_target_structure()
			return


## The lure (batch 6): offer to the wild, command the
## bonded, ask before release. Touch parity is structural:
## E / USE and the tap target are the same verb, and the
## release confirm is real Buttons in the base panel.
func _work_lure() -> void:
	# The pacify door (web): a mouth-vine fed Sweet
	# Nectar goes slack for a minute.
	if not _tool_target.is_empty() and String(
			_tool_target.get("kind", "")) == "flora":
		if not _inventory.has("sweet_nectar"):
			_hud.set_status("Mouth-Vine — It tenses at "
				+ "your ankles. Sweet Nectar would slacken "
				+ "it; your pouch holds none.")
			return
		_inventory.deduct("sweet_nectar", 1)
		_world.pacify_plant(_tool_target["plant"])
		_viewmodel.trigger_use()
		_audio.verbs.play("tame")
		_refresh_pouch()
		_refresh_tools()
		_hud.set_status("Mouth-Vine Fed — The jaws go "
			+ "slack around the sweetness. A minute of "
			+ "safe ankles; take your time.")
		return
	if _tool_target.is_empty() \
			or String(_tool_target.get("kind", "")) != "fauna":
		_hud.set_status("Taming Lure — No creature in reach. "
			+ "Bring the offering to the animal, not the air.")
		return
	var tame_entity: Dictionary = _tool_target.get(
		"creature", {}).get("entity", {})
	var result := _world.companion_office.offer(
		_tool_target, _inventory)
	_refresh_pouch()
	_refresh_tools()
	if bool(result.get("release_confirm", false)):
		_release_target = _tool_target
		_hud.base_panel.show_view({
			"title": "RELEASE",
			"subtitle": String(result["body"]),
			"sections": [{"heading": "The bond", "lines": [
				{"text": "KEEP — "
					+ String(result.get("pet_name", ""))
					+ " stays yours",
					"action": "release_cancel", "item_id": "",
					"disabled": false},
				{"text": "RELEASE — back to the wild, "
					+ "keeping its name",
					"action": "release_confirm", "item_id": "",
					"disabled": false},
			]}],
			"actions": [],
			"footer": "Release always asks first. Winning it again means a lure and luck, like any stranger.",
		})
		_player.controls_locked = true
		_player.set_look_captured(false)
		_hud.set_prompt("")
		return
	if String(result["title"]) in [
			"Companion Domesticated!",
			"Apex Guardian Tamed!", "Tenancy Agreed"]:
		_audio.verbs.play("tame")
		var tamed_species := String(
			tame_entity.get("species", ""))
		_asks.record_event("tame",
			{"species": tamed_species}, _now_ms())
		var bonded: Dictionary = _asks.state["memory"]["bonded"]
		bonded[tamed_species] = int(
			bonded.get(tamed_species, 0)) + 1
		_coop_broadcast("fauna_tamed", {
			"faunaId": String(tame_entity.get("id", "")),
			"customName": String(
				tame_entity.get("custom_name", "")),
			"tamedBy": _presence.local_name,
		})
	_hud.set_status(String(result["title"]) + " — "
		+ String(result["body"]))


func _answer_release(confirmed: bool) -> void:
	if _release_target.is_empty():
		_hud.base_panel.close()
		return
	# Capture who is leaving before the target clears:
	# a released creature settles by name (Asks S4).
	var released: Dictionary = _release_target.get(
		"creature", {}).get("entity", {})
	var result: Dictionary
	if confirmed:
		result = _world.companion_office.confirm_release(
			_release_target)
		if bool(result.get("ok", true)) \
				and not released.is_empty():
			_asks.settle_released(_world.world_seed,
				_zone_coords,
				String(released.get("species", "")),
				_asks.game_day(_now_ms()),
				String(released.get("custom_name", "")))
	if not confirmed:
		result = _world.companion_office.cancel_release(
			_release_target)
	_release_target = {}
	_hud.base_panel.close()
	_hud.set_status(String(result["title"]) + " — "
		+ String(result["body"]))


func _scan_target(kind: String) -> void:
	if kind == "ground":
		_hud.set_status("Ground Scanned — Subterranean "
			+ "mycelium detected. Suitable for cultivation.")
		return
	var species_key := ""
	if kind == "flora":
		species_key = String(_tool_target["plant"]["species"])
	if kind == "fauna":
		species_key = String(_tool_target["creature"]["species"])
	if kind == "structure":
		species_key = String(_tool_target["structure"]["type"])
	_audio.verbs.play("scan")
	# Witnessing is scanning (web writer): species
	# only — a structure scan witnesses nothing.
	if kind in ["flora", "fauna"]:
		_asks.record_event("witness",
			{"species": species_key}, _now_ms())
	var count := _tools.record_scan(species_key)
	var display := species_key.replace("_", " ").to_upper()
	var note := ""
	if count == 1:
		note = " First discovery."
	_hud.codex_panel.refresh(_tools.codex, _tools.used)
	_hud.set_status("Bio-Scanner Logged — Discovered "
		+ "genetic traits for " + display
		+ ". Added to Codex [C]." + note)


func _apply_fertilizer() -> void:
	var loaded_id := _tools.selected_fertilizer_id
	var loaded_kind := "growth"
	if loaded_id == "yield_fertilizer":
		loaded_kind = "yield"
	var plant: Dictionary = _tool_target["plant"]
	var species := String(plant["species"])
	if _inventory.has(loaded_id):
		_inventory.deduct(loaded_id, 1)
		_world.tool_office.fertilize_plant(plant, loaded_kind)
		_audio.verbs.play("fertilize")
		_refresh_pouch()
		_refresh_tools()
		if species == "heartbloom":
			_hud.set_status("The Valley Eats — The heartbloom "
				+ "folds around the offering and the whole "
				+ "valley seems to exhale.")
			return
		if loaded_kind == "growth":
			_hud.set_status("Growth Fertilizer Applied — "
				+ "Growth boosted for 30 seconds. Reapply "
				+ "to keep it surging.")
			return
		_hud.set_status("Yield Fertilizer Applied — Enhanced "
			+ "material yield and triggered rare bio-traits.")
		return
	var other_id := "yield_fertilizer"
	if loaded_id == "yield_fertilizer":
		other_id = "growth_fertilizer"
	if _inventory.has(other_id):
		_hud.set_status("Loaded Fertilizer Missing — "
			+ String(BioForgeItemData.def_of(loaded_id)
				.get("name", loaded_id))
			+ " is in the trowel but your pouch has none — "
			+ "press ↑ / ↓ to load "
			+ String(BioForgeItemData.def_of(other_id)
				.get("name", other_id)) + " instead.")
		return
	_hud.set_status("No Fertilizer in Pouch — Craft Growth "
		+ "Fertilizer (Compost + Bio-Pellets) in the "
		+ "Bio-Forge [B].")


func _plant_loaded_seed() -> void:
	var seed_id := _tools.loaded_seed(_inventory)
	if seed_id.is_empty():
		_hud.set_status("Nothing to Plant — That isn't "
			+ "planting stock — cycle the trowel to a seed "
			+ "or a plantable piece.")
		return
	var species := BioForgeTools.species_for_seed(
		seed_id, _world.instance_kind_name())
	var result := _world.tool_office.plant_seed_at(
		_player.global_position, seed_id, species)
	if not bool(result.get("ok", false)):
		_hud.set_status(String(result.get("title", ""))
			+ " — " + String(result.get("body", "")))
		return
	_inventory.deduct(seed_id, 1)
	_audio.verbs.play("fertilize")
	_asks.record_event("plant", {"flora": species},
		_now_ms())
	_refresh_pouch()
	_refresh_tools()
	if _world.instance_kind_name() == "cavern":
		_hud.set_status("Cave Spore Planted — Glow fungus "
			+ "takes hold in the cavern dark. This cave "
			+ "will remember it — your plantings stay "
			+ "planted here.")
		return
	_hud.set_status("Spore Planted — Successfully "
		+ "cultivated " + String(BioForgeItemData
			.def_of(seed_id).get("name", seed_id))
		+ ". Water with fertilizer to accelerate!")


func _dissolve_target_plant() -> void:
	var result := _world.tool_office.dissolve_plant(_tool_target)
	_tool_target = {}
	_hud.set_prompt("")
	if result.is_empty():
		return
	var names: Array[String] = []
	for line: Array in result["collected"]:
		_collect(String(line[0]), int(line[1]),
			result["position"])
		names.append(String(BioForgeItemData
			.def_of(String(line[0])).get("name", line[0]))
			+ " ×" + str(int(line[1])))
	_audio.verbs.play("solvent")
	var body := String(result["body"])
	if not names.is_empty():
		body += " (" + ", ".join(names) + ")"
	_hud.set_status(String(result["title"]) + " — " + body)
	_refresh_tools()


func _dissolve_target_creature() -> void:
	var creature: Dictionary = _tool_target["creature"]
	var creature_name := String(creature["entity"].get(
		"name", String(creature["species"])))
	if bool(creature["entity"].get("is_tamed", false)):
		_hud.set_status("Companion — " + creature_name
			+ " trusts you — your solvent stays its hand. "
			+ "Your tools never harm your own.")
		return
	_audio.verbs.play("solvent")
	if _world.tool_office.apply_dissolve(creature):
		_hud.set_status("Solvent Sprayer — The enzyme takes "
			+ "hold of " + creature_name + "; it flees while it works.")
		return
	# Peaceful default (modes unbuilt): web stamps nothing.
	_hud.set_status("Solvent Sprayer — The spray washes over "
		+ creature_name + " and does no harm. Peaceful country keeps "
		+ "its creatures.")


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
	# The hand fills itself the moment a piece is owned
	# (batch 4) — pickup, craft, any pouch change.
	_equipment.auto_fill(_inventory)
	var lines: Array = []
	for line: Array in _inventory.lines():
		lines.append([line[0], line[1],
			_equipment.state_word(String(line[0]), _inventory)])
	_hud.set_pouch(
		"Pouch — " + _inventory.tier_name()
			+ " · cap " + str(_inventory.stack_cap("resin_sap")),
		lines)
	# A crafted module unlocks its slot the moment it lands.
	_refresh_tools()
	_refresh_equipment()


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
	# Distinct ruins entered feed known goals; the
	# survey space changes with the instance.
	if _world.instance_kind() == "ruin":
		_departure.note_ruin_entered(_world.instance_id())
	_refresh_quests(false)


## One bite through the shield (web shared consumer):
## frontal braced = 0 + stamina pay or guard break,
## passive blunt halves, graft reflect + Spore Answer
## counter-hit, remainder lands on health. Death (armed
## worlds only) respawns at the Refuge, pouch untouched.
func _resolve_player_hit(hit: Dictionary) -> void:
	if bool(hit.get("bypass_shield", false)):
		# Flora ankle bite (web): already past the shield;
		# health takes it directly, armed floor inside
		# take_damage, death respawns at the Refuge.
		var bite_name := String(hit["species"]).replace("_", " ")
		_hud.set_status("Bitten — the " + bite_name
			+ " lands " + str(int(round(float(hit["damage"]))))
			+ " harm at your ankle.")
		_audio.verbs.play("strike_hit")
		if _player.take_damage(float(hit["damage"])):
			_respawn_at_refuge()
		return
	var attacker_pos: Vector2 = hit["position"]
	var player_xz := Vector2(_player.global_position.x,
		_player.global_position.z)
	var delta := attacker_pos - player_xz
	var attacker_angle := atan2(delta.x, delta.y)
	var outcome := _equipment.resolve_strike(
		float(hit["damage"]), attacker_angle,
		_player.facing_angle(), String(hit["attacker_id"]),
		func(amount: float) -> bool:
			return _player.spend_stamina(amount))
	for effect: Dictionary in outcome.get("effects", []):
		if String(effect.get("kind", "")) == "hit":
			_world.harm_creature_by_id(
				String(effect.get("target_id", "")),
				float(effect.get("damage", 0.0)),
				float(effect.get("flinch", 0.0)))
		if String(effect.get("kind", "")) == "burst":
			var grafted := bool(effect.get("grafted", false))
			_world.spore_burst_around(player_xz,
				BioForgeEquipment.SPORE_RADIUS,
				4.0 if grafted else 0.0,
				BioForgeEquipment.SPORE_STAGGER_SECONDS)
	var final_damage := float(outcome.get("final_damage", 0.0))
	var species_name := String(hit["species"]).replace("_", " ")
	if outcome.has("guard_broken"):
		var note: Dictionary = outcome["guard_broken"]
		_hud.set_status(String(note["title"]) + " — "
			+ String(note["body"]))
		_refresh_equipment()
	if final_damage <= 0.0:
		_hud.set_status("Blocked — the " + species_name
			+ " breaks on your shield.")
		_audio.verbs.play("strike_hit")
		return
	_hud.set_status("Bitten — the " + species_name + " lands "
		+ str(int(round(final_damage))) + " harm.")
	_audio.verbs.play("strike_hit")
	if _player.take_damage(final_damage):
		_respawn_at_refuge()


## Death's answer (web respawnAtSpawn): wake at the
## Refuge heart, vitals restored, pouch untouched, law
## re-read (Refuge stands down in every world).
func _respawn_at_refuge() -> void:
	if not _started:
		return
	_player.instance_mode = false
	_player.teleport_to(_world.seated_world_position(
		Vector2(0.0, 6.0)), 0.0)
	_player.health = BioForgePlayerController.MAX_HEALTH
	_player.stamina = BioForgePlayerController.MAX_STAMINA
	_zone_coords = Vector2i.ZERO
	_world.ensure_zones_around(Vector2i.ZERO)
	_world.set_difficulty(_world.difficulty, Vector2i.ZERO)
	_player.death_armed = false
	_sky.clear_cavern_dark()
	_sky.clear_ruin_gloom()
	_hud.set_vitals(_player.health, _player.stamina)
	_update_zone_label(Vector2i.ZERO)
	_hud.set_status("Carried Home — the Refuge takes you in. "
		+ "Your pouch is untouched; the country beyond "
		+ "keeps its law.")
	_save_now()


func _on_player_zone_changed(coords: Vector2i) -> void:
	_zone_coords = coords
	if coords != Vector2i.ZERO:
		_hud.tutorial_panel.note_fact("zoneCross")
	_world.ensure_zones_around(coords)
	# Arming re-reads at every border: the Refuge stands
	# down, the country beyond it keeps the world's law.
	_world.set_difficulty(_world.difficulty, coords)
	_player.death_armed = _world.combat_armed
	_update_zone_label(coords)
	# Zone entry is a Director trigger (web): visit +
	# survey stamps land now, not a second later.
	if _started:
		_refresh_quests(true)


func _update_zone_label(coords: Vector2i) -> void:
	# The air follows the country: instances have no sky
	# to fall from, the surface wears its zone's weather
	# and family motes (world/weather_field.gd).
	_weather.set_indoors(_world.in_instance())
	if _world.in_instance():
		_light_pool.set_zone_mults(1.0, 1.0)
		var instance_label := _world.instance_stratum()
		if _world.instance_kind() == "cavern":
			instance_label += " · Depth " + str(_world.instance_depth())
		instance_label += " · Day " \
			+ str(int(floor(_world.world_day_float())) + 1) \
			+ " · " + BioForgeSky.clock_text(_sky.phase)
		_hud.set_zone_label(instance_label)
		return
	var data := _world.zone_data(coords)
	var variant_read: Dictionary = data.get("variant", {})
	var light_mults := BioForgeLightPool.variant_mults(
		String(variant_read.get("id", "")))
	_light_pool.set_zone_mults(
		float(light_mults[0]), float(light_mults[1]))
	var sky_read := BioForgeWorldGen.weather_sky_at(
		_world.world_seed, coords)
	_weather.set_country(String(sky_read["mode"]),
		float(sky_read["intensity"]),
		String(data.get("family", "")))
	var hybrid_read: Dictionary = data.get("hybrid", {})
	var biome_id := String(data.get("family", ""))
	if not hybrid_read.is_empty():
		biome_id += "|" + String(hybrid_read.get("secondary", ""))
	_sky.set_sky_zone(biome_id,
		int(BioForgeBiomeData.family(
			String(data.get("family", ""))).get("tier", 0)),
		BioForgeWorldGen.zone_hops(coords))
	var display := BioForgeWorldGen.display_coords(coords)
	# Helmet KNOW read tiers (web zoneHudLabels): no lens,
	# no name — the land keeps its secret until read.
	var tier := _equipment.read_tier(_inventory)
	var name_text := "Unidentified Country"
	var kind_text := "Zone Identifier not installed — " \
		+ "a helmet upgrade reads the land"
	if tier == 1:
		name_text = String(data["family_name"]) + " Country"
		kind_text = "Trail Lens read — the " \
			+ String(data["family_name"]) \
			+ " family; the variant stays the land's secret"
	if tier >= 2:
		name_text = String(data["name"])
		kind_text = String(data["kind_label"])
	var label := name_text + " · " + kind_text \
		+ " · Zone " + str(display.x) + ", " + str(display.y) \
		+ " · Day " + str(int(floor(_world.world_day_float())) + 1) \
		+ " · " + BioForgeSky.clock_text(_sky.phase)
	# The dial teaches on arrival (Player's Hand): its
	# state is readable, never a sneaky feature.
	var dial_line := BioForgeHandOffice.banner_line(
		_world.dial_at(coords))
	if not dial_line.is_empty():
		label += " · " + dial_line
	_hud.set_zone_label(label)


## Open/close the workstation (web B key / HUD button /
## E at a station). Opening releases mouse capture and
## rests movement keys; the world keeps living.
func _toggle_forge() -> void:
	if _hud.forge_panel.is_open():
		_hud.forge_panel.close()
		return
	if not _started or _world.base_office.carrying() \
			or _hud.base_panel.is_open():
		return
	_open_forge()


## Open/close the Codex (web C key / HUD button). Same
## panel mouse law as the forge: capture releases, the
## world keeps living, movement rests.
func _toggle_codex() -> void:
	if _hud.codex_panel.is_open():
		_hud.codex_panel.close()
		return
	if not _started or _hud.forge_panel.is_open() \
			or _hud.base_panel.is_open():
		return
	_hud.codex_panel.refresh(_tools.codex, _tools.used)
	_hud.codex_panel.open()
	_player.controls_locked = true
	_player.set_look_captured(false)
	_hud.set_prompt("")


func _on_codex_closed() -> void:
	if _started and not _modal_dialog_open():
		_player.controls_locked = false


## How to Play door (parity landing 1): HOW [?] / ? key.
## The card is non-modal — movement stays live so gated
## steps (harvest, zone cross) can be done with it up;
## opening releases mouse capture so buttons are tappable.
func _toggle_tutorial() -> void:
	if _hud.tutorial_panel.is_open():
		_hud.tutorial_panel.close()
		return
	if not _started:
		return
	_hud.tutorial_panel.open_help()
	_player.set_look_captured(false)


## Quests (parity landing 4): Q log, tracker card,
## latch-on-craft with the web's completion words.
## Old saves adopt silently — no toast parade.
func _quest_owned_extra() -> Array:
	var extra: Array = []
	if not _equipment.held_item_id.is_empty():
		extra.append(_equipment.held_item_id)
	return extra


func _zone_key(coords: Vector2i) -> String:
	return str(coords.x) + "," + str(coords.y)


## The Asks Back evaluation context: pouch, known-goal
## signals, standing zone, wall clock (web observer).
func _asks_ctx() -> Dictionary:
	return {
		"now_ms": _now_ms(),
		"worldSeed": _world.world_seed,
		"zoneKey": _zone_key(_zone_coords),
		"inventory": _inventory.counts(),
		"signals": _departure.signals(),
	}


## The observer (web App.tsx Asks observer): zone
## visit + survey space + weather stamps, country
## signals for known goals, Director on zone/day
## change only — never per frame. Runs on the same
## 1 s quest tick the making chain already rides.
func _asks_observe(notify: bool) -> void:
	if not _started or _meta.is_empty() or _guest_session:
		return
	var now := _now_ms()
	var day := _asks.game_day(now)
	var space := "zone:" + _zone_key(_zone_coords)
	if _world.in_instance():
		space = _world.instance_kind() + ":" \
			+ _world.instance_id()
	var director_due := day != _asks_day
	if space != _asks_space:
		_asks_space = space
		_asks.record_event("survey",
			{"spaceKey": space}, now)
		if not _world.in_instance():
			_asks.record_event("zoneVisit",
				{"zoneKey": _zone_key(_zone_coords)}, now)
			director_due = true
	if not _world.in_instance():
		var info := BioForgeWorldGen.zone_info(
			_world.world_seed, _zone_coords)
		var weather := String(info["weather"])
		if not weather.is_empty() and weather != "none":
			_asks.record_event("weather", {
				"zoneKey": _zone_key(_zone_coords),
				"weatherMode": weather}, now)
		var hybrid: Dictionary = info.get("hybrid", {})
		var tier := int(BioForgeBiomeData.family(
			String(info["family"])).get("tier", 0))
		_departure.note_country(String(info["family"]),
			not hybrid.is_empty(), tier >= 3)
	_asks_day = day
	if _departure.note_fragments(
			_inventory.count_of("aw_fragment")) and notify:
		var chapter := BioForgeDeparture.chapter_for(
			BioForgeStructures.fate_for_world(
				_world.world_seed))
		_hud.set_status("What Happened Here — "
			+ String(chapter["name"])
			+ ". The chapter is whole. Press Q to read "
			+ "it, and to learn your road.")
		_audio.verbs.play("strike_hit")
	if director_due and not _world.in_instance():
		var offers_before := (_asks.state["offers"] as Array).size()
		_asks.run_director(_world.world_seed,
			_zone_coords, now)
		if notify and (_asks.state["offers"] as Array).size() \
				> offers_before:
			var offer: Dictionary = \
				_asks.state["offers"][-1]
			_hud.set_status("The World Asks Back — "
				+ String(offer["title"]) + " ("
				+ String(offer["zoneName"])
				+ "). Press Q to answer.")
			_audio.verbs.play("tame")
	var outcome := _asks.evaluate(_asks_ctx())
	for item: Dictionary in outcome["grants"]:
		_collect(String(item["itemId"]),
			int(item["count"]), _player.global_position)
	if not notify:
		return
	for done: Dictionary in outcome["completed"]:
		_hud.set_status("Saga Complete — "
			+ String(done["title"]) + " ("
			+ String(done["zoneName"])
			+ "). The world pays its debts. [Q]")
		_audio.verbs.play("strike_hit")
	for adv: Dictionary in outcome["advanced"]:
		_hud.set_status(String(adv["title"]) + " — "
			+ String(adv["stepTitle"]) + ". [Q]")
	for dead: Dictionary in outcome["deadAnchors"]:
		_hud.set_status("The " + String(dead["name"])
			+ " in " + String(dead["zoneName"])
			+ " is dead. The saga ends; the echo remains. [Q]")


## Panel view data for sagas + Departure (seal-safe:
## road_view never names fate/family pre-discovery).
func _quest_extra() -> Dictionary:
	var ctx := _asks_ctx()
	var offers: Array = []
	for offer: Dictionary in _asks.state["offers"]:
		var view := offer.duplicate()
		view["can_accept"] = _asks.can_accept()
		offers.append(view)
	var active: Array = []
	var tracker: Dictionary = {}
	for inst: Dictionary in _asks.state["active"]:
		var steps: Array = inst["steps"]
		var current := clampi(int(inst["currentStep"]),
			0, steps.size() - 1)
		var step: Dictionary = steps[current]
		var entry := {
			"id": String(inst["id"]),
			"title": String(inst["title"]),
			"zoneName": String(inst["zoneName"]),
			"step_title": String(step["title"]),
			"step_text": String(step["text"]),
			"progress": _asks.progress_text(step, inst, ctx),
			"choices": _asks.choice_labels(inst, step),
		}
		active.append(entry)
		if String(_asks.state.get("tracked", "")) \
				== String(inst["id"]):
			tracker = {"id": String(inst["id"]),
				"title": String(inst["title"]),
				"body": String(step["title"]) + "\n"
					+ String(entry["progress"])}
	var fragments := _inventory.count_of("aw_fragment")
	var road := _departure.road_view(
		_world.world_seed, fragments)
	if tracker.is_empty() and String(
			_departure.state.get("trackedId", "")) \
			== "departure":
		var body := String(road.get("body", ""))
		if not bool(road.get("sealed", true)):
			body = String(road.get("todo", "")) + "\n" \
				+ String(road.get("progress", ""))
		tracker = {"id": "departure",
			"title": "The Departure — "
				+ String(road.get("title", "")),
			"body": body}
	return {
		"offers": offers, "active": active,
		"completed": _asks.state["completed"],
		"departure": road, "tracker": tracker,
		"scar_choice": _scar_choice_pending,
	}


func _refresh_quests(notify: bool) -> void:
	var counts := _inventory.counts()
	var extra := _quest_owned_extra()
	var newly := _quests.evaluate(counts, extra)
	if notify:
		for def: Dictionary in newly:
			_hud.set_status("Mini-Quest Complete — "
				+ String(def["title"])
				+ " — nicely done. Press Q for the "
				+ "quest list and what comes next.")
			_audio.verbs.play("strike_hit")
	_asks_observe(notify)
	_hud.quest_panel.refresh(
		_quests.views(counts, extra),
		_quests.tracked(counts, extra), _quests.show_hud,
		_quest_extra())


func _toggle_quests() -> void:
	if _hud.quest_panel.is_open():
		_hud.quest_panel.close()
		return
	if not _started:
		return
	_refresh_quests(false)
	_hud.quest_panel.open()
	_hud.tutorial_panel.note_fact("openQuests")
	_player.controls_locked = true
	_player.set_look_captured(false)


## Quest log and co-op panel share this door: closing
## either hands the look back only when no other dialog
## still needs the mouse.
func _on_quest_closed() -> void:
	if _started and not _modal_dialog_open():
		_player.controls_locked = false
	if _started and not _any_dialog_open():
		_player.set_look_captured(true)


func _on_quest_track(quest_id: String) -> void:
	_quests.track(quest_id)
	_asks.track_saga("")
	_departure.state["trackedId"] = ""
	_refresh_quests(false)


func _on_quest_dismiss(quest_id: String) -> void:
	# The tracker card serves three lines; resting it
	# unpins whichever line was standing.
	if quest_id == "departure":
		_departure.state["trackedId"] = ""
	elif quest_id.begins_with("q_dyn_"):
		_asks.track_saga("")
	else:
		_quests.dismiss(quest_id)
	_refresh_quests(false)
	_hud.set_status("Tracker resting — track it again "
		+ "from the quest log [Q] to wake it.")


func _on_saga_accept(saga_id: String) -> void:
	if _asks.accept_offer(saga_id, _now_ms()):
		_asks.track_saga(saga_id)
		_departure.state["trackedId"] = ""
		_hud.set_status("Saga Accepted — the world "
			+ "will hold you to it. [Q]")
	_refresh_quests(false)


func _on_saga_track(saga_id: String) -> void:
	_asks.track_saga(saga_id)
	_departure.state["trackedId"] = ""
	_refresh_quests(false)


func _on_saga_choice(saga_id: String, option: String) -> void:
	if _asks.record_choice(saga_id, option, _now_ms()):
		_hud.set_status("Chosen — the zone will keep "
			+ "the score. [Q]")
	_refresh_quests(true)


func _on_line_track(line_id: String) -> void:
	_departure.state["trackedId"] = line_id
	_asks.track_saga("")
	_refresh_quests(false)


## The scar's stance, chosen in the log (web modal):
## latches once, ever; then the scar is addressed
## again in the world to walk the road.
func _on_scar_motive(motive: String) -> void:
	if _departure.choose_motive(motive):
		_scar_choice_pending = false
		_hud.set_status("The scar remembers: " + motive
			+ ". Address it again when you are ready.")
	_refresh_quests(false)


func _on_quest_show_hud(show_hud: bool) -> void:
	_quests.show_hud = show_hud
	_refresh_quests(false)


## Shared co-op (parity landing 6): room codes over
## the web relay. The host's world is the shared
## world; guests adopt it from world_sync.
func _toggle_online() -> void:
	if _hud.multiplayer_panel.is_open():
		_hud.multiplayer_panel.close()
		return
	if not _started:
		return
	_hud.multiplayer_panel.open()
	_player.controls_locked = true
	_player.set_look_captured(false)


func _on_presence_status(text: String) -> void:
	_hud.multiplayer_panel.set_status(text)
	_hud.set_status(text)


func _on_host_law(seed_text: String,
		difficulty: String) -> void:
	var law := "Host law — seed " + seed_text \
		+ ", difficulty " + difficulty \
		+ ". The host's save decides for everyone."
	_hud.multiplayer_panel.set_law(law)
	_hud.set_status(law)


func _on_host_requested(peer_name: String,
		room_code: String) -> void:
	if _meta.is_empty():
		_hud.multiplayer_panel.set_status(
			"Pick or grow a world first — the host's "
			+ "world is the shared world.")
		return
	_presence.local_name = peer_name.strip_edges()
	var refusal := _presence.host_room(room_code,
		String(_meta.get("world_seed", "")),
		String(_meta.get("difficulty", "peaceful")))
	if not refusal.is_empty():
		_hud.multiplayer_panel.set_status(refusal)
		return
	_hud.multiplayer_panel.set_room_code(
		_presence.room_code)
	_hud.multiplayer_panel.set_law(
		"You are the host of room " + _presence.room_code
		+ " — your seed and difficulty are the law.")


func _on_join_requested(peer_name: String,
		room_code: String) -> void:
	if _meta.is_empty():
		_hud.multiplayer_panel.set_status(
			"Pick or grow a world first — your save "
			+ "waits untouched while you visit.")
		return
	_presence.local_name = peer_name.strip_edges()
	var refusal := _presence.join_room(room_code)
	if not refusal.is_empty():
		_hud.multiplayer_panel.set_status(refusal)


func _on_leave_requested() -> void:
	_presence.leave()
	if _guest_session:
		_guest_session = false
		if not _own_save_id.is_empty():
			_select_save(_own_save_id)
		_own_save_id = ""
	_hud.multiplayer_panel.set_status(
		"Offline. Solo naming and solo country, whole.")
	_hud.multiplayer_panel.set_law("")


## Host answers a newcomer with the shared world.
func _on_peer_joined(peer_id: String,
		_peer_name: String) -> void:
	if not _presence.is_host:
		return
	_presence.broadcast("world_sync", {
		"targetId": peer_id,
		"worldSeed": String(_meta.get("world_seed", "")),
		"difficulty": String(
			_meta.get("difficulty", "peaceful")),
		"dayNightCycle": _sky.phase,
		"zone": [_zone_coords.x, _zone_coords.y],
		"hostPosition": [
			_player.global_position.x,
			_player.global_position.y,
			_player.global_position.z],
		"parked": _world.export_parked(),
	})


func _on_chat_submitted(text: String) -> void:
	if not _presence.connected:
		_hud.multiplayer_panel.set_status(
			"Join a room before chatting.")
		return
	_presence.send_chat(text)
	_hud.multiplayer_panel.append_chat(
		_presence.local_name, text,
		_presence.player_color)


func _on_chat_received(sender_name: String, text: String,
		color: String) -> void:
	_hud.multiplayer_panel.append_chat(
		sender_name, text, color)
	_hud.set_status(sender_name + ": " + text)


## Guest adoption: the host's seed deals the same
## country, the host's parked store carries their
## buildings and settled fauna, host difficulty is
## law. The guest's own save is never written while
## visiting (save suppression in _save_now).
func _on_world_sync(payload: Dictionary) -> void:
	if _presence.is_host:
		return
	var seed_text := String(payload.get("worldSeed", ""))
	if seed_text.is_empty():
		return
	if not _guest_session:
		_own_save_id = String(_meta.get("id", ""))
	_guest_session = true
	var zone_raw: Variant = payload.get("zone", [0, 0])
	var coords := Vector2i.ZERO
	if zone_raw is Array and zone_raw.size() >= 2:
		coords = Vector2i(int(zone_raw[0]),
			int(zone_raw[1]))
	_zone_coords = coords
	_world.adopt_world(seed_text,
		payload.get("parked", {}),
		"user://coop_guest.parked.json", coords)
	_world.set_difficulty(String(
		payload.get("difficulty", "peaceful")), coords)
	_player.death_armed = _world.combat_armed
	_sky.set_phase(float(
		payload.get("dayNightCycle", _sky.phase)))
	_sky.set_sky_world(_world.world_seed)
	_sky.set_world_day_float(_world.world_day_float())
	var host_pos: Variant = payload.get(
		"hostPosition", [])
	if host_pos is Array and host_pos.size() >= 3:
		_player.instance_mode = false
		_player.teleport_to(Vector3(
			float(host_pos[0]) + 2.0,
			float(host_pos[1]),
			float(host_pos[2]) + 2.0), 0.0)
	_update_zone_label(coords)
	_refresh_pouch()
	_refresh_tools()
	_hud.set_status("Shared world — you stand in the "
		+ "host's country now. Your own save waits "
		+ "untouched; Leave takes you home.")


## Live shared facts from the room. Each applies
## through the world's remote appliers; the sender
## already applied it locally (relay never echoes).
func _on_sync_event(type: String, payload: Dictionary,
		_sender_name: String) -> void:
	match type:
		"build_placed":
			_world.apply_remote_structure(
				_payload_coords(payload),
				payload.get("structure", {}))
		"build_removed":
			_world.apply_remote_structure_removed(
				_payload_coords(payload),
				String(payload.get("id", "")),
				bool(payload.get("playerPlaced", true)))
		"flora_harvested":
			_world.apply_remote_harvest(
				_payload_coords(payload),
				String(payload.get("floraId", "")))
		"fauna_tamed":
			_world.apply_remote_tame(
				String(payload.get("faunaId", "")),
				String(payload.get("customName", "")),
				String(payload.get("tamedBy", "")))
		"day_night":
			if not _presence.is_host:
				_sky.set_phase(float(
					payload.get("value", _sky.phase)))


func _payload_coords(payload: Dictionary) -> Vector2i:
	var raw: Variant = payload.get("zoneCoords", [0, 0])
	if raw is Array and raw.size() >= 2:
		return Vector2i(int(raw[0]), int(raw[1]))
	return _zone_coords


func _coop_broadcast(type: String,
		payload: Dictionary) -> void:
	if _presence.connected:
		_presence.broadcast(type, payload)


## Hostile co-op: a strike addressed to me resolves
## through the same shield consumer as a bite.
func _on_player_hit_received(sender_name: String,
		damage: float, x: float, z: float) -> void:
	if String(_meta.get("difficulty", "peaceful")) \
			== "peaceful" and not _guest_session:
		return
	_world.pending_player_hits.append({
		"species": sender_name,
		"attacker_id": "",
		"damage": damage,
		"position": Vector2(x, z),
	})


func _open_forge() -> void:
	_hud.forge_panel.refresh(
		_forge, _inventory,
		_world.near_forge(_player.global_position))
	_hud.forge_panel.open()
	_hud.tutorial_panel.note_fact("openForge")
	_player.controls_locked = true
	_player.set_look_captured(false)
	_hud.set_prompt("")


func _on_forge_closed() -> void:
	if _started and not _modal_dialog_open():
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
	# A held ingredient stows first (web craft law); the
	# hand refills itself after the craft lands.
	_equipment.stow_for_craft(recipe, _inventory)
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
	_audio.verbs.play("craft")
	var def := BioForgeItemData.def_of(
		String(result["output_id"]))
	var status := "Synthesis Complete — Synthesized " \
		+ str(int(result["output_count"])) + "x " \
		+ String(def.get("name", result["output_id"])) \
		+ " in Bio-Forge."
	# Slot stamps speak in the web's notification words.
	if not String(recipe.get("graft_shield", "")).is_empty():
		status = BioForgeEquipment.GRAFT_NAME + " Grafted — " \
			+ BioForgeEquipment.GRAFT_NAME \
			+ " take hold across the shield's face — " \
			+ "strikes that land on it will answer."
	if not String(recipe.get("lodestone_shield", "")).is_empty():
		var shield_name := String(BioForgeItemData.def_of(
			String(recipe["lodestone_shield"])).get(
				"name", "shield"))
		status = "Lodestone Set — The lodestone takes hold " \
			+ "in the " + shield_name \
			+ " — dropped things will drift to you while " \
			+ "it is worn."
	# Forge auto-select (web): a fresh storage pod or
	# sample rack loads its own blueprint.
	if String(result["output_id"]) in ["storage_pod",
			"sample_rack"]:
		_world.base_office.select_blueprint(
			String(result["output_id"]))
		status += " Blueprint loaded — set it down by hand."
	_hud.set_status(status)
	_refresh_forge()
	_refresh_blueprint()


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


# --- Equipment office (slice 8 batch 4) ---
#
# Main wires derivations; items/equipment.gd owns the
# state and rules. Refresh is cheap and called on pouch
# changes + zone changes + the 1 s clock tick.

## Push every equipment derivation onto its consumer:
## player factors, sky visors, drop pull, HUD tiles.
func _refresh_equipment() -> void:
	var factors := _equipment.stamina_factors(_inventory)
	_player.stamina_drain_factor = float(factors[0])
	_player.stamina_regen_factor = float(factors[1])
	_player.water_tier = _equipment.water_module_tier(_inventory)
	_player.water_walk = _equipment.water_walk
	_player.ember_soles = _equipment.ember_soles_grown(_inventory)
	_player.shield_raised = _equipment.raised
	# Country taxes the growths answer (surface only).
	var effect := ""
	if not _world.in_instance():
		effect = BioForgeWorldGen.face_effect_at(
			_world.world_seed, _zone_coords)
	_player.spore_tax = effect == "spore_stamina" \
		and not _equipment.spore_filter_worn(_inventory)
	_player.marsh_drag = effect == "marsh_sluggish" \
		and not _equipment.waders_grown(_inventory)
	# Visors: biolume treatment is dark-gated (instance or
	# dayness < 0.25); shade trims glare country only.
	var dark := _world.in_instance() \
		or _sky.dayness() < BioForgeEquipment.VISOR_DARK_DAYNESS
	_sky.set_biolume_visor(
		_equipment.biolume_visor_worn(_inventory) and dark)
	_sky.set_shade_visor(
		_equipment.shade_visor_worn(_inventory)
		and not _world.in_instance()
		and BioForgeWorldGen.glare_country_at(
			BioForgeWorldGen.DEFAULT_WORLD_SEED, _zone_coords))
	# Lodestone pull.
	var magnet := _equipment.drop_magnet()
	_drops.magnet_radius = float(magnet["radius"])
	_drops.magnet_speed = float(magnet["speed"])
	# Left Hand tile: held piece + state word.
	var held := _equipment.held_item_id
	var tile := "LEFT HAND — empty"
	if not held.is_empty():
		tile = "LEFT HAND — " + String(BioForgeItemData
			.def_of(held).get("name", held))
		if _equipment.raised:
			tile += " · BRACED"
		if _equipment.guard_broken():
			tile += " · GUARD BROKEN"
	# Descriptor words + badge + graft/lodestone dots
	# (web handDescriptor): the hand speaks through the
	# same readout as the tools.
	var shield_held := not _equipment.held_shield().is_empty()
	var hand_descriptor := \
		"Click or Ctrl+wheel to cycle the hand — the " \
		+ "lantern and grown shields ride here"
	if shield_held:
		var graft := _equipment.graft_of(held)
		hand_descriptor = ""
		if not graft.is_empty():
			hand_descriptor += BioForgeEquipment.GRAFT_NAME \
				+ " graft · "
		if _equipment.lodestone_of(held):
			hand_descriptor += BioForgeEquipment.LODESTONE_NAME \
				+ " set · "
		hand_descriptor += ("BRACED — the wall is up" \
			if _equipment.raised else
			"Lowered — worn blunting is live") \
			+ " · hold right-mouse to raise · click or " \
			+ "Ctrl+wheel to cycle the hand"
	elif not held.is_empty():
		hand_descriptor = \
			"Click or Ctrl+wheel to cycle the hand"
	_hud.set_left_hand(tile, shield_held,
		"lantern" if held == BioForgeEquipment.LANTERN_ITEM
		else "",
		_inventory.count_of(held) + 1 \
			if not held.is_empty() else -1,
		hand_descriptor,
		shield_held and not _equipment.graft_of(held).is_empty(),
		shield_held and _equipment.lodestone_of(held))
	_hud.set_radar("")
	_hud.set_minimap(_minimap_snapshot())
	_refresh_glyph_markers()
	_update_stance_hint()


## Nearest-ping radar readout (tier-gated): wayfinding
## structures at tier 1, hunter/trap creatures at tier 2.
## The minimap panel is HUD parity still to come (seam);
## ping names/colors are the web's.
func _radar_text() -> String:
	var tier := _equipment.radar_tier(_inventory)
	if tier <= 0:
		return ""
	var labels := {
		"cave_mouth": "Cave Mouth",
		"ruin_landmark": "Precursor Ruin",
		"cave_descent": "Cave Descent",
		"vine_shaft": "Vine Shaft — the way up",
	}
	var best_label := ""
	var best_dist := 1.0e9
	var player_xz := Vector2(
		_player.global_position.x, _player.global_position.z)
	for record: Dictionary in _world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for structure: Dictionary in record["data"] \
				.get("structures", []):
			var type := String(structure["type"])
			if not labels.has(type):
				continue
			var pos: Vector2 = structure["local_position"]
			var dist := player_xz.distance_to(
				Vector2(center.x + pos.x, center.z + pos.y))
			if dist < best_dist:
				best_dist = dist
				best_label = String(labels[type])
		if tier >= 2:
			for creature: Dictionary in record["creatures"]:
				var species := String(creature["species"])
				if species not in ["chitin_stalker", "snap_trap"]:
					continue
				var local: Vector2 = creature["local_position"]
				var dist := player_xz.distance_to(Vector2(
					center.x + local.x, center.z + local.y))
				if dist < best_dist:
					best_dist = dist
					best_label = String(creature["entity"].get(
						"name", species.replace("_", " ")))
	if best_label.is_empty():
		return "Radar — no ping in reach"
	return "Radar — " + best_label + " · " \
		+ str(int(round(best_dist))) + " m"


## Minimap snapshot (parity landing 2, web Minimap.tsx):
## every loaded record's structures/fauna/flora in world
## XZ, tiered radar pings (tier 1 places, tier 2 rare
## lives by name), home/facing for the rim + arrow. The
## panel only draws; main owns the facts.
func _minimap_snapshot() -> Dictionary:
	if not _started:
		return {}
	var tier := _equipment.radar_tier(_inventory)
	var ping_labels := {
		"cave_mouth": ["Cave Mouth", Color(0.66, 0.33, 0.97)],
		"ruin_landmark": ["Precursor Ruin",
			Color(0.96, 0.62, 0.04)],
		"cave_descent": ["Cave Descent",
			Color(0.49, 0.23, 0.93)],
		"vine_shaft": ["Vine Shaft — the way up",
			Color(0.20, 0.83, 0.60)],
	}
	var player_xz := Vector2(_player.global_position.x,
		_player.global_position.z)
	var structures: Array = []
	var fauna: Array = []
	var flora: Array = []
	var pings: Array = []
	for record: Dictionary in _world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for structure: Dictionary in record["data"] \
				.get("structures", []):
			var pos: Vector2 = structure["local_position"]
			var wx := center.x + pos.x
			var wz := center.z + pos.y
			var type := String(structure["type"])
			if player_xz.distance_to(Vector2(wx, wz)) <= 70.0:
				structures.append({"x": wx, "z": wz,
					"label": type.replace("_", " ").capitalize()})
			if tier >= 1 and ping_labels.has(type):
				var row: Array = ping_labels[type]
				pings.append({"x": wx, "z": wz,
					"label": String(row[0]),
					"color": row[1]})
		for creature: Dictionary in record["creatures"]:
			var local: Vector2 = creature["local_position"]
			var species := String(creature["species"])
			var wx := center.x + local.x
			var wz := center.z + local.y
			if player_xz.distance_to(Vector2(wx, wz)) <= 70.0:
				fauna.append({"x": wx, "z": wz,
					"label": species.replace("_", " ").capitalize(),
					"tamed": bool(creature["entity"]
						.get("is_tamed", false))})
			if tier >= 2 and species == "chitin_stalker":
				pings.append({"x": wx, "z": wz,
					"label": "Chitin Stalker",
					"color": Color(0.93, 0.28, 0.60)})
		for plant: Dictionary in record.get("plants", []):
			var origin: Vector3 = plant["origin"]
			var wx := center.x + origin.x
			var wz := center.z + origin.z
			if player_xz.distance_to(Vector2(wx, wz)) <= 70.0:
				flora.append({"x": wx, "z": wz,
					"label": String(plant["species"])
						.replace("_", " ").capitalize()})
			if tier >= 2 \
					and String(plant["species"]) == "snap_trap":
				pings.append({"x": wx, "z": wz,
					"label": "Snap-Trap",
					"color": Color(0.96, 0.25, 0.37)})
	var forward := -_player.global_transform.basis.z
	var zone_center := BioForgeWorldGen.zone_center(_zone_coords)
	return {
		"player_x": _player.global_position.x,
		"player_z": _player.global_position.z,
		"facing": Vector2(forward.x, forward.z),
		"zone_center": Vector2(zone_center.x, zone_center.z),
		"radar_tier": tier,
		"structures": structures, "fauna": fauna,
		"flora": flora, "pings": pings,
		"footer": _radar_text() if tier > 0 else
			"Zone " + str(_zone_coords.x) + ", " \
				+ str(_zone_coords.y) \
				+ " · helm radar finds more",
	}


## Glyph Lens cache glow (web): precursor caches shine
## faint gold through ruin walls while the lens is worn.
## Deep-line glyph reads ride the glyph interaction seam.
func _refresh_glyph_markers() -> void:
	var worn := _equipment.glyph_lens_worn(_inventory) \
		and _world.in_instance()
	var key := str(worn) + "|" + str(_world.instance_kind()) \
		+ "|" + str(_zone_coords)
	if key == _glyph_key:
		return
	_glyph_key = key
	for child: Node in _glyph_markers.get_children():
		child.queue_free()
	if not worn:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.961, 0.843, 0.435, 0.38)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	for record: Dictionary in _world.active_records():
		var center: Vector3 = (record["node"] as Node3D).position
		for structure: Dictionary in record["data"] \
				.get("structures", []):
			if String(structure["type"]) != "precursor_cache":
				continue
			var pos: Vector2 = structure["local_position"]
			var quad := MeshInstance3D.new()
			var mesh := QuadMesh.new()
			mesh.size = Vector2(2.4, 2.4)
			mesh.material = mat
			quad.mesh = mesh
			quad.position = center + Vector3(pos.x, 1.3, pos.y)
			quad.cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_glyph_markers.add_child(quad)


## CTRL cycle / tile tap: owned pieces only, never stows.
func _cycle_left_hand(direction: int) -> void:
	var note := _equipment.cycle_left_hand(_inventory, direction)
	if not note.is_empty():
		_hud.set_status(String(note["title"]) + " — "
			+ String(note["body"]))
	_refresh_pouch()


## Raise/lower the held shield (right-hold / BRACE hold).
func _on_brace_changed(active: bool) -> void:
	_equipment.set_raised(active)
	_player.shield_raised = _equipment.raised
	_refresh_equipment()


## F / stance button: tier 2 flips walk/swim.
func _toggle_stance() -> void:
	var hint := _equipment.toggle_water_stance(_inventory)
	if hint.is_empty():
		return
	_player.water_walk = _equipment.water_walk
	_hud.set_status("Water Stance — " + hint)
	_update_stance_hint()


## Stance hint stands while tier 2 is in/on water,
## naming the OTHER mode (web hint law).
func _update_stance_hint() -> void:
	var depth := float(_player.liquid_now.get("depth", 0.0))
	var show_hint := _equipment.water_module_tier(_inventory) >= 2 \
		and (depth > 0.05 or _player.on_held_water) \
		and not _world.in_instance()
	if not show_hint:
		_hud.set_stance_hint("")
		return
	if _equipment.water_walk:
		_hud.set_stance_hint("[F] Swim instead")
		return
	_hud.set_stance_hint("[F] Walk the water")


## Striker verb (E / USE / captured click): companion
## immunity before cost, raised shield refuses, pace
## paid on whiffs, harm modes-gated (Peaceful default).
func _work_striker() -> void:
	var weapon := _equipment.drawn_weapon(_inventory)
	if weapon.is_empty():
		return
	var weapon_name := String(BioForgeItemData.def_of(
		String(weapon["item_id"])).get("name", weapon["item_id"]))
	if _equipment.raised:
		_hud.set_status("Shield Raised — Your left hand holds "
			+ "a wall — lower the shield before you strike.")
		return
	var target := _world.tool_office.striker_target(
		_player.global_position, weapon)
	if not target.is_empty():
		var creature: Dictionary = target["creature"]
		var creature_name := String(creature["entity"].get(
			"name", String(creature["species"])))
		if bool(creature["entity"].get("is_tamed", false)):
			_hud.set_status("Companion — " + creature_name
				+ " trusts you — your striker stays its hand. "
				+ "Your weapons never harm your own.")
			return
	var pace := _equipment.try_strike_pace(
		weapon, _player.spend_stamina)
	if not bool(pace.get("ok", false)):
		if String(pace.get("reason", "")) == "winded":
			_hud.set_status(String(pace["title"]) + " — "
				+ String(pace["body"]))
		return
	if String(weapon["kind"]) == "close":
		_audio.verbs.play("strike_swing")
		if target.is_empty():
			_hud.set_status(weapon_name
				+ " — the swing cuts air.")
			return
		var result := _world.tool_office.strike_close(
			target, weapon)
		var creature_name := String(target["creature"]["entity"].get(
			"name", String(target["creature"]["species"])))
		if bool(result["died"]):
			_audio.verbs.play("strike_hit")
			_asks.record_event("cull", {
				"species": String(
					target["creature"]["species"])},
				_now_ms())
			_hud.set_status(weapon_name + " — the " + creature_name
				+ " falls; its sample drops where it stood.")
			return
		if bool(result["harmed"]):
			_audio.verbs.play("strike_hit")
			_hud.set_status(weapon_name + " — the strike lands "
				+ "on the " + creature_name + ".")
			return
		_hud.set_status(weapon_name + " — the strike washes "
			+ "over the " + creature_name
			+ " and does no harm. Peaceful country keeps "
			+ "its creatures.")
		return
	# Ranged: aim at the target's standing place, or loose
	# at the ground ahead; beyond 42 m refuses (web).
	var aim := _player.global_position \
		- _player.global_transform.basis.z * 8.0
	if not target.is_empty():
		aim = target["position"]
	var dist := Vector2(_player.global_position.x,
		_player.global_position.z).distance_to(
			Vector2(aim.x, aim.z))
	if dist > BioForgeEquipment.STRIKER_RANGED_MAX:
		_hud.set_status("Too Far — Even a grown lance has "
			+ "its limits — close the distance.")
		return
	_audio.verbs.play("strike_shot")
	_world.tool_office.loose_shot(
		_player.global_position, aim, weapon)
	if _world.combat_armed:
		_hud.set_status(weapon_name + " — loosed.")
		return
	_hud.set_status(weapon_name + " — loosed, and Peaceful "
		+ "country lets it fall harmless.")


## Charge-sight rings (warning sources ride the
## variant-effects batch; rings stand built and dark
## until a warning arms them). The held lantern and
## biolume brow-glow retired their private lights
## 2026-12-22 — both feed the pool now
## (_feed_light_pool), as the web always had them.
func _build_charge_rings() -> void:
	_glyph_markers = Node3D.new()
	add_child(_glyph_markers)
	# Charge Sight rings (web geometry/colors): amber zot
	# ring + violet grab ring, ground + 0.15.
	for ring_color: Color in [Color(0.984, 0.749, 0.141),
			Color(0.753, 0.518, 0.988)]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 1.05
		torus.outer_radius = 1.32
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(
			ring_color.r, ring_color.g, ring_color.b, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		torus.material = mat
		ring.mesh = torus
		ring.visible = false
		ring.cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_charge_rings.append(ring)

func _feed_light_pool() -> void:
	var sources: Array = []
	# The LEFT HAND lantern (web heldLightActive): a
	# carried lantern-fern glued to the player, merged
	# and culled like any source — at distance ~0 it
	# always claims a pool light. Braced, the
	# lamp-shield throws it forward of the bearer:
	# same pool, longer reach (web 90/38, braced
	# 120/46, thrown 2.5 m). Ground-seated per the
	# ground-light rule; instances keep their floor.
	if _equipment.lamp_lit():
		var pos := _player.global_position
		var distance := BioForgeEquipment.LANTERN_RANGE
		var intensity := BioForgeEquipment.LANTERN_INTENSITY
		if _equipment.raised:
			var forward := -_player.global_transform.basis.z
			forward.y = 0.0
			if forward.length() > 0.001:
				pos += forward.normalized() \
					* BioForgeEquipment.LANTERN_BRACED_THROW
			distance = BioForgeEquipment.LANTERN_BRACED_RANGE
			intensity = BioForgeEquipment.LANTERN_BRACED_INTENSITY
		var ground_y := pos.y
		if not _world.in_instance():
			ground_y = _world.ground_height_at_world(pos)
		sources.append({
			"id": "held:lantern",
			"pos": Vector3(pos.x,
				ground_y + BioForgeEquipment.LANTERN_HEIGHT,
				pos.z),
			"color": BioForgeEquipment.LANTERN_COLOR,
			"intensity": intensity,
			"distance": distance,
			# Sway in intensity only — position already
			# rides the walk (web gesture note).
			"gesture": "sway",
		})
	# The BIOLUME VISOR (web biolumeVisorActive): a dim
	# living glow at the brow, burning only where the
	# world is actually dark — cave, ruin, deep night.
	# An instrument, not a creature: gesture none.
	var dark := _world.in_instance() \
		or _sky.dayness() < BioForgeEquipment.VISOR_DARK_DAYNESS
	if dark and _equipment.biolume_visor_worn(_inventory):
		var pos := _player.global_position
		var ground_y := pos.y
		if not _world.in_instance():
			ground_y = _world.ground_height_at_world(pos)
		sources.append({
			"id": "visor:biolume",
			"pos": Vector3(pos.x, ground_y + 1.7, pos.z),
			"color": BioForgeEquipment.VISOR_GLOW_COLOR,
			"intensity": BioForgeEquipment.VISOR_GLOW_INTENSITY,
			"distance": BioForgeEquipment.VISOR_GLOW_RANGE,
			"gesture": "none",
		})
	_light_pool.feed_extra(sources, _player.global_position)

## The beam half of the lamp: seated at the left
## hand (a scootch left and below the eye, so the
## cone's heart lands where the look lands without
## the source sitting inside the camera), aimed
## along the look. Braced focuses it — same posture
## that throws the glow forward.
func _step_lantern_beam(delta: float) -> void:
	var camera := _player.camera()
	var basis := camera.global_transform.basis
	var origin := camera.global_position \
		- basis.x * 0.28 - basis.y * 0.18
	_lantern_beam.step(delta,
		_started and _equipment.lamp_lit(),
		_equipment.raised, origin, -basis.z)

func _now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


## Each world parks into its own seam file beside its
## record, so park_all on quit can never write one
## world's country into another's.
func _parked_path_for(save_id: String) -> String:
	return BioForgeSaveSystem.DEFAULT_DIR + "/" \
		+ save_id + ".parked.json"


func _create_save(
	world_name: String, difficulty: String, seed_value: String
) -> void:
	var meta := BioForgeSaveSystem.create_metadata(
		world_name, difficulty, seed_value, _now_ms())
	_meta = meta
	_clear_debug_kit()
	_inventory = BioForgeInventory.new()
	_tools = BioForgeTools.new()
	_equipment = BioForgeEquipment.new()
	_forge.equipment = _equipment
	_drops.from_dict({})
	_world.adopt_world(String(meta["world_seed"]), {},
		_parked_path_for(String(meta["id"])), Vector2i.ZERO)
	_zone_coords = Vector2i.ZERO
	_world.set_difficulty(difficulty, Vector2i.ZERO)
	_player.instance_mode = false
	_player.teleport_to(_world.seated_world_position(
		Vector2(0.0, 6.0)), 0.0)
	_player.health = BioForgePlayerController.MAX_HEALTH
	_player.stamina = BioForgePlayerController.MAX_STAMINA
	_sky.clear_cavern_dark()
	_sky.clear_ruin_gloom()
	_sky.set_phase(BioForgeSky.FRESH_PHASE)
	_tutorial_state = {}
	_hud.tutorial_panel.from_dict({}, true)
	_quests = BioForgeQuestOffice.new()
	_asks.from_dict({})
	_departure.from_dict({})
	_departure.stamp_world(String(meta["world_seed"]))
	_forge.finale_visit = false
	_asks_day = -1
	_asks_space = ""
	_scar_choice_pending = false
	_begin_session()
	_hud.tutorial_panel.open_steps()
	_player.set_look_captured(false)
	# First save right away: the world exists in the
	# library from minute one (web handleCreateSave).
	# Forced mirror: a new world goes up at once, not
	# at the coalesce gate's pleasure (KV law).
	_save_now(true)
	_hud.set_status("New World Created — " \
		+ String(meta["name"]) + " · Seed " \
		+ String(meta["world_seed"]) \
		+ " — grown from your seed. Autosaving as you play.")


func _select_save(save_id: String) -> void:
	var record := _saves.load_record(save_id)
	if record.is_empty():
		_hud.set_status("Save Unreadable — That world " \
			+ "could not be loaded (missing, or written " \
			+ "by an older format).")
		return
	_apply_record(record)
	_hud.set_status("World Loaded — Welcome back to " \
		+ String(record.get("name", "your world")) \
		+ " · Seed " + String(record.get("world_seed", "")))


## Apply a loaded record to every state holder at once
## (web applySavedGame): parked country, pouch, tools,
## equipment, drops, player, clock, law. Optional
## fields fall back — older records lack keys and land
## whole anyway (save law, no version bump).
func _apply_record(record: Dictionary) -> void:
	_meta = {
		"id": String(record.get("id", "")),
		"name": String(record.get("name", "Unnamed World")),
		"difficulty": String(
			record.get("difficulty", "peaceful")),
		"world_seed": String(record.get("world_seed", "")),
		"created_at": int(record.get("created_at", _now_ms())),
		"saved_at": int(record.get("saved_at", _now_ms())),
	}
	var zone_raw: Variant = record.get("current_zone", [0, 0])
	var coords := Vector2i.ZERO
	if zone_raw is Array and zone_raw.size() >= 2:
		coords = Vector2i(int(zone_raw[0]), int(zone_raw[1]))
	_zone_coords = coords
	var parked: Dictionary = record.get("parked", {})
	_world.adopt_world(String(_meta["world_seed"]), parked,
		_parked_path_for(String(_meta["id"])), coords)
	_world.set_difficulty(
		String(_meta["difficulty"]), coords)
	_clear_debug_kit()
	_inventory.from_dict(record.get("inventory", {}))
	_tools.from_dict(record.get("tools", {}))
	_equipment.from_dict(record.get("equipment", {}))
	_forge.equipment = _equipment
	_drops.from_dict(record.get("drops", {}))
	var player_state: Dictionary = record.get("player", {})
	var pos_raw: Variant = player_state.get(
		"position", [0.0, 0.0, 6.0])
	var pos := Vector3(0.0, 0.0, 6.0)
	if pos_raw is Array and pos_raw.size() >= 3:
		pos = Vector3(float(pos_raw[0]), float(pos_raw[1]),
			float(pos_raw[2]))
	_player.instance_mode = false
	# Pre-terrain saves stored flat-grid Y; lift to the
	# landform rather than waking buried in a hill.
	var ground_y := _world.ground_height_at_world(pos)
	if pos.y < ground_y + 0.05:
		pos.y = ground_y + 0.05
	_player.teleport_to(pos, float(player_state.get("yaw", 0.0)))
	_player.health = clampf(
		float(player_state.get("health",
			BioForgePlayerController.MAX_HEALTH)),
		1.0, BioForgePlayerController.MAX_HEALTH)
	_player.stamina = clampf(
		float(player_state.get("stamina",
			BioForgePlayerController.MAX_STAMINA)),
		0.0, BioForgePlayerController.MAX_STAMINA)
	_sky.clear_cavern_dark()
	_sky.clear_ruin_gloom()
	_sky.set_phase(float(record.get(
		"day_night_phase", BioForgeSky.FRESH_PHASE)))
	_sky.set_sky_world(_world.world_seed)
	_sky.set_world_day_float(_world.world_day_float())
	_tutorial_state = record.get("tutorial", {})
	_hud.tutorial_panel.from_dict(_tutorial_state, false)
	_quests = BioForgeQuestOffice.new()
	if record.has("quests"):
		_quests.from_dict(record["quests"])
	# Silent adoption either way: earned quests latch
	# without a toast parade (web useQuests law).
	_quests.evaluate(_inventory.counts(),
		_quest_owned_extra())
	# Optional fields: older records lack them and land
	# whole anyway (save law). Mutated in place so the
	# world's asks_back reference stays seated.
	_asks.from_dict(record.get("asksBack", {}))
	_departure.from_dict(record.get("questSignals", {}))
	_departure.stamp_world(String(_meta["world_seed"]))
	_departure.note_fragments(
		_inventory.count_of("aw_fragment"))
	_forge.finale_visit = _departure.finale_visit()
	_asks_day = -1
	_asks_space = ""
	_scar_choice_pending = false
	_begin_session()
	if not bool(_tutorial_state.get("done", false)) \
			and not bool(_tutorial_state.get("skipped", false)) \
			and not _tutorial_state.is_empty():
		_hud.tutorial_panel.open_steps()
		_player.set_look_captured(false)


## The gate opens: start screen down, controls live,
## session seats shown, every readout re-fed.
func _begin_session() -> void:
	_started = true
	_player.death_armed = _world.combat_armed
	_autosave_accum = 0.0
	_start_screen.visible = false
	_hud.set_session_visible(true)
	_player.controls_locked = false
	_equipment.auto_fill(_inventory)
	_refresh_pouch()
	_refresh_tools()
	_refresh_blueprint()
	_refresh_carry()
	_hud.set_vitals(_player.health, _player.stamina)
	_update_zone_label(_zone_coords)


func _delete_save(save_id: String) -> void:
	_saves.delete_record(save_id)
	# The world's parked seam file goes with it.
	var parked_path := _parked_path_for(save_id)
	if FileAccess.file_exists(parked_path):
		DirAccess.remove_absolute(
			ProjectSettings.globalize_path(parked_path))
	_start_screen.refresh(_saves.list_metadata(), _cloud)


## A world brought down from the cloud lands as a NEW
## local save — never over an existing one (Adam's
## no-silent-overwrite law). The words that found it
## were adopted by the door; the mirror follows them.
func _cloud_import(slot: String) -> void:
	var secret := _cloud.stored_passphrase()
	if secret.is_empty():
		return
	_hud.set_status("Cloud Saves — Bringing that world down…")
	_cloud.cloud_get_record(secret, slot,
		func(record: Variant) -> void:
			if record == null:
				_hud.set_status("Cloud Saves — That world "
					+ "couldn't be brought down. Nothing "
					+ "here was touched.")
				return
			var landed := _saves.import_record(record)
			if landed.is_empty():
				_hud.set_status("Cloud Saves — That world "
					+ "arrived unreadable. Nothing here "
					+ "was touched.")
				return
			_start_screen.refresh(
				_saves.list_metadata(), _cloud)
			_hud.set_status("Cloud Saves — " \
				+ String(landed.get("name", "A world")) \
				+ " landed as a new save in your library."))


## Assemble the record from live state (web
## buildSavedGame + zone mirror): parked country whole,
## player at the surface anchor when mid-delve (you wake
## OUTSIDE the cave you were exploring), carry projected
## at the feet inside the parked copy by park_all.
func _build_record() -> Dictionary:
	var pos := _player.global_position
	var yaw := _player.rotation.y
	var coords := _zone_coords
	var anchor := _world.instance_exit_anchor()
	if not anchor.is_empty():
		pos = anchor["position"]
		yaw = float(anchor["yaw"])
		coords = anchor["coords"]
	var now := _now_ms()
	return {
		"version": BioForgeSaveSystem.SAVE_FORMAT_VERSION,
		"id": String(_meta["id"]),
		"name": String(_meta["name"]),
		"difficulty": String(_meta["difficulty"]),
		"world_seed": String(_meta["world_seed"]),
		"created_at": int(_meta["created_at"]),
		"saved_at": now,
		"player": {
			"position": [pos.x, pos.y, pos.z],
			"yaw": yaw,
			"health": _player.health,
			"stamina": _player.stamina,
		},
		# Web debug-kit law: saves record the REAL pouch,
		# never the swapped kit.
		"inventory": {"items": _kit_stash.duplicate()} \
			if _kit_swapped else _inventory.to_dict(),
		"tools": _tools.to_dict(),
		"equipment": _equipment.to_dict(),
		"drops": _drops.to_dict(),
		"day_night_phase": _sky.phase,
		"current_zone": [coords.x, coords.y],
		"parked": _world.export_parked(),
		"tutorial": _tutorial_state,
		"quests": _quests.to_dict(),
		# Optional fields only; SAVE_FORMAT_VERSION
		# stays 1 (web law, both offices).
		"asksBack": _asks.to_dict(),
		"questSignals": _departure.to_dict(),
	}


## The ONE funnel every local save passes through. The
## cloud mirror rides it: when the player has turned
## cloud saves on, the same record also goes up —
## coalesced to once per 5 minutes per world unless
## `force_mirror` (manual / quit / first save), per
## the KV coalesce law in saves/cloud_saves.gd. The
## local record is written every call, gate or no gate.
## Fire-and-forget by law — the local save is the master
## and never waits on, or fails for, the mirror.
func _save_now(force_mirror: bool = false) -> void:
	if _meta.is_empty() or _guest_session:
		return
	var record := _build_record()
	if not _saves.store_record(record):
		return
	_meta["saved_at"] = int(record["saved_at"])
	var secret := _cloud.stored_passphrase()
	if not secret.is_empty():
		_cloud.cloud_put_save(secret, record,
			func(ok: Variant) -> void:
				if bool(ok):
					_cloud.note_sync_success(_now_ms()),
			force_mirror)


func _manual_save() -> void:
	if _guest_session:
		_hud.set_status("Visiting — the host's world "
			+ "saves on the host's machine; yours waits "
			+ "untouched at home.")
		return
	if _meta.is_empty():
		_hud.set_status("Nothing to Save — Pick or start " \
			+ "a world first; then it autosaves as you play.")
		return
	# Manual save forces the mirror up now (KV law).
	_save_now(true)
	_hud.set_status("World Saved — " + String(_meta["name"]) \
		+ " was saved just now.")


## Save when the game goes away (web pagehide): the
## reliable leave signal, same funnel as autosave.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Quit forces the mirror (fire-and-forget, as
		# before; the gate must not strand the last save).
		_save_now(true)


# --- Live doors + Playtest Kit (parity landing) ---

## Live-door toggle law: pressing the standing section's
## seat again closes the panel; a different seat switches
## sections. Options/live keep their start-screen seats,
## so no _started guard here.
func _open_live(section: String) -> void:
	if _live_panel.is_open() \
			and _live_panel.open_section() == section:
		_live_panel.close()
		return
	var display := BioForgeWorldGen.display_coords(
		_zone_coords)
	var data := _world.zone_data(_zone_coords)
	_live_panel.set_context_line(
		String(data.get("name", "the meadow"))
		+ " · Zone " + str(display.x) + ", "
		+ str(display.y))
	_live_panel.open(section)
	_player.controls_locked = true
	_player.set_look_captured(false)


func _on_live_closed() -> void:
	if _started and not _modal_dialog_open():
		_player.controls_locked = false


func _toggle_playtest() -> void:
	if _playtest_panel.is_open():
		_playtest_panel.close()
		return
	if not _started:
		return
	_playtest_panel.set_kit_swapped(_kit_swapped)
	_playtest_panel.open()
	_player.controls_locked = true
	_player.set_look_captured(false)


## The pouch swap (web useDebugKit): the real pouch
## waits in the stash; _build_record writes the stash
## while swapped, so a debug session can never pollute
## a save with free goods.
func _toggle_debug_kit() -> void:
	if not _kit_swapped:
		_kit_stash = _inventory.counts()
		_inventory.replace_counts(
			BioForgeDebugKitData.KIT.duplicate())
		_kit_swapped = true
		_hud.set_status("Debug Kit ON — pouch swapped to "
			+ "the full debug kit. Saves keep your real pouch.")
	else:
		_inventory.replace_counts(_kit_stash)
		_clear_debug_kit()
		_hud.set_status("Debug Kit OFF — your real pouch is back.")
	_playtest_panel.set_kit_swapped(_kit_swapped)
	_refresh_pouch()


func _clear_debug_kit() -> void:
	_kit_stash = {}
	_kit_swapped = false
	_playtest_panel.set_kit_swapped(false)


## Give through the normal collect path: what fits
## pouches, overflow falls at the player's feet.
func _playtest_give(item_id: String, count: int) -> void:
	if not BioForgeItemData.has_item(item_id):
		return
	var before := _inventory.count_of(item_id)
	_collect(item_id, clampi(count, 1, 999),
		_player.global_position)
	var fitted := _inventory.count_of(item_id) - before
	_hud.set_status("Playtest — Given: " + str(fitted)
		+ "× " + String(BioForgeItemData.def_of(
			item_id)["name"]) + " found your pouch.")


## Spawn 5 m ahead, wild as any natural deal (web
## usePlaytestKit handlePlaytestSpawn).
func _playtest_spawn(species_id: String) -> void:
	var forward := -_player.global_transform.basis.z
	forward.y = 0.0
	var at := _player.global_position \
		+ forward.normalized() * 5.0
	if _world.playtest_spawn(species_id, at):
		_hud.set_status("Playtest — Spawned: "
			+ String(BioForgeSpeciesData.fauna_def(
				species_id)["name"])
			+ " materializes 5 m ahead of you, wild as "
			+ "any natural deal.")
	else:
		_hud.set_status("Playtest — Spawn refused: that "
			+ "species or country isn't standing here.")


## Travel to a zone's center (engine coords). The zone
## ring loads around the arrival; instance state clears
## like a doorway exit.
func _playtest_travel(coords: Vector2i) -> void:
	_player.instance_mode = false
	_sky.clear_cavern_dark()
	_sky.clear_ruin_gloom()
	_world.ensure_zones_around(coords)
	_player.teleport_to(
		BioForgeWorldGen.zone_center(coords)
			+ Vector3(0.0, 0.0, 6.0), 0.0)
	_zone_coords = coords
	_update_zone_label(coords)
	var display := BioForgeWorldGen.display_coords(coords)
	_hud.set_status("Playtest — Travelled to Zone "
		+ str(display.x) + ", " + str(display.y) + ".")


# --- Options (slice 9) ---

## Options toggle law: O / the OPTIONS seats open it and
## press again to close, like every other dialog door.
## Start-screen seat included, so no _started guard.
func _open_options() -> void:
	if _options_panel.is_open():
		_options_panel.close()
		return
	_options_panel.open(_settings)
	_player.controls_locked = true
	_player.set_look_captured(false)


func _on_options_closed() -> void:
	if _started and not _modal_dialog_open():
		_player.controls_locked = false


func _apply_panel_settings() -> void:
	for panel: Dictionary in BioForgeSettings.HUD_PANELS:
		var panel_id := String(panel["id"])
		_hud.set_panel_visible(
			panel_id, not _settings.panel_hidden(panel_id))
