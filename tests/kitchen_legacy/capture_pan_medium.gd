extends SceneTree
## Controlled GPU presentation evidence, not a native playthrough.
var game
var folder := ""
var captures: Array[String] = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): folder = arg.trim_prefix("--qa-out=")
	call_deferred("run")

func capture(name: String) -> void:
	game._update_hud()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var path := folder.path_join(name + ".png")
	assert(root.get_texture().get_image().save_png(path) == OK)
	captures.append(path)

func run() -> void:
	if DisplayServer.get_name() == "headless" or folder.is_empty(): quit(1); return
	var english := "--english" in OS.get_cmdline_user_args()
	game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true, "locale":"en" if english else "zh", "repository_path":"user://medium_render/book.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	await process_frame
	game.world.audio.muted = true
	for width in [1280, 1920, 2560]:
		root.size = Vector2i(width, roundi(width * 946.0 / 1600.0))
		game.truck_room.reveal()
		await capture("room-%d" % width)
	game.truck_room.reveal()
	game.hud.show()
	game.world.set_controls_enabled(false)
	var pan = game.world.pan
	pan.water_ml = 500.0
	pan.water_heat = 22.0
	pan.offset = pan.home_offset()
	pan.angle = 0.0
	pan._sync_pose()
	pan.tap_aeration = 0.8
	pan.tap_surface_point = Vector2(804, 585)
	for width in [1280, 1920, 2560]:
		root.size = Vector2i(width, roundi(width * 946.0 / 1600.0))
		await capture("cold-aerated-water-%d" % width)
	pan.tap_aeration = 0.0
	pan.water_heat = 98.0
	pan.medium.advance_sources({"a":{"id":"tomato", "units":110.0,"exposed":true}}, 500.0, 98.0, 15.0)
	await capture("tomato-broth-2560")
	pan.medium.advance_sources({"b":{"id":"soy_sauce", "units":130.0,"exposed":true}}, 500.0, 98.0, 2.0)
	await capture("soy-tomato-broth-2560")
	pan.water_ml = 1000.0
	await capture("diluted-broth-2560")
	pan.water_ml = 0.0
	pan.medium.clear()
	pan.medium.oil_ml = 20.0
	game.world.reactions.pan_c = 150.0
	await capture("warm-oil-film-2560")
	game._show_plating()
	game._set_serving_vessel("bowl")
	pan.water_ml = 500.0
	pan.medium.advance_sources({"a":{"id":"carrot", "units":110.0,"exposed":true}}, 500.0, 98.0, 20.0)
	game._transfer_broth_to_bowl(200.0)
	await capture("carrot-soup-bowl-2560")
	var receipt := {"kind":"controlled GPU states", "captures":captures, "locale":"en" if english else "zh"}
	var file := FileAccess.open(folder.path_join("visual-receipt.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(receipt, "  "))
	file.close()
	game.queue_free()
	await process_frame
	await process_frame
	print("PASS: pan medium presentation, %d captures" % captures.size())
	quit()
