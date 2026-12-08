extends SceneTree
var game
var checks:=0
var failures:Array[String]=[]
var folder:=""
func _initialize():call_deferred("run")
func check(ok:bool,description:String):
	checks+=1
	if not ok:failures.append(description)
func frame()->Image:
	await process_frame;await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
	root.content_scale_size=Vector2i(1600,946)
	game=preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"repository_path":"user://qa/still-cabinet/cookbook.json"})
	root.add_child(game);await create_timer(.6).timeout
	var room=game.truck_room
	var original:TextureRect=room.canvas.get_node("TruckWindowPainting")
	var original_pose:=original.get_global_transform()
	for width in [1280,1920,2560]:
		root.size=Vector2i(width,roundi(width*946.0/1600.0))
		for door:Button in [room.cupboard_entry,room.fridge_entry]:
			door.release_focus();door.clear_hint(true)
			var pose:=door.get_global_transform()
			var geometry:PackedVector2Array=door.hit_polygon.duplicate()
			var hint:TextureRect=door.handle_hint
			var hint_pose:=hint.get_global_transform()
			var before:Image
			if DisplayServer.get_name()!="headless":before=await frame()
			door.grab_focus();door.nudge()
			await create_timer(.12).timeout
			check(hint.modulate.a>.1,"focus makes the original handle/edge readable: "+door.name+str(width))
			check(door.get_global_transform().is_equal_approx(pose) and original.get_global_transform().is_equal_approx(original_pose) and hint.get_global_transform().is_equal_approx(hint_pose) and door.hit_polygon==geometry,"feedback changes no door, cabinet, handle or hit-area geometry: "+door.name+str(width))
			check(not game.world.audio._last_effect.has("shelf_open") and not game.world.audio._last_effect.has("fridge_open"),"focus alone never plays an opening sound")
			if DisplayServer.get_name()!="headless":
				var after:=await frame()
				after.save_png(folder+"/"+door.name+"-focus-"+str(width)+".png")
				var scale:=Vector2(after.get_size())/Vector2(1600,946)
				var cabinet:=Rect2i((door.position*scale).floor(),(door.size*scale).ceil())
				var allowed:=Rect2i(((hint.position+door.position)*scale).floor(),(hint.size*scale).ceil()).grow(2)
				var changed_elsewhere:=0
				for y in range(cabinet.position.y,mini(cabinet.end.y,after.get_height())):
					for x in range(cabinet.position.x,mini(cabinet.end.x,after.get_width())):
						if not allowed.has_point(Vector2i(x,y)) and before.get_pixel(x,y)!=after.get_pixel(x,y):changed_elsewhere+=1
				check(changed_elsewhere==0,"pixels outside the painted handle/edge remain identical: "+door.name+str(width)+" changed="+str(changed_elsewhere))
			door.release_focus();door.clear_hint(true)
			await process_frame
			check(hint.modulate.a==0.0,"leaving focus clears the cue")
	game.world.audio.stop_all();game.queue_free();await process_frame;await process_frame
	for failure in failures:push_error(failure)
	print("%s: storage feedback preserves original geometry, %d checks / %d failures"%["PASS" if failures.is_empty() else "FAIL",checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
