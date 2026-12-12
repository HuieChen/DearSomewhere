extends "res://tests/food_truck_first_dish_input.gd"

func run() -> void:
	var en := "--english" in OS.get_cmdline_user_args()
	root.size = Vector2i(960,540)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	host.size = Vector2(1600,900)
	host.preferences.values.language = "en" if en else "zh"
	host.core.save_path = out.path_join("plating.json")
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen = true
	host.campaign.journey.state.minute = 780
	host.core.state.minute = 780
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await create_timer(.55).timeout
	await host._open_food_truck_kitchen(true)
	await create_timer(.65).timeout
	var view = host.modal
	var game = view.kitchen
	game._take_ingredient(game._definition("ketchup"))
	game.world.drop_held(false)
	game.world.pan.water_ml = 235.0
	game._show_plating()
	await create_timer(.35).timeout
	await capture_pan("sauce")
	if not await hit_action(view,"汤碗"):finish();return
	check(game.session.presentation.vessel=="bowl","bowl selection")
	if not await hit_action(view,"从锅盛汤（100 ml）"):finish();return
	check(is_equal_approx(game.session.presentation.get("broth_ml",0.0),100.0),"broth goes into the bowl")
	for tab:Button in game.modal_body.find_children("*","Button",true,false):
		if not tab.is_visible_in_tree() or tab.text.is_empty():continue
		var text_width := tab.get_theme_font("font").get_string_size(tab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tab.get_theme_font_size("font_size")).x
		check(text_width <= tab.size.x-tab.get_theme_stylebox("normal").get_minimum_size().x+1,"bowl controls fit before pouring back "+tab.text)
	await capture_pan("broth")
	if not await hit_action(view,"汤倒回锅"):finish();return
	check(is_equal_approx(game.world.pan.water_ml,235.0),"broth returns to the pan")
	if not await hit_action(view,"平盘"):finish();return
	if not await hit_action(view,"成品淋酱"):finish();return
	check(game._plating_canvas.mode=="sauce","a bottle enables sauce")
	if not await hit_action(view,"移动食物"):finish();return
	check(game._plating_canvas.mode=="move","back to moving")
	await capture_pan("back-to-plate")
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440)]:
		root.size=size
		await create_timer(.12).timeout
		for tab:Button in game.modal_body.find_children("*","Button",true,false):
			if not tab.is_visible_in_tree() or tab.text.is_empty():continue
			var ink := tab.get_theme_font("font").get_string_size(tab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tab.get_theme_font_size("font_size"))
			check(ink.x <= tab.size.x-tab.get_theme_stylebox("normal").get_minimum_size().x+1,"no clipped control "+tab.text)
			check(Rect2(0,0,1600,946).encloses(tab.get_global_rect()),"inside the worktop "+tab.text)
	view.get_node("CloseCooking").pressed.emit()
	await create_timer(.1).timeout
	check(not game.modal.visible and host.modal==view,"single close returns to kitchen")
	finish()
