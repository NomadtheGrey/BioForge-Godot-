extends Node
## Screenshot rig for the HUD finish landing (proof,
## not shipped gameplay): desktop 1280 with badges +
## descriptor up and the one-box rail standing, then
## small 480 with the MENU chip expanded to the same
## box, then small resting as chips.
## Run under a display (xvfb-run):
##   godot --path . res://tests/hud_shot.tscn -- \
##     /abs/desktop.png /abs/small.png /abs/menu.png


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var desktop_path := args[0] if args.size() > 0 \
		else "/tmp/hud-desktop.png"
	var small_path := args[1] if args.size() > 1 \
		else "/tmp/hud-small.png"
	var menu_path := args[2] if args.size() > 2 \
		else "/tmp/hud-menu.png"
	# Logical pixels 1:1 so the proof shows the real
	# 1280 / 480 layouts, not stretch-scaled ones.
	get_window().content_scale_mode = \
		Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(1280, 720)
	var main: Node = (load("res://main.tscn") as PackedScene) \
		.instantiate()
	add_child(main)
	for i in range(10):
		await get_tree().process_frame
	var hud: BioForgeHud = main.get_node("HUD")
	hud.set_layout_store("user://hud_shot_layout.json")
	hud.reset_layout()
	main._start_screen.visible = false
	hud.set_session_visible(true)
	main._inventory.add("seed_waygrass", 3)
	main._inventory.add("sweet_nectar", 1)
	main._inventory.add("storage_pod", 2)
	main._inventory.add("gauntlet_planter_module", 1)
	main._inventory.add("hand_lantern_fern", 1)
	main._world.base_office.selected_blueprint = "storage_pod"
	main._refresh_pouch()
	hud.set_zone_label("Frost Country · Trail Lens read — "
		+ "the Frost family; the variant stays the land's "
		+ "secret · Zone -3, 7 · Day 12 · 06:40")
	# The minimap only draws from a started game's
	# snapshot; without this the proof frame silently
	# lacks the map (Adam 2026-12-23: "Where's the
	# minimap?"). Feed the real snapshot, same as play.
	main._started = true
	hud.set_minimap(main._minimap_snapshot())
	hud.set_news_unread(2)
	hud.apply_responsive(Vector2(1280, 720))
	hud._tool_buttons[2].mouse_entered.emit()
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image() \
		.save_png(desktop_path)
	print("shot desktop ", desktop_path)
	get_window().size = Vector2i(480, 800)
	for i in range(5):
		await get_tree().process_frame
	hud.apply_responsive(Vector2(480, 800))
	hud.toggle_chip("session")
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image() \
		.save_png(menu_path)
	print("shot portrait box ", menu_path)
	hud.toggle_chip("session")
	for i in range(5):
		await get_tree().process_frame
	hud.apply_responsive(Vector2(480, 800))
	for i in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image() \
		.save_png(small_path)
	print("shot small ", small_path)
	get_tree().quit(0)
