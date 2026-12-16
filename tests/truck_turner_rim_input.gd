extends "res://tests/truck_turner_flight_input.gd"
## Re-grab a solid at its current painted position. Do not aim consecutive
## strokes at its original spawn point or inject velocities into its body.
func clearance(record:Dictionary, axis:Vector2) -> float:
	var room := INF
	for pixel:Vector2 in record.surface:
		var p:Vector2 = pixel-lens.CENTER
		var cross := p.cross(axis)
		var radius:float = lens.RIM-4.
		room = minf(room, sqrt(maxf(0.,radius*radius-cross*cross))-p.dot(axis))
	return room

func travel(record:Dictionary, axis:Vector2, length:float, frames:int) -> Vector2:
	var at:Vector2 = record.art.position
	var start:Vector2 = at - axis*minf(42.,length*.45) - Vector2(15.,18.)
	var end := start + axis*length
	stroke(start,"down")
	for i in frames:
		stroke(start.lerp(end,float(i+1)/frames),"drag")
		await RenderingServer.frame_post_draw
	stroke(end,"up")
	await create_timer(.38).timeout
	return Vector2(record.art.position)-at

func repeat_push(axis:Vector2, frames:int) -> void:
	var record:Dictionary = lens.pieces[food.get_instance_id()]
	var state:Dictionary = food.get_meta("thermal")
	var face:=int(state.contact_face)
	var flips:Dictionary = lens._last_flip.duplicate()
	var mass:=food.mass
	var work:=float(state.stir_work)
	var grip:Vector2 = lens._rest_pose(0.0)*Vector2(170,0)
	stroke(grip,"down")
	stroke(grip,"up")
	await create_timer(.2).timeout
	check(lens._hover_carry and work==float(state.stir_work),"tap without contact")
	var resting:Vector2 = record.art.position
	var previous:=clearance(record,axis)
	for index in 12:
		var moved:Vector2 = await travel(record,axis,110.,frames)
		var room:=clearance(record,axis)
		print("PUSH ",index," ",axis," travel ",moved," free ",room," work ",state.stir_work," lip ",lens._painted_head)
		if previous>45. and state.stir_work>work:
			check(moved.dot(axis)>6.0,"move through clear pan on stroke "+str(index))
		var rear:=clearance(record,-axis)
		check(rear>=-.1 and room>=-.1 and game.world.pan.contains_food(food),"retained hull")
		check(int(state.contact_face)==face and lens._last_flip==flips,"horizontal strokes cannot flip")
		work=state.stir_work
		previous=room
		if room<5.: break
	# Lift the pointer clear of the food for a clean look at the edge.
	var hover:=InputEventMouseMotion.new()
	hover.position = grip
	hover.global_position = grip
	root.push_input(hover,true)
	await create_timer(.20).timeout
	check(work==float(state.stir_work),"lifting clear does not push")
	check(root.get_texture().get_image().save_png(out.path_join(str(food.get_meta("id"))+"-rim.png"))==OK,"rim frame")
	check(previous<32.,"no invisible stop before rim")
	check(record.art.position.distance_to(resting)>96.,"multiple short shoves really advance")
	var at:Vector2=record.art.position
	await create_timer(.25).timeout
	check(at.distance_to(record.art.position)<1.2,"released food has settled")
	var reverse:=await travel(record,-axis,62.,frames)
	print("REVERSE ",reverse)
	check(reverse.dot(-axis)>6.,"first reverse stroke responds")
	check(is_equal_approx(mass,food.mass) and lens.pieces.size()==1,"one original portion")
	lens.cancel_turner()
	await create_timer(.30).timeout
	var last_pos:Vector2=record.art.position
	lens.leave(true)
	lens.enter()
	var reopened:Vector2=lens.pieces[food.get_instance_id()].art.position
	check(last_pos.distance_to(reopened)<1.0,"restored after repeated pushes")

# A recorded mouse stroke ended far above the food 17 ms before mouse-up.
# Use the painted hand here. _last tracks the cursor and can be far away.
func check_fast_pickup() -> void:
	# The setup timer fires after _process. Finish painting that idle
	# frame before sending both events for the first active frame.
	await RenderingServer.frame_post_draw
	var piece:Dictionary = lens.pieces[food.get_instance_id()]
	var state:Dictionary = food.get_meta("thermal")
	var before:=int(state.contact_face)
	var start:Vector2 = piece.art.position + Vector2(.36,116.24)
	var end:Vector2 = piece.art.position - Vector2(122.98,162.09)
	stroke(start,"down")
	stroke(end,"drag")
	await RenderingServer.frame_post_draw
	var held:Vector2 = lens._painted_head
	var center:Vector2 = piece.art.position
	var gap:=held.distance_to(center)
	var airborne:bool = food.turning
	var supported:=not Geometry2D.intersect_polygons(piece.surface,painted_blade()).is_empty()
	var frame:=root.get_texture().get_image()
	stroke(end,"up")
	await RenderingServer.frame_post_draw
	var jump:=held.distance_to(lens._painted_head)
	var still_under:=not Geometry2D.intersect_polygons(piece.surface,painted_blade()).is_empty()
	var let_go:=root.get_texture().get_image()
	check(airborne and supported and gap<65.0,"held lift starts on the food")
	check(still_under and jump<18.0,"mouse-up does not snap the blade back")
	print("CATCH ",gap," jump ",jump," overlap ",supported," ",still_under)
	check(frame.save_png(out.path_join("fast-held.png"))==OK,"held frame")
	check(let_go.save_png(out.path_join("fast-released.png"))==OK,"release frame")
	await create_timer(.79).timeout
	check(not food.turning and int(state.contact_face)!=before,"the lift turns one face")
	check(game.world.pan.contains_food(food) and lens.pieces.size()==1,"fast lift lands in the pan")

func painted_blade() -> PackedVector2Array:
	var points:=PackedVector2Array()
	if lens._draw_hand!=null:
		for corner:Vector2 in lens.BLADE_CORNERS:
			points.append(lens._draw_hand.face(corner))
	return points

func run() -> void:
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for item in ["carrot","mushroom"]:
		if await start_food(item):
			if item=="carrot": await check_fast_pickup()
			await repeat_push(Vector2.RIGHT if item=="carrot" else Vector2.LEFT, 3 if item=="carrot" else 9)
			lens.leave(true)
		game.world.audio.stop_all()
		game.queue_free()
		await process_frame
	print("GRIP_RESULT ",checks," ",errors)
	quit(int(not errors.is_empty()))
