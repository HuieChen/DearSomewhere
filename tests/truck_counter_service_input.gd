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
var thermal_model

func wait_for_chef()->void:
	# Kitchen fixtures start after accepting. truck_permission_input plays both replies.
	host._begin_shop_escort("food_truck")
	var limit:=Time.get_ticks_msec()+2600
	while not host._shop_invited("food_truck") and Time.get_ticks_msec()<limit:await process_frame
	verify(host._shop_invited("food_truck"),"the chef reached the door")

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
	# A preload anywhere in this driver resolves before _initialize, even
	# inside an optional gesture. That can cache the unpatched .gdc.
	thermal_model = load("res://modules/restaurant/domain/food_thermal.gd")
	if not patch.is_empty():
		var archive := ZIPReader.new()
		var path := "modules/restaurant/domain/food_thermal.gd"
		if archive.open(patch)!=OK:
			quit(3)
			return
		if archive.file_exists(path):
			var expected := archive.read_file(path).get_string_from_utf8().replace("\r","").strip_edges()
			var actual := str(thermal_model.source_code).replace("\r","").strip_edges()
			print("THERMAL_SOURCE ",actual.sha256_text()," expected ",expected.sha256_text())
			if not verify(not actual.is_empty() and actual==expected,"mounted heat implementation"):
				archive.close()
				quit(4)
				return
		archive.close()
	var days := OS.get_environment("SHOP_QA_DAYS")
	# An explicit five-day selection changes the visit order, not the workload.
	var full_week := days.is_empty() or ["1","2","3","4","5"].all(func(d): return days.contains(d))
	var timeout := 81.0 if days.length()==1 else 151.0
	if "--smoke" in OS.get_cmdline_user_args(): timeout += 79.0
	# The optional slow simmer deliberately holds the board and burner for
	# just over forty seconds. It does not change the normal service gestures.
	if OS.get_environment("SHOP_QA_HOLD")=="1": timeout+=41.
	# Five extra hover, pickup and cancel sequences plus the two captures.
	# Keep the timeouts for each individual gesture and handoff unchanged.
	if OS.get_environment("SHOP_QA_TOWEL")=="1" and full_week:
		timeout += 5.0
	# In the five-day focus suite each visit additionally suspends the game.
	# Keep the original per-action deadlines and the single-day limit.
	if "--qa-away" in OS.get_cmdline_user_args() and full_week:
		timeout += 110.
	create_timer(timeout).timeout.connect(func():push_error("Shop test timeout at "+tag);quit(8))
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
	if which=="start":
		# An opaque worktop can hide the still life even with visible nodes.
		# Compare the paper, steel basin and pan against nearby wood.
		var scale_to_frame := Vector2(im.get_size())/Vector2(1600,900)
		var roll := im.get_pixelv(Vector2i(Vector2(76,219)*scale_to_frame))
		var shelf := im.get_pixelv(Vector2i(Vector2(18,219)*scale_to_frame))
		var basin := im.get_pixelv(Vector2i(Vector2(390,756)*scale_to_frame))
		var worktop := im.get_pixelv(Vector2i(Vector2(229,751)*scale_to_frame))
		var skillet := im.get_pixelv(Vector2i(Vector2(1109,633)*scale_to_frame))
		verify(roll.b>shelf.b+.2,"white roll visible in the open cupboard")
		verify(worktop.r-worktop.b>basin.r-basin.b+.08,"steel sink visible beside the board")
		verify(skillet.r<worktop.r-.28,"dark skillet visible on the stove")
		# Check exposed wood ahead of each foot and the dial. The overhanging
		# stove used to occlude both this strip and the bevel below it.
		for x in [1003,1108,1200,1213]:
			var timber := im.get_pixelv(Vector2i(Vector2(x,801)*scale_to_frame))
			verify(timber.r > timber.g+.04 and timber.g > timber.b+.09 and timber.g > .60,
				"unbroken wood in front of the cooker at "+str(x))
	if which in ["shelf","fridge"]:
		# A solid child once covered both storage and the basket while
		# mouse actions still passed. Inspect the empty cloth and rim.
		var colors := {}
		for x in range(58,536,7):
			for y in range(340,600,7):
				var sample := Vector2i(Vector2(x,y)*Vector2(im.get_size())/Vector2(1600,900))
				colors[im.get_pixelv(sample).to_rgba32()] = true
		verify(colors.size()>100,"visible cloth and basket under the slots")
	verify(im.save_png(out+"/"+tag+"-"+which+".png")==OK,"capture "+which)

func settle()->void:
	var until:=Time.get_ticks_msec()+12000
	await process_frame
	while (host.busy or host.has_node("SceneTransition")) and Time.get_ticks_msec()<until:
		await process_frame
	await create_timer(.12).timeout
	verify(not host.busy and not host.has_node("SceneTransition"),"no remaining input guard")

func swipe(view:Control,points:Array,held_frame := "") -> void:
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
		if not held_frame.is_empty() and i==points.size()-3:
			await snap(held_frame)

func turner_pointer(view:Control,p:Vector2,kind:String)->void:
	var event:InputEventMouse
	if kind in ["hover","drag"]:
		event=InputEventMouseMotion.new()
		if kind=="drag": event.button_mask=MOUSE_BUTTON_MASK_LEFT
	else:
		var b:=InputEventMouseButton.new()
		b.button_index=MOUSE_BUTTON_LEFT
		b.pressed=kind=="down"
		b.button_mask=MOUSE_BUTTON_MASK_LEFT if b.pressed else 0
		event=b
	event.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*p
	event.global_position=event.position
	root.push_input(event,true)

func check_plate_limit(view:Control) -> void:
	var game = view.kitchen
	var plate = game._plating_canvas
	var rack = game.modal_body.find_child("PlateJars",true,false)
	var undo:Button = game.modal_body.find_child("UndoSeasoning",true,false)
	var wipe:Button = game.modal_body.find_child("ClearSeasoning",true,false)
	var note:Label = game.modal_body.find_child("PlateRequest",true,false)
	var home:Vector2 = rack.get_global_transform_with_canvas()*rack._slot(0).get_center()
	var other:Vector2 = rack.get_global_transform_with_canvas()*rack._slot(1).get_center()
	var dish:Vector2 = plate.get_global_transform_with_canvas()*plate.center()
	var table:Vector2 = plate.get_global_transform_with_canvas()*Vector2(14,14)
	await click_at(home,view)
	for i in range(plate.MAX_STROKES):
		var dot:Vector2 = dish+Vector2((i%6-2.5)*32,(floori(i/6.0)-1.5)*32)
		turner_pointer(view,dot,"down")
		turner_pointer(view,dot,"up")
		await process_frame
	if not verify(plate.at_stroke_limit() and plate.mode=="sauce","24 real taps fill the plate"): return
	key(KEY_ESCAPE)
	await process_frame
	var first:String = plate.sauce_id
	var condiment = game._plating_bottle(str(rack._list.get_item_metadata(1)))
	var amount:float = condiment.get_meta("remaining_ml")
	var marks:Array = game.session.presentation.strokes.duplicate(true)
	for how in ["table","right","escape","dish"]:
		turner_pointer(view,other,"down")
		turner_pointer(view,table,"drag")
		if how=="right": await right_click_at(view,table)
		if how=="escape": key(KEY_ESCAPE)
		turner_pointer(view,dish if how=="dish" else table,"up")
		await process_frame
		if not verify(game._modal_kind=="plating" and game.modal.visible,"rejected jar stays on the plate screen "+how):return
		verify(plate.mode=="move" and plate.sauce_id==first and rack._list.selected==0 and not plate.drawing,"keep the previous tool "+how)
		verify(marks==game.session.presentation.strokes and amount==condiment.get_meta("remaining_ml"),"no extra marks or debit "+how)
		verify(undo.is_visible_in_tree() and not undo.disabled,"full plate has an undo action "+how)
	var full_note := note.text
	verify(full_note.contains("24"),"the failed drop explains the limit")
	await click_at(other,view)
	verify(rack._list.selected==1 and plate.mode=="sauce","a tap can still select the next bottle")
	await click(undo,view)
	verify(game.session.presentation.strokes.size()==23 and note.text!=full_note,"undo makes room and removes the obsolete warning")
	turner_pointer(view,dish,"down")
	turner_pointer(view,dish,"up")
	await process_frame
	verify(plate.at_stroke_limit() and game.session.presentation.strokes.back().id==plate.sauce_id and amount>condiment.get_meta("remaining_ml"),"replacement jar makes one mark after undo")
	await click(wipe,view)
	await click_at(home,view)
	if plate.mode=="sauce": key(KEY_ESCAPE)
	await process_frame
	verify(plate.mode=="move" and plate.sauce_id==first and game.session.garnishes.is_empty(),"clean plate ready for another pass")

	await check_plate_capacity(view,home,dish,other)

func check_plate_capacity(view:Control, home:Vector2, dish:Vector2, other:Vector2) -> void:
	var game = view.kitchen
	var plate = game._plating_canvas
	var note:Label = game.modal_body.find_child("PlateRequest",true,false)
	var undo:Button = game.modal_body.find_child("UndoSeasoning",true,false)
	var wipe:Button = game.modal_body.find_child("ClearSeasoning",true,false)
	await click_at(home,view)
	var jar = game._plating_bottle(plate.sauce_id)
	turner_pointer(view,dish,"down")
	await create_timer(.26).timeout
	var held:float = jar.get_meta("remaining_ml")
	var marks:Array = game.session.presentation.get("strokes",[]).duplicate(true)
	verify(plate.drawing and marks.size()==1,"a single continuous pour has started")
	# A platform can report the application switch without a window event.
	view.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await create_timer(.47,true).timeout
	verify(not plate.drawing and held==jar.get_meta("remaining_ml"),"application switch alone stops the plating dose")
	view.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await process_frame
	turner_pointer(view,dish,"up")
	verify(not plate.drawing and game.world.audio.ui_dispense_mode.is_empty(),"switching away puts the nozzle down")
	verify(held==jar.get_meta("remaining_ml") and marks==game.session.presentation.get("strokes",[]),"no debit or repaint while away or on a late release")
	await click(wipe,view)
	# Seed just the first long squeeze. The final drop, rejected swap and
	# two ways of erasing still go through the viewport.
	turner_pointer(view,dish,"down")
	var seeded:bool = plate.drawing and plate._apply_seasoning(119.9,plate._seasoning_mode())
	turner_pointer(view,dish,"up")
	if not verify(seeded and absf(game.session.garnish_space_ml()-.1)<.001,"one long mark leaves a tenth of a millilitre"):return
	var before:float = jar.get_meta("remaining_ml")
	var limit_text:String = game._word("盘里的酱已经有 120 ml 了。")
	for attempt in 2:
		turner_pointer(view,dish,"down")
		turner_pointer(view,dish,"up")
		await process_frame
		verify(absf(before-float(jar.get_meta("remaining_ml"))-.1)<.001 and game.session.presentation.strokes.size()==2,"charge just the last tenth")
		verify(note.text==limit_text and note.is_visible_in_tree(),"explain capacity on the last drop")
		key(KEY_ESCAPE)
		await process_frame
		verify(plate.mode=="move" and undo.is_visible_in_tree() and wipe.is_visible_in_tree(),"full by volume still offers both erasers")
		var selected_id:String = plate.sauce_id
		turner_pointer(view,other,"down")
		turner_pointer(view,dish,"up")
		await process_frame
		verify(plate.sauce_id==selected_id and plate.mode=="move" and note.text==limit_text,"reject a replacement without switching tools")
		if attempt==0:
			await click(undo,view)
			verify(note.text!=limit_text and absf(game.session.garnish_space_ml()-.1)<.001,"undo frees exactly the last drop")
			before = jar.get_meta("remaining_ml")
			await click_at(home,view)
		else:
			await click(wipe,view)
			verify(note.text!=limit_text and game.session.garnishes.is_empty() and plate.mode=="move","wipe clears the volume warning")

# A quick native drag can arrive in one frame with no motion event.
func check_quick_dressing(view:Control) -> void:
	var game = view.kitchen
	var plate = game._plating_canvas
	var sauce:Button
	for button in game.modal.find_children("*","Button",true,false):
		if button.text == game._word("盘面调味"): sauce = button
	if not verify(is_instance_valid(sauce),"dressing control"):return
	await click(sauce,view)
	if not verify(plate.mode=="sauce","select dressing"):return
	var bottle = game._plating_bottle(plate.sauce_id)
	var initial:float = bottle.get_meta("remaining_ml")
	var transform:Transform2D = plate.get_global_transform_with_canvas()
	var revision:int = game._plating_revision
	var selected:RigidBody2D = plate.selected
	var pose := selected.transform
	await right_click_at(view,transform*plate.center())
	verify(plate.mode=="move" and game.modal.visible and game._plating_revision==revision and is_equal_approx(initial,float(bottle.get_meta("remaining_ml"))),"right click puts away an idle sauce bottle without spending sauce")
	if plate.mode=="move":await click(sauce,view)
	await wheel_shelf(view,MOUSE_BUTTON_WHEEL_UP,transform*plate.center())
	verify(plate.mode=="sauce" and selected.transform==pose and revision==game._plating_revision,"scrolling with a bottle cannot turn food or invalidate a plate")
	var a:Vector2 = transform*(plate.center()+plate.radius()*Vector2(-.42,.10))
	var b:Vector2 = transform*(plate.center()+plate.radius()*Vector2(.29,-.10))
	turner_pointer(view,a,"down")
	turner_pointer(view,b,"up")
	await process_frame
	var strokes:Array = game.session.presentation.get("strokes",[])
	if not verify(strokes.size()==1 and strokes[0].points.size()>=2,"fast release preserves the first and last nozzle positions"):return
	var dots:Array = strokes[0].points
	verify(absf(dots.front()[0]+.42)<.02 and absf(dots.back()[0]-.29)<.02,"sauce follows the drag")
	var amount := 0.0
	for ml in strokes[0].deposits:amount+=float(ml)
	verify(absf(amount-.35)<.001 and absf(initial-float(bottle.get_meta("remaining_ml"))-amount)<.001,"fast swipe spends only one measured dose")
	turner_pointer(view,b,"down")
	turner_pointer(view,b,"up")
	await process_frame
	verify(strokes.size()==2 and strokes[1].points.size()==1,"tap leaves one dot")
	var balance:float=bottle.get_meta("remaining_ml")
	turner_pointer(view,a,"down")
	turner_pointer(view,transform*(plate.center()+plate.radius()*Vector2(1.05,0)),"up")
	await process_frame
	verify(strokes.size()==2 and balance==float(bottle.get_meta("remaining_ml")),"release beyond rim spends nothing")
	# Replay the one-ingredient request with the measured stroke from above.
	var sample := {"ingredients":[{"id":"cucumber"}],"presentation":{"strokes":[strokes[0]]}}
	var guest := {"brief_kind":"surprise","brief_en":game.service.english}
	var reaction := {}
	game.GuestRequests.review(sample,guest,game.session._catalog,reaction)
	verify(reaction.feedback == ("What did you put on this cucumber? It's good." if game.service.english else "这黄瓜怎么拌的？挺好吃的。"),"a dressed cucumber is not described as plain")
	sample.presentation.strokes.clear()
	game.GuestRequests.review(sample,guest,game.session._catalog,reaction)
	verify(reaction.feedback == ("Just cucumber?" if game.service.english else "就黄瓜呀？"),"undressed cucumber retains original reply")
	# A pour in the pan contributes a measured volume even with no plate strokes.
	sample.ingredients.append({"id":"vinegar","liquid_state":{"volume_ml":.35}})
	var review = load("res://modules/restaurant/domain/customer_review.gd")
	reaction = review.compose(sample,guest,game.session._catalog,80)
	game.GuestRequests.review(sample,guest,game.session._catalog,reaction)
	verify(reaction.feedback == ("What did you put on this cucumber? It's good." if game.service.english else "这黄瓜怎么拌的？挺好吃的。"),"vinegar applied in the pan counts too")
	sample.ingredients[1].liquid_state.volume_ml = 90.0
	reaction = review.compose(sample,guest,game.session._catalog,80)
	game.GuestRequests.review(sample,guest,game.session._catalog,reaction)
	verify(reaction.reason=="seasoning","too much vinegar still takes priority")
	await snap("quick-dressing")
	# Only the last tenth of a millilitre remains. Don't drop or duplicate it.
	bottle.set_meta("remaining_ml",.1)
	turner_pointer(view,b,"down")
	turner_pointer(view,b,"up")
	if "--qa-interrupt" in OS.get_cmdline_user_args():
		# Start the swap before the deferred empty-bottle callback runs.
		var shelf = game.modal_body.find_child("PlateJars",true,false)
		var second = game._plating_bottle(str(shelf._list.get_item_metadata(1)))
		var left:float = second.get_meta("remaining_ml")
		var handle:Vector2 = shelf.get_global_transform_with_canvas()*shelf._slot(1).get_center()
		turner_pointer(view,handle,"down")
		verify(plate.drawing and shelf._list.selected==1,"replacement picked up on the last-drop frame")
		key(KEY_ESCAPE)
		turner_pointer(view,handle,"up")
		verify(shelf._list.selected<0 and plate.sauce_id=="" and left==second.get_meta("remaining_ml"),"cancelling an immediate swap leaves no hidden selection or debit")
	await process_frame
	await process_frame
	verify(strokes.size()==3 and absf(strokes[-1].amount_ml-.1)<.001 and bottle.get_meta("remaining_ml")<.001,"last drop reaches plate")
	verify(plate.mode=="move" and not plate.drawing and sauce.disabled,"empty bottle returns to arrange")
	await snap("empty-bottle")
	if "--qa-interrupt" not in OS.get_cmdline_user_args(): return
	var undo:Button = game.modal_body.find_child("UndoSeasoning",true,false)
	var wipe:Button = game.modal_body.find_child("ClearSeasoning",true,false)
	var rack = game.modal_body.find_child("PlateJars",true,false)
	if not verify(is_instance_valid(rack) and is_instance_valid(undo) and is_instance_valid(wipe),"plate has a shelf and both wipe actions"): return
	var scroll:ScrollContainer = rack.get_parent().get_parent()
	if not verify(undo.is_visible_in_tree() and wipe.is_visible_in_tree() and not undo.disabled and not wipe.disabled,"last drop can be undone with no other bottle selected"):return
	var shelf_pos:Rect2 = rack.get_global_rect()
	var jar:Vector2 = rack.get_global_transform_with_canvas()*rack._slot(1).get_center()
	turner_pointer(view,jar,"down")
	await process_frame
	verify(plate.drawing and rack.get_global_rect().is_equal_approx(shelf_pos),"taking another bottle keeps the shelf in place")
	key(KEY_ESCAPE)
	turner_pointer(view,jar,"up")
	await process_frame
	verify(plate.sauce_id=="" and rack._list.selected<0,"no hidden replacement bottle after Escape")
	verify(not game._plating_seasoning_label("ketchup",.0004).ends_with("1 ml"),"disabled residue does not promise another millilitre")
	verify(plate.mode=="move" and sauce.disabled and undo.is_visible_in_tree() and strokes.size()==3,"cancelling a replacement keeps the last stroke erasable")
	for control in game.modal_body.find_children("*","Button",true,false):
		if control.text==game._word("汤碗"):
			await click(control,view)
			break
	await process_frame
	verify(game.session.presentation.vessel=="bowl" and scroll.get_global_rect().encloses(wipe.get_global_rect()) and scroll.get_v_scroll_bar().max_value<=scroll.size.y+1,"bowl, jars, rotation and wiping fit together")
	await snap("empty-bowl-actions")
	var earlier:Array = strokes.slice(0,2).duplicate(true)
	var waste:float = game.session.plating_waste_ml
	await click(undo,view)
	verify(strokes==earlier and absf(game.session.plating_waste_ml-waste-.1)<.001 and bottle.get_meta("remaining_ml")<.001,"undo removes only the last drop without refilling a bottle")
	await click(wipe,view)
	verify(game.session.presentation.get("strokes",[]).is_empty() and not wipe.is_visible_in_tree() and plate.mode=="move","wipe all leaves the food ready to arrange")
	for control in game.modal_body.find_children("*","Button",true,false):
		if control.text==game._word("平盘"):
			await click(control,view)
			break
	await process_frame
	verify(game.session.presentation.get("vessel","")=="plate","empty bowl changes back to a flat plate before serving")

func towel_grip(view:Control,day:int,food:RigidBody2D)->void:
	var pan=view.kitchen.pan_closeup
	var rest:Transform2D=pan._rest_pose(0.0)
	var grip_x:float=[0.,207.,0.,142.,49.,222.][day]
	var grip:Vector2=rest*Vector2(grip_x,0)
	var dry:float=food.get_meta("thermal").get("stir_work",0.)
	verify(is_equal_approx(rest.y.length(),pan.TOOL_SCALE),"the blade keeps its working width on the towel")
	var upper:Rect2=pan.get_node("SwapView").get_rect()
	var lower:Rect2=pan.get_node("SeasonFromPan").get_rect()
	var tip:Vector2=rest*Vector2(230,0)
	verify(tip.y<pan.size.y-24 and tip.x>20 and tip.x+34<lower.position.x,"grip fits beside the controls")
	for key in ["SeasonFromPan","AddPrep","AddWater"]:
		var area:Rect2=pan.get_node(key).get_rect()
		var clear:bool=not pan._tool_hit(area.get_center())
		for i in range(40,231,5):
			if area.grow(36.).has_point(rest*Vector2(i,0)):clear=false
		verify(clear,"grip clears "+key)
	for step in range(1,11):
		var t:=step/10.0
		var raised:Vector2=pan._rest_pose(pan.HOVER_HEIGHT*t)*Vector2(230,0)
		verify(absf(raised.x-tip.x)<1.0,"hover keeps the grip centered at "+str(step))
	for corner in [Vector2(-40,31.5),Vector2(-40,-31.5)]:
		var at:Vector2=pan._rest_pose(pan.HOVER_HEIGHT)*corner
		verify(at.y>upper.end.y+6 and at.x>8,"hover clears the upper button and crop")
	# Cross the nearby control before returning to the cloth. Inspect the
	# embedded viewport as well as the physical response of the utensil.
	var water:Button=pan.get_node("AddWater")
	turner_pointer(view,water.get_rect().get_center(),"hover")
	verify(view.viewport.gui_get_hovered_control()==water and not pan._hovered,"water control receives the pointer")
	await process_frame
	turner_pointer(view,grip+Vector2(96,0),"hover")
	await process_frame
	verify(not pan._hovered,"empty cloth stays quiet")
	var sent_frame := Engine.get_process_frames()
	var sent_at := Time.get_ticks_usec()
	turner_pointer(view,grip,"hover")
	var on_entry:bool=pan._hovered
	verify(on_entry and view.viewport.gui_get_hovered_control()==pan,"pointer returns from the controls to the grip")
	await create_timer(.10).timeout
	print("GRIP_HOVER ",tag," entry=",on_entry," hover=",pan._hovered," rise=",pan._hover_height," dt_us=",Time.get_ticks_usec()-sent_at," frames=",Engine.get_process_frames()-sent_frame," time=",pan._hover_at," cursor=",view.viewport.gui_get_hovered_control()," local=",grip," hit=",pan._tool_hit(grip))
	verify(pan._hovered and pan._hover_height>0,"metal responds at the selected grip")
	if day==1:await snap("towel-hover")
	turner_pointer(view,grip,"down")
	await create_timer(.16).timeout
	verify(pan._lifting and pan._painted_head.distance_to(pan.PARK)<32,"raised grip keeps the blade on the cloth")
	if day==1:await snap("towel-lift")
	if day%2==1:await right_click_at(view,grip)
	else:key(KEY_ESCAPE)
	turner_pointer(view,grip,"up")
	await create_timer(.30).timeout
	verify(pan.visible and not view.kitchen.modal.visible and not pan._lifting and pan._painted_head.distance_to(pan.PARK)<1,"cancel puts only the utensil away")
	verify(float(food.get_meta("thermal").get("stir_work",0.))==dry,"canceled grip does not stir")

func board_swipe(view:Control,points:Array) -> void:
	# Real pointer motion reaches the start before the button goes down.
	# Keep this scoped to the knife regression; other tools own their gestures.
	var hover:=InputEventMouseMotion.new()
	hover.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*points[0]
	hover.global_position=hover.position
	root.push_input(hover,true)
	await process_frame
	await swipe(view,points)

func drag_parked_knife(view:Control,board:Control,center:Vector2) -> void:
	var to_window:Transform2D=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()
	var grip:Vector2=board.handle_point()
	var hover:=InputEventMouseMotion.new()
	hover.position=to_window*grip
	hover.global_position=hover.position
	root.push_input(hover,true)
	await process_frame
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	press.button_mask=MOUSE_BUTTON_MASK_LEFT
	press.position=to_window*grip
	press.global_position=press.position
	root.push_input(press,true)
	await process_frame
	# Measure the picked-up knife. Its edge is no longer where it was at rest.
	var target:Vector2=center-board._knife_pose().basis_xform(board.EDGE_CENTRE-board.GRIP)
	var move:=InputEventMouseMotion.new()
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	move.position=to_window*grip.lerp(target,.5)
	move.global_position=move.position
	root.push_input(move,true)
	await process_frame
	var release:=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT
	release.position=to_window*target
	release.global_position=release.position
	root.push_input(release,true)
	await process_frame

func right_click_at(view:Control,p:Vector2) -> void:
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_RIGHT
		event.pressed=down
		event.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*p
		event.global_position=event.position
		root.push_input(event,true)
		await process_frame

func wait_stage(flow,stage:String,limit:=3.0) -> bool:
	var until:=Time.get_ticks_msec()+roundi(limit*1000)
	while flow.phase!=stage and Time.get_ticks_msec()<until: await process_frame
	await create_timer(.24).timeout
	if flow.phase!=stage: await snap("miss-"+stage)
	return verify(flow.phase==stage,"Expected "+stage+", got "+str(flow.phase))

func finish_line(view:Control,stage:String) -> bool:
	var game=view.kitchen
	for i in 6:
		if game.service.phase!=stage: break
		var talk=game.modal.get_node_or_null("GuestConversation")
		if not is_instance_valid(talk):break
		await click(talk.get_node(talk.advance_name),view)
		await create_timer(.15).timeout
	return verify(game.service.phase!=stage,"advance "+stage)

func heat(view:Control,level:int)->void:
	var knob:Control=view.kitchen.pan_closeup.knob
	await click_at(knob.get_global_transform_with_canvas()*(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[level])*32.0),view)
	await create_timer(.16).timeout

func check_pan_smoke(view:Control, bite:RigidBody2D) -> void:
	var game = view.kitchen
	var pan = game.pan_closeup
	var detector = pan.get_node("PanSmoke")
	var audio = game.world.audio
	var saved:bool = game.achievements.earned("charred_kitchen")
	var initial_id := bite.get_instance_id()
	var alarm_before:int = audio._last_effect.get("bell",-1)
	for i in 2:
		await click(pan.get_node("CookingOil"),view)
		await create_timer(.43).timeout
	verify(detector.alarm_count==0 and game.session.heating,"extra oil does not trip the alarm on contact")
	var clock := create_timer(65.0)
	var seen := false
	while detector.alarm_count==0 and clock.time_left>0 and pan.visible:
		if not seen and detector.strength>.13:
			seen = true
			await snap("smoke-warning")
		if detector.exposure<3.7: food_mix.clear_buffer()
		await process_frame
	print("PAN_SMOKE ",tag," c=",game.world.reactions.pan_c," oil=",detector.oil_ml," exposure=",detector.exposure," alarms=",detector.alarm_count)
	if not verify(seen and detector.alarm_count==1 and not game.session.heating,"unturned hot oily food smokes before automatic shutoff"):return
	await create_timer(1.12).timeout
	await snap("smoke-alarm")
	verify(detector.get_node("SmokedKitchen").visible and game.achievements.earned("charred_kitchen"),"same soot treatment and saved achievement")
	if not saved: verify(is_instance_valid(game._achievement_toast),"achievement paper only follows a successful save")
	verify(int(audio._last_effect.get("bell",-1))>alarm_before,"kitchen bell reached the effects player")
	if "--smoke-audio" in OS.get_cmdline_user_args(): listen(tag+"-alarm")
	await create_timer(5.1).timeout
	verify(not detector.get_node("SmokedKitchen").visible and detector.alarm_count==1,"alarm clears without a second unlock")
	verify(pan.visible and pan.pieces.has(initial_id) and not game.world.truck_burner.charred,"same portion remains reachable")
	await heat(view,1)
	verify(game.session.heating and game.session.heat_level=="low","player can resume on low heat")
	await heat(view,0)
	await snap("smoke-recovered")

func drag_cut_face(view:Control, batch:Array)->void:
	var game=view.kitchen
	var canvas=game._plating_canvas
	var to_view:Transform2D=canvas.get_global_transform_with_canvas()
	# Grab the exposed flesh outside the top sprite. Two pieces can come
	# to rest with both cut faces pointing away from the camera.
	for turn in 14:
		for body in batch:
			var record:Dictionary=canvas._visuals[body.get_instance_id()]
			var art:Node2D=record.art
			if not art.has_method("volume_surfaces"):continue
			for section in art.volume_surfaces():
				var at:Vector2=(section.a+section.b)*.5+section.down*.6
				if Geometry2D.is_point_in_polygon(at,record.outline):continue
				var begin:Vector2=art.transform*at
				if begin.distance_to(art.position)<3:continue
				var previous:Vector2=art.position
				var end:Vector2=canvas.center()+canvas.radius()*Vector2(.36,.9)
				await swipe(view,[to_view*begin,to_view*begin.lerp(end,.6),to_view*end])
				if not verify(canvas.selected==body and art.position.distance_to(previous)>4,"drag using exposed flesh"):return
				var well:Vector2=canvas.radius()
				for side in art.volume_surfaces():
					# Test the curved painted edge. The bounding parallelogram's
					# lower corners are transparent beyond the rounded ends.
					for vertex in side.get("polygon",[side.a,side.b,side.a+side.down,side.b+side.down]):
						var normalized:Vector2=(art.transform*vertex-canvas.center())/well
						verify(normalized.length()<=canvas.PLATE_RIM+.001,"cut face inside plate rim")
				await snap("side-grip")
				return
		var wheel:=InputEventMouseButton.new()
		wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed=true
		wheel.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*to_view*canvas.center()
		wheel.global_position=wheel.position
		root.push_input(wheel,true)
		await process_frame
	verify(false,"find exposed cut face after rotating")

# Send the same notification twice, as Windows can on Alt-Tab and minimize.
# The test timer runs independently of the kitchen. No elapsed seconds may be
# made up from the wall clock when the original player view returns.
func check_away(view:Control, stage:String, piece:RigidBody2D=null)->void:
	var game=view.kitchen
	var session=game.session
	var guest:String=session.current_customer.id
	var wait_before:float=session.customer_wait
	var at:float=session.elapsed
	var water:float=game.world.pan.water_ml
	var thermal:Dictionary=piece.get_meta("thermal",{}).duplicate(true) if piece!=null else {}
	var had_heat:bool=session.heating
	var minimize:=stage=="pan" and "--qa-minimize" in OS.get_cmdline_user_args()
	for i in 2: view.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if minimize: root.mode=Window.MODE_MINIMIZED
	await create_timer(.47,true).timeout
	verify(game.service.phase==stage and not game.modal.visible,"stay in "+stage)
	verify(session.current_customer.get("id","")==guest,"away keeps guest")
	verify(wait_before==session.customer_wait and at==session.elapsed,"no guest time lost in "+stage)
	verify(water==game.world.pan.water_ml,"no water loss or continued pour")
	if not thermal.is_empty():
		verify(is_instance_valid(piece) and piece.get_meta("thermal")==thermal,"same heat and texture while away")
	print("RETURN_CHECK ",tag," ",stage," paused=",paused," wait=",wait_before,"->",session.customer_wait," heat=",thermal.get("core_c"),"->",piece.get_meta("thermal",{}).get("core_c") if is_instance_valid(piece) else "-")
	if minimize: root.mode=Window.MODE_WINDOWED
	for i in 2: view.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await process_frame
	verify(not paused and session.heating==had_heat,"return restores original burner and progress")
	if paused: paused=false # recover a failed run before the next order

func check_counter_painting(game) -> void:
	var room = game.truck_room
	verify(room.table._serving_only and room.table.is_visible_in_tree()
		and room.table.has_node("ParkedLid") and not room._knife_cover.visible
		and not room.fridge_entry.is_visible_in_tree() and not room.cupboard_entry.is_visible_in_tree(),
		"original counter, parked cookware and closed cupboards at the window")
	var utensils = room.table.get_node_or_null("ParkedUtensils")
	var cup = room.table.get_node_or_null("CupFront")
	verify(utensils != null and cup != null and utensils.is_visible_in_tree() and cup.is_visible_in_tree()
		and cup.get_index() > utensils.get_index() and cup.material == room.canvas.get_node("TruckWindowPainting").material,
		"cup front hides parked handles in the same light as the room")
	var stove := room.table.get_node("ParkedStove") as Sprite2D
	var pan := room.table.get_node("ParkedSkillet") as Sprite2D
	var footprint := stove.transform * stove.get_rect()
	verify(footprint.end.y <= 790 and footprint.end.y > 755 and footprint.position.x > 968,
		"stove feet rest inside the worktop with clearance from the knife board")
	verify(is_equal_approx(stove.scale.x,stove.scale.y) and is_equal_approx(pan.scale.x,pan.scale.y),
		"neither parked painting is stretched")
	var sole := pan.transform * Vector2(648,715)
	verify(sole.distance_to(stove.transform * Vector2(235,130)) < 2.0,
		"skillet foot sits on the centre of the front supports")
	verify(pan.is_visible_in_tree() and stove.is_visible_in_tree()
		and pan.get_index() > stove.get_index() and pan.modulate == stove.modulate,
		"skillet and stove share daylight and the skillet covers the grate")
	for id in ["toilet_paper","toothpaste","tennis_ball","sock","eraser","confetti","soap_smooth"]:
		var item = room.buttons[id]
		verify(item.moving_art.is_visible_in_tree()==bool(game._stock.get(id,true))
			and item.mouse_filter==Control.MOUSE_FILTER_IGNORE and item.focus_mode==Control.FOCUS_NONE
			and item.tooltip_text.is_empty(),"painted stock stays passive: "+id)
		if item.counter_anchor.is_finite():
			verify((item.position+item.pivot_offset).is_equal_approx(item.counter_anchor),
				"resting on original counter: "+id)

func check_plate_slip(game) -> void:
	var slip:Label = game.modal.get_node_or_null("PlatingCounter/PlatingOrder")
	if not verify(is_instance_valid(slip) and slip.is_visible_in_tree(),"current request at plating"):return
	var rect := slip.get_global_rect()
	verify(slip.text==game.service.basket.order.text and slip.mouse_filter==Control.MOUSE_FILTER_IGNORE,"plate shows this guest's original words without taking input")
	verify(rect.end.y<=game.modal_panel.get_global_rect().position.y and rect.end.x<1516 and slip.get_visible_line_count()==slip.get_line_count(),"order clears dish controls and close tab")

func next_meal(view:Control,number:int) -> bool:
	var game=view.kitchen
	var flow=game.service
	var board=game.board_closeup
	if not await wait_stage(flow,"order"):return false
	if not await finish_line(view,"order"):return false
	if not await wait_stage(flow,"ready"):return false
	check_counter_painting(game)
	await click(flow.start,view)
	if not await wait_stage(flow,"basket"):return false
	var basket=flow.basket
	if not verify(basket.selected.is_empty() and not basket.saved,"fresh basket for guest "+str(number)):return false
	var key_id := "cucumber" if number==2 else "tomato"
	var limits := "--qa-pan-limit" in OS.get_cmdline_user_args()
	var full := limits and number==3
	if full:
		for fruit in ["mango","durian"]:
			var index:int = basket.groups[0].find(fruit)
			if not verify(index>=0,"stocked fruit "+fruit):return false
			var page:int = floori(float(index)/basket.PER_PAGE)
			for i in absi(page-basket.page):
				await click(basket.right if page>basket.page else basket.left,view)
			await click(basket.slots.get_node(fruit),view)
		if not verify(basket.selected==["mango","durian"],"full 1.5 litre batch was accepted"):return false
	else:
		await click(basket.slots.get_node(key_id),view)
	await click(basket.next,view)
	if not await wait_stage(flow,"board"):return false
	verify(game.layer.get_node("ShiftNote").is_visible_in_tree() and game.session.customer_wait>0,"current guest time")
	if "--qa-away" in OS.get_cmdline_user_args():
		await check_away(view,"board")
		if number==2:
			key(KEY_ESCAPE)
			await create_timer(.24).timeout
			var left:float=game.session.customer_wait
			view.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			await create_timer(.24).timeout
			view.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			verify(game._modal_kind=="pause" and game.session.customer_wait==left,"manual pause stays up")
			var label:Label=game.modal_body.get_node_or_null("PausedOrder")
			verify(label!=null and label.text==game._service_caption() and "2/3" in label.text,"paused order uses same guest and time")
			var sheet:Rect2=game.modal_panel.get_rect()
			verify(sheet.position.x>flow.repeat.get_rect().end.x and sheet.end.x<1600,"pause leaves the guest visible")
			verify(game.modal_body.get_node("ResumeOrder").has_focus(),"resume by keyboard")
			await snap("pause-order")
			key(KEY_ENTER)
			await create_timer(.24).timeout
			verify(board.visible and not game.modal.visible,"manual return to same board")
	var before:float = game.session.customer_wait
	await create_timer(.33).timeout
	verify(game.session.customer_wait<before,"guest clock is live")
	await snap("guest%d-board"%number)
	if full:
		if not verify(game.prep.has_piece_room(46) and not game.prep.has_piece_room(47),"two whole fruits leave room for exactly 46 more cuts"):return false
		await click(board.get_node("SwapView"),view)
		if not await wait_stage(flow,"pan"):return false
		await create_timer(.3).timeout
		verify(flow.board_fills_pan and game.pan_closeup.hint.text not in ["Drag in some oil","先拖油瓶，倒点油"],"no oil prompt when already at capacity")
		var bottle = flow._bottle("oil")
		var remaining:float = bottle.get_meta("remaining_ml")
		await click(flow.pours.oil,view)
		await create_timer(.38).timeout
		verify(game.session.dish.is_empty() and bottle.get_meta("remaining_ml")==remaining and absf(game.prep.space_after_draining())<.001,"oil cannot strand the full batch on the board")
		verify(game.pan_closeup._spill._volume==0 and flow.pour_time<=0 and flow.pours._spray==0,"reserved air has no false overflow")
		verify(game.pan_closeup.hint.is_visible_in_tree() and game.pan_closeup.hint.text==("Leave room for the food." if flow.english else "给案板上的菜留点位置。"),"the board reservation explains the refusal")
		await snap("reserved")
		var pot = game.world.pan
		pot.water_ml=.5
		await process_frame
		await process_frame
		if not verify(flow.pours.drain.visible,"last fraction of water can be drained"):return false
		await click(flow.pours.drain,view)
		verify(pot.water_ml<=.001,"last drop drained")
		await click(game.pan_closeup.get_node("AddPrep"),view)
	else:
		await click(board.get_node("AddPrep"),view)
	if not await wait_stage(flow,"pan"):return false
	await create_timer(.85).timeout
	if full:
		if not verify(game.session.dish.size()==2 and game.prep.batches().is_empty(),"both fruits reach the pan after the oil attempt"):return false
		await snap("full-batch")
	elif not verify(game.session.dish.size()==1 and game.session.dish[0].id==key_id,"one meal at a time"):return false
	var guest:Dictionary = game.session.current_customer
	var original:Dictionary = guest.duplicate(true)
	if limits and number==2: guest["brief_kind"]="comfort"
	await click(flow.plate,view)
	if not await wait_stage(flow,"plate"):return false
	await process_frame
	check_plate_slip(game)
	if limits and number==2:
		var note:Label = game.modal.find_child("PlateRequest",true,false)
		var advice:String = game._word(game._serving_warning(game.session.plate()))
		verify(not advice.is_empty(),"fixture needs a warm meal")
		for caption in ["汤碗","平盘"]:
			var button:Button
			for child in game.modal.find_children("*","Button",true,false):
				if child.text==game._word(caption):button=child
			if not verify(is_instance_valid(button),"serving vessel available"):return false
			await click(button,view)
			verify(note.text==advice and note.visible,"cold food advice survives changing vessel "+caption)
			if caption=="汤碗":await snap("cold-bowl")
		guest.clear()
		guest.merge(original)
		game._plating_canvas.changed.emit()
	await click(game.modal.find_child("PlateServe",true,false),view)
	await create_timer(.28).timeout
	var anyway:Button=game.modal.find_child("ServeAnyway",true,false)
	if is_instance_valid(anyway) and anyway.is_visible_in_tree():await click(anyway,view)
	if not await wait_stage(flow,"feedback"):return false
	await create_timer(.69).timeout
	if not verify(game.session.served==number,"guest served once"):return false
	return await finish_line(view,"feedback")

# Judge visible pixels independently from the size of the interactive slot.
# A mouse drag and a key press can refer to the same stock button. A
# refresh between them must not lose the drag or commit the item twice.
func wheel_shelf(view:Control,button:MouseButton,at:=Vector2(800,350)) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=true
	e.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*at
	e.global_position=e.position
	root.push_input(e,true)
	var release := e.duplicate() as InputEventMouseButton
	release.pressed=false
	root.push_input(release,true)
	await process_frame

func check_shelves(view:Control,basket) -> void:
	if not verify(basket.page_mark.visible and basket.page_mark.text.begins_with("1/"),"first shelf number"):return
	await wheel_shelf(view,MOUSE_BUTTON_WHEEL_UP)
	verify(basket.page==0,"wheel clamps to first shelf")
	await wheel_shelf(view,MOUSE_BUTTON_WHEEL_DOWN)
	verify(basket.page==1 and basket.page_mark.text.begins_with("2/"),"wheel over stock changes the shelf")
	await click(basket.tabs[1],view)
	await click(basket.tabs[0],view)
	verify(basket.tab==0 and basket.page==1,"fridge remembers its shelf")
	for id in ["pumpkin","cabbage","pumpkin"]:
		var i:int=basket.groups[0].find(id)
		if not verify(i>=0,"stock has "+id):return
		var target:=floori(i/float(basket.PER_PAGE))
		for n in absi(target-basket.page):
			await click(basket.right if target>basket.page else basket.left,view)
		var slot:Button=basket.slots.get_node_or_null(id)
		if not verify(is_instance_valid(slot),"stock or basket slot "+id):return
		await click(slot,view)
		await create_timer(.2).timeout
		if id=="cabbage":
			verify(basket.selected==["pumpkin"] and basket.game._stock.get(id,true),"oversize pair stays on the shelf without a debit")
			await snap("full-pan-note")
	verify(basket.selected.is_empty(),"a single click can still put food back")
	for i in basket.page: await click(basket.left,view)
	await click(basket.slots.get_node("carrot"),view)
	await create_timer(.25).timeout
	var start:Vector2=basket.slots.get_node("carrot").get_rect().get_center()
	await swipe(view,[start,start+Vector2.RIGHT*55,Vector2(912,849)])
	verify(basket.selected==["carrot"],"page strip is not a return shelf")
	await swipe(view,[start,start+Vector2.RIGHT*55,Vector2(756,187)])
	verify(basket.selected.is_empty(),"return on stock cell")

func check_full_swap(view:Control,basket) -> void:
	var original:Array = basket.selected.duplicate()
	var replacement:Button = basket.slots.get_node("mushroom")
	var start := replacement.get_rect().get_center()
	var target:Button = basket.slots.get_node("tomato")
	var end := target.get_rect().get_center()
	await click(replacement,view)
	verify(basket.selected==original,"a fourth tap cannot evict a selection")
	# Aim the fourth item at the second one, then back out.
	turner_pointer(view,start,"down")
	var move := InputEventMouseMotion.new()
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.position = view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*end
	move.global_position = move.position
	root.push_input(move,true)
	await process_frame
	verify(basket.hand.visible and target.modulate.a<.6 and target.accessibility_name in basket.label.text,"preview identifies the one item to swap")
	await snap("swap-preview")
	key(KEY_ESCAPE)
	turner_pointer(view,end,"up")
	await process_frame
	verify(basket.selected==original and target.modulate.a==1.0 and not basket.hand.visible,"cancel restores the whole basket")
	await swipe(view,[start,start.lerp(end,.55),end])
	await create_timer(.22).timeout
	if not verify(basket.selected==["carrot","mushroom","egg"] and basket.game._stock.get("tomato",true) and basket.game._stock.get("mushroom",true),"only the middle slot changes and neither item is debited"):return
	await snap("swapped")
	var back:Vector2 = basket.slots.get_node("tomato").get_rect().get_center()
	turner_pointer(view,back,"down")
	turner_pointer(view,end,"up")
	await create_timer(.22).timeout
	verify(basket.selected==original,"fast drop without an intermediate move swaps back")

func check_colour_orders(game) -> void:
	var session = game.Session.new()
	session.setup()
	var requests = game.GuestRequests
	var en:bool = game.service.english
	for who:String in ["mingming","zhou_xiaoliu","yuxingqing"]:
		var guest := {"id":who}
		requests.apply(guest,1,en)
		var plain := {"id":who,"brief_kind":"free","brief_en":en}
		session.dish = [{"id":"carrot","heat":8.0,"cut":true},{"id":"cucumber","heat":8.0,"cut":true}]
		var meal:Dictionary = session.plate()
		var base:int = session._evaluate(meal,plain).score
		var pair:Dictionary = session._evaluate(meal,guest)
		print("GUEST_COLOURS ",who," ",base," -> ",pair.score," ",pair.feedback)
		verify(pair.score==base+8,"two contrasting colours earn the request bonus for "+who)
		session.dish[1].id = "carrot"
		var same:Dictionary = session.plate()
		var single:Dictionary = session._evaluate(same,guest)
		verify(single.score==session._evaluate(same,plain).score and single.feedback!=pair.feedback,"cutting one colour twice earns no bonus")
		same.ingredients.append({"id":"oil","liquid_state":{"volume_ml":3.0}})
		verify(not requests.review(same,guest,session._catalog,{}),"oil is not a second colour")
		meal.raw_count = 1
		var reply := {}
		verify(not requests.review(meal,guest,session._catalog,reply) and reply.reason=="raw","undercooked food takes priority over colour")
	var bites:={"ingredients":[{"id":"carrot","plate_position":[-.5,0.]},{"id":"carrot","plate_position":[.5,0.]}],
		"presentation":{"strokes":[{"points":[[-.5,0.]],"amount_ml":2.0}]}}
	verify(requests.plate_contrast(bites,session._catalog)=="sauce","dry bites can be dressed on one side")
	bites.water_ml=100.
	verify(requests.plate_contrast(bites,session._catalog)=="","broth shares a single sauce")
	bites.ingredients[1].id="cucumber"
	verify(requests.plate_contrast(bites,session._catalog)=="ingredients","different foods keep their contrast in broth")
	var tip:String=game._word(requests.plating_hint({"brief_kind":"contrast"}))
	verify(("broth" if en else "汤") in tip,"the contrast hint mentions broth")

func check_order_keys(view:Control,flow) -> void:
	var game=flow.game
	if flow.phase=="board":
		var board=game.board_closeup
		var pieces:int=board.faces.size()
		await click(flow.order_tab,view)
		verify(flow.ticket.visible and board._armed,"checking an order keeps the blade in hand")
		await right_click_at(view,Vector2(580,440))
		verify(not flow.ticket.visible and flow.phase=="board" and board._armed and board.faces.size()==pieces,"right click off the order folds only the paper, keeping the knife ready")
		if not board._armed:await click_at(board.handle_point(),view)
		if not flow.ticket.visible:await click(flow.order_tab,view)
		key(KEY_SPACE)
		await process_frame
		verify(not flow.ticket.visible and not flow.order_tab.button_pressed and board._armed and board.faces.size()==pieces,"first Space folds just the order with knife held")
		if flow.ticket.visible:key(KEY_ESCAPE)
		if not board._armed:await click_at(board.handle_point(),view)
		return
	var knob=game.pan_closeup.knob
	await heat(view,1)
	verify(game.session.heating and knob.has_focus(),"low heat before checking the order")
	await click(flow.order_tab,view)
	key(KEY_ESCAPE)
	await process_frame
	verify(not flow.ticket.visible and knob.has_focus(),"order returns keyboard focus to the dial")
	key(KEY_UP)
	await process_frame
	verify(knob.level_index==2,"arrow changes heat after the order closes")
	key(KEY_HOME)
	await process_frame
	verify(not game.session.heating,"Home switches off after checking the order")
	if game.session.heating:await heat(view,0)
	await heat(view,1)
	await click(flow.order_tab,view)
	key(KEY_HOME)
	await process_frame
	verify(not flow.ticket.visible and not game.session.heating,"Home works while reading the order")
	if game.session.heating:await heat(view,0)
	await heat(view,1)
	var pan=game.pan_closeup
	await click(pan.get_node("SeasonFromPan"),view)
	verify(flow.rack.visible and game.session.heating,"open the seasoning rack on low heat")
	await click(flow.order_tab,view)
	verify(flow.ticket.visible and flow.rack.visible,"check the order above the open rack")
	await right_click_at(view,pan.CENTER)
	print("RIGHT_ORDER ",flow.phase," paper=",flow.ticket.visible," rack=",flow.rack.visible," heat=",game.session.heating)
	verify(not flow.ticket.visible and flow.rack.visible and flow.phase=="pan" and game.session.heating,"right click off the ticket leaves the rack and burner alone")
	if flow.phase=="board":
		await click(game.board_closeup.get_node("SwapView"),view)
		if not await wait_stage(flow,"pan"):return
		await heat(view,1)
		await click(pan.get_node("SeasonFromPan"),view)
	await right_click_at(view,pan.CENTER)
	print("RIGHT_RACK ",flow.phase," rack=",flow.rack.visible," heat=",game.session.heating)
	verify(not flow.rack.visible and flow.phase=="pan" and pan.visible and game.session.heating and knob.level_index==1,"right click closes only the rack, leaving low heat on")
	if flow.phase=="board":
		await click(game.board_closeup.get_node("SwapView"),view)
		if not await wait_stage(flow,"pan"):return
	else:
		await snap("after-rack")
	if game.session.heating:await heat(view,0)

func check_order_tab(view:Control,flow) -> void:
	await click(flow.order_tab,view)
	await process_frame
	verify(flow.ticket.is_visible_in_tree() and flow.ticket.text==flow.basket.order.text,"same guest order on "+flow.phase)
	verify(flow.ticket.size.y>=flow.ticket.get_minimum_size().y and flow.ticket.get_global_rect().end.x<1080,"order leaves room for the stove")
	print("ORDER_SIZE ",flow.phase," ",flow.ticket.size," lines=",flow.ticket.get_line_count())
	verify(flow.ticket.size.y <= 48*flow.ticket.get_line_count()+36,"order paper hugs the actual lines on first open")
	if flow.ticket.get_line_count()==1:
		var ink_width:float = flow.ticket.get_theme_font("font").get_string_size(flow.ticket.text,HORIZONTAL_ALIGNMENT_LEFT,-1,flow.ticket.get_theme_font_size("font_size")).x
		verify(flow.ticket.size.x<=maxf(276,ink_width+65),"short order leaves the working surface clear")
	await snap("request-"+flow.phase)
	var paper:Vector2 = flow.ticket.get_global_rect().get_center()
	await wheel_shelf(view,MOUSE_BUTTON_WHEEL_DOWN,paper)
	verify(flow.ticket.visible,"wheel over the order does not touch the work surface")
	await swipe(view,[paper,paper])
	verify(not flow.ticket.visible and not flow.game.modal.visible,"touch the paper to close it")
	await click(flow.order_tab,view)
	if flow.phase=="board":
		key(KEY_ESCAPE)
		await process_frame
		verify(not flow.ticket.visible and not flow.game.modal.visible,"escape folds just the order")
	else:
		await click(flow.order_tab,view)
		verify(not flow.ticket.visible and flow.game.pan_closeup.visible,"order folds without closing pan")

func w_key(down:bool, ctrl:=false)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=KEY_W
	event.keycode=KEY_W
	event.pressed=down
	event.ctrl_pressed=ctrl
	root.push_input(event,true)

func check_basket_drag(view:Control,basket,food_id:String) -> void:
	var slot:Button = basket.slots.get_node(food_id)
	var start := slot.position+slot.size*.5
	turner_pointer(view,start,"down")
	await process_frame
	verify(slot.has_focus() and basket.picked==food_id,"drag owns focused ingredient")
	key(KEY_ENTER)
	await process_frame
	await process_frame
	print("BASKET_DRAG ",tag," selected=",basket.selected," held=",basket.picked," origin=",is_instance_valid(basket.origin))
	verify(basket.selected.is_empty() and basket.picked==food_id and is_instance_valid(basket.origin),"Enter during pickup cannot replace the held slot")
	key(KEY_ESCAPE)
	turner_pointer(view,basket.DROP.get_center(),"up")
	await process_frame
	verify(basket.selected.is_empty() and basket.picked.is_empty() and not basket.hand.visible,"cancel and late release leave stock intact")
	if not basket.selected.is_empty():
		await click(basket.slots.get_node(food_id),view)
	else:
		key(KEY_ENTER)
		await process_frame
		verify(basket.selected==[food_id] and basket.slots.get_node(food_id).has_focus(),"keyboard can take the ingredient after cancellation")
		key(KEY_ENTER)
		await process_frame
		verify(basket.selected.is_empty(),"second key returns the same ingredient")
		# Keep the cupboard open while returning food from the fridge.
		key(KEY_ENTER)
		await create_timer(.21).timeout
		await click(basket.tabs[1],view)
		var stored:Button=basket.slots.get_node(food_id)
		stored.grab_focus()
		key(KEY_ENTER)
		await process_frame
		var focus:Control=view.viewport.gui_get_focus_owner()
		verify(basket.tab==1 and basket.selected.is_empty() and focus is Button and focus.get_parent()==basket.slots,"keyboard return across shelves keeps a visible ingredient focused")
		await click(basket.tabs[0],view)
		await click(basket.slots.get_node(food_id),view)
		await click(basket.slots.get_node("carrot"),view)
		await click(basket.tabs[1],view)
		basket.slots.get_node(food_id).grab_focus()
		key(KEY_ENTER)
		await process_frame
		verify(basket.selected==["carrot"] and basket.slots.get_node("carrot").has_focus(),"focus follows the remaining basket item across shelves")
		await click(basket.slots.get_node("carrot"),view)
		await click(basket.tabs[0],view)
	await create_timer(.21).timeout

func check_stock(basket, cupboard:bool) -> void:
	var floors := [185,397,594,794] if cupboard else [262,458,622,779]
	var stock:Array=basket.groups[1 if cupboard else 0]
	for i in mini(12,stock.size()):
		var button:Button=basket.slots.get_node(stock[i])
		var icon:TextureRect=button.get_node("Art")
		var pixels := icon.texture.get_image()
		if pixels.is_compressed(): pixels.decompress()
		var alpha := BitMap.new()
		alpha.create_from_image_alpha(pixels,.20)
		var bottom := 0
		for y in range(pixels.get_height()-1,-1,-1):
			for x in pixels.get_width():
				if alpha.get_bit(x,y):
					bottom = y+1
					break
			if bottom>0: break
		var floor_y:float=floors[i%4 if cupboard else floori(i/3.0)]
		var actual := button.position.y+icon.position.y+icon.size.y*float(bottom)/pixels.get_height()
		print("SHELF ",stock[i]," floor ",floor_y," visible ",actual)
		verify(bottom>0 and absf(actual-floor_y)<1.5,"paint sits on shelf "+stock[i])
		verify(button.size.x>=65 and button.size.y>=65,"minimum hit area "+stock[i])

func check_rim_pour(view:Control,game)->void:
	var w=game.world
	var pot=w.pan
	var lens=game.pan_closeup
	var button:Button=lens.get_node("AddWater")
	var baseline:float=pot.overflow_water_ml
	# Keep the same displacement and runoff checks with a continuous tap.
	var tap_at:Vector2=button.get_global_transform_with_canvas()*(button.size*.5)
	turner_pointer(view,tap_at,"down")
	for i in 420:
		if w.pan_free_ml()<110:break
		await process_frame
	turner_pointer(view,tap_at,"up")
	if not verify(w.pan_free_ml()<120 and absf(pot.overflow_water_ml-baseline)<.01 and lens._spill._volume==0,"no spill while the pan has room"):return
	var room:float=w.pan_free_ml()
	var before:float=pot.water_input_ml
	var received:float=pot.runoff.received_ml
	await snap("rim-0-full")
	turner_pointer(view,tap_at,"down")
	for i in 50:
		if lens._spill._head>=.075:break
		await process_frame
	turner_pointer(view,tap_at,"up")
	var released:float=pot.water_input_ml
	verify(not game.service.rack.visible,"a small spill does not take over the controls")
	if not verify(lens._spill._head>0 and lens._spill._head<.16 and lens._spill._landed==0,"crest starts inside with a dry stove"):return
	await snap("rim-1-inside")
	var frozen:float=lens._spill._head
	key(KEY_ESCAPE)
	await create_timer(.19).timeout
	verify(game._modal_kind=="pause" and lens._spill._head==frozen,"pause holds the crest")
	key(KEY_ESCAPE)
	verify(lens._spill._head>=frozen and lens._spill._volume>0,"resuming the same pan cannot reset the current crest")
	# Resume has its own transition. Observe the leading edge each frame,
	# keeping a real deadline even if the animation never restarts.
	for i in 36:
		if lens._spill._head>=.218:break
		await process_frame
	verify(lens._spill._head>=.218 and lens._spill._head<.26 and lens._spill._landed==0,"water crosses the lip before landing")
	await snap("rim-2-cross")
	for i in 15:
		if lens._spill._head>=.338:break
		await process_frame
	verify(lens._spill._head>=.338 and lens._spill._landed==0,"the stream falls before the puddle appears")
	await snap("rim-3-fall")
	await create_timer(.14).timeout
	verify(lens._spill._landed>0,"water reaches the hob")
	await snap("rim-4-hob")
	await create_timer(.77).timeout
	var poured:float=pot.water_input_ml-before
	var escaped:float=pot.runoff.received_ml-received
	print("RIM_FLOW room=",room," input=",poured," retained=",pot.water_ml," escaped=",escaped," waiting=",pot.rim_water_ml)
	verify(poured>room and is_equal_approx(pot.water_input_ml,released) and absf(escaped+pot.rim_water_ml+game.service.pours.flood_ml+room-poured)<.05,"retained plus runoff equals the actual pour, release stops it")
	verify(absf(w.pan_contents_ml()-w.PAN_CAPACITY_ML)<.05,"pot settles at capacity including ingredients")
	verify(absf(pot.overflow_water_ml-baseline-escaped-game.service.pours.flood_ml)<.01,"runoff counted once")
	await create_timer(1.5).timeout
	await snap("rim-5-clear")
	verify(lens._spill._volume==0,"the trail clears without another pour")
	# Switch away with a fresh stream still crossing the lip.
	turner_pointer(view,tap_at,"down")
	await create_timer(.11).timeout
	turner_pointer(view,tap_at,"up")
	var added:float=pot.water_input_ml-released
	await click(lens.get_node("SwapView"),view)
	if not await wait_stage(game.service,"board"):return
	await create_timer(.76).timeout
	verify(added>0 and absf(pot.water_input_ml-released-added)<.05 and absf(pot.runoff.received_ml-received-escaped-added)<.1,"switch drains exactly the water that crossed the rim")
	await click(game.board_closeup.get_node("SwapView"),view)
	if not await wait_stage(game.service,"pan"):return
	await create_timer(.25).timeout
	verify(lens._spill._volume==0,"returning does not replay old spills")
	await snap("rim-6-return")

# Check the visible layers on every rendered frame, including the very
# first draw after the input. A settled screenshot misses the one-frame HUD.
var _cameras_seen: Dictionary = {}
var _scene_errors: Dictionary = {}
func _watch_service() -> void:
	if not is_instance_valid(host) or not is_instance_valid(host.modal) or host.modal.name!="FoodTruckKitchen": return
	var game=host.modal.kitchen
	if not is_instance_valid(game) or not is_instance_valid(game.service): return
	var flow=game.service
	var mode:String=flow.phase
	var camera:Control
	if mode=="board": camera=game.board_closeup
	if mode=="pan": camera=game.pan_closeup
	if mode=="basket": camera=flow.basket
	var issue:=""
	if game.hud.is_visible_in_tree() or game.world._backdrop.is_visible_in_tree() or not game.truck_room.service_counter:
		issue="worktop or HUD reappeared"
	elif camera!=null and (not camera.is_visible_in_tree() or camera.modulate.a<.999):
		issue="incomplete camera"
	elif game.layer.get_node("ShiftNote").visible!=(mode in ["board","pan"]):
		issue="clock left behind"
	elif mode in ["board","pan"] and game.modal.visible and game._modal_kind=="pause" and (camera.can_process() or game.world.simulation_running):
		issue="live input under pause"
	elif mode=="board" and game.modal.visible and game._modal_kind=="pause" and game.board_closeup.hint.is_visible_in_tree() and game.board_closeup.hint.text.is_empty():
		issue="empty knife hint under pause"
	var shot_id:=mode+("-pause" if game.modal.visible and game._modal_kind=="pause" else "")
	if not issue.is_empty() and not _scene_errors.has(shot_id):
		_scene_errors[shot_id]=issue
		verify(false,shot_id+" "+issue)
	if not _cameras_seen.has(shot_id):
		_cameras_seen[shot_id]=0
		if shot_id in ["basket","board-pause","pan-pause","board","pan","plate"]:
			root.get_texture().get_image().save_png(out+"/"+tag+"-first-"+shot_id+".png")
	_cameras_seen[shot_id]+=1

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
	if truck:
		await snap("street")
		await wait_for_chef()
	key(KEY_E)
	await settle()
	var view:Control=host.modal
	if not verify(is_instance_valid(view) and view.name=="FoodTruckKitchen","kitchen mounted"):return
	var game=view.kitchen
	var flow=game.service
	var w=game.world
	verify(w.reactions.get_script().get_script_constant_map().get("Thermal")==thermal_model,"pan uses mounted heat implementation")
	var pan=game.pan_closeup
	var board=game.board_closeup
	if not verify(is_instance_valid(flow),"service installed"):return
	if not await wait_stage(flow,"order"):return
	var guest:String=game.session.current_customer.id
	var pan_at:Vector2=w.pan.rigid.position
	await create_timer(.74).timeout
	await snap("order")
	if not await finish_line(view,"order"):return
	if not await wait_stage(flow,"ready"):return
	verify(not game.hud.is_visible_in_tree() and not game.truck_room.window_note.is_visible_in_tree(),"quiet counter")
	verify(not game.layer.get_node("ShiftNote").is_visible_in_tree() and not w.is_visible_in_tree(),
		"no cooking instructions, timer or loose tools at the serving window")
	check_counter_painting(game)
	var actions: Array = flow.front.get_children().filter(func(node): return node is Button and node.is_visible_in_tree() and not node.text.is_empty())
	verify(actions == [flow.start] and flow.start.position.y>=game.truck_room.Table.SILL.position.y
		and flow.start.get_rect().end.y<=706,"single action between the guest and painted knife")
	verify(flow.start.size==Vector2(336,74) and flow.start.get_theme_font_size("font_size")==40
		and flow.start.get_rect().get_center().x==800,"larger centred cooking caption and hit area")
	for point in [Vector2(1498,466),Vector2(489,713),Vector2(1280,727),Vector2(89,410),
			Vector2(94,214),Vector2(130,334),Vector2(530,600),Vector2(1110,630),Vector2(815,750),
			Vector2(168,526),Vector2(219,716)]:
		await click_at(point,view)
	verify(not w.controls_enabled and not w.pan.active and not w.pan.faucet_on and game.truck_room.station=="room" and flow.phase=="ready","worktop is inert")
	await snap("start")
	# Alternate the new paper margins, both outside the previous 292px hit box.
	await click_at(flow.start.get_global_transform_with_canvas()*(flow.start.size*.5+Vector2(-155 if day%2 else 155,0)),view)
	if not await wait_stage(flow,"basket"):return
	var basket=flow.basket
	verify(basket.next.disabled,"can't unpack an empty basket")
	verify(basket.label.is_visible_in_tree() and not basket.label.text.is_empty(),
		"take-and-drag instruction appears in the basket")
	await snap("fridge")
	verify(basket.basket_frame.size.is_equal_approx(basket.basket_tex.get_size()*basket.basket_frame.size.x/basket.basket_tex.get_width()),"basket proportions")
	if day==1:
		check_stock(basket,false)
		await check_shelves(view,basket)
	await click(basket.tabs[1],view)
	await create_timer(.19).timeout
	await snap("shelf")
	if day==1: check_stock(basket,true)
	for key_id in ["sock","tennis_ball","eraser"]:
		if not verify(basket.slots.has_node(key_id),"shelf object "+key_id):return
		var art:TextureRect=basket.slots.get_node(key_id+"/Art")
		verify(art.size.x>108,"shelf object enlarged "+key_id)
	await click(basket.slots.get_node("tennis_ball"),view)
	await create_timer(.22).timeout
	verify(basket.selected.has("tennis_ball"),"add from cupboard")
	await click(basket.slots.get_node("tennis_ball"),view)
	await click(basket.tabs[0],view)
	var id:String = ["","carrot","tomato","potato","onion","mushroom"][day]
	var pepper_paint: Texture2D
	if day==2 and "--pepper" in OS.get_cmdline_user_args():
		id="bell_pepper_orange"
		for page in basket._pages():
			if basket.slots.has_node(id): break
			if basket.right.disabled: break
			await click(basket.right,view)
			await create_timer(.2).timeout
		if not verify(basket.slots.has_node(id),"orange pepper accessible by paging the fridge"):return
		var art_lib=load("res://modules/restaurant/assets/sprite_library.gd")
		var mask:Texture2D=art_lib.food(id)
		pepper_paint=art_lib.surface_paint(id,mask)
		verify(pepper_paint!=mask,"original pepper skin is available")
	if day==3: await check_basket_drag(view,basket,id)
	var a:Button=basket.slots.get_node(id)
	var pick_point:=a.position+a.size*.5
	var end:Vector2=basket.DROP.get_center()
	await swipe(view,[pick_point,pick_point-Vector2(0,32),Vector2(480,100)])
	verify(basket.selected.is_empty() and game._stock.get(id,true),"miss and return never debit")
	await swipe(view,[pick_point,pick_point.lerp(end,.5),end])
	await create_timer(.2).timeout
	if day==1 and game.session.current_customer.get("brief_kind")=="palette":
		turner_pointer(view,Vector2(570,620),"hover")
		await process_frame
		verify(("colour" if flow.english else "颜色") in basket.label.text and not basket.next.disabled,"a second colour is suggested without blocking the board")
	await snap("chosen")
	if day==1:
		for extra in ["tomato","egg"]:
			await click(basket.slots.get_node(extra),view)
			await create_timer(.21).timeout
		verify(basket.selected.size()==3,"three items fit in the same basket")
		for item in basket.selected:
			var slot:Button=basket.slots.get_node(item)
			verify(basket.basket_frame.encloses(slot.get_rect()),"food inside basket "+item)
		await snap("basket-full")
		await check_full_swap(view,basket)
		for extra in ["egg","tomato"]:
			await click(basket.slots.get_node(extra),view)
			await create_timer(.21).timeout
		verify(basket.selected==["carrot"],"return tomato and egg")
		key(KEY_ESCAPE)
		await create_timer(.20).timeout
		verify(game._modal_kind=="pause","basket pause")
		if "--qa-away" in OS.get_cmdline_user_args():
			var label:Label=game.modal_body.get_node_or_null("PausedOrder")
			verify(label!=null and label.text==game._service_caption() and ("No rush" if lang=="en" else "不限时") in label.text,"first guest has no deadline")
			await snap("pause-basket")
		key(KEY_ESCAPE)
		await create_timer(.25).timeout
		verify(flow.phase=="basket" and not game.modal.visible and basket.visible,"resume same basket")
	if not verify(basket.selected.size()==1 and id in basket.selected and not basket.next.disabled,"drag enters basket"):return
	if day==5: await click(basket.slots.get_node("tomato"),view)
	await click(basket.next,view)
	if not await wait_stage(flow,"board"):return
	await create_timer(.32).timeout
	await snap("board")
	if day==1:
		check_colour_orders(game)
		await check_order_tab(view,flow)
	if not verify(board.visible and board.faces.size()==(2 if day==5 else 1) and not w._held,"live food unpacked"):return
	if "--watch-service" in OS.get_cmdline_user_args():
		key(KEY_ESCAPE)
		await create_timer(.24).timeout
		verify(board.visible and game._modal_kind=="pause" and not w.simulation_running,"same board on pause")
		await snap("frozen-board")
		key(KEY_ESCAPE)
		await create_timer(.21).timeout
		verify(not game.modal.visible and board.visible and board.can_process() and w.simulation_running,"same board resumes")
	var food:RigidBody2D
	for face in board.faces.values():
		if face.body.get_meta("id")==id:food=face.body
	if not verify(is_instance_valid(food),"original stock id"):return
	var mass:=food.mass
	var c:Vector2=board.project(food.position,food)
	print("BOARD_SIZE ",id," zoom ",board._zoom," factor ",board._zoom/3.08)
	verify(board._zoom>3.08,"actual food larger than the previous board lens")
	var uid:String=food.get_meta("batch_uid")
	var n:=1
	if day!=3:
		# Cross the actual visible vegetable, including the tallest leaf tips.
		var top:=c.y-191
		var bottom:=c.y+191
		for point in board.faces[food.get_instance_id()].outline:
			top=minf(top,point.y-18)
			bottom=maxf(bottom,point.y+18)
		var above:=Vector2(c.x,top)
		var below:=Vector2(c.x,bottom)
		var bare_count:int=board.faces.size()
		var bare_sound:Dictionary=w.audio.last_cut_profile.duplicate(true)
		await click_at(Vector2(318,138),view)
		await board_swipe(view,[above,below])
		await create_timer(.12).timeout
		verify(board.faces.size()==bare_count and not board._armed and w.audio.last_cut_profile==bare_sound,"a bare-board start never picks up the knife or slices food")
		turner_pointer(view,board.handle_point(),"hover")
		await create_timer(.12).timeout
		verify(board._hover_height>0.0 and board.handle_point().y<board.REST.y,"grip lifts a little on hover")
		await click_at(board.handle_point(),view)
		verify(board._armed,"take actual knife handle before cutting")
		if day==1:
			await check_order_keys(view,flow)
			key(KEY_SPACE)
			await process_frame
			verify(not board._armed and board.visible and not game.modal.visible,"space rests the knife on the board")
			await click_at(board.handle_point(),view)
		if day==2:
			await click_at(Vector2(318,138),view)
			verify(not board._armed and board.visible and not game.modal.visible,"tap bare wood to put down")
			await click_at(board.handle_point(),view)
		# Previously this test demanded a miss after entering the centre
		# of the food. Now distinguish a short empty stroke from a short
		# push on the actual food (covered on day four below).
		await board_swipe(view,[above,above+Vector2(0,6),above+Vector2(0,13)])
		await create_timer(.22).timeout
		verify(board.faces.size()==(2 if day==5 else 1) and w.audio.last_cut_profile==bare_sound,"short empty stroke stays quiet")
		food_mix.clear_buffer()
		if day in [1,2] and "--press-board" in OS.get_cmdline_user_args():
			await click_at(c,view)
		elif day==4: await board_swipe(view,[above,c+Vector2(0,-30),c])
		elif day==2:
			await right_click_at(view,c)
			await drag_parked_knife(view,board,c)
		else: await board_swipe(view,[above,c+Vector2(0,-76),c,below])
		n=2
		await create_timer(.52).timeout
		await snap("cut")
		verify(board._armed,"knife remains held between cuts")
		listen("cut-"+id)
		if not verify(board.faces.size()==n+(1 if day==5 else 0),"slice into two pieces"):return
		print("CUT ",id," ",w.audio.chop_profile(game._definition(id)))
	if not verify(game.prep.batches().has(uid),"identity before transfer"):return
	var batch:Array=game.prep.batches()[uid]
	if pepper_paint:
		for part in batch:
			verify(part.get_node("FoodArt")._skin.texture==pepper_paint,"cut keeps pepper skin")
	var onion_paint:Texture2D
	if day==4:
		var sprites=load("res://modules/restaurant/assets/sprite_library.gd")
		onion_paint=sprites.food(id)
		var size:=onion_paint.get_size()
		print("ONION painted texture ",size)
		verify(size.y>=512 and is_equal_approx(size.aspect(),58.0/94.0),"onion detail preserves the board framing")
		verify(sprites.alpha_at(id,Vector2(0,15))>.9 and sprites.alpha_at(id,Vector2(18,-26))<.1,"onion flesh and empty space agree with the knife")
		for part in batch:
			var half=board.faces[part.get_instance_id()].art
			verify(half._skin.texture==onion_paint,"cut onion uses the detailed painting")
			verify(not half._sections.is_empty(),"onion bulb retains its cut layers")
			for face in half._sections:
				var top:float=(minf(face.a.y,face.b.y)-half.art_offset.y)/half.source_rect.size.y
				verify(top>-.08,"onion layers stop below the green stems")
	var total:=0.
	for item in batch:total+=item.mass
	verify(absf(total-mass)<.00001,"cut conserves mass")
	var observe:=day==2 and OS.get_environment("SHOP_QA_HOLD")=="1"
	if observe:
		await right_click_at(view,c)
		var first:float = batch[0].get_meta("thermal",{}).get("beads_kg",0.)
		await create_timer(4.2).timeout
		await snap("rest")
		var dew:float = batch[0].get_meta("thermal",{}).get("beads_kg",0.)
		print("REST ",first," -> ",dew)
		verify(dew>first,"cut tomato weeps while waiting")
	await click(board.get_node("AddPrep"),view)
	if day==5:
		verify(not board.has_node("PreparedPortions") and flow.phase=="pan","one click transfers both ingredients")
	if not await wait_stage(flow,"pan"):return
	await create_timer(1.25).timeout
	await snap("pan")
	if day==1:
		await check_order_tab(view,flow)
		await check_order_keys(view,flow)
		var dial:Vector2=pan.knob.get_global_transform_with_canvas()*pan.knob.CENTER
		turner_pointer(view,dial,"hover")
		await create_timer(.52).timeout
		var keys:Label=pan.get_node("HeatKeys")
		verify(keys.is_visible_in_tree() and pan.knob.tooltip_text.is_empty() and keys.get_rect().position.y>pan.heat_name.get_rect().end.y and keys.get_rect().end.y<900,"key hint below the heat, away from the dial")
		await snap("dial-help")
		turner_pointer(view,Vector2(1480,50),"hover")
		await process_frame
		verify(not keys.visible,"clear heat hint on leave")
		var more:Button=pan.get_node("AddPrep")
		verify(not more.disabled and more.text==("Basket" if flow.english else "去菜篮"),"empty board offers the actual basket destination")
		await click(more,view)
		if not await wait_stage(flow,"basket"):return
		verify(flow.basket.saved and not flow.basket.next.disabled,"can return without buying more")
		await click(flow.basket.next,view)
		if not await wait_stage(flow,"board"):return
		verify(board.get_node("AddPrep").disabled,"empty board cannot send a phantom portion")
		await click(board.get_node("SwapView"),view)
		if not await wait_stage(flow,"pan"):return
		await create_timer(.3).timeout
	if OS.get_environment("SHOP_QA_TOWEL")=="1":
		await towel_grip(view,day,batch[0])
	for part in batch:
		verify(is_instance_valid(part) and part.get_meta("enrolled",false) and w.pan.contains_food(part),"same body in pan "+id)
		verify(game.session.dish.filter(func(d):return d.get("physics_id")==part.get_instance_id()).size()==1,"unique registration")
	if day==5:
		verify(game.prep.pending.is_empty() and game.prep.batches().is_empty() and game.session.dish.filter(func(d):return d.id=="tomato").size()==1,"one action also transfers the whole tomato once")
	if day==3:
		var inlet:Control=pan.get_node("AddWater")
		var inlet_point:Vector2=inlet.get_global_transform_with_canvas()*(inlet.size*.5)
		w_key(true)
		await process_frame
		verify(flow.pours.tap==1 and flow.pours.keyboard_tap,"W starts filling")
		w_key(false,true)
		await process_frame
		verify(not flow.pours.busy(),"Ctrl held during W release stops the stream")
		var outlet:Control=pan.get_node("DrainWater")
		var outlet_point:Vector2=outlet.get_global_transform_with_canvas()*(outlet.size*.5)
		if "--qa-interrupt" in OS.get_cmdline_user_args():
			var margin := Vector2(-12,inlet_point.y)
			var handle:Vector2=pan._rest_pose(0.0)*Vector2(140,0)
			turner_pointer(view,handle,"down")
			turner_pointer(view,handle,"up")
			verify(pan._keep_grip and pan._hover_carry,"turner held between stirs")
			turner_pointer(view,inlet_point,"down")
			verify(flow.pours.tap==1 and not flow.pours.keyboard_tap,"pointer starts the pour before cancellation")
			key(KEY_ESCAPE)
			w_key(true)
			turner_pointer(view,inlet_point,"up")
			verify(flow.pours.keyboard_tap and flow.pours.tap==1,"release of the cancelled button leaves the new W pour alone")
			var dial_point:Vector2 = pan.knob.get_global_transform_with_canvas()*pan.knob.CENTER
			var prior_heat:int = pan.knob.level_index
			turner_pointer(view,dial_point,"down")
			verify(pan.knob.turning,"a second gesture starts on the dial")
			turner_pointer(view,margin,"up")
			verify(flow.pours.keyboard_tap and pan._keep_grip and pan._hover_carry,"a margin release preserves W and a resting turner")
			verify(not pan.knob.turning and pan.knob.level_index==prior_heat,"release ends the turn without changing the flame")
			w_key(false)
			if pan._keep_grip: key(KEY_ESCAPE)
			verify(not pan._keep_grip and pan.visible and not game.modal.visible,"explicit cancel still returns the resting turner")
			w_key(true)
			await process_frame
			turner_pointer(view,dial_point,"down")
			var before_switch:float=w.pan.water_input_ml
			verify(flow.pours.keyboard_tap and pan.knob.turning,"filling with W while holding the dial")
			await check_away(view,"pan",batch[0])
			verify(not pan.knob.turning and not flow.pours.busy() and flow.pours._stream==0 and not flow.pours._enamel.visible,"switch alone ends both hands before release")
			turner_pointer(view,dial_point,"up")
			w_key(false)
			await process_frame
			verify(not pan.knob.turning and pan.knob.level_index==prior_heat and not game.session.heating,"a lost centre press cannot light the stove")
			verify(not flow.pours.busy() and flow.pours._stream==0 and not flow.pours._enamel.visible and w.pan.water_input_ml==before_switch,"no water or kettle on return")
			turner_pointer(view,inlet_point,"down")
			verify(flow.pours.tap==1 and not flow.pours.keyboard_tap,"button works again after W")
			turner_pointer(view,margin,"up")
			var stopped:float=w.pan.water_input_ml
			await create_timer(.25).timeout
			verify(not flow.pours.busy() and w.audio.ui_dispense_mode.is_empty() and is_equal_approx(stopped,w.pan.water_input_ml),"release beyond the kitchen stops the water stream")
			if flow.pours.busy():key(KEY_ESCAPE)
			turner_pointer(view,outlet_point,"down")
			verify(flow.pours.tap==-1,"drain starts after the cancelled fill")
			var runoff_before_release:float=w.pan.runoff.received_ml
			turner_pointer(view,margin,"up")
			await create_timer(.15).timeout
			verify(not flow.pours.busy() and is_equal_approx(w.pan.runoff.received_ml,runoff_before_release),"releasing beyond the edge stops draining before the pan empties")
			if flow.pours.busy():key(KEY_ESCAPE)
		if "--flood" in OS.get_cmdline_user_args():
			turner_pointer(view,inlet_point,"down")
			await create_timer(6.65).timeout
			verify(game.achievements.earned("flooded_kitchen"),"the flooded counter earns a separate achievement")
			verify(flow.pours.flood_ml>1200 and pan._float_tool.length()>1 and not pan.knob.enabled,"spill reaches kitchen and lifts tools, wet burner locked")
			if "--qa-interrupt" in OS.get_cmdline_user_args():
				var full_oil = flow._bottle("oil")
				var initial_oil:float = full_oil.get_meta("remaining_ml")
				var count_before:int = w._foods.get_child_count()
				var spilled:float = pan._spill.seasoning_ml
				verify(flow._pour("oil",pan.CENTER,true),"actual overflow can still cross a full rim")
				var spent:float = initial_oil-float(full_oil.get_meta("remaining_ml"))
				verify(absf(spent-4.8)<.001 and absf(pan._spill.seasoning_ml-spilled-spent)<.001 and count_before==w._foods.get_child_count(),"spill charged once with no extra food body")
			await snap("kitchen-flood")
			turner_pointer(view,inlet_point,"up")
			turner_pointer(view,outlet_point,"down")
			await create_timer(3.12).timeout
			turner_pointer(view,outlet_point,"up")
			await create_timer(.15).timeout
			verify(w.pan.water_ml<.01 and flow.pours.flood_ml<=.001 and pan.knob.enabled,"drain restores dry kitchen and leaves portions")
			await snap("kitchen-drained")
			if flow.rack.visible: await click(pan.get_node("SeasonFromPan"),view)
		turner_pointer(view,inlet_point,"down")
		w_key(false)
		verify(flow.pours.tap==1 and not flow.pours.keyboard_tap,"a stray W release does not stop pointer filling")
		await create_timer(.26).timeout
		turner_pointer(view,inlet_point,"up")
		var partial:float = w.pan.water_ml
		await create_timer(.2).timeout
		verify(partial>100 and is_equal_approx(w.pan.water_ml,partial) and w.audio.ui_dispense_mode.is_empty(),"hold adds water and release stops it")
		key(KEY_ESCAPE)
		await create_timer(.6).timeout
		verify(game._modal_kind=="pause" and w.pan.water_ml==partial and w.audio.ui_dispense_mode.is_empty(),"pause freezes pour and silences stream")
		key(KEY_ESCAPE)
		await process_frame
		verify(pan.visible and not game.modal.visible and w.audio.ui_dispense_mode.is_empty() and is_equal_approx(w.pan.water_ml,partial),"resume never reopens a released water control")
		await snap("water-resumed")
		if "--qa-rim-pour" in OS.get_cmdline_user_args():
			await check_rim_pour(view,game)
			return
		if "--bowl-retry" in OS.get_cmdline_user_args():
			await click(pan.get_node("AddWater"),view)
			await click(pan.get_node("AddWater"),view)
			var after_taps:float=w.pan.water_ml
			var delivered:float=w.pan.water_input_ml
			await click(pan.get_node("SwapView"),view)
			if not await wait_stage(flow,"board"):return
			await create_timer(.6).timeout
			verify(after_taps>partial and is_equal_approx(w.pan.water_ml,after_taps) and not flow.pours.busy() and w.audio.ui_dispense_mode.is_empty(),"fast taps leave no running stream on board")
			await click(board.get_node("SwapView"),view)
			if not await wait_stage(flow,"pan"):return
			await create_timer(.25).timeout
			verify(is_equal_approx(w.pan.water_input_ml,delivered) and flow.pour_cooldown<=0,"returning to pan does not repeat water or revive cooldown")
	else:
		await click(pan.get_node("SeasonFromPan"),view)
		await snap("season")
		if not verify(flow.rack.is_visible_in_tree(),"seasoning in pan"):return
		var rack_rect: Rect2 = flow.rack.get_rect()
		var tab:Button = pan.get_node("SeasonFromPan")
		var close_at := tab.get_rect()
		verify(rack_rect.grow(1).encloses(close_at) and close_at.end.y<388 and not close_at.intersects(flow.plate.get_rect()),"close tab fits the empty shelf position above the handle")
		var jars_clear := true
		for jar_button:Control in flow.rack.get_children():
			if jar_button.get_global_rect().intersects(tab.get_global_rect()): jars_clear=false
		verify(jars_clear and flow.rack.get_child_count()==14,"all fourteen jars remain reachable")
		verify(rack_rect.position.y >= flow.plate.get_rect().end.y and rack_rect.end.x <= 1600 and rack_rect.end.y < pan.knob.position.y,"rack leaves plate and heat controls clear")
		for jar_id in ["cumin","curry"]:
			var jar: TextureRect = flow._spices[jar_id]
			var cell:Button = jar.get_parent()
			var rest := cell.get_rect()
			turner_pointer(view,cell.get_global_transform_with_canvas()*(cell.size*.5),"hover")
			await create_timer(.22).timeout
			var extent := jar.size*jar.scale
			verify(extent.x>=80 and extent.y>=80 and jar.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_CENTERED,"readable "+jar_id)
			verify(rest==cell.get_rect() and rest.size.x>=72 and rest.size.y>=64,"stable hit area "+jar_id)
		if day==2:
			var empty = flow._bottle("cumin")
			var amount:float = empty.get_meta("remaining_ml")
			empty.set_meta("remaining_ml",0.0)
			await click(flow.rack.get_node("Season_cumin"),view)
			await create_timer(.28).timeout
			verify(float(empty.get_meta("remaining_ml"))>0.0,"the rack replenishes an empty spice jar")
			await snap("refilled-jar")
			empty.set_meta("remaining_ml",amount)
			var oil:Control=flow.rack.get_node("Season_oil")
			var start_oil:Vector2=oil.get_global_transform_with_canvas()*(oil.size*.5)
			var aim:Vector2=pan.CENTER+Vector2(121,-145)
			await swipe(view,[start_oil,Vector2(1180,260),Vector2(1140,208)])
			verify(not game.session.dish.any(func(d):return d.id=="oil") and not flow.pours.busy(),"release on the worktop cancels the pour")
			if "--qa-interrupt" in OS.get_cmdline_user_args():
				var stock_oil:float = flow._bottle("oil").get_meta("remaining_ml")
				# Move and release together so a slow QA frame cannot spend a dose first.
				turner_pointer(view,start_oil,"down")
				turner_pointer(view,aim,"drag")
				verify(flow.pours._drag and flow.pours._over_pan(),"oil is aimed over the pan before leaving")
				turner_pointer(view,Vector2(-12,aim.y),"up")
				await create_timer(.27).timeout
				verify(not flow.pours.busy() and flow.rack.visible and is_equal_approx(stock_oil,flow._bottle("oil").get_meta("remaining_ml")),"margin release cannot keep dosing at the last pan position")
				if flow.pours.busy():key(KEY_ESCAPE)
				await click(tab,view)
				verify(not flow.rack.visible,"after a margin release the next click reaches another control")
				await click(tab,view)
				verify(flow.rack.visible,"rack reopens for the next pour")
				var first_spot:Vector2=pan.CENTER+Vector2(-120,-90)
				turner_pointer(view,start_oil,"down")
				turner_pointer(view,first_spot,"drag")
				await create_timer(.22).timeout
				var oil_at_switch:float = flow._bottle("oil").get_meta("remaining_ml")
				verify(oil_at_switch<stock_oil and flow.pours._drag,"one oil dose before switching")
				await check_away(view,"pan",batch[0])
				verify(not flow.pours.busy() and flow.pour_time<=0 and flow.pours._spray==0 and w.audio.ui_dispense_mode.is_empty(),"no carry, spray or loop before the late oil release")
				turner_pointer(view,first_spot,"up")
				await create_timer(.26).timeout
				verify(not flow.pours.busy() and w.audio.ui_dispense_mode.is_empty() and flow.pours._spray==0,"no oil gesture or sound resumes")
				verify(flow._bottle("oil").get_meta("remaining_ml")==oil_at_switch,"the cancelled oil drag cannot dose twice")
			var oil_before_swipe:float=flow._bottle("oil").get_meta("remaining_ml")
			await swipe(view,[start_oil,Vector2(1120,260),aim,aim],"seasoning-drag")
			verify(flow._bottle("oil").get_meta("remaining_ml")<oil_before_swipe,"new swipe spends a fresh dose")
			await create_timer(.23).timeout
			verify(pan._oil_spots.any(func(p):return p.distance_to(aim)<50),"oil lands at the aimed point")
		else:
			await click(flow.rack.get_node("Season_oil"),view)
			await create_timer(.16).timeout
			verify(flow.pours._pour_tail>0 and flow.pours._spray>0 and flow.pours._last_spice=="oil" and not flow.pours._powder,"quick tap visibly tips and pours the oil")
			if w.audio.focused and not w.audio.muted:verify(w.audio.effects.plate_contact.playing,"first oil contact plays a hiss")
			await snap("oil-flow")
		await create_timer(.8).timeout
		verify(game.session.dish.any(func(d):return d.id=="oil"),"oil actually lands")
		if day==2 and "--press-board" in OS.get_cmdline_user_args():
			await click(flow.rack.get_node("Season_cumin"),view)
			await create_timer(.7).timeout
			verify(game.session.dish.any(func(d):return d.id=="cumin"),"brown jar adds cumin")
		verify(w.audio.ui_dispense_mode.is_empty(),"oil sound stops")
		await click(pan.get_node("SeasonFromPan"),view)
	var ignition := Time.get_ticks_msec()
	await heat(view,3)
	verify(game.session.heating,"burner on")
	if day==4:
		await click(pan.get_node("SeasonFromPan"),view)
		await click(flow.rack.get_node("Season_cumin"),view)
		await create_timer(.21).timeout
		verify(flow.pours._powder and flow.pours._spray>0 and game.session.heating and game.session.dish.any(func(d):return d.id=="cumin"),"powder falls while the stove is on")
		await snap("cumin-on-heat")
		await click(pan.get_node("SeasonFromPan"),view)
	if day==1 and "--smoke" in OS.get_cmdline_user_args():
		await check_pan_smoke(view,batch[0])
		return
	if day==3:
		# The fixed pan sits under the condiment rack. An empty space or the
		# painted handle must not act as the old free-kitchen exit.
		await click_at(Vector2(1350,435),view)
		await create_timer(.23).timeout
		print("PAN_HANDLE ",tag," phase=",flow.phase," heating=",game.session.heating)
		await snap("handle")
		if not verify(flow.phase=="pan" and pan.visible and game.session.heating,"handle does not switch cameras or turn the stove off"):
			if flow.phase!="board":return
			await click(board.get_node("SwapView"),view)
			if not await wait_stage(flow,"pan"):return
			await heat(view,3)
	if "--qa-away" in OS.get_cmdline_user_args():
		await check_away(view,"pan",batch[0])
		var resumed:Dictionary=batch[0].get_meta("thermal").duplicate(true)
		await create_timer(.14).timeout
		verify(batch[0].get_meta("thermal")!=resumed,"cooking resumes on this portion")
		if day==1:
			paused=true
			view.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			view.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			await process_frame
			verify(paused,"external pause stays owned by its caller")
			paused=false
	await create_timer(1.86).timeout
	if day==1:
		# The kitchen warms in simulation seconds. A fixed-fps run can
		# render many simulated seconds inside one wall-clock second.
		var deadline := create_timer(13.5)
		while game._cool_order() and deadline.time_left>0.: await process_frame
		print("HOT_SERVING ",tag," seconds=", (Time.get_ticks_msec()-ignition)*.001," warm=",not game._cool_order()," pan_c=",w.reactions.pan_c)
		verify(not game._cool_order(),"first hot order warms through")
	if not verify(pan.pieces.has(batch[0].get_instance_id()),"food is visible before stirring"): return
	if pepper_paint:
		for part in batch:
			verify(pan.pieces[part.get_instance_id()].art._skin.texture==pepper_paint,"skillet keeps pepper skin")
	if day==4:
		for part in batch:
			verify(pan.pieces[part.get_instance_id()].art._skin.texture==onion_paint,"skillet keeps the onion painting")
	var target:Vector2=pan.pieces[batch[0].get_instance_id()].art.position
	var work:=float(batch[0].get_meta("thermal",{}).get("stir_work",0.0))
	await swipe(view,[pan.PARK,Vector2(483,420),target-Vector2(54,0),target,target+Vector2(46,0),target+Vector2(50,0)],
		"held-push" if OS.get_environment("SHOP_QA_TOWEL")=="1" else "")
	verify(float(batch[0].get_meta("thermal",{}).get("stir_work",0.0))>work,"parked spatula stirs by physical contact")
	await create_timer(.66).timeout
	await snap("stir")
	if observe:
		await heat(view,2)
		for tick in 6:
			await create_timer(6.0).timeout
			var drained:=0.
			var pulp:=0.
			for part in batch:
				var s:Dictionary=part.get_meta("thermal")
				drained+=float(s.get("released_kg",0.))
				pulp+=float(s.liquid_kg)
				print("PART ",part.get_instance_id()," temperature ",s.core_c," contacts ",s.faces_c," tender ",s.get("tender_time",0.)," mass ",part.mass)
				verify(w.pan.contains_food(part),"slow simmer holds each cut inside")
				verify(s.liquid_kg<=part.mass+.00001,"converted liquid is carried by the portion")
			print("HOLD ",tick," shed=",drained," pulp=",pulp," pan=",w.pan.water_ml)
			await snap("simmer%d"%tick)
			if tick==5:
				verify(drained>.002 and pulp>.01,"juices leave food and flesh softens")
	for part in batch:verify(w.pan.contains_food(part),"stir stays in pan")
	verify(w.pan.rigid.position.distance_to(pan_at)<.1,"fixed pan")
	await heat(view,0)
	verify(not game.session.heating,"burner off")
	if observe and "--turn-pulp" in OS.get_cmdline_user_args():
		var pulp:RigidBody2D
		for part in batch:
			if not part.holds_shape_for_turn(): pulp=part
		if not verify(is_instance_valid(pulp),"tomato has broken down enough to stir as pulp"): return
		var center:Vector2=pan.pieces[pulp.get_instance_id()].art.position
		var forward:Vector2=pan._scoop_direction(center)
		var before_pulp:float=pulp.get_meta("thermal").stir_work
		var hot_face:int=pulp.get_meta("thermal").contact_face
		await swipe(view,[center-forward*62,center-forward*30,center,center+forward*25,center+forward*62])
		verify(not pulp.turning and not pan._last_flip.has(pulp.get_instance_id()),"pulp stays on the pan during a fast lift")
		await create_timer(.53).timeout
		verify(pulp.get_meta("thermal").stir_work>before_pulp and pulp.get_meta("thermal").contact_face==hot_face,"stir the softened tomato without flipping its liquid")
		await snap("stir-pulp")
	var airborne: RigidBody2D
	var resting: Dictionary = {}
	var front_back: Dictionary = {}
	if day==2 and "--plate-mid-turn" in OS.get_cmdline_user_args():
		# Flick away from the wrist. Use real tool contact and hit the plate
		# button before the slice has finished rotating back to face up.
		target=pan.pieces[batch[0].get_instance_id()].art.position
		for part in batch: resting[part.get_instance_id()] = part.position
		var dir:Vector2=-pan._scoop_direction(target)
		await swipe(view,[target+dir*111,target+dir*70,target+dir*25,target-dir*28,target-dir*82])
		for part in batch:
			if part.turning: airborne=part
		if not verify(is_instance_valid(airborne),"spatula lifted an actual portion"):return
		for i in 22:
			if airborne._roll_scale<.56:break
			await physics_frame
		print("TOSS before ", airborne._roll_scale)
		verify(airborne.turning and airborne._roll_scale<.85,"plate while a portion is edge-on")
	if is_instance_valid(airborne):
		for part in batch:
			var current:Dictionary=pan.pieces[part.get_instance_id()]
			front_back[part.get_instance_id()]=current.depth+current.lane
	await click(flow.plate,view)
	if not await wait_stage(flow,"plate"):return
	if is_instance_valid(airborne):
		var shown:Dictionary=game._plating_canvas._visuals[airborne.get_instance_id()]
		var expected:Vector2=airborne._base_art_scale*thermal_model.shape(airborne.get_meta("thermal"),airborne.get_meta("definition"))
		print("TOSS plate ",shown.source_scale," expected ",expected)
		verify(not airborne.turning,"no pending turn on plate")
		var saved:Transform2D=flow._pan_poses[airborne.get_instance_id()]
		var original:Vector2=resting[airborne.get_instance_id()]
		print("TOSS return saved ", saved.origin, " original ", original)
		verify(absf(saved.origin.y-original.y)<7.0,"return pose is supported, not frozen in flight")
		verify(shown.source_scale.distance_to(expected)<.003,"plated food keeps its cooked thickness")
		verify(airborne.get_node("FoodArt").scale.distance_to(expected)<.003,"underlying food keeps its cooked thickness")
		for piece in batch:
			var plate_point:Vector2=(piece.position-w.plate.center)/game._plating_canvas.PLATE_WORLD_RADII
			verify(plate_point.length()<=1.0,"plate anchor survived the pan physics tick")
	if day!=3:verify(game.session.presentation.vessel=="plate","without water the kitchen defaults to a plate")
	await snap("plate")
	check_plate_slip(game)
	if pepper_paint:
		for part in batch:
			verify(game._plating_canvas._visuals[part.get_instance_id()].art._skin.texture==pepper_paint,"plate keeps pepper skin")
	var recipes_before:int=game.repository.load_recipes().size()
	if day==2:
		# Simulate a temporarily unwritable cookbook in the isolated profile.
		game.repository._write_allowed=false
	if day==1:
		var hint: String = game._word(game.GuestRequests.plating_hint({"brief_kind":"comfort"}))
		verify((hint.contains("Soup bowl") and hint.contains("Ladle")) if flow.english else (hint.contains("汤碗") and hint.contains("从锅盛汤")),"plating explains the bowl and ladle in the active language")
	if day==4:
		for part in batch:
			verify(game._plating_canvas._visuals[part.get_instance_id()].art._skin.texture==onion_paint,"plating keeps the onion painting")
		if "--qa-interrupt" in OS.get_cmdline_user_args():await check_plate_limit(view)
		await check_quick_dressing(view)
	if day==3 and "--bowl-retry" in OS.get_cmdline_user_args():
		var stock:float=w.pan.water_ml+float(game.session.presentation.get("broth_ml",0))
		verify(game.session.presentation.vessel=="bowl" and game.session.presentation.get("broth_ml",0.0)>0.0,"added water is served in a filled bowl")
		await snap("auto-soup")
		var serveware:Dictionary={}
		for control in game.modal.find_children("*","Button",true,false):
			for label in ["平盘","汤碗","从锅盛汤（100 ml）","汤倒回锅"]:
				if control.text==game._word(label):
					serveware[label]=control
		if not verify(serveware.size()==4 and stock>=100,"vessel controls and measured water available"):return
		var flat:Button=serveware["平盘"]
		var bowl:Button=serveware["汤碗"]
		var ladle:Button=serveware["从锅盛汤（100 ml）"]
		if flow.english:verify(serveware["汤倒回锅"].text=="Pour broth back","distinguish broth transfer from returning to cook")
		await click(serveware["汤倒回锅"],view)
		await click(bowl,view)
		await create_timer(.15).timeout
		if not verify(bowl.button_pressed and ladle.is_visible_in_tree(),"bowl opens ladle"):return
		await click(ladle,view)
		if not verify(is_equal_approx(game.session.presentation.get("broth_ml",0.0),100.) and is_equal_approx(w.pan.water_ml+100.,stock),"one ladle moves exactly 100 ml"):return
		await snap("broth")
		await click(flat,view)
		await snap("keep-bowl")
		verify(game.session.presentation.vessel=="bowl" and bowl.button_pressed and not flat.button_pressed and ladle.is_visible_in_tree(),"blocked switch keeps the bowl selected")
		await click(ladle,view)
		await click(ladle,view)
		verify(absf(game.session.presentation.broth_ml-stock)<.01 and absf(w.pan.water_ml)<.01,"cannot ladle past the empty pan")
		await click(serveware["汤倒回锅"],view)
		verify(absf(w.pan.water_ml-stock)<.01 and not game.session.presentation.has("broth_ml"),"all broth returns once")
		var message:Label=game.modal.find_child("PlateRequest",true,false)
		verify(message.visible and not message.text.contains("ml"),"discard stale bowl volume after returning soup")
		await snap("empty-bowl")
		await click(flat,view)
		verify(flat.button_pressed and not ladle.is_visible_in_tree(),"can use the plate again")
		await click(bowl,view)
		await create_timer(.15).timeout
		await click(ladle,view)
		var dress:Button
		for button in game.modal.find_children("*","Button",true,false):
			if button.text==game._word("盘面调味"):dress=button
		if not verify(is_instance_valid(dress),"find the bowl dressing tool"):return
		await click(dress,view)
		var bowl_canvas=game._plating_canvas
		var ladled:float=game.session.presentation.broth_ml
		var revision_before:int=game._plating_revision
		verify(bowl_canvas.mode=="sauce" and ladled>0,"ready to season the filled bowl")
		key(KEY_ESCAPE)
		await process_frame
		var on_plate:bool=game.modal.visible and game._modal_kind=="plating"
		print("BOWL_ESCAPE ",flow.phase," plating=",on_plate," ml=",game.session.presentation.get("broth_ml",0))
		verify(on_plate and game._plating_canvas==bowl_canvas and bowl_canvas.mode=="move" and game._plating_revision==revision_before and is_equal_approx(game.session.presentation.get("broth_ml",0.),ladled),"Escape puts away idle dressing without undoing the bowl")
		if on_plate:
			await snap("after-dressing")
			key(KEY_ESCAPE)
		if not await wait_stage(flow,"pan"):return
		await create_timer(.45).timeout
		verify(absf(w.pan.water_ml-stock)<.05 and not game.session.presentation.has("broth_ml"),"cancel with soup restores the pan")
		verify(w.pan.contains_food(batch[0]) and pan.pieces.has(batch[0].get_instance_id()),"potato returns with the liquid")
		await snap("broth-return")
		await click(flow.plate,view)
		if not await wait_stage(flow,"plate"):return
	var served_weights:Dictionary={}
	if observe:
		var seen_oil:=false
		for record in game._plating_canvas._visuals.values():
			if record.get("oil",false):
				seen_oil=true
				verify(record.art.overhead,"top-down oil at service")
				var oil_bounds:Rect2=game._plating_canvas._paint_bounds(record)
				var touching:=false
				for piece in batch:
					var other=game._plating_canvas._visuals[piece.get_instance_id()]
					if oil_bounds.intersects(game._plating_canvas._paint_bounds(other)):touching=true
				verify(touching,"oil under food, not isolated on china")
		print("REMAINING OIL PORTION ",seen_oil)
		for piece in batch:
			var target_record:Dictionary=game._plating_canvas._visuals[piece.get_instance_id()]
			verify(target_record.art.thermal==piece.get_meta("thermal"),"plated pulp state retained")
			served_weights[piece.get_instance_id()]=piece.mass+float(piece.get_meta("thermal").evaporated_kg)
		var softest=batch[0]
		for piece in batch:
			if piece.get_meta("thermal").liquid_kg>softest.get_meta("thermal").liquid_kg:softest=piece
		var canvas=game._plating_canvas
		var fluid=canvas._visuals[softest.get_instance_id()].art
		if not verify(fluid._rim.size()==32,"measure the served cut footprint"):return
		var probe:Vector2=fluid._center+fluid._rim[4]*.49
		verify(fluid.fluid_hit(probe),"visible pulp can be picked")
		var start:Vector2=canvas.get_global_transform_with_canvas()*fluid.transform*probe
		var previous:Vector2=fluid.position
		await swipe(view,[start,start+Vector2(0,9),start+Vector2(0,19)])
		verify(canvas.selected==softest and fluid.position.distance_to(previous)>4,"drag the soft part on porcelain")
		await snap("pulp-moved")
	if is_instance_valid(airborne) and "--drag-cut-face" in OS.get_cmdline_user_args():
		await drag_cut_face(view,batch)
	if day==1 or is_instance_valid(airborne):
		var layout := {}
		if day==1:
			var turn_button:Button
			for button in game.modal.find_children("*","Button",true,false):
				if button.text==game._word("顺时针"): turn_button=button
			if not verify(is_instance_valid(turn_button),"plate rotation button"):return
			var turning:RigidBody2D = game._plating_canvas.selected
			verify(not turning.has_meta("liquid_state"),"turn a visible ingredient before any oil on the plate")
			var previous_angle := turning.rotation
			var middle:Vector2 = game._plating_canvas.get_global_transform_with_canvas()*game._plating_canvas.center()
			var panel=game._plating_canvas
			var initial_revision:int=game._plating_revision
			var corner:Vector2=panel.get_global_transform_with_canvas()*Vector2(10,10)
			await wheel_shelf(view,MOUSE_BUTTON_WHEEL_DOWN,corner)
			print("RIM_WHEEL angle=",angle_difference(previous_angle,turning.rotation)," revision=",game._plating_revision-initial_revision)
			verify(is_equal_approx(previous_angle,turning.rotation) and game._plating_revision==initial_revision,"wheel on the table outside the plate cannot rotate food or invalidate layout")
			await wheel_shelf(view,MOUSE_BUTTON_WHEEL_UP,corner)
			verify(is_equal_approx(previous_angle,turning.rotation) and game._plating_revision==initial_revision,"reverse wheel outside the plate is also inert")
			await wheel_shelf(view,MOUSE_BUTTON_WHEEL_DOWN,middle)
			verify(absf(angle_difference(previous_angle,turning.rotation)-.15)<.01,"wheel still turns a piece when arranging")
			await wheel_shelf(view,MOUSE_BUTTON_WHEEL_UP,middle)
			verify(absf(angle_difference(previous_angle,turning.rotation))<.01,"reverse wheel restores the angle")
			var version:int = game._plating_revision
			await click(turn_button,view)
			print("PLATE_TURN ",previous_angle," to ",turning.rotation," revisions ",version," -> ",game._plating_revision," target ",turning.get_meta("id"))
			verify(absf(angle_difference(previous_angle,turning.rotation) - PI/12)<.01,"turn the selected food before returning it to the stove")
			for part in batch: layout[part.get_instance_id()] = part.transform
		key(KEY_ESCAPE)
		if not await wait_stage(flow,"pan"):return
		verify(not w.plated and not game.session.dish.is_empty(),"return to pan")
		for part in batch:verify(w.pan.contains_food(part) and part.get_meta("enrolled",false),"return does not relaunch food")
		if is_instance_valid(airborne):
			for part in batch:
				var current:Dictionary=pan.pieces[part.get_instance_id()]
				var shift:float=current.depth+current.lane-front_back[part.get_instance_id()]
				print("TOSS depth change ",shift)
				verify(absf(shift)<6.0,"overhead placement survives plating and return")
			var y:float=airborne.position.y
			var face:int=airborne.get_meta("thermal").contact_face
			await create_timer(.20).timeout
			verify(absf(airborne.position.y-y)<7.0,"returned slice stays supported without a second drop")
			verify(not airborne.turning and airborne.get_meta("thermal").contact_face==face,"return cannot finish the abandoned roll")
			await snap("returned-pan")
		await create_timer(.54).timeout
		await click(flow.plate,view)
		if not await wait_stage(flow,"plate"):return
		for part in batch:
			if not layout.has(part.get_instance_id()):continue
			var arranged:Transform2D=layout[part.get_instance_id()]
			verify(arranged.origin.distance_to(part.position)<1.0 and absf(angle_difference(arranged.get_rotation(),part.rotation))<.01,"replating the same food keeps its position and angle")
	var serve:Button=game.modal.find_child("PlateServe",true,false)
	if not verify(is_instance_valid(serve),"serve button"):return
	await click(serve,view)
	await create_timer(.4).timeout
	var anyway:Button=game.modal.find_child("ServeAnyway",true,false)
	if day==5 and "--finish-mushroom" in OS.get_cmdline_user_args():
		if not verify(is_instance_valid(anyway) and anyway.is_visible_in_tree() and game.session.plate().raw_count>0,"short cook offers a second try"):return
		var raw_message:Label=game.modal.find_child("PlateRequest",true,false)
		verify(raw_message.text.contains(game.ingredient_label("mushroom")),"warning names the underdone mushroom")
		await snap("raw-warning")
		var return_button: Button
		for choice in anyway.get_parent().get_children():
			if choice is Button and choice!=anyway and choice.is_visible_in_tree():
				return_button=choice
		if not verify(is_instance_valid(return_button),"return action is usable"):return
		# Watch the same physical pieces through release, not just a screenshot
		# of the plate or the first frame before the solver has stepped.
		var returning:Array=[]
		for body in w._foods.get_children():
			if body.get_meta("plated",false) and body.get_meta("id","") in ["mushroom","tomato"]:
				returning.append(body)
		if not verify(returning.size()==3 and returning.has(batch[0]) and returning.has(batch[1]),"tomato and both mushroom slices on plate"):return
		await click(return_button,view)
		if not await wait_stage(flow,"pan"):return
		var stable:=true
		for frame in ceili(.42*Engine.physics_ticks_per_second):
			await physics_frame
			for part in returning:
				if not is_instance_valid(part) or not part.position.is_finite() or not w.pan.contains_food(part):
					stable=false
					break
			if not stable:break
		await snap("after-retry")
		verify(flow.heat_note.is_visible_in_tree() and flow.heat_note.text.contains(game.ingredient_label("mushroom")),"same mushroom identified on return to stove")
		verify(flow.heat_note.position.y>=pan.get_node("AddWater").get_rect().end.y+15 and flow.heat_note.get_rect().end.y<=880 and not flow.heat_note.get_rect().intersects(flow.plate.get_rect()) and flow.heat_note.get_rect().end.x<=1500 and flow.heat_note.get_line_count()==1,"heat note clears plate and exit buttons")
		if not verify(stable,"all three pieces remain in the pan after physics resumes"):return
		verify(game.session.served==0 and game.session.current_customer.id==guest,"the customer waits for the correction")
		for part in returning:
			if not verify(pan.pieces.has(part.get_instance_id()) and part.get_meta("enrolled",false) and not part.get_meta("plated",false) and not part.freeze,"same live piece back in the pan"):return
		await heat(view,2)
		var prior_work:float=batch[0].get_meta("thermal").stir_work
		var turns:=0
		for attempt in 22:
			await create_timer(.78).timeout
			var current:RigidBody2D=batch[attempt%batch.size()]
			if not verify(pan.pieces.has(current.get_instance_id()),"slice stays in pan while finishing"):return
			var center:Vector2=pan.pieces[current.get_instance_id()].art.position
			var into:Vector2=pan._scoop_direction(center)
			await swipe(view,[center-into*67,center-into*25,center+into*22,center+into*69])
			await create_timer(.51).timeout
			turns+=1
			var state:Dictionary=game.session.plate()
			if state.burnt or (turns>=2 and state.raw_count==0 and not game._cool_order()):break
		verify(float(batch[0].get_meta("thermal").stir_work)>prior_work,"stirring on second attempt contacts food")
		await heat(view,0)
		await create_timer(.08).timeout
		verify(flow.heat_note.text==("Cooked through" if flow.english else "熟透了"),"note follows final piece")
		await snap("finished-pan")
		await click(flow.plate,view)
		if not await wait_stage(flow,"plate"):return
		var finished:Dictionary=game.session.plate()
		if not verify(finished.raw_count==0 and not finished.burnt and game._serving_warning(finished).is_empty(),"ready without forcing service"):return
		await snap("finished-plate")
		serve=game.modal.find_child("PlateServe",true,false)
		if not verify(is_instance_valid(serve),"second serving button"):return
		await click(serve,view)
		await create_timer(.40).timeout
		anyway=game.modal.find_child("ServeAnyway",true,false)
		if not verify(not is_instance_valid(anyway) or not anyway.is_visible_in_tree(),"no confirmation after cooking"):return
	if is_instance_valid(anyway) and anyway.is_visible_in_tree():
		await click(anyway,view)
		await create_timer(.32).timeout
	# Capture the actual space left for the dish before the feedback fades in.
	await snap("dish-on-sill")
	if not await wait_stage(flow,"feedback"):return
	verify(game.session.served==1 and game.truck_room.window_guest_id==guest,"same guest")
	verify(w.plate.center.x>800 and w.plate.center.x<900,"dish delivered to the counter")
	check_counter_painting(game)
	verify(w.plate.is_visible_in_tree() and not w.pan.pan_back.is_visible_in_tree() and
		w._foods.get_children().all(func(body): return body.is_queued_for_deletion() or body.visible == bool(body.get_meta("plated",false))),
		"only the served dish and its plated portions return to the window")
	await snap("handoff")
	if observe:
		for piece in batch:
			verify(is_instance_valid(piece) and absf(float(piece.mass)+float(piece.get_meta("thermal").evaporated_kg)-float(served_weights[piece.get_instance_id()]))<.00001,"service preserves weight after steam")
	await create_timer(.59).timeout
	var spoken: String = game._pending_serve_result.feedback
	var bubble: RichTextLabel = game.modal.get_node_or_null("GuestConversation/SpokenLine")
	if not verify(is_instance_valid(bubble) and bubble.is_visible_in_tree(), "the guest speaks at the counter"):return
	var reply_deadline := Time.get_ticks_msec()+3200
	while bubble.visible_characters>=0 and Time.get_ticks_msec()<reply_deadline:await process_frame
	verify(bubble.get_parsed_text()==spoken and bubble.get_content_height()<=bubble.size.y+1,"meal reply fits the dialogue paper")
	verify(game._letters[-1].feedback==spoken, "the guest note keeps the same reply")
	print("TASTE ", tag, " ", guest, " ", spoken)
	await snap("feedback")
	if not await finish_line(view,"feedback"):return
	if not await wait_stage(flow,"order"):return
	verify(game.session.current_customer.id!=guest and game.session.dish.is_empty() and game.prep.batches().is_empty(),"fresh next guest")
	verify(not w.is_visible_in_tree() and not game.layer.get_node("ShiftNote").is_visible_in_tree(),
		"next guest sees no leftover dish or order note")
	check_counter_painting(game)
	await snap("next")
	if day==1:
		if not await next_meal(view,2):return
		if not await next_meal(view,3):return
		await create_timer(.25).timeout
		if not verify(game._modal_kind=="result" and game.session.served==3,"no fourth order"):return
		await snap("shift")
		var shift_actions := game.modal_body.get_child(-1) as HBoxContainer
		if not verify(shift_actions != null and shift_actions.get_child_count() == 2, "two settlement actions"):return
		var shift_leave := shift_actions.get_child(0) as Button
		var shift_journal := shift_actions.get_child(1) as Button
		for action:Button in [shift_leave, shift_journal]:
			for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
				var stock := action.get_theme_stylebox(state) as StyleBoxTexture
				if not verify(stock != null, "paper edge on settlement " + state):return
				var tint := stock.modulate_color
				verify(tint.r > tint.g and tint.g > tint.b, "warm paper on settlement " + state)
			var ink := action.get_theme_color("font_color")
			verify(ink.r > ink.g and ink.g > ink.b, "warm dark text on settlement")
		verify(shift_leave.get_theme_stylebox("normal").modulate_color != shift_journal.get_theme_stylebox("normal").modulate_color,
			"primary action stands out from cookbook")
	else:
		key(KEY_ESCAPE)
		await create_timer(.28).timeout
		await click(view.get_node("CloseCooking"))
		await create_timer(.26).timeout
		var close:Button=game.modal_body.find_child("EndShift",true,false)
		if not verify(is_instance_valid(close),"end shift"):return
		await click(close,view)
		await create_timer(.26).timeout
	if day==2:
		var discard:Button=game.modal_body.get_node_or_null("LeaveWithoutRecipe")
		verify(is_instance_valid(discard) and game.has_meta(game.TruckRecipeBook.PENDING),"failed recipe save offers a deliberate way out")
		verify(not flow.front.is_visible_in_tree() and not w.is_visible_in_tree(),"no active cooking prompt behind a closed shift")
		await snap("recipe-retry")
		key(KEY_ESCAPE)
		await process_frame
		if not verify(is_instance_valid(game) and game._modal_kind=="result" and game.has_meta(game.TruckRecipeBook.PENDING),"Escape cannot discard an unsaved recipe"):return
		game.repository._write_allowed=true
		var repo=game.repository
		var shift_path:String=view.storage_folder+"/shifts.json"
		var saved_id:String=view.result.get("session_id","")
		var try_again:Button=game.modal_body.get_child(-1).get_child(0)
		await click(try_again,view)
		await settle()
		verify(repo.load_recipes().size()==recipes_before+1 and host.view=="world","saving again records the recipe once and returns to street")
		var retries:Variant=JSON.parse_string(FileAccess.get_file_as_string(shift_path)) if FileAccess.file_exists(shift_path) else {}
		verify(retries is Dictionary and retries.get(saved_id,{}).get("served",-1)==1,"retry also writes the original tally")
		verify(host.walker.manual_enabled and not is_instance_valid(host.modal) and host._street_road==street and host.stage.visible and Engine.physics_ticks_per_second==before,"retry restores walking and physics")
		return
	var ledger:String = view.storage_folder+"/shifts.json"
	var shift_id:String = view.result.get("session_id","")
	var served:int = game.session.served
	if day in [1,3,4]:
		verify(game._modal_kind=="result" and not shift_id.is_empty(),"completed tally is ready to save")
		if day==4:
			# Isolate an unreadable ledger from the real save and from earlier
			# days of this run. Two close attempts must leave it untouched.
			var folder:String = view.storage_folder
			view.storage_folder = "user://qa/not-a-ledger-"+str(Time.get_ticks_usec())
			DirAccess.make_dir_recursive_absolute(view.storage_folder)
			var bad_path:String = view.storage_folder+"/shifts.json"
			var bad := FileAccess.open(bad_path,FileAccess.WRITE)
			bad.store_string("[]")
			bad.close()
			await click(view.get_node("CloseCooking"))
			await process_frame
			var note:Label = game.modal_body.get_node_or_null("SettlementSaveNotice")
			verify(is_instance_valid(note) and not note.text.is_empty(),"unreadable ledger leaves tally and retry instructions")
			key(KEY_ESCAPE)
			await process_frame
			verify(game._modal_kind=="result" and not game.world.controls_enabled and is_instance_valid(note) and note==game.modal_body.get_node_or_null("SettlementSaveNotice"),"failed retry keeps the same tally")
			verify(FileAccess.get_file_as_string(bad_path)=="[]","failed retry never overwrites a damaged ledger")
			await snap("retry-tally")
			view.storage_folder = folder
		key(KEY_ESCAPE)
		await process_frame
		if is_instance_valid(game) and game._modal_kind=="pause": await snap("closed-pause")
		verify(not is_instance_valid(game) or game._modal_kind!="pause","Escape cannot resume an already closed shift")
	else:
		await click(view.get_node("CloseCooking"))
	await settle()
	var receipts:Variant = JSON.parse_string(FileAccess.get_file_as_string(ledger)) if FileAccess.file_exists(ledger) else {}
	verify(receipts is Dictionary and receipts.get(shift_id,{}).get("served",-1)==served,"same guest count saved on exit")
	verify(host.view=="world" and not is_instance_valid(host.modal) and host.walker.manual_enabled,"street control restored")
	verify(host._street_road==street and host.stage.visible and Engine.physics_ticks_per_second==before,"restore street and physics")
	if served>0:
		verify(preload("res://scripts/campaign/chef_favour.gd").has_served(host.core.save_path),"returning to Xianyu uses the existing shift receipt")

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
	if "--watch-service" in OS.get_cmdline_user_args():
		RenderingServer.frame_post_draw.connect(_watch_service)
	var selected_days:=OS.get_environment("SHOP_QA_DAYS")
	for day in ([1,2,3,4,5] if selected_days.is_empty() else [4,5,1,2,3]):
		if not selected_days.is_empty() and not str(day) in selected_days:continue
		if not issues.is_empty() and (host.busy or is_instance_valid(host.modal)):break
		await visit(day,"food_truck",[0,780,860,1080,690,990][day])
		if not issues.is_empty() and (host.busy or is_instance_valid(host.modal)):break
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	if RenderingServer.frame_post_draw.is_connected(_watch_service):
		RenderingServer.frame_post_draw.disconnect(_watch_service)
		print("CAMERAS ",_cameras_seen)
		for shot_id in ["basket","board","board-pause","pan","plate","feedback"]:
			verify(_cameras_seen.get(shot_id,0)>0,"rendered "+shot_id)
	print("ARRIVAL_RESULT ",lang," checks=",count," failures=",JSON.stringify(issues))
	# Close the restored street as a player would. The application's audio
	# teardown waits on mixer time, including under accelerated rendering.
	if issues.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:quit(1)
