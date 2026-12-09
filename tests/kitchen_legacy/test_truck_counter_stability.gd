extends SceneTree

const Restaurant = preload("res://modules/restaurant/restaurant.tscn")
var failures: Array[String] = []
var folder := ""
var game

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): folder=arg.trim_prefix("--qa-out=")
	call_deferred("run")

func verify(value: bool, label: String) -> void:
	if not value: failures.append(label)

func run() -> void:
	root.size=Vector2i(1280,757)
	root.content_scale_size=Vector2i(1600,946)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	game=Restaurant.instantiate()
	game.configure({"food_truck":true,"repository_path":"user://qa/counter/book.json"})
	root.add_child(game)
	await process_frame
	game._start_shift()
	var w=game.world
	var pan=w.pan
	await create_timer(.55).timeout
	var start: Vector2=pan.rigid.position
	var wood=w.utensils[1]
	var spoon=w.utensils[2]
	var blade=w._spatula
	blade.take(w.to_local(blade.to_global(blade.art_rect().position+blade.art_rect().size*Vector2(.86,.52))))
	var drift:=0.0
	for at: Vector2 in [Vector2(943,576),Vector2(800,586),Vector2(950,578)]:
		blade.grip.target=w.to_global(pan.point(at))
		for tick in 50:
			await physics_frame
			drift=maxf(drift,pan.rigid.position.distance_to(start))
	blade.grip.target=w.to_global(blade.cup_mouth().get_center())
	blade.release_tool(true)
	for tick in 360:
		await physics_frame
		if blade.docked: break
	verify(drift<3 and blade.docked and pan.on_stove(),"crossing the rim leaves the seated pan in place")
	verify(wood.docked and spoon.docked and wood.rigid.position==wood.home and spoon.rigid.position==spoon.home,"neighbouring tools stay put")
	for other in [wood,spoon]:
		verify(other.rigid.get_collision_exceptions().has(blade.rigid),"loose tools can pass each other")
	if not blade.docked: blade.dock()
	if w.spawn_ingredient(game._definition("carrot")) and is_instance_valid(w._held):
		var carrot=w._held
		carrot.position=w._stations.chop.get_center()
		w.drop_held(false,false)
		await create_timer(.5).timeout
		if w.spawn_ingredient(game._definition("potato")) and is_instance_valid(w._held):
			var potato=w._held
			verify(potato.get_collision_exceptions().has(carrot),"lifting food clears the prepared board")
			potato.position=w._stations.chop.get_center()+Vector2(75,0)
			w.drop_held(false,false)
			verify(not potato.get_collision_exceptions().has(carrot),"setting the food down restores its contacts")
		else:
			verify(false,"potato was picked up")
	else:
		verify(false,"carrot was picked up")
	game._change_heat("low")
	if DisplayServer.get_name()!="headless" and not folder.is_empty():
		for level in ["off","low","medium","high"]:
			game._change_heat(level)
			await create_timer(.25).timeout
			for i in 5:
				await create_timer(.071).timeout
				await RenderingServer.frame_post_draw
				var image:=root.get_texture().get_image()
				var rect:=Rect2i(Vector2(1000,650)*Vector2(image.get_size())/Vector2(1600,946),Vector2(400,200)*Vector2(image.get_size())/Vector2(1600,946))
				image.get_region(rect).save_png(folder.path_join("%s-%d.png"%[level,i]))
	verify(pan.on_stove(),"the heat is still applied to the same seated pan")
	print("COUNTER_STABILITY pan_px=",drift," failures=",failures)
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
