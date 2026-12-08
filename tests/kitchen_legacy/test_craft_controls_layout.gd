extends SceneTree
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func run() -> void:
	for locale in ["zh","en"]:
		var game = preload("res://modules/restaurant/restaurant.tscn").instantiate()
		game.configure({"food_truck":true,"locale":locale,"repository_path":"user://craft_controls/"+locale+".json"})
		root.add_child(game)
		await process_frame
		for node in game.hud.get_node("KitchenActionDock").get_children():
			if not node is Button: continue
			checks+=1
			var text_width: float=node.get_theme_font("font").get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
			if text_width+12.0>node.size.x: failures.append(locale+" clipped dock action: "+node.text)
		for method in ["_show_poster","_show_recipe_editor"]:
			game.call(method)
			await process_frame
			await process_frame
			var desk: Control
			for node in game.modal_body.get_children():
				if node.get_script()!=null and node.get_script().resource_path.ends_with("/craft_workbench.gd"): desk=node
			checks+=1
			if not desk:
				failures.append(locale+" real craft page failed to open: "+method)
				continue
			var controls: Array[Control] = []
			for node in desk.get_children():
				if node is Button and node.visible: controls.append(node)
			var overlaps: Array[String] = []
			for i in controls.size():
				for j in range(i+1,controls.size()):
					var a: Rect2 = controls[i].get_rect()
					var b: Rect2 = controls[j].get_rect()
					if a.intersection(b).get_area()>1.0:
						overlaps.append(str(controls[i].name)+" ["+controls[i].text+"] / "+str(controls[j].name)+" ["+controls[j].text+"]")
			checks+=1
			if not overlaps.is_empty(): failures.append(locale+" "+method+" controls overlap: "+", ".join(overlaps))
		game.world.audio.stop_all()
		game.queue_free()
		await process_frame
		await create_timer(.15).timeout
	for failure in failures: push_error(failure)
	print("%s: craft control spacing, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)
