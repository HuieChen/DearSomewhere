extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
var host:Control
var failures:Array[String]=[]
var checks:=0
var left_button_down := false
var out:=""
func _initialize():
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):quit(2);return
	# The continuous three-order test keeps the same kitchen through two
	# changeovers and three full cooking cycles. Other routes keep their cap.
	var limit := 300 if "--all-three" in OS.get_cmdline_user_args() else 150
	create_timer(limit).timeout.connect(func():printerr("Cooking integration timed out");quit(2))
	run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures.append(label);printerr(label)
func run():
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if "--compact-truck" in OS.get_cmdline_user_args(): root.size = Vector2i(960,540)
	if current_scene == null:
		change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		await scene_changed
	host = current_scene
	check(host is Host,"the production title scene opens before the kitchen")
	host.allow_display_changes = false
	await process_frame
	check(host.size==Vector2(1600,900), "root content exact")
	if "--entry-only" in OS.get_cmdline_user_args():host.preferences.values.language = "en" if "--english" in OS.get_cmdline_user_args() else "zh"
	host.core.new_game();host.campaign.journey.new_journey();host.campaign.journey.state.intro_seen=true
	var day_focus := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kitchen-day="): day_focus = int(arg.trim_prefix("--kitchen-day="))
	if day_focus > 0: host.campaign.journey.state.day = day_focus
	host.campaign.journey.state.minute=780
	host.core.state.minute=780
	host.core.state.location="food_truck";host._world("food_truck")
	await create_timer(.4).timeout
	if "--entry-only" in OS.get_cmdline_user_args():
		print("ENTRY_LANG ",host.preferences.values.language," ",root.size)
		await check_cold_entry()
		return
	var state: Dictionary = host.campaign.journey.state.duplicate(true)
	var ticks := Engine.physics_ticks_per_second
	for locale: String in ["zh", "en"]:
		if day_focus > 0 and locale != ("zh" if day_focus % 2 else "en"): continue
		host.preferences.values.language = locale
		host._world("food_truck")
		await create_timer(.4).timeout
		var road = host._street_road
		host._chef_conversation(0)
		await process_frame
		check(host.modal.name == "ResidentDialogueCue", "the optional cooking conversation waits for the bubble")
		await click_talk_prompt()
		check(is_instance_valid(host.modal) and host.modal.has_node("AdvanceDialogue") and host.modal._speaker == ("咸鱼" if locale == "zh" else "Xianyu"), "the chef speaks before offering a shift")
		if not is_instance_valid(host.modal): break
		await create_timer(.32).timeout
		# The optional help now includes the authored new-card exchange before
		# the choice. Advance the actual pages until that choice is present.
		for turn in 8:
			if host.modal.has_node("Choice_cook"): break
			await click_root_control(host.modal.get_node("AdvanceDialogue"))
		var invitation: Button = host.modal.get_node_or_null("Choice_cook")
		check(is_instance_valid(invitation), "the spoken invitation offers cooking")
		if not is_instance_valid(invitation): break
		await click_root_control(invitation)
		await create_timer(1.43).timeout
		check(host._shop_invited("food_truck") and not is_instance_valid(host.modal), "the chef walks in before the door is available")
		host.walker.foot = Vector2(host._shop_fronts.food_truck.x, 872)
		host._refresh_shop_fronts()
		for down: bool in [true, false]:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_E
			key.pressed = down
			Input.parse_input_event(key)
			await process_frame
		await wait_for_truck_door()
		var view = host.modal
		check(is_instance_valid(view) and view.name == "FoodTruckKitchen", locale + " E enters the invited kitchen")
		if not is_instance_valid(view) or view.name != "FoodTruckKitchen": break
		var entry_state: Dictionary = host.campaign.journey.state.duplicate(true)
		var game=view.kitchen
		check(game.world.get_world_2d()!=road.get_world_2d(),"kitchen has independent physics world")
		check(Engine.physics_ticks_per_second==120,"original 120 Hz physics restored")
		check(game.world.backdrop_script.resource_path.ends_with("food_truck_backdrop.gd"),"food truck backdrop selected")
		var players=game.world.find_children("*","AudioStreamPlayer",true,false)
		check(players.size()>20,"recorded material audio retained")
		for player:AudioStreamPlayer in players:check(player.bus=="SolmereFoley","sound follows game SFX bus")
		check(not game.modal.visible and game.truck_room.station=="room","the physical truck opens ready to cook")
		await verify_release_outside_counter(view)
		await click_root_control(view.get_node("CloseCooking"))
		check(is_instance_valid(view) and game._modal_kind == "pause", "the corner close mark opens a safe pause from the counter")
		await click_root_control(view.get_node("CloseCooking"))
		check(is_instance_valid(view) and not game.modal.visible, "closing Pause returns to the same kitchen")
		await verify_counter_cleanup(view, locale)
		await verify_rack_and_hob(view,locale)
		if day_focus>0:
			check(host.campaign.journey.state.day == day_focus, "kitchen stayed on campaign day "+str(day_focus))
			print("RACK_DAY ", day_focus, " ", locale, " ", checks, " ", failures)
			var day_report := FileAccess.open(out.path_join("day-integration.json"),FileAccess.WRITE)
			day_report.store_string(JSON.stringify({"day":day_focus,"locale":locale,"checks":checks,"failures":failures}))
			day_report.close()
			if failures.is_empty():host._close_window_after_save.call_deferred()
			else:quit.call_deferred(1)
			return
		for action:Button in game.hud.get_node("KitchenActionDock").get_children():
			var ink:=action.get_theme_font("font").get_string_size(action.text,HORIZONTAL_ALIGNMENT_LEFT,-1,action.get_theme_font_size("font_size")).x
			check(ink+action.get_theme_stylebox("normal").get_minimum_size().x<=action.size.x,"the truck dock displays the full action text")
		game._show_pantry()
		await create_timer(.25).timeout
		var pantry_slot:=game._pantry_grid.get_node_or_null("Pantry_carrot") as Button
		check(pantry_slot!=null and pantry_slot.has_node("FoodArt"),"stock uses a real ingredient illustration")
		if pantry_slot!=null:
			check(pantry_slot.get_theme_stylebox("normal") is StyleBoxEmpty,"unselected ingredients do not have individual backing cards")
			check(game.modal_panel.get_global_rect().encloses(pantry_slot.get_global_rect()),"ingredient art and label stay within the sheet")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(locale+"_truck_pantry.png"))
		game._close_modal()
		await process_frame
		check(game.truck_room.open_service.visible,"orders can start from the truck bottom rail")
		await verify_cancel_gestures(view)
		if "--cancel-only" in OS.get_cmdline_user_args():
			print("CANCEL_ONLY ",JSON.stringify({"locale":locale,"checks":checks,"failures":failures}))
			if failures.is_empty():host._close_window_after_save.call_deferred()
			else:quit.call_deferred(1)
			return
		await pick_painted_ingredient(view,"carrot",Vector2(.62,.60))
		check(is_instance_valid(game.world._held) and game.world._held.get_meta("id","")=="carrot","taking the painted carrot produces that food body")
		var board_point:Vector2=game.world.cutting_board.rect().get_center()
		await pointer(view,board_point,"move")
		await create_timer(.35).timeout
		await pointer(view,board_point,"down")
		await pointer(view,board_point,"up")
		await create_timer(2.5).timeout
		check(not game.world._dragging and not is_instance_valid(game.world._held),"mouse release completes a physical drop on the board")
		check(game.world._foods.get_child_count()>0,"real ingredient body added")
		check(game.truck_room.visible and game.world.controls_enabled and game.truck_room.station=="room","the painted truck remains the working kitchen")
		var blade:Node2D=game.world._knife_visual
		check(blade.GRIP.x>0 and blade.BLADE_MID.y>0 and blade.hits(blade.GRIP,true),"the right-hand grip is clickable with the painted bevel facing the board")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(locale+"-knife-ready.png"))
		var grip:Vector2=blade.to_global(blade.GRIP)
		var food:RigidBody2D=game.world._foods.get_child(0)
		var middle:Vector2=food.global_position
		var initial_count:int=game.world._foods.get_child_count()
		await pointer(view,grip,"move")
		await pointer(view,grip,"down")
		check(game.world._knife_held,"the painted knife handle grips the physics knife")
		await create_timer(.16).timeout
		check(is_equal_approx(blade.rotation,deg_to_rad(34.0)) and blade.to_global(blade.GRIP).distance_to(grip)<2,"lifting turns the edge around the painted grip")
		var edge_offset:Vector2=grip-blade.to_global(blade.BLADE_MID)
		var stroke:=Vector2(0,77).rotated(blade.rotation)
		var original_mass:=food.mass
		var bare_corner:Vector2=game.world.cutting_board.rect().position+Vector2(10,12)
		await pointer(view,bare_corner+edge_offset,"move")
		await process_frame
		check(blade.cut_marks.is_empty(),"bare board has no cutting mark")
		await pointer(view,middle+edge_offset-stroke,"move")
		var chord:PackedVector2Array=game.world._knife_chord(food,middle-stroke*3,middle+stroke*3)
		check(chord.size()==2,"the knife path crosses both sides of this actual carrot")
		if chord.size()==2:
			await pointer(view,chord[0]+edge_offset-stroke.normalized()*9.0,"move")
			await process_frame
			check(blade.cut_marks.size()==2,"approaching the carrot reveals its entry and exit")
			if blade.cut_marks.size()==2:
				check(blade.to_global(blade.cut_marks[0]).distance_to(chord[0])<2 and blade.to_global(blade.cut_marks[1]).distance_to(chord[1])<2,"the displayed line ends on the same outline that will be cut")
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join(locale+"-carrot-aim.png"))
			await pointer(view,middle+edge_offset,"move")
			check(game.world._foods.get_child_count()==initial_count,"pausing halfway leaves one piece")
		await pointer(view,middle+edge_offset+stroke,"move")
		await pointer(view,middle+edge_offset+stroke,"up")
		check(is_zero_approx(blade.rotation),"knife returns to the original painted rest angle")
		await create_timer(.25).timeout
		check(game.world._foods.get_child_count()>initial_count and game.truck_room.visible,"one stroke separates the carrot on the original visible board")
		var pieces_mass:=0.0
		var resting_shape:PackedVector2Array=blade.global_transform*blade.rest_outline()
		for piece:RigidBody2D in game.world._foods.get_children():
			if piece.get_meta("id","")=="carrot":
				pieces_mass+=piece.mass
				var outline:PackedVector2Array=piece.get_meta("fragment_polygon")
				check(Geometry2D.intersect_polygons(resting_shape,piece.global_transform*outline).is_empty(),"the resting knife leaves the cut piece visible")
		check(absf(pieces_mass-original_mass)<.0001 and blade.cut_marks.is_empty(),"the cut preserves mass and clears the guide")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(locale+"-carrot-cut.png"))
		await verify_pan_transfer(view, locale)
		var dial:Control=game._stove_knob
		var stove := game.truck_room.canvas.get_node("GasRange") as TextureRect
		var painted_center := stove.position + stove.size * Vector2(367.5 / 470.0, 218.5 / 273.0)
		check((dial.get_global_transform_with_canvas() * dial.CENTER).distance_to(painted_center) < 1.0, "the interactive knob shares the authored stove dial center")
		await press_control(view,dial,Vector2(.36,.26))
		check(game.session.heating and game.session.heat_level=="low","gas dial ignites the empty burner")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(locale+"-burner.png"))
		for level in ["medium","high","off"]:
			await press_control(view,dial,{"medium":Vector2(.64,.26),"high":Vector2(.81,.42),"off":Vector2(.20,.42)}[level])
			check((not game.session.heating) if level=="off" else game.session.heat_level==level,"gas dial selects "+level)
		await pick_painted_ingredient(view,"potato",Vector2(.54,.53))
		check(is_instance_valid(game.world._held) and game.world._held.get_meta("id","")=="potato","second ingredient can be picked up")
		await pointer(view,board_point,"move")
		await create_timer(.35).timeout
		await pointer(view,board_point,"down")
		var close_point:Vector2=view.container.get_transform().affine_inverse()*Vector2(1568,32)
		await pointer(view,close_point,"move");await pointer(view,close_point,"up")
		await create_timer(.2).timeout
		check(not game.world._dragging,"release over host close button cannot leave a stuck drag")
		check(is_instance_valid(host.modal) and host.modal==view,"a cooking drag cannot accidentally activate close")
		var drop_deadline := Time.get_ticks_msec() + 2600
		while game.world._pending_drop and Time.get_ticks_msec() < drop_deadline:
			await process_frame
		await send_escape()
		check(game.modal.visible and game._modal_kind=="pause","Escape opens pause rather than losing cooking")
		view.request_close();await process_frame
		check(not game.modal.visible,"pause returns to existing ingredients")
		for width:int in [1280,1600,1920]:
			root.size=Vector2i(width,width*9/16);await process_frame
			check(Rect2(Vector2.ZERO,view.size).encloses(Rect2(view.container.position,view.container.size*view.container.scale)),"kitchen fits width "+str(width))
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join(locale+"_kitchen.png"))
		game._record_feedback({"customer":"Siri","feedback":"谢谢","detail":"tomato","score":80})
		var folder:String=view.storage_folder
		game._show_pause();await process_frame
		await click_exit(view)
		await create_timer(.3).timeout
		check(not is_instance_valid(host.modal),"leave returns to town")
		check(host._street_road==road and host.core.state.location=="food_truck","same truck and street preserved")
		check(Engine.physics_ticks_per_second==ticks,"town physics restored on exit")
		check(host.campaign.journey.state==entry_state,"optional cooking does not change campaign")
		var receipts:Variant=JSON.parse_string(FileAccess.get_file_as_string(folder+"/shifts.json"))
		check(receipts is Dictionary and receipts.size()>0,"shift ledger persisted")
		host._begin_shop_escort("food_truck")
		await create_timer(1.6).timeout
		await host._open_food_truck_kitchen();await create_timer(.3).timeout
		view=host.modal;game=view.kitchen
		check(not game._letters.is_empty(),"guest notes restored on reentry")
		var original:String=view.storage_folder
		var blocked:=original+"_blocked_"+locale+str(Time.get_ticks_usec());var file:=FileAccess.open(blocked,FileAccess.WRITE);file.store_string("obstruction");file.close()
		view.storage_folder=blocked;game.context.letters_path=blocked+"/letters.json"
		game._request_exit();await process_frame
		check(is_instance_valid(host.modal) and not game._exit_emitted,"failed save keeps kitchen available for retry")
		check(game._modal_kind=="result" and game.modal.visible and not game.world.controls_enabled,"a closed shift keeps its tally and retry control after a save failure")
		var notice := game.modal_body.get_node_or_null("SettlementSaveNotice") as Label
		check(is_instance_valid(notice) and not notice.text.is_empty(), "the tally explains how to retry")
		view.request_close()
		await create_timer(.18).timeout
		check(game._modal_kind == "result" and not game.world.controls_enabled, "Escape retries the same tally without resuming a closed shift")
		check(is_instance_valid(notice) and notice == game.modal_body.get_node_or_null("SettlementSaveNotice"), "a second failed save keeps the same paper in place")
		if is_instance_valid(notice):
			check(game.modal_panel.get_global_rect().encloses(notice.get_global_rect()), "the save message is inside the paper")
		for button: Button in game.modal_body.find_children("*", "Button", true, false):
			check(game.modal_panel.get_global_rect().encloses(button.get_global_rect()), "each settlement action is inside the paper")
			var label_width:=button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
			var usable:=button.size.x-button.get_theme_stylebox("normal").get_minimum_size().x
			check(label_width+4.0<=usable,"both languages display each settlement button's complete label")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(locale+"_ledger_retry.png"))
		DirAccess.remove_absolute(blocked)
		await click_exit(view)
		await create_timer(.25).timeout
		check(not is_instance_valid(host.modal),"same shift can leave after save folder repaired")
		var saved:Variant=JSON.parse_string(FileAccess.get_file_as_string(blocked+"/shifts.json"))
		check(saved is Dictionary and saved.size()==1,"retry writes exactly one receipt")
		host._begin_shop_escort("food_truck")
		await create_timer(1.6).timeout
		await host._open_food_truck_kitchen();await create_timer(.3).timeout
		view=host.modal;game=view.kitchen
		game._settle();await process_frame
		await click_exit(view)
		await create_timer(.2).timeout
		check(not is_instance_valid(host.modal),"result paper button returns to town")
	# A leisure activity must not steal a delivery or required chef conversation.
	for scenario:Dictionary in [{"id":"mayor","step":3,"modal":"CampaignBoneTrade"},{"id":"recipe","step":0,"modal":""},{"id":"offer","step":1,"modal":"ShowCarriedLetter"}]:
		var journey=host.campaign.journey
		journey.state=state.duplicate(true)
		for id:String in journey.state.events:journey.state.events[id].done=true
		journey.state.events[scenario.id].done=false
		journey.state.events[scenario.id].step=scenario.step
		journey.state.selected=scenario.id
		journey.state.day=int(journey.event(scenario.id).day)
		host._chef_conversation(0);await create_timer(.1).timeout
		check(is_instance_valid(host.modal),"story chef entry remains available: "+scenario.id)
		if is_instance_valid(host.modal):
			if scenario.modal!="":check(host.modal.name==scenario.modal,"story work retains priority: "+scenario.id)
			else:
				check(host.modal.name=="ResidentDialogueCue","the required recipe waits for the bubble")
				await click_talk_prompt()
				check(host.modal.get_meta("campaign_event_id","")=="recipe","required recipe dialogue retains priority")
		host._close(true);await process_frame
	host.campaign.journey.state=state
	var report={"checks":checks,"failures":failures}
	var f:=FileAccess.open(out.path_join("integration.json"),FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
	print("COOKING_INTEGRATION ",JSON.stringify(report))
	if failures.is_empty():
		host._close_window_after_save()
	else:
		quit(1)

func check_cold_entry() -> void:
	const KITCHEN_SCENE := "res://modules/restaurant/restaurant.tscn"
	check(not ResourceLoader.has_cached(KITCHEN_SCENE), "title and town do not load the kitchen scene")
	host._begin_shop_escort("food_truck")
	await create_timer(1.7).timeout
	check(host._shop_invited("food_truck"), "after the escort, the real door is ready")
	host.walker.foot = Vector2(host._shop_fronts.food_truck.x, 872)
	host._refresh_shop_fronts()
	if "--cancel-door" in OS.get_cmdline_user_args():
		var door: Button = host._shop_fronts.food_truck.door
		var sign: Label = door.get_node("TruckDoorSign")
		var original := sign.text
		var enter := InputEventKey.new()
		enter.physical_keycode = KEY_E
		enter.pressed = true
		root.push_input(enter)
		enter = enter.duplicate()
		enter.pressed = false
		root.push_input(enter)
		check(host.busy and sign.is_visible_in_tree() and sign.text != original, "the door responds before the first kitchen draw")
		for down: bool in [true, false]:
			var cancel := InputEventKey.new()
			cancel.keycode = KEY_ESCAPE
			cancel.pressed = down
			root.push_input(cancel)
		check(not host.busy and not is_instance_valid(host.modal) and not door.disabled and sign.text == original, "Escape leaves the same door ready to try again")
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = down
		root.push_input(event)
		await process_frame
	await wait_for_truck_door()
	var view = host.modal
	if check_entry_view(view):
		check(not host.busy and not is_instance_valid(view.kitchen.storage_display), "no hidden legacy pantry or input block remains")
		var flow=view.kitchen.service
		var limit_time:=Time.get_ticks_msec()+5000
		while flow.phase!="order" and Time.get_ticks_msec()<limit_time:await process_frame
		check(flow.phase=="order" and not view.kitchen.truck_room.fridge_entry.is_visible_in_tree(),"guest first, no inactive legacy fridge target")
		await capture_pan("customer-order")
		for i in 8:
			if flow.phase!="order":break
			var script_box=view.kitchen.modal.get_node_or_null("GuestConversation")
			if not is_instance_valid(script_box):break
			await press_control(view,script_box.get_node(script_box.advance_name))
		check(flow.phase=="ready" and flow.start.is_visible_in_tree(),"order unlocks preparation")
		if flow.phase=="ready":await press_control(view,flow.start)
		limit_time=Time.get_ticks_msec()+5000
		while flow.phase!="basket" and Time.get_ticks_msec()<limit_time:await process_frame
		check(flow.phase=="basket","fresh preparation opens the ingredient basket")
		if flow.phase=="basket":
			var stock=flow.basket
			check(stock.tab==0 and stock.selected.is_empty() and stock.next.disabled,"fridge reachable with an empty basket")
			await press_control(view,stock.tabs[1])
			check(stock.tab==1,"cupboard tab")
			await press_control(view,stock.tabs[0])
			check(stock.tab==0 and stock.slots.has_node("tomato"),"fridge returns with food")
			await press_control(view,stock.slots.get_node("tomato"))
			check(stock.selected.size()==1 and not stock.next.disabled,"one real item from the fridge")
		await capture_pan("cold-kitchen-entry")
	print("KITCHEN_ENTRY ", JSON.stringify({"checks":checks,"failures":failures}))
	if failures.is_empty():host._close_window_after_save.call_deferred()
	else:quit.call_deferred(1)

func wait_for_truck_door() -> void:
	var deadline := Time.get_ticks_msec() + 6000
	while (not is_instance_valid(host.modal) or host.busy) and Time.get_ticks_msec() < deadline:
		await process_frame
	await process_frame

func check_entry_view(view: Control) -> bool:
	var mounted := is_instance_valid(view) and view.name == "FoodTruckKitchen"
	check(mounted, "E loads and enters the working kitchen")
	return mounted

func click_talk_prompt() -> void:
	var cue := host.modal.get_node_or_null("TalkPrompt") as TextureButton
	if is_instance_valid(cue): await click_root_control(cue)

func click_root_control(control: Control) -> void:
	var point := control.get_global_transform_with_canvas() * (control.size * .5)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion,true)
	await process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event,true)
		await process_frame
	await create_timer(.24).timeout

func click_view_button(view: Control, button: Control) -> void:
	var center := button.get_global_transform_with_canvas() * (button.size * .5)
	for gesture: String in ["move", "down", "up"]:
		await pointer(view, center, gesture)

func click_exit(view:Control) -> void:
	var leave:Button
	for button:Button in view.kitchen.modal_body.find_children("*","Button",true,false):
		if button.text in ["收起围裙","Return to the truck"]:leave=button
	check(leave!=null,"leave is available as a real paper button")
	if leave==null:return
	# Observe after the game's pressed callback, while the viewport is still
	# dispatching the release. Removing it here breaks unhandled input routing.
	var mounted_during_release:=[false]
	leave.pressed.connect(func():mounted_during_release[0]=view.is_inside_tree())
	await click_view_button(view, leave)
	check(mounted_during_release[0],"viewport stays mounted through mouse release dispatch")

func pointer(view: Control, point: Vector2, kind: String) -> void:
	# The embedded viewport projects to window-local coordinates. This also
	# routes releases inside the game when the desktop has another window in front.
	var window_point: Vector2 = view.container.get_global_transform_with_canvas() * view.viewport.get_final_transform() * point
	var event: InputEventMouse
	if kind == "move":
		event = InputEventMouseMotion.new()
	else:
		left_button_down = kind == "down"
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = left_button_down
		event = button
	event.position = window_point
	event.global_position = window_point
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if left_button_down else 0
	root.push_input(event, true)
	await process_frame

func press_control(view:Control,control:Control,fraction:=Vector2(.5,.5)):
	check(control.is_visible_in_tree(),"input targets visible "+str(control.name))
	var point:Vector2=control.get_global_transform_with_canvas()*(control.size*fraction)
	await pointer(view,point,"move")
	await pointer(view,point,"down")
	await pointer(view,point,"up")
	await create_timer(.50).timeout

func verify_release_outside_counter(view: Control) -> void:
	var plate = view.kitchen.world.plate
	var original: Vector2 = plate.center
	await pointer(view, original, "down")
	check(plate.active, "the physical plate takes a grip through the normal viewport")
	var last_pose: Vector2 = plate.center
	await pointer(view, Vector2(-12, original.y), "up")
	await process_frame
	check(not plate.active and plate.center == last_pose and not view.kitchen.modal.visible,
		"releasing in the window margin clears the grip without dragging the plate or opening plating")
	plate.move_to(original)

func verify_counter_cleanup(view: Control, locale: String) -> void:
	var game = view.kitchen
	var world = game.world
	var tab: Button = game._clear_action
	var point := tab.get_global_rect().get_center()
	check(not tab.visible and world._station_at(Vector2(1505, 855)).is_empty(), "no invisible trash hotspot on the empty counter")
	await pick_painted_ingredient(view, "carrot", Vector2(.62, .60))
	var carrot: RigidBody2D = world._held
	check(is_instance_valid(carrot) and tab.is_visible_in_tree() and tab.text == game._word("放回去"), "a fresh carrot offers a return, not a discard")
	check(tab.position.x >= game._stove_caption.get_global_rect().end.x + 12.0 and tab.position.y == game._stove_caption.position.y and tab.get_global_rect().end.x <= 1580, "the tab has a gap from the stove caption and stays on the bottom rail")
	if not is_instance_valid(carrot): return
	var return_time := Time.get_ticks_msec()
	await press_control(view, tab)
	check(world._held == null and game._stock_bodies.get("carrot") == carrot and not tab.visible, "one click returns the actual carrot and clears the tab")
	check(int(world.audio._last_effect.get("paper", -1)) >= return_time, "the returned portion has a paper cue")
	if world._held != null: return
	await pick_painted_ingredient(view, "carrot", Vector2(.62, .60))
	check(world._held == carrot, "taking the carrot again preserves the original object")
	var board: Vector2 = world.cutting_board.rect().get_center()
	await pointer(view, board, "move")
	await create_timer(.35).timeout
	await pointer(view, board, "down")
	await pointer(view, board, "up")
	var until := Time.get_ticks_msec() + 2800
	while world._held != null and Time.get_ticks_msec() < until: await physics_frame
	await create_timer(.15).timeout
	check(is_instance_valid(carrot) and carrot.get_meta("on_board", false) and tab.text == game._word("按住清空台面"), "the board keeps the food and offers a deliberate clear")
	if not is_instance_valid(carrot): return
	for i in 2:
		await pointer(view, point, "down")
		await pointer(view, point, "up")
	check(is_instance_valid(carrot) and carrot.get_parent() == world._foods, "double click leaves the board intact")
	await pointer(view, point, "move")
	await pointer(view, point, "down")
	await create_timer(.25).timeout
	check(game._truck_cleanup.held_seconds > .05, "a continuous hold starts the paper progress line")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(locale + "-clear-progress.png"))
	await send_escape()
	await pointer(view, point, "up")
	check(not game.modal.visible and game._truck_cleanup.held_seconds == 0 and carrot.get_parent() == world._foods, "Escape cancels cleanup without opening Pause")
	var hold_time := Time.get_ticks_msec()
	await pointer(view, point, "down")
	await create_timer(.82).timeout
	check(int(world.audio._last_effect.get("tap", -1)) >= hold_time, "the full progress line has a distinct cue")
	check(tab.text == game._word("松开清空") and carrot.get_parent() == world._foods, "hold alone never destroys the dish")
	check(tab.get_global_rect().end.x <= 1580, "the release text still fits on the paper")
	await pointer(view, point + Vector2(0,-70), "move")
	await pointer(view, point, "move")
	await pointer(view, point, "up")
	check(carrot.get_parent() == world._foods, "moving off and back cancels a completed hold")
	if carrot.get_parent() != world._foods: return
	await pointer(view, carrot.position, "move")
	await pointer(view, carrot.position, "down")
	check(world._pressed_food == carrot and world._held == null and carrot.get_meta("on_board", false), "pressing the board carrot reserves it without lifting")
	await pointer(view, tab.get_global_rect().position + Vector2(16, 12), "up")
	check(world._held == null and game._stock_bodies.get("carrot") == carrot, "a fast release near the left edge uses the visible paper tab")
	await create_timer(.1).timeout

func verify_pan_transfer(view: Control, locale: String) -> void:
	var world = view.kitchen.world
	var pieces: Array[RigidBody2D] = []
	var kg := 0.0
	var grip := Vector2.INF
	for food: RigidBody2D in world._foods.get_children():
		if food.is_queued_for_deletion() or not food.get_meta("cut", false): continue
		pieces.append(food)
		kg += food.mass
		if grip.is_finite(): continue
		for dy in range(-18, 19, 3):
			for dx in range(-24, 25, 3):
				var p := food.position + Vector2(dx, dy)
				if world.food_hit(food, p) and world._food_at(p) == food and world._food_at(p + Vector2(0, 2)) == food:
					grip = p
					break
			if grip.is_finite(): break
	check(pieces.size() == 2 and grip.is_finite(), "the cut portion can be picked up by its visible pixels")
	if pieces.size() != 2 or not grip.is_finite(): return
	var found_edge := false
	for piece in pieces:
		var outline: PackedVector2Array = piece.get_meta("fragment_polygon")
		for vertex in outline:
			var point := piece.position
			var outward := vertex.rotated(piece.rotation).normalized()
			for distance in range(ceili(vertex.length()) + 5):
				point = piece.position + outward * distance
				if not world.food_hit(pieces[0], point) and not world.food_hit(pieces[1], point) and world._food_at(point) == piece:
					found_edge = true
					break
			if found_edge: break
		if found_edge: break
	check(found_edge, "a press just outside a cut edge can still catch the slice")
	await pointer(view, grip, "move")
	await pointer(view, grip, "down")
	check(world._held == null and world._drag_group.is_empty(), "pressing a cut piece does not move the batch")
	await pointer(view, grip - Vector2(0, 160), "move")
	check(pieces.has(world._held) and world._drag_group.size() == 1, "a real board pickup carries both cut pieces")
	if not pieces.has(world._held): return
	var pan = world.pan
	var raised: Vector2 = pan.point(Vector2(810, 498))
	await create_timer(.4).timeout
	await pointer(view, raised, "move")
	await create_timer(.75).timeout
	check(not world.audio._last_effect.has("drop_water"), "moving above the dry pan is silent on the water channel")
	await capture_pan(locale + "-over-pan")
	# A measured fill isolates the same dipping motion in both locales.
	pan.water_ml = 460.0
	var bus := AudioServer.get_bus_index("SolmereFoley")
	var recorder := AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus, recorder)
	recorder.set_recording_active(true)
	var submerged := false
	var target: Vector2
	for i in range(1, 22):
		target = raised.lerp(pan.point(Vector2(810, 597)), i / 21.0)
		await pointer(view, target, "move")
		await create_timer(.07).timeout
		if not pan.pan_surface.rings.is_empty() and not submerged:
			submerged = true
			check(pieces.has(world._held), "the water responds while the carrot is still in the hand")
			await create_timer(.15).timeout
			await capture_pan(locale + "-touch-water")
	check(submerged and world.audio._last_effect.has("drop_water"), "touching water triggers both the actual ripple and the water recording")
	var last_splash: int = world.audio._last_effect.get("drop_water", -1)
	await create_timer(.6).timeout
	check(world.audio._last_effect.get("drop_water", -1) == last_splash, "holding a submerged batch still does not repeat the splash")
	await pointer(view, raised, "move")
	await create_timer(.65).timeout
	check(world.audio._last_effect.get("drop_water", -1) == last_splash, "lifting clear of the water adds no entry sound")
	await pointer(view, target, "move")
	await create_timer(.4).timeout
	check(world.audio._last_effect.get("drop_water", -1) > last_splash, "lowering the held pieces back into water produces a fresh splash")
	await pointer(view, target, "up")
	# Both pieces have already reached the wet pan floor before the release.
	# SubViewport input and contact bookkeeping may settle on adjacent ticks.
	for tick in 12:
		if pieces[0].get_meta("enrolled", false) and pieces[1].get_meta("enrolled", false): break
		await physics_frame
	check(not is_instance_valid(world._held) and pieces[0].get_meta("enrolled", false) and pieces[1].get_meta("enrolled", false), "releasing the handful transfers both original pieces into the dish")
	check(is_equal_approx(kg, pieces[0].mass + pieces[1].mass), "the transfer preserves the original portion mass")
	await capture_pan(locale + "-in-pan")
	recorder.set_recording_active(false)
	var clip := recorder.get_recording()
	if clip: clip.save_to_wav(out.path_join(locale + "-pan-entry.wav"))
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus)-1)

func capture_pan(filename: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(filename + ".png"))

func verify_rack_and_hob(view: Control, locale: String) -> void:
	var game = view.kitchen
	var w = game.world
	var lid = w.lid
	var pan = w.pan
	var knob: Control = game._stove_knob
	var tool = w._spatula
	var pan_start: Vector2 = pan.rigid.position
	var spill_start: float = pan.runoff.floor_ml
	var bare_rim:Vector2=pan.point(Vector2(809,546))
	await pointer(view,bare_rim,"down")
	await pointer(view,bare_rim+Vector2(4,0),"move")
	check(not pan.active and pan.on_stove(),"pressing the rim does not lift the truck pan")
	await pointer(view,bare_rim,"up")
	var tool_motion := 0.0
	var drift := 0.0
	await press_control(view,game.truck_room.canvas.get_node("UtensilCup"))
	check(tool.active,"the painted cup puts a spatula in the hand")
	var tool_start: Vector2 = tool.rigid.position
	for near_rim: Vector2 in [Vector2(934,585),Vector2(785,578),Vector2(927,576)]:
		await pointer(view,pan.point(near_rim),"move")
		for tick in 45:
			await physics_frame
			drift=maxf(drift,pan_start.distance_to(pan.rigid.position))
			tool_motion=maxf(tool_motion,tool.rigid.position.distance_to(tool_start))
	var cup: Vector2 = tool.cup_mouth().get_center()
	await pointer(view,cup,"move")
	await pointer(view,cup,"down")
	await pointer(view,cup,"up")
	var dock_deadline:=Time.get_ticks_msec()+3200
	while not tool.docked and Time.get_ticks_msec()<dock_deadline:
		await physics_frame
		drift=maxf(drift,pan_start.distance_to(pan.rigid.position))
	print("TRUCK_REACH ",locale," pan_px=",drift," tool_px=",tool_motion," docked=",tool.docked)
	check(tool_motion>150 and tool.docked,"reach across the stove and return the same utensil")
	check(drift<3.0 and pan.on_stove() and is_equal_approx(spill_start,pan.runoff.floor_ml),"crossing the rim and putting the spatula away leaves the pan and its surroundings in place")
	check(lid.parked and lid._stand.z_index < lid.z_index and lid.z_index < lid._stand_lip.z_index and lid._stand_lip.z_index < pan.pan_back.z_index, "lid sits between the two sides of the rack, behind the skillet")
	var range_rect: Rect2 = game.truck_room.canvas.get_node("GasRange").get_rect()
	check(lid._stand.position.x - 59 >= range_rect.end.x, "the whole rack base rests beside the burner")
	await capture_pan(locale + "-rack")
	var knob_on_lid: Vector2 = lid.to_global(Vector2(0,-32))
	await pointer(view,knob_on_lid,"down")
	check(lid.active, "the exposed lid knob accepts the press")
	var seat: Vector2 = pan.point(Vector2(810,582))-Vector2(0,8)
	await pointer(view,seat-Vector2(0,150),"move")
	await create_timer(.4).timeout
	await pointer(view,seat,"move")
	await pointer(view,seat,"up")
	var until := Time.get_ticks_msec()+4800
	while not lid.covered and Time.get_ticks_msec()<until: await physics_frame
	await create_timer(.4).timeout
	check(lid.covered and lid.z_index > pan.pan_front.z_index, "the lid settles over the pan while the empty rack stays behind")
	await capture_pan(locale + "-covered")
	await pointer(view,lid.to_global(Vector2(0,-32)),"down")
	await pointer(view,lid.HOME-Vector2(0,115),"move")
	await create_timer(.3).timeout
	await pointer(view,lid.HOME,"move")
	await pointer(view,lid.HOME,"up")
	until=Time.get_ticks_msec()+5000
	while not lid.parked and Time.get_ticks_msec()<until: await physics_frame
	check(lid.parked and lid.z_index<lid._stand_lip.z_index,"the lid slides back into the same rack")
	var overlap := Vector2.INF
	for x in range(933,1080,3):
		for y in range(568,594,3):
			var at: Vector2 = pan.point(Vector2(x,y))
			if ((lid.to_local(at)-Vector2(0,-8))/lid.RIM).length() < .94 and lid.Geometry.painted_at(pan.local_point(at)) and pan.can_grab(at):
				overlap=at
				break
		if overlap.is_finite(): break
	check(overlap.is_finite() and not lid.hit(overlap), "the visible skillet handle owns the overlap with the racked lid")
	var recorder := AudioEffectRecord.new()
	var bus := AudioServer.get_bus_index("SolmereFoley")
	AudioServer.add_bus_effect(bus,recorder)
	recorder.set_recording_active(true)
	var temperature: float = w.reactions.pan_c
	for level in ["low","medium","high","off"]:
		var idx: int = knob.LEVELS.find(level)
		var point: Vector2 = knob.get_global_transform_with_canvas() * (knob.CENTER + Vector2.UP.rotated(knob.DETENTS[idx])*32)
		await pointer(view,point,"down")
		await process_frame
		var click: AudioStreamPlayer = w.audio.effects.stove_detent
		check(click.stream != null and is_equal_approx(click.pitch_scale,[.85,.96,1.04,1.13][idx]),"the detent has its own foley at "+level)
		await pointer(view,point,"up")
		await create_timer(.26).timeout
		check(w.burner_watts() == [0,1100,1800,2600][idx] and game.truck_room.flame.visible==(idx>0),"the knob, flame and burner power agree at "+level)
		await capture_pan(locale+"-fire-"+level)
	check(w.reactions.pan_c>temperature+1 and pan.on_stove(),"the pan heats while physically resting on the raised grate")
	recorder.set_recording_active(false)
	var clip := recorder.get_recording()
	if clip: clip.save_to_wav(out.path_join(locale+"-stove.wav"))
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	var handle: Vector2 = overlap if overlap.is_finite() else pan.point(Vector2(1000,581))
	await pointer(view,handle,"down")
	check(pan.active and not lid.active,"press through the overlap picks up the front pan handle")
	await pointer(view,handle+Vector2(-285,-175),"move")
	await create_timer(.85).timeout
	await pointer(view,handle+Vector2(-285,-175),"up")
	await create_timer(.55).timeout
	for level in ["low","medium","high","off"]:
		var idx: int = knob.LEVELS.find(level)
		await press_control(view,knob,(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[idx])*32)/knob.size)
		check(not pan.on_stove(),"moving the pan clears the burner at "+level)
		await capture_pan(locale+"-bare-"+level)
	await pointer(view,Vector2(896,330),"move")
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=KEY_R
		e.physical_keycode=KEY_R
		e.pressed=down
		Input.parse_input_event(e)
		await process_frame
	until=Time.get_ticks_msec()+4000
	while not pan.on_stove() and Time.get_ticks_msec()<until: await physics_frame
	check(pan.on_stove(),"the pan returns to the same working burner")
	if "--qa-fast-release" in OS.get_cmdline_user_args():
		var grip:Vector2=pan.point(Vector2(1000,581))
		await pointer(view,grip,"down")
		check(pan.active,"painted handle accepts the fast lift")
		var end:=Vector2(420,275)
		await pointer(view,end,"move")
		await physics_frame
		await pointer(view,end,"up")
		var visible_pan:=true
		for frame in 85:
			await physics_frame
			visible_pan=visible_pan and Rect2(0,0,1440,900).has_point(pan.rigid.position)
		check(not pan.active and visible_pan,"fast upward release leaves the pan in the visible kitchen")

func pick_painted_ingredient(view:Control,id:String,fraction:Vector2):
	var room=view.kitchen.truck_room
	await press_control(view,room.canvas.get_node("OpenFridge"))
	check(room.station=="fridge" and room.fridge.is_visible_in_tree(),"open the painted fridge before taking food")
	await press_control(view,room.buttons[id],fraction)


func send_escape() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame

func verify_cancel_gestures(view: Control) -> void:
	var game = view.kitchen
	var world = game.world
	var plate_center: Vector2 = world.plate.center
	await pointer(view, plate_center, "move")
	await pointer(view, plate_center, "down")
	check(world.plate.active, "the painted plate captures the mouse")
	log_cancel_state(game,"plate-before-escape")
	await send_escape()
	log_cancel_state(game,"plate-after-escape")
	check(not world.plate.active and not game.modal.visible and world.controls_enabled, "Escape releases the plate without opening a modal")
	await pointer(view, plate_center, "up")
	check(not game.modal.visible, "releasing a cancelled plate cannot open plating or pause")
	if game.modal.visible: await send_escape()

	var dial: Control = game._stove_knob
	var off: Vector2 = dial.CENTER + Vector2.UP.rotated(dial.DETENTS[0]) * 35.0
	var high: Vector2 = dial.CENTER + Vector2.UP.rotated(dial.DETENTS[3]) * 35.0
	var to_view := dial.get_global_transform_with_canvas()
	await pointer(view, to_view * off, "move")
	await pointer(view, to_view * off, "down")
	check(dial.turning, "the painted heat dial captures the mouse")
	await send_escape()
	check(not dial.turning and not game.modal.visible, "Escape ends the dial gesture at the current setting")
	await pointer(view, to_view * high, "move")
	await pointer(view, to_view * high, "up")
	check(not game.session.heating and dial.level_index == 0, "moving or releasing a cancelled dial cannot light the burner")
	if game.modal.visible: await send_escape()

	var room: Control = game.truck_room
	await press_control(view, room.canvas.get_node("OpenFridge"))
	var carrot: Control = room.buttons["carrot"]
	var slot := carrot.get_global_transform_with_canvas() * (carrot.size * Vector2(.62, .60))
	await pointer(view, slot, "move")
	await pointer(view, slot, "down")
	check(is_instance_valid(room.pending_slot), "pressing the carrot paints a pending pickup")
	await send_escape()
	check(not is_instance_valid(room.pending_slot) and room.station == "fridge", "Escape cancels the pending pickup without closing the fridge")
	await pointer(view, slot, "up")
	check(not is_instance_valid(world._held) and game._stock.get("carrot", true), "releasing a cancelled pickup leaves the carrot in storage")
	if room.station != "room": await send_escape()
	await create_timer(.5).timeout
	check(room.station == "room" and world.controls_enabled, "another Escape returns from the fridge to the counter")

	game._take_ingredient(game._definition("egg"))
	var egg: RigidBody2D = world._held
	check(is_instance_valid(egg), "an egg is available for the interruption check")
	if is_instance_valid(egg):
		var rim: Vector2 = world.pan.point(Vector2(809, 546))
		check(world._egg_tap_target(rim), "the interruption aims at a valid egg strike location")
		world.begin_food_drag(Vector2(810, 415))
		world._move_dragged_food(rim)
		var prior_egg_actions: int = world._egg_actions.get_child_count()
		game._show_pause()
		check(not egg.get_meta("egg_opening", false) and world._egg_actions.get_child_count() == prior_egg_actions, "interrupting the drag with Pause does not crack an egg")
		world.clear_workspace()
		game._close_modal()
		await process_frame

	game._take_ingredient(game._definition("mustard"))
	var bottle: RigidBody2D = world._held
	check(is_instance_valid(bottle), "mustard is available for the squeeze interruption")
	if is_instance_valid(bottle):
		var press: Vector2 = world._squeeze_region().get_center()
		await pointer(view, press, "move")
		await pointer(view, press, "down")
		check(world._squeezing, "a pressed mustard tube begins squeezing")
		log_cancel_state(game,"bottle-before-escape")
		await send_escape()
		log_cancel_state(game,"bottle-after-escape")
		check(not world._squeezing and world._held == bottle and not game.modal.visible, "Escape stops dispensing but keeps the same bottle in hand")
		var left: float = bottle.get_meta("remaining_ml")
		await pointer(view, press + Vector2(12, 12), "move")
		await pointer(view, press + Vector2(12, 12), "up")
		check(is_equal_approx(float(bottle.get_meta("remaining_ml")), left), "a cancelled squeeze cannot dispense on the old release")
		world.clear_workspace()
		await process_frame

	await send_escape()
	check(game.modal.visible and game._modal_kind == "pause", "Escape with no active hand gesture opens pause")
	await send_escape()
	check(not game.modal.visible and world.controls_enabled, "Escape resumes the same counter")

func log_cancel_state(game: Node, checkpoint: String) -> void:
	var w = game.world
	print("CANCEL_STATE ",JSON.stringify({"checkpoint":checkpoint,"plate":w.plate.active,"lid":w.lid.active,"pan":w.pan.active,"placing":w.pan.placing,"recovering":w.pan.recovering,"tap_drag":w.pan.faucet_dragging,"knife":w._knife_held,"drag":w._dragging,"pending_drop":w._pending_drop,"squeezing":w._squeezing,"held":is_instance_valid(w._held),"controls":w.controls_enabled,"modal":game.modal.visible,"modal_kind":game._modal_kind,"station":game.truck_room.station}))
