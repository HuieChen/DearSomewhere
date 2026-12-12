extends "res://tests/authored_shop_and_kitchen_input.gd"
## Exercise the customer's actual buttons and the editable title using a ready-cooked fixture.
func run() -> void:
	while get_tree().current_scene == null: await get_tree().process_frame
	host=get_tree().current_scene
	host.allow_display_changes=false
	get_window().mode=Window.MODE_WINDOWED
	get_window().size=Vector2i(1280,720)
	host.preferences.values.language=lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.day=2
	host.campaign.journey.state.intro_seen=true
	host.core.state.location="food_truck"
	host._world("food_truck")
	await wait_s(.7)
	await place_at_door("food_truck",780)
	# The regular test follows the town entrance. A focused shutter run can
	# prepare the counter directly without depending on camera arrival time.
	if "--counter-fixture" in OS.get_cmdline_user_args():
		await host._open_food_truck_kitchen(true)
	else:
		if not await accept_invitation("food_truck"):
			conclude()
			return
		await key_enter_shop()
	await wait_s(.6)
	check(is_instance_valid(host.modal) and host.modal.name == "FoodTruckKitchen", "the active scene is the physical kitchen")
	if not is_instance_valid(host.modal) or host.modal.name != "FoodTruckKitchen": conclude();return
	var game=host.modal.kitchen
	await click(game.truck_room.open_service)
	check(game.session.phase=="service","the visible counter action opens for guests")
	var w=game.world
	for id:String in ["potato","carrot"]:
		await click(game.truck_room.fridge_entry,Vector2(.54,.49))
		var slot:Control=game.truck_room.buttons[id]
		await click(slot,exposed(slot,game.truck_room))
		check(is_instance_valid(w._held) and w._held.get_meta("id")==id,"take the painted "+id)
		if not is_instance_valid(w._held):
			conclude()
			return
		w.drop_into_pan()
		await wait_s(1.0)
	check(game.session.dish.size()==2,"both foods are in the physical pan")
	if game.session.dish.size()!=2:
		conclude()
		return
	# A raw plate should stay on the workbench without consuming a photo,
	# finishing the order, or writing a guest letter. Return the same food.
	var service_deadline:=Time.get_ticks_msec()+6000
	while game.session.current_customer.is_empty() and Time.get_ticks_msec()<service_deadline:
		await get_tree().process_frame
	check(not game.session.current_customer.is_empty(),"the raw plate has a waiting guest")
	var original_physics_ids: Array = game.session.dish.map(func(entry:Dictionary):return entry.physics_id)
	var count_before_raw: int = game.session.served
	var notes_before_raw: int = game._letters.size()
	var photo_before_raw: String = game._photo
	game._show_plating()
	await wait_s(.35)
	if not await act(game, "全部装盘（2 块）"):
		conclude()
		return
	if "--dock-serve-fixture" in OS.get_cmdline_user_args():
		if not await act(game, "完成摆盘，回厨房"): conclude();return
		var service: Button
		for child in game.hud.get_node("KitchenActionDock").get_children():
			if child is Button and child.text == game._word("出餐"):
				service = child
		check(is_instance_valid(service) and service.is_visible_in_tree(), "the working kitchen has a visible serve control")
		if not is_instance_valid(service): conclude();return
		await click(service)
	elif not await act(game, "拍照并交给顾客"):
		conclude()
		return
	check(game._modal_kind=="plating" and game.session.served==count_before_raw and game._letters.size()==notes_before_raw and game._photo==photo_before_raw,"raw review preserves plate, guest, and camera")
	check(is_instance_valid(find_action(game,"照样端上去")),"manual service of an imperfect dish remains available")
	await snap("raw-plate-recovery")
	if "--serve-raw-fixture" in OS.get_cmdline_user_args():
		if await act(game, "照样端上去"):
			await wait_s(.65)
			check(game._modal_kind=="dish_showcase" and game.session.served==count_before_raw+1 and game._letters.size()==notes_before_raw+1,"deliberate service submits the imperfect dish exactly once")
			check(int(game._last_dish.raw_count)>0,"guest sees the same imperfect dish")
		conclude()
		return
	if not await act(game, "回锅再煮"):
		conclude()
		return
	await wait_s(.8)
	check(not game.modal.visible and not w.plated and game.session.dish.map(func(entry:Dictionary):return entry.physics_id)==original_physics_ids,"back in the pan moves the same pieces to the stove")
	if w.plated or game.session.dish.size()!=2:
		conclude()
		return
	# Cooking kinetics are exercised in test_thermal_reactions. Here the boundary
	# under test is plating a finished meal, then photographing, tasting and filing it.
	for entry in game.session.dish:
		var body=instance_from_id(int(entry.physics_id))
		var thermal:Dictionary=w.reactions.ensure_state(body)
		thermal.cooked=1.0
		thermal.dose=8.0
		thermal.core_c=83.0
		body.set_meta("thermal",thermal)
		entry.thermal=thermal.duplicate(true)
		entry.heat=8.0
	w.pan.water_ml=280
	game._show_plating()
	await wait_s(.35)
	if not await act(game, "汤碗") or not await act(game, "从锅盛汤（100 ml）") or not await act(game, "全部装盘（2 块）"):
		conclude()
		return
	check(is_equal_approx(float(game.session.presentation.get("broth_ml",0)),100),"the serving bowl contains one measured ladle")
	var notes_before: int = game._letters.size()
	var served_before: int = game.session.served
	var serve_button := find_action(game, "拍照并交给顾客")
	check(is_instance_valid(serve_button), "the plated dish has a visible shutter")
	if serve_button == null: conclude();return
	var guest: Dictionary = game.session.current_customer.duplicate(true)
	game.session.current_customer = {}
	game.session._arrival_delay = 30.0
	serve_button.pressed.emit()
	await wait_s(.35)
	check(game._modal_kind == "plating" and game.session.dish.size() == 2, "a missing guest leaves the arrangement open")
	game.session.current_customer = guest
	if game._modal_kind != "plating":
		game._show_plating()
		await wait_s(.25)
		serve_button = find_action(game, "拍照并交给顾客")
		if serve_button == null: conclude();return
	serve_button.pressed.emit()
	game._close_modal()
	await wait_s(.45)
	var cancelled: bool = not game.modal.visible and game.session.served == served_before and game.session.dish.size() == 2 and game._letters.size() == notes_before
	check(cancelled, "leaving the counter before the photo completes neither serves nor removes the dish")
	if not cancelled: conclude();return
	game._show_plating()
	await wait_s(.25)
	serve_button = find_action(game, "拍照并交给顾客")
	var book_button := find_action(game, "拍照并加入菜谱")
	check(is_instance_valid(serve_button) and is_instance_valid(book_button), "the same meal can be photographed again")
	if serve_button == null or book_button == null: conclude();return
	serve_button.pressed.emit()
	book_button.pressed.emit()
	await wait_s(.7)
	var title: String="Carrot and potato soup" if lang=="en" else "胡萝卜土豆汤"
	check(game._modal_kind=="dish_showcase" and game._prepared_name(game._last_dish)==title and not game._photo.is_empty(),"served photo and recipe describe the same meal")
	check(game.session.served == served_before + 1, "competing shutter presses serve at most once")
	var notes: Variant = preload("res://modules/restaurant/storage/kitchen_archive.gd").read(game._letters_path(), TYPE_ARRAY).value
	check(notes is Array and game._letters.size() == notes_before + 1 and notes.size() == notes_before + 1, "the guest note is saved before opening the tasting page")
	check_ui_language(game, "finished dish")
	await snap("finished-soup")
	if not await act(game,"看看客人的反馈  ▶"): conclude();return
	check(game._modal_kind=="feedback" and game._letters.size() == notes_before + 1,"reading the guest response does not log a second note")
	check_ui_language(game, "guest feedback")
	await snap("tasting")
	if not await act(game,"把这道菜写入菜谱"): conclude();return
	check(game._title_input.text==title,"the discovered title is editable on the actual recipe")
	var custom: String="Anne's soup" if lang=="en" else "Anne 的一碗汤"
	game._title_input.text=custom
	if not await act(game,"收进我的菜谱"): conclude();return
	var recipes:Array=game.repository.load_recipes()
	check(recipes.any(func(entry): return entry.get("title","")==custom and is_equal_approx(float(entry.get("dish",{}).get("water_ml",0)),100)),"the player's renamed recipe reopens with its real broth amount")
	conclude()

func check_ui_language(game, stage: String) -> void:
	if lang != "en": return
	var han := RegEx.create_from_string("[一-鿿]")
	var untranslated: Array[String] = []
	for node in game.modal_panel.find_children("*", "", true, false):
		if not node is Control or not node.is_visible_in_tree(): continue
		if node is Label or node is RichTextLabel or node is Button:
			if han.search(node.text): untranslated.append(node.text)
	check(untranslated.is_empty(), stage + " uses English: " + str(untranslated))

func find_action(game, caption: String) -> Button:
	var visible_caption: String = game._word(caption).trim_suffix("▶").strip_edges()
	for button: Button in game.modal_body.find_children("*", "Button", true, false):
		if button.text == visible_caption and button.is_visible_in_tree():
			return button
	return null

func act(game, caption: String) -> bool:
	var button := find_action(game, caption)
	if button == null:
		check(false, "visible action " + caption)
		return false
	var parent := button.get_parent()
	while parent and not parent is ScrollContainer: parent = parent.get_parent()
	if parent: parent.ensure_control_visible(button)
	await get_tree().process_frame
	await click(button)
	return true

func conclude()->void:
	print("SOUP SERVICE ",checks," ",fails)
	var file:=FileAccess.open(out+"result.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":fails}))
	file.close()
	get_tree().quit(0 if fails.is_empty() else 1)

