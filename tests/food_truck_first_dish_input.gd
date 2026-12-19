extends "res://tests/food_truck_cooking_input.gd"

func run() -> void:
	var en := "--english" in OS.get_cmdline_user_args()
	var hot := "--hot" in OS.get_cmdline_user_args() or "--scorch" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(960,540) if "--small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	host.size = Vector2(1600,900)
	host.preferences.values.language = "en" if en else "zh"
	host.core.save_path = out.path_join("first-dish.json")
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen = true
	host.campaign.journey.state.minute = 780
	host.core.state.minute = 780
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await create_timer(.8).timeout
	var front: Dictionary = host._shop_fronts.food_truck
	host.walker.foot = Vector2(front.x,872)
	host._refresh_shop_fronts()
	await create_timer(.28).timeout
	var door := front.door as Button
	check(door.disabled and not door.get_node("TruckDoorSign").visible,"the chef must invite Anne first")
	host._begin_shop_escort("food_truck")
	await create_timer(1.6).timeout
	check(not door.disabled and door.get_node("TruckDoorSign").visible and host._shop_invited("food_truck"),"the painted door opens after the invitation")
	await capture_pan("street-door")
	if en:
		for pressed: bool in [true,false]:
			var action := InputEventKey.new()
			action.keycode = KEY_E
			action.physical_keycode = KEY_E
			action.pressed = pressed
			root.push_input(action,true)
			await process_frame
	else:
		await click_root_control(door)
	var ceiling := Time.get_ticks_msec()+6000
	while not is_instance_valid(host.modal) and Time.get_ticks_msec()<ceiling:
		await process_frame
	var view = host.modal
	if not check_entry_view(view): finish();return
	var game = view.kitchen
	var note: Control = game.truck_room.window_note
	check(note.first_dish_offer and not note.footer.text.is_empty() and note.mouse_filter == Control.MOUSE_FILTER_STOP, "the order is actionable on the first kitchen frame")
	check(game._stove_caption.text == ("Stove off" if en else "炉火已关"), "no blank dial caption during entrance")
	check(not game._clear_action.visible and not game._serve_action.visible and not game._recipe_action.visible, "no one-frame flash of inactive actions")
	check(not is_instance_valid(game._recipe_stand.viewport), "no hidden recipe viewport on the first order")
	var initial_taps: int = game.truck_room.fridge_entry.taps
	await create_timer(.60).timeout
	check(note._order_stroke > .99 and game.truck_room.fridge_entry.taps == initial_taps, "the window order gets the first cue without competing with the fridge")
	check(note.first_dish_offer,"the existing clipped paper offers a first order")
	check(not game._serve_action.visible and not game._clear_action.visible and not game._recipe_action.visible,
		"the empty first-visit counter leaves only relevant shortcuts")
	await capture_pan("counter-note")
	var previous_paper_cue: int = game.world.audio._last_effect.get("paper", -1)
	await press_control(view,note)
	check(game._modal_kind=="first_dish","the original window paper opens the two offers")
	check(game.world.audio._last_effect.get("paper", -1) > previous_paper_cue,"opening the order plays the paper cue")
	await capture_pan("first-orders")
	if not await hit_action(view,"回厨房"):finish();return
	check(not game.modal.visible and game.session.phase=="prep",
		"back returns to the quiet counter without accepting an order")
	await press_control(view,note)
	if en:
		var has_localized_return := false
		for action: Button in game.modal_body.find_children("*","Button",true,false):
			if action.text == "Back to the kitchen":
				has_localized_return = true
				break
		check(has_localized_return,"the English order paper localizes the return action")
	var button := game.modal_body.get_node_or_null("FirstWarmOrder" if hot else "FirstFreshOrder") as Button
	if button==null: finish();return
	var before_order: int = game.truck_room.fridge_entry.taps
	await press_control(view,button)
	check(note._order_stroke == 0 and game.truck_room.fridge_entry.taps > before_order, "accepting an order moves the cue from the paper to the handle")
	check(game.session.first_dish_pending and game.session.current_customer.brief_kind==("comfort" if hot else "fresh"),"the chosen guest and request reach the physical kitchen")
	await create_timer(1).timeout
	check(is_zero_approx(game.session.elapsed) and is_equal_approx(game.session.customer_wait,120.0),"the first order has no service or customer countdown")
	check(not game._first_dish_hint.is_empty(),"there is one next action in the existing footer")
	check(game.hint_label.is_visible_in_tree(), "an arrival toast does not cover the first prep instruction")
	check_prep_steps(game, en)
	check(game._stove_caption.text == ("Stove off" if en else "炉火已关"), "the dial starts with a readable local heat setting")
	check(not game._serve_action.visible and not game._clear_action.visible and not game._recipe_action.visible,
		"accepting a first order does not show actions for an empty worktop")
	check(note.body.text.contains("After use,\nturn heat off.") if en else note.body.text.contains("用完关火。"),
		"the window paper labels the heat instruction as an after-use instruction")
	check(note.body.text.begins_with(str(game.session.current_customer.quote)) and note.body.lines_skipped==0,
		"the front of the clipped order remembers exactly what the resident requested")
	check(note.heading.text == game._word(str(game.session.current_customer.name)), "the paper belongs to the chosen guest")
	await capture_pan("before-prep")
	if not await put_stock(view,"carrot",Vector2(.62,.60),true): finish();return
	var board_audio = game.world.audio
	if board_audio.focused and not board_audio.muted:
		var contact: AudioStreamPlayer = board_audio.effects.board_contact
		check(contact.stream != null and contact.stream.resource_path.ends_with("/wood_piece.wav"),
			"carrot landing on the actual board plays a wood contact")
		check(not board_audio._last_effect.has("drop_dry"), "a board landing does not also play a ceramic bowl impact")
	check(game._clear_action.visible and game._recipe_action.visible and not game._serve_action.visible,
		"the borrowed ingredient restores cleanup and recipes, while serving waits for the plate")
	if not await chop_and_transfer(view):finish();return
	if not await put_stock(view,"mushroom" if hot else "zucchini",Vector2(.53,.57),false): finish();return
	check(game.session.plate().unique_count == 2,"the real ingredients are registered in the dish")

	if hot:
		if not await plate_dish(view):finish();return
		await capture_pan("raw-plating")
		var ids: Array = dish_body_ids(game)
		if not await hit_action(view,"拍照并交给顾客"):finish();return
		check(game.session.served==0 and game._modal_kind=="plating","an uncooked order leaves the same plate and waiting guest")
		await capture_pan("raw-recovery")
		check_raw_choices(game)
		if not await hit_action(view,"回锅再煮"):finish();return
		var returned_by := Time.get_ticks_msec() + 2700
		while dish_body_ids(game)!=ids and Time.get_ticks_msec()<returned_by:
			await physics_frame
		check(dish_body_ids(game)==ids,"returning to the stove keeps the same food bodies")
		var knob: Control = game._stove_knob
		if "--scorch" in OS.get_cmdline_user_args():
			await test_overcook(view, knob, en)
			finish()
			return
		var point: Vector2 = knob.get_global_transform_with_canvas()*(knob.CENTER+Vector2.UP.rotated(knob.DETENTS[2])*32.0)
		for gesture in ["move","down","up"]: await pointer(view,point,gesture)
		await create_timer(.35).timeout
		check(game.session.heating and game.session.heat_level=="medium","the painted dial applies real heat")
		check(game._stove_caption.text == ("Medium" if en else "中火"), "turning the real dial immediately updates the setting label")
		await capture_pan("stove")
		var cook_deadline := Time.get_ticks_msec()+47000
		while int(game.session.plate().raw_count)>0 and Time.get_ticks_msec()<cook_deadline:
			await create_timer(.3).timeout
		check(int(game.session.plate().raw_count)==0,"the actual pan heat cooks the mushroom")
		if int(game.session.plate().raw_count)!=0:finish();return

	if not await plate_dish(view):finish();return
	if hot:
		await capture_pan("cooked-plating")
		var cooked_mushroom := false
		for record: Dictionary in game._plating_canvas._visuals.values():
			if record.body.get_meta("id","")!="mushroom":continue
			var state: Dictionary = record.body.get_meta("thermal",{})
			cooked_mushroom = float(state.get("cooked",0.0))>=.99 and state==record.art.thermal
		check(cooked_mushroom,"the mushroom on the finished plate uses the same cooked state as the one lifted from the pan")
	check(game._serve_action.visible,"plating the actual food restores the serving shortcut")
	if not await hit_action(view,"完成摆盘，回厨房"):finish();return
	await press_control(view,game._serve_action)
	check(game._modal_kind=="plating" and game.session.served==0,
		"the serving shortcut reopens the real plate without handing it over")
	var plate_serve := game.modal_body.find_child("PlateServe",true,false) as Button
	var plate_all := game.modal_body.find_child("PlateAll",true,false) as Button
	check(plate_serve!=null and plate_all!=null,"batch and serving actions are on the worktop")
	check(not game.modal_body.get_child(0).visible and view.get_node("CloseCooking").visible,"the kitchen has one close tab")
	var frame := Rect2(0,0,1600,946)
	for tab: Button in game.modal_body.find_children("*","Button",true,false):
		if not tab.is_visible_in_tree() or tab.text.is_empty():continue
		check(not (tab.get_theme_stylebox("normal") is StyleBoxEmpty) and tab.get_theme_font_size("font_size")>=24,"legible plating tag "+tab.text)
		check(frame.encloses(tab.get_global_rect()),"on-screen plating action "+tab.text)
		var ink := tab.get_theme_font("font").get_string_size(tab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tab.get_theme_font_size("font_size"))
		check(ink.x <= tab.size.x-tab.get_theme_stylebox("normal").get_minimum_size().x+1,"no cropped plating tag "+tab.text)
	var vessels:=0
	for tab:Button in game.modal_body.find_children("*","Button",true,false):
		if tab.is_visible_in_tree() and tab.button_group!=null and tab.toggle_mode:
			var idle=tab.get_theme_stylebox("normal")
			var chosen=tab.get_theme_stylebox("pressed")
			check(idle is StyleBoxFlat and chosen is StyleBoxFlat and idle.content_margin_left>=49 and chosen.border_width_bottom>idle.border_width_bottom, "vessel icon fits beside its label and selection stays distinct")
			vessels+=1
	check(vessels==2,"one plate and one bowl selector")
	await capture_pan("plating")
	if not await hit_action(view,"拍照并交给顾客"):finish();return
	await create_timer(.85).timeout
	check(game.session.served==1 and game._modal_kind=="dish_showcase","the exact finished dish is served once")
	var foley = game.world.audio
	if foley._last_effect.has("serve") or foley.focused:
		check(foley._last_effect.has("serve"),"serving the real dish plays the serving cue while the window has focus")
	else:
		print("FIRST_DISH_AUDIO the window lost focus before the serving cue")
	if game._pending_serve_result.is_empty():finish();return
	var food_result: String = game._pending_serve_result.feedback
	print("FIRST_DISH_RESULT ",str(en)," ",str(hot)," ",game._pending_serve_result.score," ",food_result)
	if hot:
		check(food_result == ("I love mushrooms straight from the pan." if en else "蘑菇趁热吃真香。"), "hot plate earns the warm reply, not a wish for warmer food")
	else:
		check("清" in food_result or "light" in food_result,"the review responds to the ingredient mix")
	await capture_pan("served")
	if not await hit_action(view,"看看客人的反馈  ▶"):finish();return
	var dialogue := game.modal.get_node_or_null("GuestConversation") as Control
	check(is_instance_valid(dialogue) and not game.modal_panel.visible,"the guest speaks in the original dialogue frame alone")
	if not is_instance_valid(dialogue):finish();return
	await create_timer(.58).timeout
	await capture_pan("feedback")
	var choice: Button
	var choice_name := "Choice_recipe" if hot else "Choice_next"
	for attempt in 4:
		choice = dialogue.get_node_or_null(choice_name) as Button
		if is_instance_valid(choice):break
		var advance := dialogue.get_node_or_null("AdvanceDialogue") as Button
		if not is_instance_valid(advance):break
		await press_control(view,advance)
	check(is_instance_valid(choice),"the dialogue offers the next guest and the recipe")
	if not is_instance_valid(choice):finish();return
	await press_control(view,choice)
	if hot:
		check(game._modal_kind=="recipe_editor" and game._recipe_dish.unique_count==2,"the recipe keeps this actual plated dish")
		await send_escape()
	await create_timer(.5).timeout
	check(game.session.elapsed>0.0,"the ordinary shift starts timing after the first service")
	check(game._serve_action.visible and game._clear_action.visible and game._recipe_action.visible,
		"ordinary service retains its full set of shortcuts")
	await send_escape()
	if not await hit_action(view,"提前收班"):finish();return
	await create_timer(.35).timeout
	await click_exit(view)
	await create_timer(.5).timeout
	check(not is_instance_valid(host.modal),"leaving the kitchen returns to the same street")
	await click_root_control(door)
	await create_timer(.75).timeout
	view=host.modal
	if check_entry_view(view):
		check(view.kitchen._first_orders.is_empty(),"a served meal prevents repeat guidance on reentry")
	finish()

# A slow first order can pass both the earlier cooked point and the first
# browning cue. Check the real knob and footer at both ends of that mistake.
func test_overcook(view: Control, knob: Control, en: bool) -> void:
	var kitchen = view.kitchen
	for detent in [3,0]:
		var point: Vector2 = knob.get_global_transform_with_canvas() * (knob.CENTER + Vector2.UP.rotated(knob.DETENTS[detent]) * 32.0)
		for gesture in ["move","down","up"]: await pointer(view,point,gesture)
		await create_timer(.35).timeout
		if detent == 3:
			check(kitchen.session.heating and kitchen.session.heat_level=="high","high flame reproduces an overcooked pan")
			for step in 320:
				if kitchen.session.plate().burnt: break
				await create_timer(.25).timeout
			# The physical collision can also emit a timed toast as each piece chars.
			await create_timer(2.0).timeout
			check(kitchen.session.plate().burnt, "the real char threshold was crossed")
			check(kitchen.hint_label.is_visible_in_tree() and ("charring" in kitchen.hint_label.text if en else "先关火" in kitchen.hint_label.text), "the active burner gets a stop cue, not plating advice")
			await capture_pan("charred-on")
		else:
			check(not kitchen.session.heating and ("Burnt" in kitchen.hint_label.text if en else "已经焦了" in kitchen.hint_label.text),"never recommend reheating burnt food")
			check(kitchen.session.served==0 and not kitchen.session.dish.is_empty(),"the player keeps the order and decides whether to start over")
			await capture_pan("charred-off")

func check_prep_steps(game: Node2D, en: bool) -> void:
	var sample := RigidBody2D.new()
	sample.set_meta("id","egg")
	check(game._prep_step(sample,true) == ("Tap the egg on the rim of the pan." if en else "拿鸡蛋在锅沿磕一下。"),"whole eggs go to the rim, never to the knife")
	sample.set_meta("id","ketchup")
	sample.set_meta("is_container",true)
	check(game._prep_step(sample,true) == ("Hold over the pan to season. Release to stop." if en else "移到锅上方，按住调味，松手停。"),"a held condiment has a seasoning gesture")
	check(game._prep_step(sample,false).is_empty(),"a bottle left on the board does not invite cutting")
	sample.set_meta("is_container",false)
	sample.set_meta("dispensed",true)
	check(game._prep_step(sample,false).is_empty(),"a drop on the board is not a target for the knife")
	sample.set_meta("dispensed",false)
	sample.set_meta("definition",{"cuttable":false})
	check(game._prep_step(sample,true) == ("Put it straight into the pan, whole." if en else "不用切，直接放进锅里。"),"an uncuttable item can be added whole")
	sample.free()

func put_stock(view: Control, id: String, grip: Vector2, board: bool) -> bool:
	if board:
		await pick_first_stock(view,id,grip)
	elif id == "mushroom":
		if not await pick_small_stock(view,id): return false
	else:
		await pick_painted_ingredient(view,id,grip)
	var world = view.kitchen.world
	if not is_instance_valid(world._held) or world._held.get_meta("id","")!=id:
		check(false,"the painted fridge supplies "+id)
		return false
	if board:
		check(view.kitchen._first_dish_step() == view.kitchen._word("把食材放到砧板上，再拿刀切。"), "a whole carrot can go on the board")
	var dest: Vector2 = world.cutting_board.rect().get_center() if board else world.pan.point(Vector2(825,575))
	await pointer(view,world.get_global_transform_with_canvas()*(dest-Vector2(0,55)),"move")
	await create_timer(.25).timeout
	await pointer(view,world.get_global_transform_with_canvas()*(dest),"move")
	await create_timer(.30).timeout
	await pointer(view,world.get_global_transform_with_canvas()*(dest),"down")
	await pointer(view,world.get_global_transform_with_canvas()*(dest),"up")
	await create_timer(.9).timeout
	var deposited: bool = not is_instance_valid(world._held) and (board or not view.kitchen.session.dish.is_empty())
	check(deposited,"drop "+id+" onto the physical work surface")
	return deposited

func pick_first_stock(view: Control, id: String, grip: Vector2) -> void:
	var room = view.kitchen.truck_room
	check(room.fridge_name.is_visible_in_tree(), "the painted door has its name next to the handle")
	var door: Button = room.fridge_entry
	var press: Vector2 = door.get_global_transform_with_canvas() * (door.size * Vector2(.62,.45))
	await pointer(view,press,"move")
	await pointer(view,press,"down")
	var started := Time.get_ticks_msec()
	await pointer(view,press,"up")
	check(room.station=="fridge" and room.fridge.is_visible_in_tree(), "the fridge starts opening on release")
	var slot: Control = room.buttons[id]
	await pointer(view,slot.get_global_transform_with_canvas() * (slot.size * grip),"move")
	if room.moving:
		await room.motion.finished
	print("FIRST_DISH_FRIDGE_READY_MS ", Time.get_ticks_msec()-started)
	check(room.stock_name.is_visible_in_tree() and room.stock_name.text == slot.accessibility_name, "the name appears under the pointer parked on the original ingredient as the fridge opens")
	await capture_pan("fridge")
	# Read the three shelves used by the open fridge. The source artwork
	# rect only locates the cropped sprite, not the interactive slot.
	var slots: Dictionary = room.get_script()._fridge_slots()
	check(slots.size()==13, "all three shelves have their thirteen slots")
	var occupied: Array[Rect2] = []
	for stock_id: String in slots:
		var cell: Rect2 = slots[stock_id]
		var stock: Control = room.buttons[stock_id]
		var bounds: Rect2 = stock.get_transform() * Rect2(Vector2.ZERO,stock.size)
		var fill := bounds.size/cell.size
		check(maxf(fill.x,fill.y)>=.90 and maxf(fill.x,fill.y)<=.95,
			"the original "+stock_id+" painting fits its authored slot with a small gap")
		check(stock.is_visible_in_tree() and cell.grow(.1).encloses(bounds) and absf(bounds.end.y-cell.end.y)<.1,
			stock_id+" rests on the shelf inside its own slot")
		var separated := true
		for neighbor: Rect2 in occupied:
			if bounds.grow(8.0).intersects(neighbor):
				separated = false
				break
		check(separated, stock_id+" keeps clearance from neighboring ingredients")
		occupied.append(bounds)
	check(room.back.position.x>=1356.0 and room.back.get_rect().end.x<=room.size.x-10.0,"back control clears the painted bottle and right edge")
	for control: Control in [room.stock_entry,room.stock_name,room.back]:
		print("STORAGE_FOOTER ",control.name," rect=",control.get_rect()," font=",control.get_theme_font_size("font_size")," clearance=",room.size.y-control.get_rect().end.y)
		check(control.get_theme_font_size("font_size") == 30 and control.position.y+control.size.y <= room.size.y-10,
			"storage footer text is larger and stays above the bottom edge")
	await press_control(view,slot,grip)

func pick_small_stock(view: Control, id: String) -> bool:
	var room = view.kitchen.truck_room
	await press_control(view,room.fridge_entry)
	var slot: Control = room.buttons[id]
	var transform := slot.get_global_transform_with_canvas()
	var pickup := Vector2.INF
	for y in range(2, int(slot.size.y)-2):
		for x in range(2, int(slot.size.x)-2):
			var point := Vector2(x,y)
			if slot.hits_ink(point) or not slot._has_point(point) or room._storage_slot_at(room.fridge,transform*point)!=slot:
				continue
			# Probe the usable margin after Windows rounds to a client pixel,
			# rather than selecting the very first mathematical boundary point.
			var around := [Vector2(-2,0),Vector2(2,0),Vector2(0,-2),Vector2(0,2)]
			if around.all(func(shift: Vector2):return slot._has_point(point+shift)):
				pickup = transform*point
				break
		if pickup.is_finite(): break
	check(pickup.is_finite(),"the small mushroom has a reachable margin beyond its painted outline")
	if not pickup.is_finite(): return false
	await pointer(view,pickup,"move")
	await create_timer(.08).timeout
	check(room.stock_name.text==slot.accessibility_name and room.stock_name.is_visible_in_tree() and slot.moving_art.modulate.r>1.0,
		"hovering near the mushroom immediately marks it as available to pick up")
	await capture_pan("small-stock-hover")
	await pointer(view,pickup,"down")
	await pointer(view,pickup,"up")
	await create_timer(.5).timeout
	return true

func chop_and_transfer(view: Control) -> bool:
	var w = view.kitchen.world
	var food := w._foods.get_child(0) as RigidBody2D
	var cut_bank:String = w.audio.chop_profile(food.get_meta("definition",{}),food.get_meta("thermal",{}))
	var settled_by := Time.get_ticks_msec() + 2000
	while not food.get_meta("on_board", false) and Time.get_ticks_msec() < settled_by:
		await physics_frame
	check(food.get_meta("on_board", false), "the ingredient settles on the board before cutting")
	if not food.get_meta("on_board", false): return false
	var middle := food.position
	var blade := w._knife_visual as Node2D
	var grip: Vector2 = blade.to_global(blade.GRIP)
	await pointer(view,w.get_global_transform_with_canvas()*(grip),"move")
	await create_timer(.08).timeout
	await pointer(view,w.get_global_transform_with_canvas()*(grip),"down")
	await create_timer(.16).timeout
	check(w._knife_held, "the knife grip catches the actual press")
	if not w._knife_held:
		await pointer(view,w.get_global_transform_with_canvas()*(grip),"up")
		return false
	var offset: Vector2 = grip-blade.to_global(blade.BLADE_MID)
	var stroke := Vector2(0,79).rotated(blade.rotation)
	for step: Vector2 in [middle+offset-stroke,middle+offset,middle+offset+stroke]:
		await pointer(view,w.get_global_transform_with_canvas()*(step),"move")
	await pointer(view,w.get_global_transform_with_canvas()*(middle+offset+stroke),"up")
	await create_timer(.3).timeout
	check(w.audio._last_effect.has("knife_lift") and w.audio._last_effect.has(cut_bank),"lifting and cutting play the original separate kitchen cues")
	var pieces: Array[RigidBody2D] = []
	for part: RigidBody2D in w._foods.get_children():
		if part.get_meta("cut",false) and not part.is_queued_for_deletion():pieces.append(part)
	check(pieces.size()==2,"the original knife produces two mass-conserving cut pieces")
	if pieces.size()!=2:return false
	var pickup := Vector2.INF
	var pickup_distance := INF
	for piece in pieces:
		for dy in range(-18,19,3):
			for dx in range(-24,25,3):
				var point := piece.position + Vector2(dx,dy)
				var distance := Vector2(dx,dy).length_squared()
				if distance < pickup_distance and w.food_hit(piece,point) and w._food_at(point)==piece and w._food_at(point+Vector2(0,2))==piece:
					pickup=point
					pickup_distance=distance
	if not pickup.is_finite():return false
	await pointer(view,w.get_global_transform_with_canvas()*(pickup),"move")
	await pointer(view,w.get_global_transform_with_canvas()*(pickup),"down")
	await pointer(view,w.get_global_transform_with_canvas()*(pickup+Vector2(3,-3)),"up")
	check(w._held == null and w._drag_group.is_empty() and pieces.all(func(p): return p.get_meta("on_board",false) and not p.get_meta("batch_carried",false)), "a tap leaves both slices on the board")
	await pointer(view,w.get_global_transform_with_canvas()*(pickup),"down")
	await pointer(view,w.get_global_transform_with_canvas()*(pickup-Vector2(0,160)),"move")
	check(pieces.has(w._held) and w._drag_group.size()==1,"the visible cut piece picks up the batch")
	if not pieces.has(w._held):return false
	check(view.kitchen._first_dish_step() == view.kitchen._word("把切好的菜带进锅，或再拿一种。"),"picked-up slices prompt a transfer rather than another cut")
	var raised: Vector2 = w.pan.point(Vector2(810,498))
	var opening: Vector2 = w.pan.point(Vector2(810,597))
	await create_timer(.4).timeout
	await pointer(view,w.get_global_transform_with_canvas()*(raised),"move")
	check(view.kitchen._first_dish_hint == view.kitchen._word("把切好的菜带进锅，或再拿一种。"),"the updated footer follows the cut food in transit")
	await create_timer(.75).timeout
	for i in range(1,22):
		await pointer(view,w.get_global_transform_with_canvas()*(raised.lerp(opening,i/21.0)),"move")
		await create_timer(.07).timeout
	await create_timer(.43).timeout
	var local_positions := []
	for part in pieces: local_positions.append(w.pan.local_point(part.position))
	print("FIRST_DISH_PAN_BEFORE_RELEASE ", local_positions)
	await pointer(view,w.get_global_transform_with_canvas()*(opening),"up")
	var deadline := Time.get_ticks_msec()+3500
	while view.kitchen.session.dish.size()!=2 and Time.get_ticks_msec()<deadline:
		await physics_frame
	if view.kitchen.session.dish.size()!=2:
		for part in pieces:
			print("FIRST_DISH_PAN ",part.position," ",part.get_meta("enrolled",false))
	check(view.kitchen.session.dish.size()==2,"both original pieces settle in the pan")
	return view.kitchen.session.dish.size()==2

func check_raw_choices(game: Node2D) -> void:
	var choices: Array[Rect2] = []
	for button: Button in game.modal_body.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree() or button.text not in [game._word("回锅再煮"), game._word("照样端上去")]:
			continue
		var face := button.get_theme_font("font")
		var printed := face.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size"))
		var margins := button.get_theme_stylebox("normal").get_minimum_size()
		check(button.size.x >= ceilf(printed.x + margins.x), "the complete choice fits on the paper: " + button.text)
		check(game.modal_panel.get_global_rect().encloses(button.get_global_rect()), "the choice stays on the plate page: " + button.text)
		choices.append(button.get_global_rect())
	check(choices.size() == 2 and not choices[0].intersects(choices[1]), "return to stove and serve anyway are two distinct visible choices")

func dish_body_ids(game: Node) -> Array:
	var ids: Array = game.session.dish.map(func(item: Dictionary): return item.physics_id)
	ids.sort()
	return ids

func hit_action(view: Control, text: String) -> bool:
	var game = view.kitchen
	var caption: String = game._word(text).trim_suffix("▶").strip_edges()
	for button: Button in game.modal_body.find_children("*","Button",true,false):
		if button.text == caption and button.is_visible_in_tree():
			await press_control(view,button)
			return true
	check(false,"expected an available action: "+text)
	return false

func plate_dish(view: Control) -> bool:
	var game = view.kitchen
	var world = game.world
	for attempt in 2:
		var point: Vector2 = world.plate.center
		await pointer(view,world.get_global_transform_with_canvas()*(point),"move")
		await create_timer(.16).timeout
		await pointer(view,world.get_global_transform_with_canvas()*(point),"down")
		await create_timer(.12).timeout
		await pointer(view,world.get_global_transform_with_canvas()*(point),"up")
		await create_timer(.55).timeout
		if game._modal_kind=="plating":break
		print("FIRST_DISH_PLATE_RETRY ", world.controls_enabled, " ", world.plate.active, " ", world.pan.active, " ", world._knife_held)
	check(game._modal_kind=="plating","clicking the painted plate opens plating")
	if game._modal_kind!="plating":return false
	return await hit_action(view,"全部装盘（%d 块）"%game.session.dish.size())

func finish() -> void:
	print("FIRST_DISH_INPUT checks=",checks," failures=",failures)
	if failures.is_empty() and is_instance_valid(host):
		host._close_window_after_save.call_deferred()
	else:
		if is_instance_valid(host):host.sound.shutdown()
		quit(1)
