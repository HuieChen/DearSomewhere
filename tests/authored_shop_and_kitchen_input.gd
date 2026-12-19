extends Node
const SceneCast = preload("res://scripts/rebuild/authored_cast.gd")
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
var host
var lang: String
var out: String
var fails: Array=[]
var not_assessed: Array[String]=[]
var checks:=0

func check(ok:bool,title:String)->void:
	checks+=1
	print("CHECK ",ok," ",title)
	if not ok:fails.append(title)

func focus_check(ok:bool,title:String)->void:
	if OS.get_environment("TRUCK_TEST_OFFSCREEN")=="1":
		print("NOT_ASSESSED native window focus: ",title)
		not_assessed.append(title)
		return
	check(ok,title)

func _ready()->void:
	out=OS.get_environment("TRUCK_TEST_OUT")+"/"
	lang=OS.get_environment("TRUCK_TEST_LANG")
	if out=="/" or lang not in ["zh","en"] or not "--final-save=user://qa/truck.json" in OS.get_cmdline_user_args():
		get_tree().quit(2)
		return
	run.call_deferred()

func wait_s(t:float)->void:
	await get_tree().create_timer(t).timeout

func point_at(button: Control, fraction: Vector2) -> Vector2:
	var point := button.get_global_transform_with_canvas() * (button.size * fraction)
	if button.get_viewport() != get_viewport():
		# The kitchen renders at the actual framebuffer resolution, while its
		# objects keep authored 1600x946 coordinates. Cross that viewport's pixel
		# transform before going through the container and the outer window.
		point = host.modal.container.get_global_transform_with_canvas() * button.get_viewport().get_final_transform() * point
	return get_viewport().get_final_transform() * point

func hover_at(button: Control, fraction: Vector2) -> Vector2:
	var screen := point_at(button, fraction)
	var event := InputEventMouseMotion.new()
	event.position = screen
	event.global_position = screen
	Input.parse_input_event(event)
	await get_tree().process_frame
	return screen

func click(button: Control, fraction := Vector2(.5, .5)) -> void:
	var screen := await hover_at(button, fraction)
	for down:bool in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=screen
		e.global_position=screen
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(e)
		await get_tree().process_frame
	await wait_s(.46)

func click_heat(knob: Control, stop: int) -> void:
	var mark: Vector2 = knob.CENTER + Vector2.UP.rotated(knob.DETENTS[stop]) * 33
	await click(knob, mark / knob.size)

func world_button(point:Vector2,down:bool)->void:
	var screen:=world_point(point)
	var event:=InputEventMouseButton.new()
	event.position=screen;event.global_position=screen;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)
	await get_tree().process_frame

func world_point(point:Vector2)->Vector2:
	return get_viewport().get_final_transform()*host.modal.container.get_global_transform_with_canvas()*host.modal.viewport.get_final_transform()*point

func key_enter_shop() -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
	await wait_s(.65)

func accept_invitation(shop: String) -> bool:
	var front: Dictionary = host._shop_fronts[shop]
	var keeper: Control = host._street_road.world.get_node("Resident_" + host.SHOP_KEEPERS[shop])
	if shop == "food_truck":
		var original: Vector2 = keeper.foot
		var gesture: Control = keeper.get_node("TalkToChef")
		var initial_hit := gesture.position
		var intended := original + Vector2(170, 0)
		keeper.set_daily_stop(intended, keeper.conversation_kind)
		check(keeper.foot == original, "a visible resident does not jump to a new prospect")
		await wait_s(.13)
		check(keeper.foot.x > original.x and keeper.foot.x < intended.x, "the resident moves through intermediate positions")
		check(gesture.position.is_equal_approx(initial_hit + keeper.foot - original), "the speech hit target travels with the resident")
		keeper.set_daily_stop(original, keeper.conversation_kind)
		await wait_s(.6)
		check(keeper.foot == original and gesture.position.is_equal_approx(initial_hit), "a changed stop returns the resident and cue together")
		check(front.door.disabled, "the kitchen requires the invitation")
	host.walker.foot.x = keeper.foot.x - 160.0
	await get_tree().process_frame
	var bubble: Control = keeper.get_node("ChefCatBubble")
	check(bubble.is_visible_in_tree(), "the nearby keeper always offers a conversation before entry at " + shop)
	await click(keeper.get_node("TalkToChef"))
	check(not is_instance_valid(host.modal), "clicking the keeper leaves dialogue pending at " + shop)
	await click(bubble)
	if not check_room_dialogue(shop):
		return false
	if shop == "food_truck":
		var greeting: String = host.modal._authored_text
		check(greeting.contains("new card" if lang == "en" else "新卡"), "Xianyu asks for help so she can play her game")
		await snap("xianyu-dialogue")
		var pages=preload("res://scripts/campaign/chef_favour.gd").LINES
		var heard_storage:=false
		for attempt in 12:
			if int(host.modal.get_meta("favour_page",0))==2:
				heard_storage=host.modal._authored_text.contains("Carrots in the fridge" if lang=="en" else "胡萝卜在冰箱里")
			if int(host.modal.get_meta("favour_page",0))==pages.size()-1:break
			await click(host.modal.get_node("AdvanceDialogue"))
		check(heard_storage,"the actual handoff explains where the carrots are")
	check(not host._shop_invited(shop), "speaking alone does not send the keeper inside " + shop)
	var same_paper: TextureRect = host.modal.get_node("DialogueLeaf")
	var same_portrait: TextureRect = host.modal._right_portrait
	check(keeper.portrait.is_visible_in_tree(), "the street keeper stays in place during the talk")
	await click(host.modal.get_node("AdvanceDialogue"))
	var choice_name := "Choice_cook" if shop == "food_truck" else "Choice_enter_shop"
	if not host.modal.has_node(choice_name):
		await click(host.modal.get_node("AdvanceDialogue"))
	var choice: Button = host.modal.get_node_or_null(choice_name)
	if not is_instance_valid(choice):
		check(false, "the conversation offers an invitation at " + shop)
		return false
	var paper_bounds := same_paper.get_global_rect()
	check(host.modal.get_node("DialogueLeaf") == same_paper and host.modal._right_portrait == same_portrait, "choices keep the same paper and portrait")
	check(host.walker.self_modulate.a < .03, "Anne appears once when the closeup settles")
	if is_instance_valid(same_portrait) and same_portrait.texture != null:
		check(keeper.portrait.self_modulate.a < .03, "the keeper appears once when the closeup settles")
	for answer: Button in host.modal.find_children("Choice_*", "Button", false, false):
		var bounds := answer.get_global_rect()
		check(paper_bounds.encloses(bounds) and is_equal_approx(paper_bounds.get_center().x, bounds.get_center().x), "each reply is centred inside the dialogue paper")
	await snap(shop + "-choices")
	var start: Vector2 = keeper.portrait.position
	await click(choice)
	var destination := Vector2(front.x, 848) - Vector2(keeper.portrait.size.x * .5, keeper.portrait.size.y)
	if start.distance_to(destination) > 48.0:
		check(keeper.portrait.visible and keeper.portrait.position.distance_to(start) > .5 and keeper.portrait.position.distance_to(destination) > .5, "the visible keeper walks through an intermediate position")
	var door_deadline := Time.get_ticks_msec() + 4000
	while not host._shop_invited(shop) and Time.get_ticks_msec() < door_deadline:
		await get_tree().process_frame
	await place_at_door(shop, int(host.core.state.minute))
	check(host._shop_invited(shop) and not keeper.portrait.visible, "keeper goes through the door first " + shop)
	check(not front.door.disabled, "only then does the entrance appear " + shop)
	await snap(shop + "-invited")
	return host._shop_invited(shop)

func check_room_dialogue(shop: String) -> bool:
	var opened: bool = is_instance_valid(host.modal) and host.modal.has_node("AdvanceDialogue")
	check(opened, "keeper opens their conversation " + shop)
	return opened

func place_at_door(shop: String, minute: int) -> void:
	host.campaign.journey.state.minute = minute
	host.core.state.minute = minute
	host._street_road.set_time_of_day(float(minute))
	host.walker.foot = Vector2(float(host._shop_fronts[shop].x), 872)
	host._street_road.camera_director.frame_foot(host.walker.foot.x, host._street_road.world.size.x, true)
	host._street_road.world.position.x = -host._street_road.camera_director.scroll
	host.campaign.refresh_street_residents()
	host._refresh_shop_fronts()
	await get_tree().process_frame

func snap(which:String)->void:
	await RenderingServer.frame_post_draw
	var path:=out+which+"-"+lang+".png"
	var frame:=get_viewport().get_texture().get_image()
	if frame.save_png(path)!=OK:
		await wait_s(.24)
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(path)==OK,"save native frame "+which)

func run()->void:
	var root:=get_tree().root
	while get_tree().current_scene==null:await get_tree().process_frame
	host=get_tree().current_scene
	await wait_s(.4)
	root.mode=Window.MODE_WINDOWED
	root.grab_focus()
	var width := clampi(int(OS.get_environment("TRUCK_TEST_WIDTH")),800,2560) if OS.has_environment("TRUCK_TEST_WIDTH") else 1100
	root.size=Vector2i(width,roundi(width*9.0/16.0))
	host.allow_display_changes=false
	host.preferences.values.language=lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	check(host.campaign.journey.state.evidence.has("childhood_photo"), "the packaged photo catalog can initialise a new journey")
	host.campaign.journey.state.intro_seen=true
	host.campaign.journey.state.day = 2
	host.campaign.journey.state.minute = 780
	var shops: Array = [] if "--truck-interaction-only" in OS.get_cmdline_user_args() else ["bookstore", "record_store", "tarot_shop"]
	for shop: String in shops:
		host.campaign.journey.state.day = 2 if shop == "tarot_shop" else 1
		host.core.state.location = "post_office" if shop == "bookstore" else "tarot_shop"
		host._world(shop)
		await wait_s(.6)
		await place_at_door(shop, 1260)
		var road = host._street_road.world
		var door := road.get_node("Enter_" + shop) as Button
		var hint: Button = road.get_node("EntryHint_" + shop)
		check(not road.has_node("ClosedSign_" + shop) and hint.is_visible_in_tree() and hint.caption == ("Closed" if lang == "en" else "已关门"), "one paper cue reports closing time " + shop)
		check(not door.disabled and door.accessibility_description.contains("Closed" if lang == "en" else "已关门"), "closed door offers its posted hours " + shop)
		await click(door)
		check(host.view == "world" and is_instance_valid(host.modal), "closed door opens posted hours on paper " + shop)
		host._close()
		await snap(shop + "-closed")
		await place_at_door(shop, {"bookstore":738,"record_store":1075,"tarot_shop":668}[shop])
		check(not door.disabled and door.accessibility_description.contains("E"), "an open painted door admits a walk-in " + shop)
		await snap(shop + "-entrance")
		if not await accept_invitation(shop):
			get_tree().quit(1)
			return
		await key_enter_shop()
		check(host.view == shop, "E enters " + shop)
		if host.view != shop:
			get_tree().quit(1)
			return
		check(host.campaign.at(shop), "campaign and map recognise " + shop)
		check(host.stage.get_node("AuthoredShopInterior").texture != null, "supplied painting loads")
		var portrait := host.stage.get_node_or_null("ShopResident") as TextureRect
		var foreground := host.stage.get_node_or_null("CounterForeground") as Polygon2D
		var scene_id: String = host.SHOP_KEEPERS[shop]
		check(is_instance_valid(portrait) and portrait.get_meta("scene_cast_id") == scene_id and portrait.texture == SceneCast.scene_texture(scene_id), "the invited keeper reappears with the matching street cutout " + shop)
		check(is_instance_valid(foreground) and is_instance_valid(portrait) and foreground.get_index() > portrait.get_index(), "resident sits behind the authored foreground")
		if shop == "bookstore":check(host.stage.has_node("TalkToMaya"), "Maya herself is clickable behind the green lamp")
		check(not is_instance_valid(host.modal), "door opens without starting a conversation")
		await snap(shop)
		check(host.campaign.persist() and host.campaign.journey.state.location == shop, "saved shop identity")
		for attempt in 40:
			if not host.busy: break
			await wait_s(.1)
		await click(host.stage.get_node("LeaveShop"))
		var deadline := Time.get_ticks_msec() + 12000
		while host.busy and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		check(not host.busy and host.view == "world" and host.campaign.at(shop), "returns to %s street (view %s, transition %s)" % [shop, host.view, host.busy])
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await place_at_door("food_truck", 1260)
	check(not host._shop_fronts.food_truck.door.disabled, "the closed truck door can be inspected")
	check(host._shop_fronts.food_truck.door.accessibility_description.contains("已关门" if lang == "zh" else "Closed"), "the truck reports that it is closed")
	await snap("truck-closed")
	await key_enter_shop()
	check(host.view == "world" and is_instance_valid(host.modal) and host.modal.name != "FoodTruckKitchen", "late E reads the hours without opening the truck")
	host._close()
	await place_at_door("food_truck", 780)
	check(host._shop_fronts.food_truck.door.disabled and not host._shop_fronts.food_truck.door.get_node("TruckDoorSign").visible, "no walk-in sign before the invitation")
	await snap("truck-entrance")
	if not await accept_invitation("food_truck"):
		get_tree().quit(1)
		return
	await key_enter_shop()
	check(is_instance_valid(host.modal) and host.modal.name == "FoodTruckKitchen", "E enters the truck")
	if not is_instance_valid(host.modal) or host.modal.name != "FoodTruckKitchen":
		get_tree().quit(1)
		return
	await wait_s(.4)
	var game=host.modal.kitchen
	var room=game.truck_room
	check(not game.modal.visible and room.visible and game.world.controls_enabled,"kitchen opens directly on authored room")
	check(room.open_service.visible and game.session.phase == "prep", "the service action is on the bottom rail")
	check(game.world.is_visible_in_tree(), "the live worktop uses the same truck counter")
	await wait_s(.3)
	check(room.greeted and room.fridge_entry.taps > 0 and room.cupboard_entry.taps == 0, "first entry indicates one door without moving both")
	var notice_heading := "Kitchen" if lang == "en" else "厨房须知"
	var notice_body := "After use,\nturn heat off.\nStow tools." if lang == "en" else "用完关火。\n刀具放回原处。"
	check(room.window_note.on_window and room.window_note.mood == null and room.window_note.heading.text == notice_heading and room.window_note.body.text.begins_with(notice_body), "the window carries kitchen notices")
	check(not room.window_note.full_text.contains("Xianyu") and not room.window_note.full_text.contains("咸鱼") and not room.window_note.full_text.contains("Anne"), "the window notice has no spoken greeting or signature")
	check(room.window_note.body.get_theme_font_size("font_size") >= 19 and room.window_note.body.get_line_count() <= room.window_note.page_lines, "intro note is readable without paging")
	var chef: TextureRect = room.canvas.get_node("TruckCook")
	var frame: TextureRect = room.canvas.get_node("TruckWindowPainting")
	check(chef.texture == SceneCast.scene_texture("chef") and chef.get_index() < frame.get_index(), "Xianyu is the same Q portrait outside the actual window")
	check(is_equal_approx(chef.size.aspect(), chef.texture.get_size().aspect()), "Xianyu keeps the aspect of the supplied scene art")
	check(chef.position.y >= 173.0 and chef.position.y <= 218.0 and chef.get_rect().end.y > 660.0, "Xianyu's hat sits near the upper window and the lower figure extends behind the sill")
	var hob:TextureRect=room.canvas.get_node("GasRange")
	var pan=game.world.pan
	check(not game.session.heating,"empty pan starts with the stove off")
	check(hob.is_visible_in_tree() and pan.pan_back.is_visible_in_tree() and hob.get_rect().has_point(pan.point(Vector2(810,pan.pan_front.Geometry.FRONT_BOTTOM_CENTER_Y+pan.pan_front.Geometry.FRONT_BOTTOM_RADIUS_Y))),"the painted underside of the real pan rests over the burner")
	var rack = game.world.audio
	root.grab_focus()
	await wait_s(.18)
	focus_check(root.has_focus() and rack.focused and not rack.muted, "the native truck window is ready to play audio")
	check(rack.truck_mix and not rack._last_effect.has("shelf_open") and not rack._last_effect.has("fridge_open"), "the teaching nudges leave both doors silent")
	if "--verify-all-stock" in OS.get_cmdline_user_args():
		await inspect_stock(game,room)
		await inspect_pantry_materials(game)
		await inspect_cleaning(game)
		root.grab_focus()
		await wait_s(.18)
		focus_check(root.has_focus() and rack.focused and not rack.muted, "the window has focus after the exhaustive stock route")
	await snap("truck")
	var ribbon: Control = room.buttons["confetti"]
	var pick: Vector2 = exposed(ribbon, room)
	check(pick != Vector2.INF, "painted ribbon has a reachable hit area on the plate")
	if pick != Vector2.INF:
		var last_rustle := int(rack._last_effect.get("paper", -1))
		await click(ribbon, pick)
		check(int(rack._last_effect.get("paper", -1)) > last_rustle, "taking ribbon plays a fresh paper rustle")
		var held = game.world._held
		check(is_instance_valid(held) and held.get_meta("id") == "confetti" and not game._stock.get("confetti", true), "the ribbon comes off the plate as the physical item")
		if is_instance_valid(held):
			await snap("ribbon-in-hand")
			check(room.visible and room.station=="room","work stays on the same truck counter")
			await click(ribbon, pick)
			check(not is_instance_valid(game.world._held) and game._stock.get("confetti", false), "the same ribbon can go back on the plate")
	var last_shelf_open := int(rack._last_effect.get("shelf_open", -1))
	await click(room.canvas.get_node("OpenShelf"),Vector2(.55,.24))
	check(room.station=="shelf","cabinet zoom")
	check(int(rack._last_effect.get("shelf_open", -1)) > last_shelf_open, "cabinet click plays its opening cue")
	await snap("cupboard")
	var last_shelf_close := int(rack._last_effect.get("shelf_close", -1))
	await click(room.back)
	check(int(rack._last_effect.get("shelf_close", -1)) > last_shelf_close, "leaving the cabinet plays its closing cue")
	var door: Button = room.fridge_entry
	# The original door stays still; only its painted handle gets a light cue.
	await hover_at(room.cupboard_entry, Vector2(.55, .24))
	await wait_s(.32)
	if room.fridge_entry.cue and room.fridge_entry.cue.is_running():await room.fridge_entry.cue.finished
	var rest := door.get_global_transform()
	var last_fridge_open := int(rack._last_effect.get("fridge_open", -1))
	await hover_at(room.fridge_entry, Vector2(.53, .5))
	var deadline := Time.get_ticks_msec() + 400
	var nudged := false
	while not nudged and Time.get_ticks_msec() < deadline:
		nudged = room.fridge_entry.is_hovered() and room.fridge_entry.handle_hint.modulate.a > .05
		await get_tree().process_frame
	check(nudged and door.get_global_transform().is_equal_approx(rest), "hover indicates the handle without moving the painted fridge")
	check(int(rack._last_effect.get("fridge_open", -1)) == last_fridge_open, "hovering the fridge stays silent")
	await snap("truck-fridge-hover")
	deadline = Time.get_ticks_msec() + 700
	while room.fridge_entry.cue and room.fridge_entry.cue.is_running() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check(door.get_global_transform().is_equal_approx(rest), "the fridge stays in place throughout the hint")
	root.grab_focus()
	await wait_s(.12)
	focus_check(root.has_focus() and rack.focused, "the truck window has focus before the fridge foley")
	await click(room.canvas.get_node("OpenFridge"))
	check(room.station=="fridge" and room.fridge.visible,"fridge opens on original layers")
	check(room.canvas.visible and room.canvas.scale.is_equal_approx(Vector2.ONE), "the same window remains alongside the open fridge")
	check(int(rack._last_effect.get("fridge_open", -1)) > last_fridge_open and rack.effects.fridge_open.stream != rack.effects.shelf_open.stream, "fridge click plays a different opening cue")
	await snap("fridge")
	var carrot_slot: Control = room.buttons["carrot"]
	var carrot_size := carrot_slot.size * carrot_slot.get_global_transform_with_canvas().get_scale()
	await click(carrot_slot, Vector2(.5,.5))
	check(room.visible and is_instance_valid(game.world._held) and game.world._held.get_meta("id","")=="carrot","carrot becomes actual held food")
	check(game.world.is_visible_in_tree(), "taking the vegetable reopens the same worktop")
	if not is_instance_valid(game.world._held):
		get_tree().quit(1);return
	check(not game._stock.get("carrot",true),"one stock item")
	var hand_carrot := held_size(game.world, "carrot")
	check(carrot_size.distance_to(hand_carrot) < .05, "the carrot keeps its visible width and height from the fridge to the hand (%s to %s)" % [carrot_size, hand_carrot])
	check(room.window_note.on_window and not room.window_note.full_text.is_empty(), "prep reads the same note on its painted paper")
	await snap("prep")
	var note: Control = game.make_truck_note(game.hud, Rect2(1300, 20, 211, 237), 5)
	note.update_window_note({}, "")
	var practice_text: String = note.full_text
	note.update_window_note({"name":"Anne", "quote":"Do not print this line.", "preferences_known":true}, ("\nKeep the serving plate warm.").repeat(8).strip_edges())
	check(not note.full_text.contains("Do not print this line."), "spoken lines stay out of the order notes")
	await get_tree().process_frame
	check(note.focus_mode == Control.FOCUS_ALL and not note.footer.text.is_empty(), "a long order offers a continuation on the same sheet")
	await click(note)
	check(note.body.lines_skipped == note.page_lines and not game.modal.visible, "continuing the order does not open a second card")
	note.update_window_note({}, "")
	check(note.full_text == practice_text and note.body.lines_skipped == 0, "the next order starts at the top of the window note")
	note.queue_free()
	await get_tree().process_frame
	check(room.visible and room.station=="room","work stays on the same truck counter")
	check(room.visible and is_instance_valid(game.world._held), "carrot stays in hand at the painted counter")
	await click(room.canvas.get_node("OpenFridge"))
	check(room.station == "fridge" and room.fridge.visible, "the fridge can open with an ingredient in hand")
	check(not game.world.is_visible_in_tree() and game.world._held_foreground.is_visible_in_tree(), "the held carrot stays above the fridge without drawing the worktop")
	var old_carry: Vector2 = game.world._held_proxy.position
	await hover_at(room.back, Vector2(.35,.5))
	await get_tree().process_frame
	check(game.world._held_proxy.position.distance_to(old_carry) > 20.0, "the held carrot follows the hand in storage")
	var carrot_fit := Sprites.fit(Sprites.food("carrot"), Vector2.ZERO, Vector2(78, 78))
	var carried_box: Rect2 = game.world._held_proxy.transform * carrot_fit
	var rail_top: float = room.back.get_global_transform_with_canvas().origin.y
	check(carried_box.end.y < rail_top, "the held carrot clears the return control (%s below %s)" % [carried_box.end.y, rail_top])
	await snap("carrot-carry-fridge")
	await click(room.buttons["carrot"],exposed(room.buttons["carrot"],room))
	check(game._stock.get("carrot",false) and not is_instance_valid(game.world._held),"same uncut carrot returns to its slot")
	check(not game.world.is_visible_in_tree(),"the worktop stays out of the open fridge after the carrot is put away")
	root.grab_focus()
	await wait_s(.15)
	var listening: bool = root.has_focus() and rack.focused and not rack.muted
	var last_fridge_close := int(rack._last_effect.get("fridge_close", -1))
	await click(room.back)
	var close_played := int(rack._last_effect.get("fridge_close", -1)) > last_fridge_close
	check(room.station == "room" and close_played and rack.effects.fridge_close.stream != rack.effects.shelf_close.stream, "leaving the fridge uses its different closing cue")
	focus_check(listening,"the closing cue was checked with real window focus")
	var blade=game.world._spatula
	await click(room.canvas.get_node("UtensilCup"))
	var handle:Vector2=blade.art_rect().position+blade.art_rect().size*Vector2(.90,.50)
	check(blade.can_pick(game.world.to_local(blade.to_global(handle))),"extended grip accepts pointer")
	check(game.world._spatula.active and room.visible,"authored spatula drives real grip")
	var starting_pose:Vector2=blade.position
	var motion:=InputEventMouseMotion.new()
	var pt:=world_point(Vector2(842,535))
	motion.position=pt
	motion.global_position=pt
	Input.parse_input_event(motion)
	await wait_s(.80)
	check(blade.active and blade.position.distance_to(starting_pose)>45,"clicked tool follows an unpressed pointer to the pan")
	await snap("spatula")
	for down:bool in [true,false]:
		var release:=InputEventMouseButton.new()
		release.position=pt
		release.global_position=pt
		release.button_index=MOUSE_BUTTON_LEFT
		release.pressed=down
		release.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(release)
		await get_tree().process_frame
	await wait_s(.35)
	check(not blade.active,"second click sets the tool down")
	blade._begin_storing()
	await wait_s(.16)
	check(blade.storing or blade.docked,"cup accepts returning tool")
	game.world._spatula.release_tool()
	game.world._spatula.dock()
	check(room.visible and room.station=="room","work stays on the same truck counter")
	var knife=game.world._knife_visual
	var grip:Vector2=knife.to_global(knife.GRIP)
	if game.world._pan_over_worktop(grip):
		await world_button(grip,true)
		check(not game.world._knife_held,"the knife under the skillet cannot be lifted through it")
		await world_button(grip,false)
		for down:bool in [true,false]:
			var back:=InputEventKey.new()
			back.physical_keycode=KEY_R
			back.keycode=KEY_R
			back.pressed=down
			Input.parse_input_event(back)
			await get_tree().process_frame
		var until:=Time.get_ticks_msec()+5000
		while not pan.on_stove() and Time.get_ticks_msec()<until:await get_tree().physics_frame
		check(pan.on_stove() and not game.world._pan_over_worktop(grip),"returning the skillet exposes the painted knife handle")
	await snap("knife-rest")
	await world_button(grip,true)
	check(game.world._knife_held and room.visible,"board hands over actual knife")
	await wait_s(.16)
	check(is_equal_approx(knife.rotation,deg_to_rad(34.0)) and grip.distance_to(knife.to_global(knife.GRIP))<2,"the lift turns the blade while the painted handle stays in the hand")
	check(rack._last_effect.has("knife_lift"),"lifting produces a steel contact")
	await snap("knife-held")
	await world_button(grip,false)
	check(is_zero_approx(knife.rotation) and rack._last_effect.has("knife_rest"),"setting down returns the resting pose with a board contact")
	check(room.visible and room.station=="room","work stays on the same truck counter")
	var rim:Vector2=pan.transform_pan()*Vector2(964,578)
	await world_button(rim,true)
	check(room.visible and pan.active,"skillet opens working hob")
	check(rack._last_effect.has("pan") and rack.effects.pan.stream.get_length() < .5, "picking the skillet plays one short metal cue")
	await world_button(rim,false)
	var preheat_knob: Control = game._stove_knob
	if game.session.heating:await click_heat(preheat_knob,0)
	await click_heat(preheat_knob, 1)
	check(game.session.heating and game.session.heat_level == "low", "the physical burner can preheat the empty pan")
	await snap("stove-low")
	await click_heat(preheat_knob, 0)
	check(not game.session.heating, "the first stop extinguishes the preheating flame")
	game._take_ingredient(game._definition("potato"))
	game.world.drop_into_pan()
	await wait_s(.9)
	var knob: Control = game._stove_knob
	check(is_instance_valid(knob) and not game.hud.has_node("StoveHeatControls"), "the truck uses a physical stove knob")
	await click_heat(knob, 2)
	check(game.session.heating and game.session.heat_level == "medium", "turning the knob selects medium heat")
	await snap("stove-medium")
	await click_heat(knob, 3)
	check(game.session.heating and game.session.heat_level == "high", "turning the knob farther selects high heat")
	await snap("stove-high")
	await click_heat(knob, 0)
	check(not game.session.heating, "turning to the first stop shuts the burner off")
	await click_heat(knob, 2)
	check(game.session.heating,"live heat control")
	var material=load("res://modules/restaurant/domain/material_response.gd")
	var bank:Dictionary=load("res://modules/restaurant/assets/truck_art.gd").parts()
	check(bank.size()==23,"all original inventory layer bindings")
	for id:String in bank:
		check(not game._definition(id).is_empty() and material.data.items.has(id),"catalogue and material "+id)
	check(game.world.get_dispense_mode(game._definition("oil"))=="pour","oil pours")
	check(game.world.get_dispense_mode(game._definition("mustard"))=="squeeze","green mustard tube squeezes")
	check(game.world.get_dispense_mode(game._definition("toothpaste"))=="squeeze","white toothpaste tube squeezes")
	check(float(material.profile(game._definition("tennis_ball")).bounce)>float(material.profile(game._definition("potato")).bounce),"tennis ball rebounds more than potato")
	check(float(material.profile(game._definition("soap_smooth")).friction)<float(material.profile(game._definition("mushroom")).friction),"soap slides more than mushroom")
	var art = load("res://modules/restaurant/assets/truck_art.gd")
	for id: String in ["toothpaste", "oil", "ketchup", "mustard"]:
		var physical = preload("res://modules/restaurant/assets/sprite_library.gd")
		var pixels: Image = physical.food(id).get_image()
		var mouth: Array = physical.dispenser_geometry(id).nozzle_uv
		var tip := Vector2i(Vector2(mouth[0], mouth[1]) * Vector2(pixels.get_size()))
		check(pixels.get_pixelv(tip).a > .30, id + " dispenses at its painted mouth")
	check(art.texture("toothpaste").get_width() > 3 * art.texture("toothpaste").get_height(), "tube bounds exclude distant shelf dust")
	check(art.texture("toilet_paper").get_width() > art.texture("toilet_paper").get_height(), "roll has a tight landscape footprint")
	var faucet = game.world.pan.faucet_art
	check(faucet.hits_handle(Vector2(416,732)) and faucet.hits_handle(Vector2(452,732)), "each painted knob can open the same faucet")
	check(not faucet.hits_handle(Vector2(163,603)), "bare counter cannot turn the faucet")
	check(game.world._knife_visual.hits(game.world._knife_visual.GRIP, true), "knife handle paint accepts the hand")
	var source_corner:=Vector2(.02,.02)
	var empty_source:Vector2=knife.ART_RECT.position+knife.ART_RECT.size*source_corner
	var empty_pixel:=Vector2i(source_corner*Vector2(knife.pixels.get_size()))
	check(knife.pixels.get_pixelv(empty_pixel).a<.12 and not knife.hits(knife.MOUNT*empty_source), "the actual transparent source corner leaves the board interactive")
	print("RESULT ",checks," ",fails)
	var f:=FileAccess.open(out+"result-"+lang+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":fails,"execution":"engine input/render, native focus separate","not_assessed":not_assessed}))
	f.close()
	host._close()
	host.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(0 if fails.is_empty() else 1)



func inspect_stock(game,room)->void:
	var w=game.world
	var bank:Dictionary=preload("res://modules/restaurant/assets/truck_art.gd").parts()
	var sprites=preload("res://modules/restaurant/assets/sprite_library.gd")
	for id: String in bank:
		if not get_tree().root.has_focus():
			get_tree().root.grab_focus()
			await wait_s(.18)
		var bslot:Control=room.buttons[id]
		var need := "fridge" if bank[id].group=="fridge" else ("shelf" if bslot.position.y<495 else "room")
		if room.station!=need:
			if room.station!="room":await click(room.back)
			if need=="fridge":await click(room.canvas.get_node("OpenFridge"))
			elif need=="shelf":await click(room.canvas.get_node("OpenShelf"),Vector2(.49,.2))
		if not await stock_view_ready(room,need):
			check(false,"storage door fully open for "+id)
			return
		if id=="sock":await snap("sock-on-shelf")
		var uv:=exposed(bslot,room)
		check(uv!=Vector2.INF,"unobstructed paint in slot "+id)
		if uv==Vector2.INF:continue
		var stocked_size := bslot.size * bslot.get_global_transform_with_canvas().get_scale()
		await click(bslot,uv)
		check(is_instance_valid(w._held) and w._held.get_meta("id","")==id,"paint to hand "+id)
		if not is_instance_valid(w._held) or w._held.get_meta("id","")!=id:break
		var hand_extent := held_size(w, id)
		check(stocked_size.distance_to(hand_extent) < .05, "unscaled handoff %s (%s to %s)" % [id, stocked_size, hand_extent])
		var uid: String=w._held.get_meta("instance_uid")
		var pt:=world_point(Vector2(890,418))
		var e:=InputEventMouseMotion.new()
		e.position=pt
		e.global_position=pt
		Input.parse_input_event(e)
		await wait_s(.53)
		var texture:Texture2D=sprites.food(id)
		var r:Rect2=sprites.fit(texture,Vector2.ZERO,Vector2(78,78))
		var physical:Rect2=w._held_proxy.transform*r
		var screen_rect:Rect2=get_tree().root.get_final_transform()*(host.modal.container.get_global_transform_with_canvas()*host.modal.viewport.get_final_transform()*physical)
		var crop:=Rect2i(screen_rect.grow(4))
		crop = crop.intersection(Rect2i(Vector2i.ZERO, Vector2i(get_viewport().get_visible_rect().size)))
		check(crop.has_area(),"visible held paint "+id)
		if crop.has_area() and id in ["carrot", "toilet_paper", "sock", "confetti"]:
			await RenderingServer.frame_post_draw
			var screen := get_viewport().get_texture().get_image()
			screen.get_region(crop).save_png(out+"held-"+id+".png")
		if id=="sock":
			check(r.size.y>r.size.x*1.5,"sock cuff, heel and toe retain the unprojected source aspect")
			await snap("sock-in-hand")
		check(w._held.get_meta("fragment_polygon").size()>=3,"collision surface "+id)
		check(room.visible and room.station=="room","work stays on the same truck counter")
		if need=="fridge":await click(room.canvas.get_node("OpenFridge"))
		elif need=="shelf":await click(room.canvas.get_node("OpenShelf"),Vector2(.49,.2))
		if not await stock_view_ready(room,need):
			check(false,"storage door fully open before returning "+id)
			return
		await click(room.buttons[id],uv)
		var returned:bool=not is_instance_valid(w._held) and game._stock.get(id,false) and game._stock_bodies[id].get_meta("instance_uid")==uid
		if not returned:print("RETURN ",id," view=",room.station," moving=",room.moving," held=",w._held," stocked=",game._stock.get(id)," focus=",get_tree().root.has_focus())
		check(returned,"return exactly one original "+id)
		if is_instance_valid(w._held):break
	if room.station!="room":await click(room.back)

func stock_view_ready(room,need:String)->bool:
	var deadline:=Time.get_ticks_msec()+1400
	while room.moving and Time.get_ticks_msec()<deadline: await get_tree().process_frame
	return not room.moving and room.station==need

func inspect_pantry_materials(game) -> void:
	var world = game.world
	var families := {}
	for entry: Dictionary in game.session.active_ingredients():
		if not get_tree().root.has_focus() or not world.audio.focused:
			get_tree().root.grab_focus()
			await wait_s(.15)
		var id := str(entry.id)
		game._pantry_search = id
		game._show_pantry()
		var button: Button = game._pantry_grid.get_node_or_null("Pantry_" + id)
		if not is_instance_valid(button) or button.disabled:
			check(false,"stock can be selected " + id)
			return
		button.pressed.emit()
		var lift: AudioStreamPlayer = world.audio.effects.stock_lift
		check(lift.playing and lift.stream != null and lift.stream.get_length() > 0, "recorded pickup " + id)
		await get_tree().physics_frame
		var body: RigidBody2D = world._held
		if not is_instance_valid(body) or str(body.get_meta("id")) != id:
			check(false,"pantry handed over the selected stock " + id)
			return
		var family := str(body.response.get("family",""))
		families[family] = true
		var shape: CollisionShape2D = body.get_node("CollisionShape2D")
		check(not family.is_empty() and body.mass > 0 and shape.shape != null and is_instance_valid(body.physics_material_override), "live material and collision " + id)
		check(game._return_to_storage(body,true) and game._stock_bodies.get(id)==body,"return the same pantry object " + id)
		await get_tree().process_frame
	game._pantry_search = ""
	print("CATALOGUE ",game.session.active_ingredients().size()," families ",families.size())

func drag_over(point:Vector2)->void:
	var screen:Vector2=world_point(point)
	var event:=InputEventMouseMotion.new()
	event.position=screen
	event.global_position=screen
	event.button_mask=MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(event)
	await get_tree().process_frame

func inspect_cleaning(game)->void:
	var world=game.world
	get_tree().root.grab_focus()
	await wait_s(.12)
	var pad=world.sponge
	var pan=world.pan
	var home:Vector2=pad.position
	var knob:=Vector2(416,732)
	var bus:=AudioServer.get_bus_index("SolmereFoley")
	var capture:=AudioEffectCapture.new()
	capture.buffer_length=5.0
	AudioServer.add_bus_effect(bus,capture)
	await world_button(knob,true)
	await drag_over(knob+Vector2(0,45))
	await world_button(knob+Vector2(0,45),false)
	await wait_s(.48)
	check(pan.faucet_on and pan.faucet_amount>.45 and world.audio.loops.water.playing,"turning the tap controls the visible and audible stream")
	var spout:Vector2=pan.faucet_art.outlet()
	check(pan.runoff.flights.any(func(parcel):return absf(parcel.p.x-spout.x)<1) and world.sink_water_ml>0,"water falls from the painted spout into the painted basin")
	var puddle:=Vector2(720,735)
	pan.runoff._deposit(puddle,32)
	pan.runoff.received_ml+=32
	await world_button(home,true)
	await drag_over(puddle)
	await wait_s(.14)
	var held_ml:float=pad.absorbed_ml
	check(pad.active and pad.compression>.5 and held_ml>1,"the working sponge absorbs water along its actual path")
	await snap("sponge-wet")
	await drag_over(pan.faucet_art.outlet()+Vector2(0,8))
	await wait_s(.55)
	check(pad.absorbed_ml<held_ml and pan.runoff.drained_ml>0,"the open tap rinses water out of the compressed sponge")
	await snap("sponge-rinse")
	await drag_over(home)
	await world_button(home,false)
	await wait_s(.18)
	check(not pad.active and pad.compression<.1,"released sponge clears its contact cue")
	await world_button(knob,true)
	await drag_over(knob-Vector2(0,62))
	await world_button(knob-Vector2(0,62),false)
	check(not pan.faucet_on,"the same handle closes the water")
	var frames:=capture.get_buffer(capture.get_frames_available())
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	var samples:=PackedByteArray()
	samples.resize(frames.size()*4)
	var peak:=0.0
	for i in frames.size():
		var pair:=frames[i]
		peak=maxf(peak,maxf(absf(pair.x),absf(pair.y)))
		samples.encode_s16(i*4,clampi(roundi(pair.x*32767),-32768,32767))
		samples.encode_s16(i*4+2,clampi(roundi(pair.y*32767),-32768,32767))
	check(peak>.001,"wiping and running water reach the kitchen foley bus")
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.stereo=true
	wav.mix_rate=roundi(AudioServer.get_mix_rate())
	wav.data=samples
	wav.save_to_wav(out+"sink-"+lang+".wav")

	game._take_ingredient(game._definition("sponge"))
	var carried:RigidBody2D=world._held
	if not is_instance_valid(carried):
		check(false,"inventory sponge can be carried")
		return
	pan.runoff._deposit(puddle,26)
	pan.runoff.received_ml+=26
	for step in 8:
		await drag_over(puddle+Vector2((step-4)*12,0))
		await wait_s(.07)
	check(float(carried.get_meta("sponge_water_ml",0))>0 and carried.get_node("FoodArt").self_modulate!=Color.WHITE,"inventory sponge absorbs real water and darkens in the hand")
	check(is_equal_approx(carried.mass,.025+float(carried.get_meta("sponge_water_ml",0))/1000.0),"absorbed water contributes its actual weight")
	check(game._return_to_storage(carried,true),"the damp sponge can be stored with its absorbed water")

func held_size(world: Node, id: String) -> Vector2:
	var texture := Sprites.food(id)
	return Sprites.fit(texture, Vector2.ZERO, Vector2(78, 78)).size * world._held_proxy.transform.get_scale()

func exposed(b:Control,room:Control)->Vector2:
	var siblings:=b.get_parent().get_children()
	var samples := [10, 9, 11, 8, 12, 7, 13, 6, 14, 5, 15, 4, 16, 3, 17, 2, 18]
	for row: int in samples:
		for col: int in samples:
			var uv:=Vector2(col,row)/20.0
			var local:=b.size*uv
			if not b._has_point(local):continue
			if not b._has_point(local + Vector2(2, 0)) or not b._has_point(local - Vector2(2, 0)):continue
			if not b._has_point(local + Vector2(0, 2)) or not b._has_point(local - Vector2(0, 2)):continue
			var p:=b.get_global_transform_with_canvas()*local
			if not Rect2(0,0,1600,900).has_point(p):continue
			var clear:=true
			for i:int in range(b.get_index()+1,siblings.size()):
				var other=siblings[i]
				if other is TextureButton and other.visible and other._has_point(other.get_global_transform_with_canvas().affine_inverse()*p):
					clear=false
					break
			if clear:return uv
	return Vector2.INF
