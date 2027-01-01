extends "res://tests/truck_turner_flight_input.gd"
## Call the shipped input handlers. Contact is measured on the same body
## throughout, including the first rendered frame after releasing the mouse.

func hover(point:Vector2) -> void:
	var event:=InputEventMouseMotion.new()
	event.position=point
	event.global_position=point
	root.push_input(event,true)

func test_rim_and_hover() -> void:
	# Drop on the annulus between the physical lip limit and the visible rim.
	# A hand can wait there without either sweeping food or parking the tool.
	var grip:Vector2 = lens._rest_pose(0.0)*Vector2(162,0)
	var rim:Vector2 = lens.CENTER-Vector2(lens.RIM-12,0)
	var apron:Vector2 = lens.CENTER-Vector2(lens.RIM+10,0)
	var above:Vector2 = lens.CENTER-Vector2(205,133)
	var state:Dictionary = food.get_meta("thermal")
	var dry := float(state.stir_work)
	for direct in [true,false]:
		stroke(grip,"down")
		if not direct:
			await RenderingServer.frame_post_draw
			stroke(grip.lerp(rim,.5),"drag")
			stroke(rim,"drag")
		stroke(rim,"up")
		await create_timer(.37).timeout
		check(lens._keep_grip and lens._hover_carry and lens._lifting,"a towel pickup can stop over the rim "+str(direct))
		hover(above)
		await RenderingServer.frame_post_draw
		check(lens._lifting and lens._carry_pose().face(lens.BLADE_LIP).distance_to(above)<1.0,"re-aim without another pickup "+str(direct))
		stroke(apron,"down")
		check(lens._lifting and not lens._turner_on_pan(),"reach from just beyond the rim without a phantom hit")
		stroke(above,"drag")
		stroke(above,"up")
		await create_timer(.52).timeout
		check(lens._keep_grip and lens._hover_carry,"inward stroke keeps the grip "+str(direct))
		stroke(grip,"down")
		stroke(grip,"up")
		# No artificial motion after a deliberate put-down.
		await create_timer(.32).timeout
		check(not lens._hovered and not lens._hover_carry and lens._painted_head.distance_to(lens.PARK)<1.0,"stationary release parks without picking up again")
	check(float(state.stir_work)==dry,"no stir on the empty rim")
	# Return over the utensil in a single move, then hold still. Leaving
	# the cloth or cancelling before the landing must clear this intention.
	for stay in [true,false]:
		stroke(grip,"down")
		stroke(grip,"up")
		hover(above)
		await RenderingServer.frame_post_draw
		stroke(grip,"down")
		stroke(grip,"up")
		hover(grip)
		await create_timer(.05).timeout
		check(not lens._hovered,"no bounce in flight")
		if not stay: hover(grip+Vector2(115,0))
		await create_timer(.26).timeout
		print("LANDING stayed ",stay," hover ",lens._hovered," pulse ",lens._hover_height," return ",lens._return_time," grip ",grip," armed ",lens._hover_on_landing)
		check(lens._hovered==stay and (lens._hover_height>4.0)==stay,"hover on landing only if still above the metal "+str(stay))
		hover(grip+Vector2(115,0))
		await create_timer(.16).timeout
	check(not lens._hovered and not lens._lifting and float(state.stir_work)==dry,"cloth and pan reset after repeated pickups")
	# Measure the actual painted handle at a constant pointer speed.
	var previous := Vector2.ZERO
	var peak := 0.0
	var error := 0.0
	for y in [360,425,475,530]:
		for x in range(550,795,4):
			var point := Vector2(x,y)
			var hand = lens._working_pose(point)
			var end:Vector2 = hand.face(Vector2(lens.Hand.TIP,0))
			if x!=550: peak=maxf(peak,previous.distance_to(end)/4.0)
			error=maxf(error,hand.face(lens.BLADE_LIP).distance_to(point))
			previous=end
	print("WRIST_GAIN ",peak," LIP_ERROR ",error)
	check(peak<3.8 and error<.01,"left wrist eases without pointer lag")

# Geometry case only. A narrow cut sits at the far edge, still entirely
# within the safe radius. The separate carrot case uses the live body.
func test_outer_edge(above:Vector2) -> void:
	var cut:=Rect2(760,95,62,13)
	var probe:=Vector2(791,100)
	var sample:Dictionary={"bounds":cut,"surface":PackedVector2Array([
		cut.position,Vector2(cut.end.x,cut.position.y),cut.end,Vector2(cut.position.x,cut.end.y)])}
	var tip:Vector2=lens._tap_support(probe,sample)
	if not check(tip.is_finite(),"real blade can reach the outer cut"): return
	var lip:Vector2=lens._lip_under_edge(lens._head_point(probe).lerp(tip,.55),sample)
	check(lip.distance_to(lens.CENTER)>lens.LIP_RANGE,"sample exercises the extended lip")
	# Supply one frame of support, then use the regular mouse path.
	lens._under=lip
	var expected:Vector2=lens._working_pose(lip).origin
	hover(Vector2(lens.CENTER.x,888))
	await RenderingServer.frame_post_draw
	check(lens._painted_head.distance_to(expected)<1.0 and not lens._turner_on_pan(),"outer lip lifts where it was drawn")
	hover(Vector2(1225,435))
	await create_timer(.15).timeout
	check(lens._carry_pose().face(lens.BLADE_LIP).distance_to(lip)<1.0,"another outside move cannot pull the hand inward")
	hover(above)
	await RenderingServer.frame_post_draw
	check(lens._carry_pose().face(lens.BLADE_LIP).distance_to(above)<1.0,"first fresh aim releases the outer lip")

func test_regrip() -> void:
	# Stay above the food lane so a handoff cannot move the test ingredient.
	var grip:Vector2=lens._rest_pose(0.0)*Vector2(170,0)
	var center:Vector2=lens.CENTER
	var a:=center+Vector2(-96,-186)
	var b:=a+Vector2(115,0)
	var state:Dictionary=food.get_meta("thermal")
	var dry:=float(state.stir_work)
	stroke(grip,"down")
	await RenderingServer.frame_post_draw
	stroke(Vector2(332,192),"drag")
	stroke(a,"drag")
	await RenderingServer.frame_post_draw
	stroke(b,"up")
	check(lens._keep_grip and lens._turner_on_pan(),"a drag from the towel also keeps the handle")
	# Aim across the pan before the previous mouse-up has even painted.
	hover(a)
	await RenderingServer.frame_post_draw
	check(lens._hover_carry and not lens._turner_on_pan(),"re-aim interrupts release on the next frame")
	var lip:Vector2=lens._carry_pose().face(lens.BLADE_LIP)
	check(lip.distance_to(a)<1.0,"no gap between handoff and next contact")
	hover(lens.pieces[food.get_instance_id()].art.position)
	await RenderingServer.frame_post_draw
	hover(a)
	await RenderingServer.frame_post_draw
	check(float(state.stir_work)==dry,"re-aiming across the carrot does not push it")
	await test_outer_edge(a)
	# One hand stays on the spatula while the other turns the heat up
	# and down. The knob must also retain its drag after button-down.
	var dial:Vector2 = lens.knob.get_global_transform()*lens.knob.CENTER
	for n in [2,0]:
		var setting:Vector2 = dial + Vector2.UP.rotated(lens.knob.DETENTS[n])*48.0
		hover(dial)
		stroke(dial,"down")
		check(lens.knob.turning,"dial holds the pointer throughout a heat adjustment")
		stroke(setting,"drag")
		stroke(setting,"up")
		await RenderingServer.frame_post_draw
		check(lens.knob.level_index==n and not lens.knob.turning,"dial follows the drag to "+str(n))
		check(lens._keep_grip and lens._hover_carry,"heat adjustment leaves the spatula in hand")
	hover(a)
	await RenderingServer.frame_post_draw
	check(lens._carry_pose().face(lens.BLADE_LIP).distance_to(a)<1 and float(state.stir_work)==dry,"resume aiming without moving the food")
	stroke(a,"down")
	var margin:=center+Vector2(0,-lens.RIM-12)
	stroke(margin,"up")
	await create_timer(.43).timeout
	check(lens._hover_carry and not lens._turner_on_pan(),"a slight rim overshoot keeps the grip")
	stroke(grip,"down")
	stroke(grip,"up")
	await create_timer(.31).timeout
	check(not lens._hover_carry and lens._painted_head.distance_to(lens.PARK)<1.0,"cloth parks a dragged tool")
	stroke(a,"down")
	stroke(b,"up")
	await create_timer(.60).timeout
	check(not lens._hover_carry and lens._painted_head.distance_to(lens.PARK)<1.0,"direct skillet shortcut still returns")
	check(float(state.stir_work)==dry,"empty callbacks never stir")

func check_released(label:String) -> void:
	# On a stationary pointer the edge of the bite may still be propped up.
	# Check its exact identity and then slide off it without applying force.
	var heat:Dictionary=food.get_meta("thermal")
	var work:=float(heat.stir_work)
	var face:=int(heat.contact_face)
	var touching:bool=lens._turner_on_pan()
	print("RELEASE ",label," hovering ",lens._hover_carry," edge ",touching," poised ",lens._poised==food.get_instance_id())
	check(lens._keep_grip and lens._hover_carry and lens._lifting and lens._dwell==0.0 and lens._finish_time==0.0,label)
	if touching:
		check(lens._under.is_finite() and lens._poised==food.get_instance_id() and lens._solid_under(lens._grip_cursor)==lens._poised,"only the aimed bite rests on the lip")
	hover(lens.CENTER+Vector2(-96,-186))
	await RenderingServer.frame_post_draw
	check(lens._hover_carry and not lens._turner_on_pan() and not lens._under.is_finite(),"blade clears the pan on moving away")
	check(float(heat.stir_work)==work and int(heat.contact_face)==face and not food.turning,"lifting clear cannot stir or flip")

func test_bite() -> void:
	var id:=food.get_instance_id()
	var record:Dictionary=lens.pieces[id]
	var heat:Dictionary=food.get_meta("thermal")
	var dry:=float(heat.stir_work)
	var before:=int(heat.contact_face)
	var origin:Vector2=record.art.position
	var grip:Vector2=lens._rest_pose(0.0)*Vector2(180,0)
	stroke(grip,"down")
	stroke(grip,"up")
	await create_timer(.16).timeout
	check(lens._hover_carry and lens._lifting,"tap lifts grip")
	var raised:Vector2=lens._painted_head
	hover(Vector2(lens.CENTER.x,888))
	await RenderingServer.frame_post_draw
	check(lens._hover_carry and lens._painted_head.distance_to(raised)<1.0,"no jump from towel to bottom gutter")
	hover(origin)
	await RenderingServer.frame_post_draw
	check(lens._lifting and dry==heat.stir_work,"hover above food without pushing")
	# At low input rates the pointer can go straight from the bite to the
	# bottom gutter. Compare with the same exit through empty pan.
	var gutter:=Vector2(lens.CENTER.x,888)
	for direct in [true,false]:
		await create_timer(.16).timeout
		check(lens._poised==id and lens._under.is_finite() and record.get("edge_lift",0.0)>.5,"lip supports the actual carrot before exit "+str(direct))
		if not direct:
			hover(lens.CENTER+Vector2(-96,-186))
			await RenderingServer.frame_post_draw
		var hand_before:Vector2=lens._painted_head
		if direct: check(root.get_texture().get_image().save_png(out.path_join("aim-over-carrot.png"))==OK,"carrot supported")
		hover(gutter)
		await RenderingServer.frame_post_draw
		check(lens._keep_grip and lens._hover_carry and lens._lifting and lens._painted_head.distance_to(hand_before)<1.0,"gutter holds the hand clear of the rim "+str(direct))
		check(not lens._turner_on_pan() and not lens._under.is_finite() and lens._poised==0,"no ghost support on the first frame "+str(direct))
		if direct: check(root.get_texture().get_image().save_png(out.path_join("aim-exit.png"))==OK,"first frame clear")
		await create_timer(.19).timeout
		check(is_zero_approx(float(record.get("edge_lift",0.0))) and not lens._turner_on_pan(),"edge settles without another mouse event "+str(direct))
		check(heat.contact_face==before and heat.stir_work==dry and not food.turning,"leaving cannot push or turn the bite "+str(direct))
		if direct: check(root.get_texture().get_image().save_png(out.path_join("aim-settled.png"))==OK,"carrot settled")
		hover(origin)
		await RenderingServer.frame_post_draw
		check(lens._poised==id and lens._under.is_finite(),"re-enter without regripping "+str(direct))
	var a:=origin+Vector2(-42,-14)
	var b:=a+Vector2(92,0)
	hover(a)
	stroke(a,"down")
	for i in 40:
		stroke(a.lerp(b,(i+1)/40.0),"drag")
		await RenderingServer.frame_post_draw
	stroke(b,"up")
	await create_timer(.65).timeout
	check(heat.stir_work>dry and heat.contact_face==before and lens._last_flip.is_empty(),"a slow push stays flat")
	var displacement:float=record.art.position.x-origin.x
	check(displacement>18.0,"the push moves food even after settling")
	print("SLIDE ",displacement)
	var idle:=float(heat.stir_work)
	await check_released("tap grip stays lifted between strokes")
	var original:Vector2=lens.CENTER+Vector2(-215,110)
	var original_sweep:PackedVector2Array=lens._blade_sweep(original,original+Vector2(0,-160))
	print("OLD LEFT PATH overlapped=",not Geometry2D.intersect_polygons(record.surface,original_sweep).is_empty())
	var empty:Vector2=lens.CENTER+Vector2(222,94)
	var path:PackedVector2Array=lens._blade_sweep(empty,empty+Vector2(0,-160))
	check(Geometry2D.intersect_polygons(record.surface,path).is_empty(),"entire blade clears the bite")
	stroke(empty,"down")
	stroke(empty+Vector2(0,-160),"up")
	await create_timer(.65).timeout
	check(float(heat.stir_work)==idle and heat.contact_face==before,"empty arc neither stirs nor flips")
	for attempt in 3:
		var side:= -1 if attempt==1 else 1
		var deliberate:=attempt==2
		var center:Vector2=record.art.position
		var face:=int(heat.contact_face)
		var p:=center+Vector2(-side*46,18)
		stroke(p,"down")
		var strokes:=40 if deliberate else 8
		for i in strokes:
			var t:=(i+1)*PI/(2.0*strokes)
			p=center+Vector2(side*(64*sin(t)-46),18-74*(1.0-cos(t)))
			stroke(p,"drag")
			await RenderingServer.frame_post_draw
		stroke(p,"up")
		await RenderingServer.frame_post_draw
		print("ARC ",side," strokes ",strokes," turning ",food.turning," start ",center," at ",record.art.position)
		check(food.turning and blade_under(record),"arc scoops from either side")
		await create_timer(.08).timeout
		check(food.height_above_pan()>4 and record.art.z_index>lens._top.z_index,"food rises over the shaft")
		check(lens._turner_on_pan() and blade_under(record),"blade follows the release")
		await create_timer(.68).timeout
		check(heat.contact_face!=face and not food.turning,"arc changes the cooking face")
		await check_released("release restores hover grip")
	# Start below the carrot, tuck the tip under it and travel more
	# slowly than a flick. Don't make the player draw a sideways hook.
	var low:Vector2 = record.art.position+Vector2(0,38)
	var prior_face:=int(heat.contact_face)
	stroke(low,"down")
	for i in range(1,37):
		stroke(low-Vector2(0,3*i),"drag")
		await RenderingServer.frame_post_draw
	stroke(low-Vector2(0,108),"up")
	await create_timer(.82).timeout
	check(heat.contact_face!=prior_face and not food.turning,"slow straight scoop lifts, turns and lands")
	var start_x:float = record.art.position.x
	var centre:Vector2 = record.art.position
	stroke(centre-Vector2(90,0),"down")
	stroke(centre+Vector2(90,0),"up")
	await create_timer(.38).timeout
	var across:float=record.art.position.x-start_x
	print("FAST_PUSH ",across)
	check(across>46.0 and across<125.0,"single-frame sweep carries the slice a bounded distance")
	check(heat.contact_face!=prior_face and not food.turning,"single-frame push doesn't flip")
	centre=record.art.position
	stroke(centre+Vector2(80,0),"down")
	stroke(centre-Vector2(108,0),"drag")
	check(record.pending.x<0.0,"long inward stroke starts the glide")
	stroke(centre+Vector2(20,0),"up")
	check(record.pending.x>=-.01,"same-frame reversal brakes an exhausted push")
	stroke(grip,"down")
	stroke(grip,"up")
	await create_timer(.35).timeout
	check(not lens._hover_carry and lens._painted_head.distance_to(lens.PARK)<1.0,"tap the cloth to put it down")
	stroke(grip,"down")
	stroke(grip,"up")
	hover(record.art.position)
	await process_frame
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await create_timer(.37).timeout
	check(not lens._hover_carry and lens._painted_head.distance_to(lens.PARK)<1.0,"loss of focus releases tap carry")
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)

func test_cancel_and_reopen() -> void:
	var id:=food.get_instance_id()
	var heat:Dictionary = food.get_meta("thermal")
	var side:=int(heat.contact_face)
	var work:=float(heat.stir_work)
	var grip:Vector2 = lens._rest_pose(0.0)*Vector2(171,0)
	for attempt in 2:
		var at:Vector2 = lens.pieces[id].art.position
		stroke(grip,"down")
		stroke(grip,"up")
		hover(at)
		await create_timer(.2).timeout
		await RenderingServer.frame_post_draw
		if not check(lens._poised==id and lens._under.is_finite(),"same bite within reach"): return
		if attempt==0:
			var before:Vector2 = lens._painted_head
			for pressed in [true,false]:
				var button:=InputEventMouseButton.new()
				button.button_index=MOUSE_BUTTON_RIGHT
				button.pressed=pressed
				button.position=at
				button.global_position=at
				root.push_input(button,true)
			check(lens._return_from.distance_to(before)<.5,"cancel returns from the visible lip")
			check(not lens._keep_grip and not lens._turner_on_pan(),"cancel releases the bite")
			await create_timer(.37).timeout
			check(heat.contact_face==side and heat.stir_work==work and not food.turning,"cancel does not cook the other side")
		else:
			stroke(at,"down")
			stroke(at,"up")
			if not check(food.turning,"a fresh tap lifts after cancellation"): return
	await create_timer(.11).timeout
	await RenderingServer.frame_post_draw
	if not check(food.turning and lens.pieces.has(id),"switch during the toss"): return
	for n in 2:
		var old:Dictionary=lens.pieces[id]
		var origin:Vector2=old.art.position
		lens.leave(true)
		lens.enter()
		if not check(lens.pieces.has(id) and lens.pieces.size()==1,"one projection on return "+str(n)): return
		var part:Dictionary=lens.pieces[id]
		check(part.body==food and part.art.position.distance_to(origin)<.5,"same body and coordinates without a physics tick")
		check(not lens._turner_on_pan() and not lens._keep_grip and lens._poised==0,"no hand restored with projection")
		check(lens._solid_under(part.art.position)==0,"cannot pick up a slice in flight")
	await create_timer(.74).timeout
	check(not food.turning and heat.contact_face!=side,"one completed turn after two switches")
	if not check(lens.pieces.has(id),"same landed bite"): return
	var landed:Dictionary=lens.pieces[id]
	check(lens._solid_under(landed.art.position)==id,"landed projection accepts a new contact")

func test_neighbours() -> void:
	if not await start_food("potato"): return
	lens.leave(true)
	if not check(game.world.spawn_ingredient(game._definition("mushroom")),"mushroom taken"): return
	var mushroom:RigidBody2D=game.world._held
	game.world.drop_into_pan()
	await create_timer(1.4).timeout
	lens.enter()
	await create_timer(.3).timeout
	if not check(lens.pieces.size()==2,"two distinct ingredients settled"): return
	# Place the neighbouring slice at the shoulder of the visible blade.
	# Both outlines must intersect, so merely shrinking the hit area fails.
	var target:Dictionary=lens.pieces[mushroom.get_instance_id()]
	var other:Dictionary=lens.pieces[food.get_instance_id()]
	var old:Vector2=other.art.position
	var aim:Vector2=target.art.position
	var side:=1.0 if old.x>aim.x else -1.0
	var correction:Vector2=(aim+Vector2(side*44.0,0)-old)*.5
	other.slide+=correction.x
	other.depth+=correction.y
	target.slide-=correction.x
	target.depth-=correction.y
	await process_frame
	await RenderingServer.frame_post_draw
	aim=target.art.position
	print("NEIGHBOURS ",aim," ",other.art.position," correction ",correction)
	check((other.art.position-aim).distance_to(Vector2(side*44,0))<3,"matched shoulder fixture")
	var a:=aim+Vector2(0,50)
	var b:=aim-Vector2(0,87)
	for piece in [target,other]:
		check(not Geometry2D.intersect_polygons(piece.surface,lens._blade_sweep(a,b)).is_empty(),"both pieces touched")
	var before:=int(mushroom.get_meta("thermal").contact_face)
	var neighbour:=int(food.get_meta("thermal").contact_face)
	var work:=float(food.get_meta("thermal").stir_work)
	stroke(a,"down")
	stroke(b,"up")
	await RenderingServer.frame_post_draw
	check(mushroom.turning and not food.turning,"only the centred bite lifts")
	check(target.art.z_index>other.art.z_index,"raised mushroom over resting potato")
	check(food.get_meta("thermal").stir_work>work,"potato nudged on the shoulder")
	await create_timer(.86).timeout
	check(mushroom.get_meta("thermal").contact_face!=before and food.get_meta("thermal").contact_face==neighbour,"only the aimed bite changes face")
	check(not food.turning and not mushroom.turning and lens.pieces.size()==2,"both land in pan")
	check(absf(mushroom.pan_yaw)>.12 and is_zero_approx(food.pan_yaw),"only the turned mushroom retains wrist rotation")
	check(absf(angle_difference(target.art.rotation,mushroom.rotation-game.world.pan.angle+mushroom.pan_yaw))<.01,"touch follows the landed angle")
	lens.leave(true)

func run() -> void:
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if await start_food("carrot"):
		await test_rim_and_hover()
		await test_regrip()
		await test_bite()
		if errors.is_empty(): await test_cancel_and_reopen()
		lens.leave(true)
	game.world.audio.stop_all()
	game.queue_free()
	await process_frame
	await test_neighbours()
	game.world.audio.stop_all()
	game.queue_free()
	await process_frame
	print("GRIP_RESULT ", checks, " ", errors)
	quit(int(not errors.is_empty()))
