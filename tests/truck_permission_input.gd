extends "res://tests/food_truck_cooking_input.gd"

func press_key(which:Key)->void:
	for down:bool in [true,false]:
		var event:=InputEventKey.new()
		event.physical_keycode=which
		event.keycode=which
		event.pressed=down
		root.push_input(event)

func street(day:int,minute:int)->Dictionary:
	host.campaign.journey.state.day=day
	host.campaign.journey.state.minute=minute
	host.core.state.minute=minute
	host.core.state.location="food_truck"
	host._world("food_truck")
	await create_timer(.42).timeout
	var front:Dictionary=host._shop_fronts.food_truck
	host.walker.foot=Vector2(front.x,872)
	host.walker.cancel()
	host._refresh_shop_fronts()
	await process_frame
	return front

func reply(option:String)->void:
	var chef=host._street_road.world.get_node("Resident_chef")
	host.walker.foot=chef.foot-Vector2(160,0)
	host.walker.cancel()
	await create_timer(.3).timeout
	if not chef.bubble.is_visible_in_tree():
		await click_root_control(chef.get_node("TalkToChef"))
		await create_timer(.23).timeout
	check(chef.bubble.is_visible_in_tree(),"nearby chef offers a conversation")
	if not chef.bubble.is_visible_in_tree():return
	await click_root_control(chef.bubble)
	await create_timer(.33).timeout
	for i in 11:
		if not is_instance_valid(host.modal):break
		if host.modal.has_node("Choice_"+option):
			await capture_pan("reply-"+option)
			await click_root_control(host.modal.get_node("Choice_"+option))
			return
		if host.modal.has_node("ChoicePageNext"):
			await click_root_control(host.modal.get_node("ChoicePageNext"))
		elif host.modal.has_node("AdvanceDialogue"):
			await click_root_control(host.modal.get_node("AdvanceDialogue"))
		else:break
	check(false,"missing invitation choice "+option)

func run()->void:
	var en:="--en" in OS.get_cmdline_user_args()
	root.size=Vector2i(960,540) if en else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	host.preferences.values.language="en" if en else "zh"
	host.core.save_path=out.path_join("world.json")
	host.core.new_game()
	var j=host.campaign.journey
	j.path=out.path_join("journey.json")
	j.new_journey()
	j.state.intro_seen=true
	for day in range(1,6):
		var front:=await street(day,[0,780,860,1080,690,990][day])
		var message:=" on day %d"%day
		check(not host._shop_door_ready("food_truck"),"no permission at spawn"+message)
		check(not front.door.get_node("TruckDoorSign").visible and front.door.disabled,"no walk-in prompt"+message)
		if day==1:await capture_pan("arrival")
		await click_root_control(front.door)
		await host._open_food_truck_kitchen()
		press_key(KEY_E)
		await create_timer(.35).timeout
		check(not host.busy and (not is_instance_valid(host.modal) or host.modal.name!="FoodTruckKitchen"),"walk, click, E and direct calls cannot borrow an apron"+message)
		if is_instance_valid(host.modal):host._close()
	var offer:=await street(1,780)
	await reply("leave")
	await create_timer(.55).timeout
	check(not host._shop_invited("food_truck") and not host.busy and not is_instance_valid(host.modal),"refusing keeps door closed and street playable")
	await reply("cook")
	check(not host._shop_door_ready("food_truck"),"escort is not over")
	await create_timer(1.7).timeout
	check(host._shop_invited("food_truck"),"chef opened the door")
	if not host._shop_invited("food_truck"):
		quit(1)
		return
	host.walker.foot=Vector2(offer.x,872)
	host.walker.cancel()
	host._refresh_shop_fronts()
	await capture_pan("invited")
	check(not offer.door.disabled and offer.door.get_node("TruckDoorSign").visible,"ready sign")
	press_key(KEY_E)
	check(host.busy and host._truck_opening,"E opens after invitation")
	press_key(KEY_ESCAPE)
	await create_timer(.24).timeout
	check(not host.busy and not is_instance_valid(host.modal) and host._shop_invited("food_truck"),"cancel during load retains the invitation")
	await click_root_control(offer.door)
	await wait_for_truck_door()
	if check_entry_view(host.modal):
		check(not host._shop_invited("food_truck"),"apron consumed on successful entry")
		await create_timer(.5).timeout
		await capture_pan("accepted")
		host._close()
		await create_timer(.55).timeout
		var chef=host._street_road.world.get_node("Resident_chef")
		check(not chef.entering_shop and chef.portrait.visible and not host._shop_door_ready("food_truck"),"chef returns and one invitation covers one visit")
	if is_instance_valid(host.modal):host._close()
	# Enter from the far edge of the E radius, beyond the window's own reach.
	var original:Dictionary=j.state.duplicate(true)
	j.state.selected="recipe"
	for prerequisite in j.event("recipe").get("after",[]):
		j.state.events[prerequisite].done=true
		j.state.events[prerequisite].step=j.event(prerequisite).steps.size()
	j.state.events.recipe.collected=true
	j.state.events.recipe.step=0
	await street(int(j.event("recipe").day),int(j.event("recipe").minute))
	host.walker.foot=Vector2(12600,872)
	host.walker.cancel()
	host._refresh_shop_fronts()
	check(j.token()=="recipe:0" and host._near_shop_front("food_truck") and not host.campaign.at("food_truck"),"right of hatch, still near door")
	press_key(KEY_E)
	var limit:=Time.get_ticks_msec()+4000
	while not is_instance_valid(host.modal) and Time.get_ticks_msec()<limit:await process_frame
	check(is_instance_valid(host.modal) and host.modal.name=="CampaignConversation" and j.token()=="recipe:0","approach Xianyu for the story instead of opening the satchel")
	await create_timer(.54).timeout
	var scene_chef=host._street_road.world.get_node("Resident_chef")
	var task_cue=host._street_road.world.get_node_or_null("CampaignInteract")
	check(not is_instance_valid(task_cue) or not task_cue.is_visible_in_tree(),"no street task cue over Xianyu’s conversation")
	check(host.walker.self_modulate.a < .05 and scene_chef.portrait.self_modulate.a < .05,"only the two paper actors remain")
	await capture_pan("chef-right")
	if is_instance_valid(host.modal):press_key(KEY_ESCAPE)
	await create_timer(.6).timeout
	check(not is_instance_valid(host.modal) and j.token()=="recipe:0" and not j.state.evidence.has("food_truck_photo"),"leaving at the first line gives no photo")
	check(host.walker.self_modulate.a > .95 and scene_chef.portrait.self_modulate.a > .95,"street actors restored when the player leaves")
	check(not is_instance_valid(task_cue) or task_cue.is_visible_in_tree(),"the task remains available")
	j.state=original
	j.state.finished=true
	j.state.flight_pending=true
	check(not host.campaign.free_visit(),"pending final flight keeps the story rules")
	j.state.flight_pending=false
	var completed:=await street(5,1360)
	check(host.campaign.free_visit(),"town is free after the last flight")
	for place in ["bookstore","tarot_shop","food_truck","record_store"]:
		check(host.campaign.can_enter_shop(place),"postgame after-hours "+place)
	check(host._shop_door_ready("food_truck") and not completed.door.disabled,"no apron required after the credits")
	press_key(KEY_E)
	await wait_for_truck_door()
	if check_entry_view(host.modal):
		await create_timer(.85).timeout
		check(not host.busy and is_instance_valid(host.modal.kitchen),"kitchen ready after the transition")
		await capture_pan("after-credits")
	print("TRUCK_PERMISSION checks=",checks," failures=",failures)
	if failures.is_empty():host._close_window_after_save.call_deferred()
	else:quit(1)
