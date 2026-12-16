extends "res://tests/truck_turner_flight_input.gd"
## Measure rendered input, without GPU readback or file writes inside the sample.
## Run with --max-fps 60 and no --fixed-fps. Durations are observations, not gates.

func stats(values:PackedInt64Array) -> Dictionary:
	var ordered := values.duplicate()
	ordered.sort()
	var stalls := 0
	for us in ordered:
		if us>33333: stalls+=1
	return {"n":ordered.size(),"median_us":ordered[(ordered.size()-1)>>1],
		"p95_us":ordered[ceili(ordered.size()*.95)-1],"worst_us":ordered[-1],"over_33ms":stalls}

func fine_push() -> void:
	var p:Vector2 = lens.pieces[food.get_instance_id()].art.position-Vector2(30,24)
	stroke(p-Vector2(13,0),"down")
	stroke(p,"drag")
	await RenderingServer.frame_post_draw
	var heat:Dictionary = food.get_meta("thermal")
	var before := float(heat.stir_work)
	for i in 16:
		stroke(p+Vector2(.20 if i%2 else -.20,0),"drag")
	stroke(p,"drag")
	check(heat.stir_work==before,"stationary jitter does not push")
	for i in range(1,81):
		stroke(p+Vector2(i*.25,0),"drag")
		if i%8==0: await RenderingServer.frame_post_draw
	var change := float(food.get_meta("thermal").stir_work)-before
	reports["fine_push"]=change
	check(absf(change-20.0/(2.55*160.0))<.002 and not food.turning,"quarter-pixel steps still push without flipping")
	stroke(p+Vector2(20,0),"up")
	await create_timer(.42).timeout

func pace(packets:int) -> void:
	var frames := PackedInt64Array()
	var input := PackedInt64Array()
	var at:Vector2 = lens.CENTER-Vector2(222,0)
	var error := 0.0
	var outside := false
	stroke(at,"down")
	var prev := Time.get_ticks_usec()
	for n in 168:
		# Reversals and occasional long single-frame crossings, always lateral.
		var next:Vector2 = lens.CENTER+Vector2(222.0*sin((n+1)*.197),0)
		if n%13==0: next.x = lens.CENTER.x+(-220.0 if n%2 else 220.0)
		var start := Time.get_ticks_usec()
		for j in range(1,packets+1):
			stroke(at.lerp(next,float(j)/packets),"drag")
		var dispatched := Time.get_ticks_usec()-start
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if n>=24:
			frames.append(now-prev)
			input.append(dispatched)
			error=maxf(error,lens._painted_head.distance_to(lens._working_pose(next).origin))
			for piece in lens.pieces.values():
				if piece.body.turning or not game.world.pan.contains_food(piece.body): outside=true
		prev=now
		at=next
	stroke(at,"up")
	await create_timer(.52).timeout
	check(not outside and lens.pieces.size()==2,"two ingredients stay down through reversals")
	check(error<.15,"same-frame painted head follows last input")
	check(lens._painted_head.distance_to(lens.PARK)<1,"released on cloth")
	var key := str(packets)
	reports[key]={"frame":stats(frames),"dispatch":stats(input),"max_error":error,
		"frames_us":Array(frames),"dispatch_us":Array(input)}
	print("PACE ",key," ",stats(frames)," ",stats(input)," drift ",error)

func run() -> void:
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if not await start_food("carrot"):
		quit(4)
		return
	await fine_push()
	lens.leave(true)
	check(game.world.spawn_ingredient(game._definition("mushroom")),"take mushroom")
	game.world.drop_into_pan()
	await create_timer(1.3).timeout
	lens.enter()
	await create_timer(.36).timeout
	for packets in [1,12]: await pace(packets)
	var out_file := FileAccess.open(out.path_join("pacing.json"),FileAccess.WRITE)
	out_file.store_string(JSON.stringify({"results":reports,"errors":errors},"  "))
	out_file.close()
	lens.leave(true)
	game.world.audio.stop_all()
	game.queue_free()
	await process_frame
	print("GRIP_RESULT ",checks," ",errors)
	quit(int(not errors.is_empty()))
