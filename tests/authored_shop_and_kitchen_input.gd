extends Node
var host
var lang: String
var out: String
var fails: Array=[]
var checks:=0

func check(ok:bool,title:String)->void:
	checks+=1
	print("CHECK ",ok," ",title)
	if not ok:fails.append(title)

func _ready()->void:
	out=OS.get_environment("TRUCK_TEST_OUT")+"/"
	lang=OS.get_environment("TRUCK_TEST_LANG")
	if out=="/" or lang not in ["zh","en"] or not "--final-save=user://qa/truck.json" in OS.get_cmdline_user_args():
		get_tree().quit(2)
		return
	run.call_deferred()

func wait_s(t:float)->void:
	await get_tree().create_timer(t).timeout

func click(button:Control, fraction:=Vector2(.5,.5))->void:
	var p:=button.get_global_transform_with_canvas()*(button.size*fraction)
	if button.get_viewport()!=get_viewport():
		p=host.modal.container.get_global_transform_with_canvas()*p
	var screen:=get_viewport().get_final_transform()*p
	var m:=InputEventMouseMotion.new()
	m.position=screen
	m.global_position=screen
	Input.parse_input_event(m)
	await get_tree().process_frame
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

func snap(which:String)->void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out+which+"-"+lang+".png")

func run()->void:
	var root:=get_tree().root
	while get_tree().current_scene==null:await get_tree().process_frame
	host=get_tree().current_scene
	await wait_s(.4)
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1100,619)
	host.allow_display_changes=false
	host.preferences.values.language=lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	for shop:String in ["record_store","tarot_shop"]:
		host.core.state.location="tarot_shop"
		host._world(shop)
		await wait_s(.6)
		var door=host._street_road.world.get_node("Enter_"+shop)
		await click(door,Vector2(.5,.2))
		await wait_s(1.2)
		check(host.view==shop,"street door leads to "+shop)
		if host.view!=shop:
			host._shop_room(shop)
		check(host.campaign.at(shop),"campaign and map recognise "+shop)
		check(host.stage.get_node("AuthoredShopInterior").texture!=null,"supplied painting loads")
		await snap(shop)
		check(host.campaign.persist() and host.campaign.journey.state.location==shop,"saved shop identity")
		await click(host.stage.get_node("LeaveShop"))
		await wait_s(.8)
		check(host.view=="world" and host.campaign.at(shop),"returns to correct shop street")
	host.core.state.location="food_truck"
	host._world("food_truck")
	host._chef_conversation(0)
	await wait_s(.4)
	var cue:=host.modal.get_node_or_null("TalkPrompt") as TextureButton
	check(is_instance_valid(cue),"chef offers a dialogue bubble before the cooking choices")
	if not is_instance_valid(cue):
		get_tree().quit(1)
		return
	await click(cue)
	host.modal.chosen.emit("cook")
	await wait_s(1.1)
	var game=host.modal.kitchen
	var room=game.truck_room
	var b:Button
	for button:Button in game.modal_body.find_children("*","Button",true,false):
		if button.text in ["先在厨房练习","Practise first"]:b=button
	check(is_instance_valid(b),"practice control")
	if b:await click(b)
	check(not game.modal.visible and room.visible and not game.world.controls_enabled,"kitchen opens on authored room")
	await snap("truck")
	await click(room.canvas.get_node("OpenShelf"),Vector2(.55,.24))
	check(room.station=="shelf","cabinet zoom")
	await snap("cupboard")
	await click(room.back)
	await click(room.canvas.get_node("OpenFridge"))
	check(room.station=="fridge" and room.fridge.visible,"fridge opens on original layers")
	await snap("fridge")
	await click(room.buttons["carrot"],Vector2(.62,.60))
	check(not room.visible and is_instance_valid(game.world._held) and game.world._held.get_meta("id","")=="carrot","carrot becomes actual held food")
	if not is_instance_valid(game.world._held):
		get_tree().quit(1);return
	check(not game._stock.get("carrot",true),"one stock item")
	await snap("prep")
	await click(game.hud.get_node("ReturnToTruck"))
	await click(room.canvas.get_node("OpenFridge"))
	await click(room.buttons["carrot"],Vector2(.62,.60))
	check(game._stock.get("carrot",false) and not is_instance_valid(game.world._held),"same uncut carrot returns to its slot")
	await click(room.back)
	await click(room.canvas.get_node("UtensilCup"),Vector2(.48,.46))
	var blade=game.world._spatula
	var handle:Vector2=blade.art_rect().position+blade.art_rect().size*Vector2(.90,.50)
	check(blade.can_pick(game.world.to_local(blade.to_global(handle))),"extended grip accepts pointer")
	check(game.world._spatula.active and not room.visible,"authored spatula drives real grip")
	var starting_pose:Vector2=blade.position
	var motion:=InputEventMouseMotion.new()
	var pt:Vector2=root.get_final_transform()*host.modal.container.get_global_transform_with_canvas()*Vector2(842,535)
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
	await click(game.hud.get_node("ReturnToTruck"))
	await click(room.canvas.get_node("PrepBoard"))
	check(game.world._knife_held and not room.visible,"board hands over actual knife")
	game.world._release_knife()
	await click(game.hud.get_node("ReturnToTruck"))
	await click(room.canvas.get_node("PickPan"))
	check(not room.visible and is_instance_valid(game.world.pan),"skillet opens working hob")
	check(not game.session.heating,"empty pan stays off")
	game._take_ingredient(game._definition("potato"))
	game.world.drop_into_pan()
	await wait_s(.9)
	game._change_heat("medium")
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
		var pixels: Image = art.texture(id).get_image()
		var mouth: Array = art.parts()[id].nozzle_uv
		var tip := Vector2i(Vector2(mouth[0], mouth[1]) * Vector2(pixels.get_size()))
		check(pixels.get_pixelv(tip).a > .30, id + " dispenses at its painted mouth")
	check(art.texture("toothpaste").get_width() > 3 * art.texture("toothpaste").get_height(), "tube bounds exclude distant shelf dust")
	check(art.texture("toilet_paper").get_width() > art.texture("toilet_paper").get_height(), "roll has a tight landscape footprint")
	var faucet = game.world.pan.faucet_art
	check(faucet.hits_handle(Vector2(118,632)) and faucet.hits_handle(Vector2(209,632)), "each painted knob can open the same faucet")
	check(not faucet.hits_handle(Vector2(163,603)), "bare counter cannot turn the faucet")
	check(game.world._knife_visual.hits(game.world._knife_visual.GRIP, true), "knife handle paint accepts the hand")
	check(not game.world._knife_visual.hits(Vector2(-79,26)), "transparent knife corner leaves the board interactive")
	print("RESULT ",checks," ",fails)
	var f:=FileAccess.open(out+"result-"+lang+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":fails}))
	f.close()
	get_tree().quit(0 if fails.is_empty() else 1)


