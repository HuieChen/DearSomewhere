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
	if not await accept_invitation("food_truck"):
		conclude()
		return
	await key_enter_shop()
	await wait_s(.6)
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
	if not await act(game,"拍照并交给顾客"): conclude();return
	await wait_s(.7)
	var title: String="Carrot and potato soup" if lang=="en" else "胡萝卜土豆汤"
	check(game._modal_kind=="dish_showcase" and game._prepared_name(game._last_dish)==title and not game._photo.is_empty(),"served photo and recipe describe the same meal")
	check_ui_language(game, "finished dish")
	await snap("finished-soup")
	if not await act(game,"看看客人的反馈  →"): conclude();return
	check(game._modal_kind=="feedback" and not game._letters.is_empty(),"reading the guest's response records their actual rating")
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

func act(game, caption:String) -> bool:
	for button:Button in game.modal_body.find_children("*","Button",true,false):
		if button.text!=game._word(caption) or not button.is_visible_in_tree(): continue
		var parent:=button.get_parent()
		while parent and not parent is ScrollContainer: parent=parent.get_parent()
		if parent: parent.ensure_control_visible(button)
		await get_tree().process_frame
		await click(button)
		return true
	check(false,"visible action "+caption)
	return false

func conclude()->void:
	print("SOUP SERVICE ",checks," ",fails)
	var file:=FileAccess.open(out+"result.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":fails}))
	file.close()
	get_tree().quit(0 if fails.is_empty() else 1)

