extends SceneTree
## Real doors and buttons with a controlled street arrival on an isolated save.
## SHOP_QA_DIR, SHOP_QA_LANG, optional SHOP_QA_PATCH, --final-save=user://qa/shops.json.
var host
var out := OS.get_environment("SHOP_QA_DIR")
var lang := OS.get_environment("SHOP_QA_LANG")
var issues:Array[String] = []
var cues:Array[String] = []
var count := 0
var tag := ""
var capture := AudioEffectCapture.new()
var food_mix := AudioEffectCapture.new()

func listen(name:String) -> void:
	var frames:=food_mix.get_buffer(food_mix.get_frames_available())
	var samples:=PackedByteArray()
	samples.resize(frames.size()*2)
	var peak:=0.0
	for i in frames.size():
		var mono:float = (frames[i].x+frames[i].y)*.5
		peak=maxf(peak,absf(mono))
		samples.encode_s16(i*2,clampi(roundi(mono*32767),-32768,32767))
	if not verify(peak>.0001 and frames.size()>500,"rendered audio "+name):return
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=int(AudioServer.get_mix_rate())
	clip.data=samples
	verify(clip.save_to_wav(out+"/"+name+".wav")==OK,"captured "+name)

func _initialize()->void:
	if out.is_empty() or lang not in ["zh","en"] or "--final-save=user://qa/shops.json" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var patch := OS.get_environment("SHOP_QA_PATCH")
	if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
		quit(3)
		return
	create_timer(151.0).timeout.connect(func():push_error("Shop test timeout at "+tag);quit(8))
	run.call_deferred()

func verify(ok:bool,label:String)->bool:
	count+=1
	if not ok:
		issues.append(tag+" "+label)
		printerr("MISS ",issues.back())
	return ok

func key(code:Key)->void:
	for down:bool in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=code
		event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func click(button:Control,inside:Control=null)->void:
	await click_at(button.get_global_transform_with_canvas()*(button.size*.5),inside)

func click_at(p:Vector2,inside:Control=null)->void:
	if inside!=null:
		p=inside.container.get_global_transform_with_canvas()*inside.viewport.get_final_transform()*p
	for action:String in ["motion","press","release"]:
		var event:InputEventMouse
		if action=="motion":
			event=InputEventMouseMotion.new()
		else:
			var b:=InputEventMouseButton.new()
			b.button_index=MOUSE_BUTTON_LEFT
			b.pressed=action=="press"
			b.button_mask=MOUSE_BUTTON_MASK_LEFT if b.pressed else 0
			event=b
		event.position=p
		event.global_position=p
		root.push_input(event,true)
		await process_frame

func snap(which:String)->void:
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	verify(im.save_png(out+"/"+tag+"-"+which+".png")==OK,"capture "+which)

func settle()->void:
	var until:=Time.get_ticks_msec()+12000
	await process_frame
	while (host.busy or host.has_node("SceneTransition")) and Time.get_ticks_msec()<until:
		await process_frame
	await create_timer(.12).timeout
	verify(not host.busy and not host.has_node("SceneTransition"),"no remaining input guard")

func read_foley(direction:String)->void:
	var peak:=0.0
	var frames:=capture.get_buffer(capture.get_frames_available())
	for v:Vector2 in frames:
		peak=maxf(peak,maxf(absf(v.x),absf(v.y)))
	print("FOLEY ",tag," ",direction," ",peak)
	verify(peak>.0001,"audible "+direction+" on the foley bus")
	if tag.begins_with("1-food") and not frames.is_empty():
		var samples:=PackedByteArray()
		samples.resize(frames.size()*2)
		for i in frames.size():
			samples.encode_s16(i*2,clampi(roundi((frames[i].x+frames[i].y)*16383),-32768,32767))
		var clip:=AudioStreamWAV.new()
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate=int(AudioServer.get_mix_rate())
		clip.data=samples
		verify(clip.save_to_wav(out+"/"+direction+".wav")==OK,"capture "+direction)

func turner_event(view:Control,p:Vector2,kind:String) -> void:
	var event:InputEventMouse
	if kind=="move" or kind=="drag":
		event=InputEventMouseMotion.new()
	else:
		var button:=InputEventMouseButton.new()
		button.button_index=MOUSE_BUTTON_LEFT
		button.pressed=kind=="down"
		event=button
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if kind in ["down","drag"] else 0
	event.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*p
	event.global_position=event.position
	root.push_input(event,true)

func towel_input(view:Control,day:int)->void:
	var lens=view.kitchen.pan_closeup
	var pan=view.kitchen.world.pan
	var pan_at:Vector2=pan.rigid.position
	var rest:Transform2D=lens._rest_pose(0.0)
	var grip_x:float=[0.0,157.0,208.0,104.0,50.0,185.0][day]
	var handle:Transform2D=lens.Turner.turner_handle_pose(rest,lens._neck(),lens.PARK_ANGLE,lens.REST_PITCH,lens.REST_ROLL,lens.CAMERA_ELEVATION,lens.REST_SCALE)
	var grip:Vector2=(rest if grip_x<=lens._neck() else handle)*Vector2(grip_x,0)
	var park:Vector2=lens.PARK
	var shoulder:Vector2=rest*Vector2(50,0)
	var tip:Vector2=handle*Vector2(224,0)
	verify(lens._painted_head.distance_to(park)<.1,"turner begins on the cloth")
	for p:Vector2 in [park,shoulder,grip,tip]:
		verify(lens._tool_hit(p),"metal accepts pickup")
		for n in ["SeasonFromPan","AddPrep","SwapView"]:
			verify(not lens.get_node(n).get_rect().has_point(p),"buttons clear towel "+n)
	turner_event(view,grip+Vector2(72,0),"move")
	await process_frame
	verify(not lens._hovered,"cloth beside grip does not hover")
	var hover_point:Vector2=grip if day%2 else park
	# Send the motion on a process tick, not from the previous screenshot's
	# frame_post_draw. Check the painted peak even if a frame takes >100 ms.
	await process_frame
	turner_event(view,hover_point,"move")
	var height:=0.0
	var heights:=PackedFloat32Array()
	var end_at:=Time.get_ticks_msec()+550
	for frame in 36:
		await RenderingServer.frame_post_draw
		heights.append(park.y-lens._painted_head.y)
		height=maxf(height,heights[-1])
		if height>14 or Time.get_ticks_msec()>=end_at: break
	print("HOVER_FRAMES ",day," ",heights," active=",lens._hovered)
	verify(lens._hovered and height>14,"hover gives one upward pulse")
	# Read the outer viewport after its subviewport has been composited.
	await snap("hover")
	for i in 3:
		turner_event(view,hover_point+Vector2(i,0),"move")
		await process_frame
	await create_timer(.29).timeout
	await RenderingServer.frame_post_draw
	var settle:float=park.y-lens._painted_head.y
	verify(absf(settle-6)<.2 and height>settle,"hover settles under a steady pointer")
	if day==2 or day==4:
		turner_event(view,grip+Vector2(96,0),"move")
		await create_timer(.17).timeout
		verify(not lens._hovered and lens._painted_head.distance_to(park)<.1,"mouse out rests on cloth")
	turner_event(view,grip,"down")
	await create_timer(.17).timeout
	verify(lens._lifting and not lens._turner_on_pan(),"handle lifts without stirring")
	var pose:Transform2D=lens.Turner.turner_projection(lens._carry_angle,lens._carry_pitch,lens._carry_roll,lens.CAMERA_ELEVATION,lens._carry_scale)
	var raised:Vector2=lens.Turner.metal_point(Vector2(grip_x,0),lens._neck(),lens._carry_angle,lens._carry_pitch,lens._carry_roll,lens.CAMERA_ELEVATION,lens._carry_scale)
	verify((lens._painted_head+raised).distance_to(grip)<24.0,"hand stays on the selected grip")
	verify(lens._painted_head.distance_to(park)<30,"grabbing the raised handle does not pull the blade down")
	for corner in [Vector2(-40,-31.5),Vector2(-40,31.5),Vector2(40,-31.5),Vector2(40,31.5)]:
		verify(not lens.back.get_rect().has_point(lens._painted_head+pose*corner),"raised blade clears Back")
	await snap("lift")
	turner_event(view,Vector2(344,439),"drag")
	await create_timer(.12).timeout
	verify(lens._lifting and not lens._turner_on_pan(),"blade is raised before the rim")
	await snap("approach")
	turner_event(view,Vector2(344,439),"up")
	await create_timer(.36).timeout
	verify(lens._painted_head.distance_to(park)<.1,"aborted pickup returns to cloth")
	turner_event(view,lens.CENTER,"down")
	turner_event(view,lens.CENTER+Vector2(3,2),"drag")
	await create_timer(.14).timeout
	verify(not lens._turner_on_pan() and lens._painted_head.distance_to(park)<.1,"tap or wobble cannot summon the turner")
	turner_event(view,lens.CENTER+Vector2(3,2),"up")
	await create_timer(.10).timeout
	verify(lens._painted_head.distance_to(park)<.1 and pan.rigid.position.distance_to(pan_at)<2,"tap leaves the stove and turner alone")
	print("TOWEL ",day," peak=",height," settled=",settle," grip=",grip," tip=",tip)

func season_and_inspect(view:Control,day:int)->void:
	var game = view.kitchen
	var w = game.world
	var lens = game.pan_closeup
	var look:Button=game._pan_view_button
	var season:Button=game._season_button
	var id:String=["","oil","salt","pepper","soy_sauce","sesame_oil"][day]
	var pan_id:int=w.pan.rigid.get_instance_id()
	verify(look.is_visible_in_tree() and season.is_visible_in_tree(),"pan view and spices visible on arrival")
	verify(not look.get_global_rect().intersects(season.get_global_rect()) and not season.get_global_rect().intersects(game.hud.get_node("KitchenActionDock").get_global_rect()),"independent bottom targets")
	await click(look,view)
	await create_timer(.24).timeout
	if not verify(lens.visible and not game.session.heating,"visible button opens the actual pan without ignition"):return
	await snap("inspect")
	await towel_input(view,day)
	await click(lens.get_node("SeasonFromPan"),view)
	await create_timer(.18).timeout
	if not verify(game.modal.visible and game._modal_kind=="pantry" and not lens.visible and game._pantry_category=="seasoning","season from pan opens real stock"):return
	var slot:Button=game._pantry_grid.get_node_or_null("Pantry_"+id)
	if not verify(is_instance_valid(slot) and slot.get_index()<5,"common bottles on first shelf"):return
	await snap("spices")
	await click(slot,view)
	await create_timer(.32).timeout
	var bottle:RigidBody2D=w._held
	if not verify(is_instance_valid(bottle) and bottle.get_meta("id")==id and not game._stock[id],"one physical container leaves stock"):return
	var original:=float(bottle.get_meta("remaining_ml"))
	var pan_point:Vector2=w.get_global_transform_with_canvas()*w.pan.point(Vector2(810,575))
	var point:Vector2=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*pan_point
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	motion.global_position=point
	root.push_input(motion,true)
	await create_timer(.45).timeout
	verify(is_equal_approx(original,bottle.get_meta("remaining_ml")),"hover consumes nothing")
	food_mix.clear_buffer()
	for down:bool in [true,false]:
		var press:=InputEventMouseButton.new()
		press.button_index=MOUSE_BUTTON_LEFT
		press.pressed=down
		press.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		press.position=point
		press.global_position=point
		root.push_input(press,true)
		if down:
			await create_timer(.38).timeout
			var mode:String = w.get_dispense_mode(bottle.get_meta("definition"))
			var channel:AudioStreamPlayer = w.audio.loops[mode]
			print("BOTTLE ",id," ",w.audio.loop_banks.get(mode,"")," ",channel.pitch_scale)
			verify(channel.playing and is_equal_approx(channel.pitch_scale,w.audio.DISPENSE_TONES[id].x),"spice sound follows bottle "+id)
			await snap("pour")
	var after:=float(bottle.get_meta("remaining_ml"))
	listen("pour-"+id)
	await create_timer(.64).timeout
	verify(after<original and after>0 and not w._squeezing and is_equal_approx(after,bottle.get_meta("remaining_ml")),"hold dispenses and release stops flow")
	var poured:=0.0
	var portions:=0
	for body in w._foods.get_children():
		if body.get_meta("id","")!=id or not body.get_meta("dispensed",false):continue
		verify(body.get_meta("enrolled",false) and w.pan.contains_food(body),"seasoning physically settled in the pan")
		poured+=float(body.get_meta("volume_ml",0.0))
		portions+=1
	print("SEASON ",id," before=",original," left=",after," pan=",poured," portions=",portions," dish=",game.session.dish.size())
	verify(portions>0 and absf(poured-(original-after))<.01 and game.session.dish.size()==portions,"bottle, pan and meal agree")
	await click(game._clear_action,view)
	await create_timer(.22).timeout
	verify(not is_instance_valid(w._held) and game._stock_bodies.get(id)==bottle and game._stock[id],"put away without dropping a clone")
	await click(look,view)
	await create_timer(.26).timeout
	verify(lens.visible and lens.pieces.size()==portions and w.pan.rigid.get_instance_id()==pan_id,"same live seasoning in top view")
	await snap("seasoned")
	await click(lens.back,view)
	await create_timer(.21).timeout
	await click(season,view)
	await create_timer(.16).timeout
	if not verify(game.modal.visible and game._pantry_category=="seasoning","counter spices opens the same shelf"):return
	await click(game._pantry_grid.get_node("Pantry_"+id),view)
	await create_timer(.24).timeout
	verify(w._held==bottle and is_equal_approx(after,bottle.get_meta("remaining_ml")),"taking the bottle back preserves its identity and volume")
	await click(game._clear_action,view)
	await create_timer(.18).timeout
	if day!=1: return
	var room = game.truck_room
	await click(room.fridge_entry,view)
	await create_timer(.65).timeout
	var mushroom:Control = room.buttons.mushroom
	await click_at(mushroom.get_global_transform_with_canvas()*(mushroom.size*Vector2(.53,.57)),view)
	await create_timer(.75).timeout
	var food:RigidBody2D = w._held
	if not verify(is_instance_valid(food) and food.get_meta("id")=="mushroom","take mushroom after returning the oil"):return
	var before_mass:=food.mass
	await click_at(pan_point,view)
	await create_timer(2.4).timeout
	if not verify(not is_instance_valid(w._held) and w.pan.contains_food(food),"mushroom settles in the oil"):return
	var oil:=float(food.get_meta("surface_sauce",{}).get("composition_ml",{}).get("oil",0.0))
	var left:=0.0
	for piece in w._foods.get_children():
		if piece.get_meta("id","")=="oil" and piece.get_meta("dispensed",false):
			left+=float(piece.get_meta("liquid_state",{}).get("volume_ml",0.0))
	print("COAT oil=",oil," pool=",left," poured=",poured," added_mass=",food.mass-before_mass)
	verify(oil>0 and food.mass>before_mass,"oil coats an actual mushroom")
	verify(absf(oil+left-poured)<.01,"coating plus pool exactly accounts for dispensed oil")
	await click(look,view)
	await create_timer(.24).timeout
	await snap("coated")
	var knob:Control = lens.knob
	var before_temp:float=w.reactions.pan_c
	await click_at(knob.get_global_transform_with_canvas()*(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[1])*32.0),view)
	await create_timer(1.2).timeout
	verify(game.session.heating and game.session.heat_level=="low" and w.reactions.pan_c>before_temp,"low dial heats the same oiled pan")
	await click(lens.get_node("SwapView"),view)
	await create_timer(.25).timeout
	verify(game.board_closeup.visible and game.board_closeup._heat_shown=="low","board shows the live pan setting")
	await snap("board-heat")
	await click(game.board_closeup.get_node("SwapView"),view)
	await create_timer(.25).timeout
	verify(lens.visible and game.session.heating and w.pan.contains_food(food),"switching views keeps the pan contents and heat")
	await click_at(knob.get_global_transform_with_canvas()*(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[0])*32.0),view)
	await create_timer(.28).timeout
	verify(not game.session.heating,"knob switches the burner off")
	key(KEY_ESCAPE)
	await create_timer(.28).timeout
	verify(not lens.visible and w.controls_enabled,"return to counter after coating and heating")

func swipe(view:Control,points:Array) -> void:
	var transform:Transform2D = view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()
	for i in points.size():
		var event:InputEventMouse
		if i==0 or i==points.size()-1:
			var press:=InputEventMouseButton.new()
			press.button_index=MOUSE_BUTTON_LEFT
			press.pressed=i==0
			event=press
		else: event=InputEventMouseMotion.new()
		event.button_mask=0 if i==points.size()-1 else MOUSE_BUTTON_MASK_LEFT
		event.position=transform*points[i]
		event.global_position=event.position
		root.push_input(event,true)
		await process_frame

func flick(view:Control,a:Vector2,b:Vector2,abort:=false) -> void:
	# No await between down and up. The OS can flush both in one frame.
	var transform:Transform2D=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()
	for down:bool in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.canceled=not down and abort
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		e.position=transform*(a if down else b)
		e.global_position=e.position
		root.push_input(e,true)

func check_flick(view:Control,day:int) -> void:
	var pan=view.kitchen.pan_closeup
	var w=view.kitchen.world
	var work:={}
	var food:={}
	var left:Vector2=Vector2.INF
	for part in pan.pieces.values():
		var body:RigidBody2D=part.body
		if body.has_meta("liquid_state"):continue
		food[body]=body.position
		work[body]=float(body.get_meta("thermal").stir_work)
		if part.art.position.x<left.x:left=part.art.position
	if not verify(not food.is_empty(),"solid for quick swipe"):return
	var center:Vector2=pan.CENTER
	var a:Vector2=pan._head_point(left-Vector2(160,0))
	var b:Vector2=pan._head_point(left-Vector2(34,0))
	if day==3:
		# Same kitchen-space endpoints as the 17.2 ms native pointer swipe.
		# Omit the intervening frame as a stricter test of release delivery.
		a=Vector2(602.5,436.25)
		b=Vector2(857.5,466.25)
	var empty_a:=center+Vector2(-56,-235)
	var empty_b:=center+Vector2(56,-235)
	var entirely_free:=true
	for part in pan.pieces.values():
		if not part.body.has_meta("liquid_state") and not Geometry2D.intersect_polygons(part.surface,pan._blade_sweep(empty_a,empty_b)).is_empty():
			entirely_free=false
	if entirely_free:
		flick(view,empty_a,empty_b)
		for body in food:verify(work[body]==body.get_meta("thermal").stir_work,"empty swipe cannot stir")
	flick(view,a,b,true)
	for body in food:verify(work[body]==body.get_meta("thermal").stir_work,"cancel cannot stir")
	var expected:={}
	for part in pan.pieces.values():
		if not food.has(part.body):continue
		expected[part.body]=not Geometry2D.intersect_polygons(part.surface,pan._blade_sweep(a,b)).is_empty()
	flick(view,a,b)
	var hit:=0
	for body in food:
		var gained:float=body.get_meta("thermal").stir_work-work[body]
		if gained>0:hit+=1
		verify((gained>0)==expected[body],"only real head contacts stir")
		verify(gained<=.167,"one stroke cannot stir the same body twice")
		work[body]=body.get_meta("thermal").stir_work
	var samples:PackedVector2Array=[]
	var moved:=0.0
	for frame in 8:
		await RenderingServer.frame_post_draw
		var head:Vector2=pan._painted_head
		if head.distance_to(center)<pan.RIM:
			samples.append(head)
		for body in food:
			if expected[body]:moved=maxf(moved,absf(body.position.x-food[body].x))
		if frame==1 or (day==3 and frame in [0,3]):
			verify(root.get_texture().get_image().save_png(out+"/"+tag+"-flick"+str(frame)+".png")==OK,"quick swipe frame")
	await create_timer(.41).timeout
	for body in food:
		verify(is_equal_approx(work[body],body.get_meta("thermal").stir_work),"visible follow through cannot add heat work")
		verify(w.pan.contains_food(body) and body.get_meta("enrolled",false),"quick swipe stays in pan")
	print("FLICK ",day," hit=",hit,"/",food.size()," moved=",moved," empty=",entirely_free," poses=",samples)
	verify(hit>0 and samples.size()>=2,"released swipe has active head on multiple frames")
	verify(pan._painted_head.distance_to(pan.PARK)<.1,"turner rests after quick stroke")
	if day==3:
		verify(moved>.4 and samples.size()>1 and samples[0].distance_to(samples[-1])>35,"real pan displacement and visible fast swipe")

func board_item(view:Control,id:String) -> bool:
	var game = view.kitchen
	var board = game.board_closeup
	await click(board.get_node("BoardStock"),view)
	await create_timer(.24).timeout
	var slot:Button=game._pantry_grid.get_node_or_null("Pantry_"+id)
	if not verify(game.modal.visible and is_instance_valid(slot),"select board ingredient "+id): return false
	slot.get_parent().get_parent().ensure_control_visible(slot)
	await process_frame
	await click(slot,view)
	await create_timer(.56).timeout
	return verify(board.visible and not game.world._held,"board recovered after taking "+id)

func oil_heat(view:Control) -> void:
	var game=view.kitchen
	var w=game.world
	var lens=game.pan_closeup
	var knob:Control=lens.knob
	var audio=w.audio
	verify(not audio.loops.sizzle.playing,"no cold oil hiss")
	await click_at(knob.get_global_transform_with_canvas()*(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[3])*32.0),view)
	var deadline:=Time.get_ticks_msec()+18000
	while not audio.loops.sizzle.playing and Time.get_ticks_msec()<deadline:
		await process_frame
	food_mix.clear_buffer()
	await create_timer(1.45).timeout
	print("FRY ",w.reactions.pan_c," ",audio.loop_banks.get("sizzle","")," active=",audio.loops.sizzle.playing)
	verify(audio.loops.sizzle.playing and audio.loop_banks.get("sizzle","")=="pan_oil","real oil bed starts with hot food")
	await snap("fry")
	listen("sizzle")
	await click_at(knob.get_global_transform_with_canvas()*(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[0])*32.0),view)
	await create_timer(.22).timeout
	verify(not game.session.heating,"switch off after sizzling")

func board_meal(view:Control,day:int) -> void:
	var game = view.kitchen
	var board = game.board_closeup
	var pan = game.pan_closeup
	var w = game.world
	var id:String = ["","carrot","tomato","potato","onion","mushroom"][day]
	var pan_at:Vector2 = w.pan.rigid.position
	if day==3:
		var wood:Vector2=w.cutting_board.rect().get_center()+Vector2(96,4)
		await click_at(w.get_global_transform_with_canvas()*wood,view)
	else: await click(game.hud.get_node("LookAtBoard"),view)
	await create_timer(.28).timeout
	if not verify(board.visible and not w.controls_enabled,"board has input exclusively"): return
	if day==3:
		await click(board.get_node("BoardStock"),view)
		await create_timer(.22).timeout
		key(KEY_ESCAPE)
		await create_timer(.26).timeout
		verify(board.visible and not game.modal.visible and board.faces.is_empty(),"cancel pantry back to board")
	if not await board_item(view,id):return
	await snap("board")
	if not verify(board.visible and board.faces.size()==1 and not w._held,"one live ingredient on the board"): return
	var food:RigidBody2D=board.faces.values()[0].body
	var mass:=food.mass
	var c:Vector2=board.project(food.position)
	var uid:String=food.get_meta("batch_uid")
	var n:=1
	if day!=3:
		await swipe(view,[c+Vector2(0,-180),c+Vector2(0,-30),c])
		await create_timer(.22).timeout
		verify(board.faces.size()==1,"a short stroke does not cut")
		food_mix.clear_buffer()
		if day==4: await swipe(view,[c+Vector2(0,-191),c+Vector2(0,191)])
		elif day==2:
			await swipe(view,[board.REST,c+Vector2(0,-191),c,c+Vector2(0,191)])
		else: await swipe(view,[c+Vector2(0,-191),c+Vector2(0,-76),c,c+Vector2(0,191)])
		n=2
		await create_timer(.52).timeout
		await snap("cut")
		listen("cut-"+id)
		if not verify(board.faces.size()==n,"slice into two pieces"):return
		var bank:String = w.audio.chop_profile(game._definition(id))
		verify(w.audio.effects[bank].stream!=null,"recorded cut "+bank)
		print("CHOP ",id," ",bank," ",w.audio.effects[bank].pitch_scale)
	var batch:Array=game.prep.batches()[uid]
	var total:=0.
	for item in batch: total+=item.mass
	verify(absf(total-mass)<.00001,"cut conserves mass")
	if day==5:
		if not await board_item(view,"tomato"):return
		verify(game.prep.batches().size()==2,"two prepared batches")
		await click(board.get_node("AddPrep"),view)
		await create_timer(.24).timeout
		await snap("choose")
		key(KEY_ESCAPE)
		await create_timer(.24).timeout
		verify(board.visible and game.prep.batches().size()==2,"cancel leaves both batches")
	if day%2==1:
		await click(board.get_node("SwapView"),view)
		await create_timer(.24).timeout
		verify(pan.visible and game.prep.batches().has(uid),"view switch preserves prep")
		food_mix.clear_buffer()
		await click(pan.get_node("AddPrep"),view)
		if day==5:
			await create_timer(.2).timeout
			var choice:Button=pan.find_child("Send_"+id,true,false)
			if not verify(is_instance_valid(choice),"pan offers chosen batch"):return
			await click(choice,view)
	else:
		food_mix.clear_buffer()
		await click(board.get_node("AddPrep"),view)
	for t in [0.08,.32,1.02]:
		await create_timer(t).timeout
		if day==1 and t==.08:await click(pan.get_node("AddPrep"),view)
		if day==4 or t==1.02:
			print("LAND ",id," ",t," board=",board.visible," pan=",pan.visible," pending=",game.prep.pending.size()," note=",pan.hint.text," detail=",batch.map(func(part):return [w.pan.local_point(part.position),part.freeze,part.get_meta("on_board",false),part.get_meta("enrolled",false)]))
	listen("land-"+id)
	if not verify(pan.visible and not game.prep.batches().has(uid),"all selected food leaves board"):
		await snap("miss")
		return
	if day==5: verify(game.prep.batches().size()==1,"unchosen food stays")
	await snap("added")
	verify(not pan.hint.visible and pan.hint.text.is_empty(),"no stirring prompt or empty paper")
	for part in batch:
		verify(is_instance_valid(part) and part.get_meta("enrolled",false) and w.pan.contains_food(part),"same body in pan "+id)
		verify(game.session.dish.filter(func(d):return d.get("physics_id")==part.get_instance_id()).size()==1,"no duplicate registration")
	print("PREP ",id," parts=",n," landing=",w.audio.last_landing)
	verify(w.audio.last_landing.begins_with(id+":"),"actual landing sound "+id)
	if day==1:await oil_heat(view)
	if day==5:
		await click(pan.get_node("AddPrep"),view)
		await create_timer(.92).timeout
		verify(game.prep.batches().is_empty() and game.session.dish.any(func(d):return d.id=="tomato"),"add the remaining whole food")
	if not verify(pan.pieces.has(batch[0].get_instance_id()),"food is visible before stirring"): return
	var target:Vector2=pan.pieces[batch[0].get_instance_id()].art.position
	var work:=float(batch[0].get_meta("thermal",{}).get("stir_work",0.0))
	await swipe(view,[pan.PARK,Vector2(483,420),target-Vector2(54,0),target,target+Vector2(46,0),target+Vector2(50,0)])
	verify(float(batch[0].get_meta("thermal",{}).get("stir_work",0.0))>work,"parked spatula stirs by physical contact")
	# Capture the lift away from food as well as the settled tool. Nothing
	# in this visible arc should be able to register another stroke.
	var after_sweep:=float(batch[0].get_meta("thermal").stir_work)
	if day==1 or day==3:
		await create_timer(.15).timeout
		await snap("withdraw")
		await create_timer(.47).timeout
	else: await create_timer(.62).timeout
	verify(is_equal_approx(after_sweep,float(batch[0].get_meta("thermal").stir_work)),"return arc never stirs")
	verify(pan._painted_head.distance_to(pan.PARK)<.1,"turner rests on cloth after full drag")
	for part in batch: verify(w.pan.contains_food(part),"stir stays in pan")
	await check_flick(view,day)
	verify(w.pan.rigid.position.distance_to(pan_at)<6.0,"no counter drift")
	await click(pan.back,view)
	await create_timer(.24).timeout
	verify(w.controls_enabled and not board.visible and not pan.visible,"back to the working counter")

func visit(day:int,place:String,minute:int)->void:
	tag="%d-%s-%d"%[day,place,minute]
	print("AT ",tag)
	host.campaign.journey.state.day=day
	host.campaign.journey.state.minute=minute
	host.core.state.minute=minute
	host.core.state.location=host.campaign._district(place)
	host._world(place)
	await create_timer(.30).timeout
	host.walker.foot=Vector2(float(host._shop_fronts[place].x),872)
	host._refresh_shop_fronts()
	var street=host._street_road
	var before:=Engine.physics_ticks_per_second
	var truck:=place=="food_truck"
	var local:Control=street.world.get_node("Resident_"+host.SHOP_KEEPERS[place])
	var contact:=local.portrait.get_node_or_null("KeeperContact") as Node2D
	if verify(contact!=null and contact.show_behind_parent,"shadow sits behind the original figure"):
		verify((local.portrait.position+contact.position).distance_to(local.foot)<.1,"shadow uses actual foot anchor")
		verify(contact.is_visible_in_tree()==local.portrait.is_visible_in_tree(),"no orphaned shadow outside")
	if truck:await snap("street")
	if day==1 and truck:
		cues.clear()
		key(KEY_E)
		verify(host._truck_opening,"cold entry requests the kitchen")
		key(KEY_ESCAPE)
		verify(not host.busy and not is_instance_valid(host.modal) and "door" not in cues,"cancel remains on street, no opening cue")
		await snap("cancel")
	cues.clear()
	capture.clear_buffer()
	if day==4:
		await click(host._shop_fronts[place].door)
		var arrival_deadline:=Time.get_ticks_msec()+3000
		while not host.busy and host.view=="world" and not is_instance_valid(host.modal) and Time.get_ticks_msec()<arrival_deadline:
			await process_frame
	else:
		key(KEY_E)
	if day<=2:
		var deadline:=Time.get_ticks_msec()+9000
		while host.busy and not is_instance_valid(host.modal) and host.view=="world" and Time.get_ticks_msec()<deadline:
			await process_frame
		for frame in 2:await process_frame
		if host.has_node("SceneTransition"):await snap("crossfade")
	await settle()
	print("ENTRY ",tag," ",cues)
	verify(cues.count("door")==1 and "flip" not in cues,"single opening cue without page flip")
	read_foley("enter")
	if truck:
		var view:Control=host.modal
		if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","kitchen mounted"):return
		var room:Control=view.kitchen.truck_room
		var guest:TextureRect=room.window_guest
		var painting:TextureRect=room.canvas.get_node("TruckWindowPainting")
		var offset:=guest.position.y-painting.position.y
		verify(guest.is_visible_in_tree() and guest.material.get_shader_parameter("window_backlight"),"guest visible under window light")
		verify(guest.material.get_shader_parameter("room_tint")==painting.material.get_shader_parameter("room_tint"),"guest and window use the same hour")
		await snap("counter")
		await season_and_inspect(view,day)
		await board_meal(view,day)
		if not issues.is_empty(): return
		if day==1:
			var soap:Control=room.buttons.soap_smooth
			var ribbon:Control=room.buttons.confetti
			var worktop_soap:=soap.position
			var worktop_ribbon:=ribbon.position
			await click(room.fridge_entry,view)
			await create_timer(.65).timeout
			verify(room.station=="fridge" and is_equal_approx(guest.position.y-painting.position.y,offset),"guest stays at the sill when the fridge opens")
			verify(soap.position.is_equal_approx(worktop_soap) and room.table.visible,"soap stays by the working basin while the door opens")
			verify(ribbon.position.is_equal_approx(worktop_ribbon) and view.kitchen.world.visible,"tray and physical counter stay put beside the open fridge")
			await snap("storage")
			key(KEY_ESCAPE)
			await create_timer(.65).timeout
			verify(room.station=="room" and is_equal_approx(guest.position.y-painting.position.y,offset),"back from storage at the same window")
			verify(soap.position.is_equal_approx(worktop_soap) and ribbon.position.is_equal_approx(worktop_ribbon),"both targets return to worktop coordinates")
			await click(soap,view)
			var held:RigidBody2D=view.kitchen.world._held
			if verify(is_instance_valid(held) and held.get_meta("id","")=="soap_smooth","pick the visible soap after a camera change"):
				await click(soap,view)
				verify(not is_instance_valid(view.kitchen.world._held) and view.kitchen._stock.soap_smooth,"one click returns soap to the same spot")
		if not view.kitchen.modal.visible:await click(view.get_node("CloseCooking"))
		await create_timer(.32).timeout
		var exit_button:Button
		for button:Button in view.kitchen.modal_body.find_children("*","Button",true,false):
			if button.text in ["收起围裙","Return to the truck"]:exit_button=button
		if not verify(exit_button!=null,"pause offers exit"):
			await snap("pause")
			return
		cues.clear()
		capture.clear_buffer()
		await click(exit_button,view)
	else:
		if not verify(host.view==place,"inside painted room"):return
		var person:=host.stage.get_node_or_null("ShopResident") as TextureRect
		if not verify(person!=null and person.visible,"keeper present"):return
		var painting:TextureRect=host.stage.get_node("AuthoredShopInterior")
		verify(person.material.get_shader_parameter("room_tint")==painting.material.get_shader_parameter("room_tint"),"resident palette matches the shop")
		verify(person.material.get_shader_parameter("counter_y")>0.0,"contact shading at furniture")
		await snap("counter")
		if place=="tarot_shop" and day==2:
			await click(host.stage.get_node("ShopConversation"))
			await create_timer(.43).timeout
			if not verify(is_instance_valid(host.modal) and person.self_modulate.a<.02,"speaker replaces seated figure"):return
			var light:Color=host.modal.ambient_light
			verify(light.b<.90 and light.r<.75 and host.modal._right_portrait.modulate.is_equal_approx(light) and host.modal._left_portrait.modulate.is_equal_approx(light),"both speakers retain the shop light at night")
			await snap("conversation")
			key(KEY_ESCAPE)
			await create_timer(.48).timeout
			if not verify(not is_instance_valid(host.modal) and person.self_modulate.a>.98,"cancel restores one resident"):return
		cues.clear()
		capture.clear_buffer()
		await click(host.stage.get_node("LeaveShop"))
	await settle()
	read_foley("leave")
	print("EXIT ",tag," ",cues)
	verify(cues.count("door_close")==1 and "flip" not in cues,"single closing cue without page flip")
	verify(host.view=="world" and not is_instance_valid(host.modal) and host.walker.manual_enabled,"street control restored")
	if truck:verify(host._street_road==street and host.stage.visible and Engine.physics_ticks_per_second==before,"restore original street and physics")
	if day==1:await snap("home")

func run()->void:
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	host=current_scene
	host.allow_display_changes=false
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720) if OS.get_environment("SHOP_QA_LARGE")=="1" else Vector2i(960,540)
	host.preferences.values.language=lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	host.sound.cue_played.connect(func(kind,file):
		if kind in ["door","door_close","flip"]:
			# The first cold load can outlast the capture ring.
			if kind!="flip":capture.clear_buffer()
			cues.append(kind)
			print("CUE ",kind," ",file))
	capture.buffer_length=1.0
	var bus:=AudioServer.get_bus_index(host.sound.SFX_BUS)
	AudioServer.add_bus_effect(bus,capture)
	food_mix.buffer_length = 2.5
	AudioServer.add_bus_effect(0,food_mix)
	var selected_days:=OS.get_environment("SHOP_QA_DAYS")
	for day in ([1,2,3,4,5] if selected_days.is_empty() else [4,5,1,2,3]):
		if not selected_days.is_empty() and not str(day) in selected_days:continue
		if not issues.is_empty() and (host.busy or is_instance_valid(host.modal)):break
		await visit(day,"food_truck",[0,780,860,1080,690,990][day])
		if not issues.is_empty() and (host.busy or is_instance_valid(host.modal)):break
		if OS.get_environment("SHOP_QA_TRUCK_ONLY")=="1":continue
		if day in [2,4,5]:await visit(day,"tarot_shop",{2:1150,4:780,5:1070}[day])
		if day==1:await visit(day,"bookstore",780)
		if day==3:await visit(day,"record_store",950)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	print("ARRIVAL_RESULT ",lang," checks=",count," failures=",JSON.stringify(issues))
	quit(0 if issues.is_empty() else 1)
