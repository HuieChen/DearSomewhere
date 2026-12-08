extends SceneTree
var failures: Array[String]=[]
var checks:=0
var evidence:=""
func _initialize():call_deferred("run")
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):evidence=arg.trim_prefix("--qa-out=")
	root.content_scale_size=Vector2i(1600,946)
	for locale in ["zh","en"]:
		var game=preload("res://modules/restaurant/restaurant.tscn").instantiate()
		game.configure({"food_truck":true,"locale":locale,"repository_path":"user://plating_layout/"+locale+".json"})
		root.add_child(game)
		game._show_plating()
		for width in [1280,1920,2560]:
			root.size=Vector2i(width,roundi(width*946.0/1600.0))
			await process_frame
			await process_frame
			for button:Button in game.modal.find_children("*","Button",true,false):
				if not button.is_visible_in_tree() or button.text.is_empty():continue
				checks+=1
				var measured:float=button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
				var box=button.get_theme_stylebox("normal")
				var ink:float=button.size.x-box.get_content_margin(SIDE_LEFT)-box.get_content_margin(SIDE_RIGHT)
				if measured>ink+1.0:failures.append(locale+" "+str(width)+" clipped action: "+button.text+" ("+str(measured)+" > "+str(ink)+")")
			if width==1280 and DisplayServer.get_name()!="headless" and not evidence.is_empty():
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(evidence+"/plating-controls-"+locale+".png")
		game.world.audio.stop_all()
		game.queue_free();await process_frame
	for failure in failures:push_error(failure)
	print("%s: plating control fit, %d checks / %d failures" % ["PASS" if failures.is_empty() else "FAIL",checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
