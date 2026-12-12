extends SceneTree

var kitchen: Node
var out := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	run.call_deferred()

func button_at(point:Vector2,down:bool) -> void:
	var event:=InputEventMouseButton.new()
	event.position=root.get_final_transform()*point
	event.global_position=event.position
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)
	await process_frame

func run() -> void:
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.unfocusable=true
	kitchen=load("res://modules/restaurant/restaurant.tscn").instantiate()
	kitchen.configure({"food_truck":true,"locale":"zh","repository_path":"user://qa/cycles/recipe.json","letters_path":"user://qa/cycles/letters.json","shift_log_path":"user://qa/cycles/shift.json"})
	root.add_child(kitchen)
	await process_frame
	kitchen._start_shift()
	var world=kitchen.world
	var tool=world._spatula
	await create_timer(.6).timeout
	var start:=Time.get_ticks_usec()
	var fails:Array[String]=[]
	var cycles:=0
	for index in 100:
		var grip:Vector2=tool.to_global(Vector2(-24,0))
		var hover:=InputEventMouseMotion.new()
		hover.position=root.get_final_transform()*grip
		hover.global_position=hover.position
		Input.parse_input_event(hover)
		await process_frame
		await button_at(grip,true)
		if not tool.active or tool.docked:
			fails.append("pickup %d, controls %s, selected %s" % [index+1,world.controls_enabled,tool.can_pick(world.to_local(grip))])
			break
		var in_pot:Vector2=world.pan.point(Vector2(788,544))
		var move:=InputEventMouseMotion.new()
		move.position=root.get_final_transform()*in_pot
		move.global_position=move.position
		move.button_mask=MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(move)
		for step in range(9):await physics_frame
		await button_at(world.to_global(tool.cup_mouth().get_center()),false)
		var waiting:=0
		while not tool.docked and waiting<130:
			waiting+=1
			await physics_frame
		if not tool.docked or tool.active or tool.grip.enabled or not tool.rigid.freeze:
			fails.append("put away "+str(index+1)+" after "+str(waiting)+" steps")
			break
		if world._spatula!=tool or not world.pan.on_stove():
			fails.append("tool or pot identity "+str(index+1))
			break
		cycles+=1
	if not await preload("res://tests/kitchen_legacy/truck_test_teardown.gd").retire(kitchen,self): fails.append("sound device still holds a kitchen voice")
	var result:={"completed":cycles,"target":100,"failures":fails,"elapsed_seconds":(Time.get_ticks_usec()-start)*.000001,"physics_hz":Engine.physics_ticks_per_second}
	print("SPATULA_CYCLES "+JSON.stringify(result))
	FileAccess.open(out.path_join("cycles.json"),FileAccess.WRITE).store_string(JSON.stringify(result))
	quit(0 if fails.is_empty() else 1)
