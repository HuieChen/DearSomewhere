extends "res://tests/kitchen_legacy/test_truck_render_scale.gd"

func run() -> void:
	var locale := "en" if "--english" in OS.get_cmdline_user_args() else "zh"
	var output := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): output = arg.trim_prefix("--qa-out=")
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host = FixtureHost.new()
	host.preferences.values.language = locale
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = Adapter.new()
	view.host = host
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var game = view.kitchen
	for width in [960,1280,1920]:
		root.size = Vector2i(width,roundi(width*9.0/16.0))
		await process_frame
		await process_frame
		view._fit()
		var close := view.get_node("CloseCooking") as Button
		var truck_rect := Rect2(view.container.position,view.container.size * view.container.scale)
		check(close.is_visible_in_tree() and truck_rect.encloses(close.get_rect()),"the kitchen close button stays within the truck")
		var cross_width := close.get_theme_font("font").get_string_size(close.text,HORIZONTAL_ALIGNMENT_LEFT,-1,close.get_theme_font_size("font_size")).x
		var ink_space := close.size.x - close.get_theme_stylebox("normal").get_minimum_size().x
		check(ink_space >= cross_width,"the whole close mark fits between the paper margins")
		check(close.size.x < 90 and close.size.y < 90,"the close tab stays compact")
		var dock:HBoxContainer = game.hud.get_node("KitchenActionDock")
		var previous := Rect2()
		for button:Button in dock.get_children():
			if not button.visible: continue
			var bounds := button.get_global_rect()
			check(not previous.intersects(bounds),"neighbouring actions stay separate "+button.text)
			check(bounds.position.y >= game.instruction_bar.get_rect().end.y and bounds.end.x<1352,"action clears instructions and cleaning")
			check(button.tooltip_text.is_empty(),"visible action has no duplicate popup")
			check(button.get_theme_stylebox("normal") is StyleBoxTexture,"action uses the shared stationery")
			previous=bounds
		game._focus("","")
		game.toast_time=0
		game._sync_footer()
		check(game.instruction_bar.visible and game.hint_label.text.contains("practise" if locale=="en" else "随便做"),"practice and orders are explained before the first click")
		game.recipe_guide.active=true
		game._sync_footer()
		check(game._guide_bar.visible and not game.hint_label.visible,"guide owns the line")
		game._notify("先关火。" if locale=="zh" else "Turn off the heat first.")
		check(game.toast_label.visible and not game._guide_bar.visible,"feedback is readable during a recipe")
		game.toast_time=0
		game._sync_footer()
		check(game._guide_bar.visible,"recipe returns after feedback")
		game.recipe_guide.active=false
		game._focus("平底锅" if locale=="zh" else "Frying pan","")
		game._sync_footer()
		check(game.hint_label.visible and not game.toast_label.visible,"hover has its own turn")
		if DisplayServer.get_name()!="headless" and not output.is_empty():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output+"/truck-"+str(width)+".png")
	view.queue_free()
	await process_frame
	host.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	print("KITCHEN_FOOTER ",locale," checks=",checks," failures=",failures.size())
	quit(0 if failures.is_empty() else 1)
