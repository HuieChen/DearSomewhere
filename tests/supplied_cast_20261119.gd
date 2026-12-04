extends SceneTree
const Cast=preload("res://scripts/rebuild/supplied_character_art.gd")
const Dialogue=preload("res://scripts/rebuild/scene_dialogue.gd")
const Host=preload("res://scripts/rebuild/final_playable.gd")
const WorldCast=preload("res://scripts/rebuild/authored_cast.gd")
const CampaignArt=preload("res://scripts/campaign/campaign_art.gd")
var checks:=0
var failures:Array[String]=[]
var out:="D:/Codex-build-cache/cast-20261119/art"
func _initialize()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	run.call_deferred()
func check(value:bool,label:String)->void:
	checks+=1
	if not value:failures.append(label)
func shot(name:String)->void:
	await process_frame
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
func run()->void:
	root.unfocusable=true;root.size=Vector2i(1600,900);root.content_scale_size=Vector2i(1600,900)
	DirAccess.make_dir_recursive_absolute(out)
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Cast.MANIFEST))
	for key:String in manifest.assets:
		var entry:Dictionary=manifest.assets[key]
		check(FileAccess.get_sha256(entry.path)==entry.sha256,"unchanged source bytes "+key)
		var tex:=Cast.texture(key)
		check(tex!=null and tex.get_width()>100,"runtime texture "+key)
		check(tex.atlas.get_image().get_pixel(0,0).a<0.01,"transparent source "+key)
	check(Cast.texture("nanxing_smile").region==Cast.texture("nanxing_neutral").region and Cast.texture("nanxing_happy").region==Cast.texture("nanxing_smile").region,"expressions share exact anchor and scale")
	var back:=ColorRect.new();back.color=Color("e7dfc9");back.size=Vector2(1600,900);root.add_child(back)
	check(Cast.portrait_key("Mossner")=="supplied/mossner_portrait" and Cast.portrait_key("Monssner")=="supplied/mossner_portrait","both Mossner spellings resolve to the supplied transparent portrait")
	var opening_dialog:=Dialogue.new();opening_dialog.size=Vector2(1600,900);opening_dialog.authored_text_enabled=true;root.add_child(opening_dialog)
	opening_dialog.configure("Mossner","……",[],"courier_source.jpg","")
	await create_timer(.35).timeout
	check(is_instance_valid(opening_dialog._left_portrait) and is_instance_valid(opening_dialog._right_portrait),"Mossner and Anne both appear during their conversation")
	await shot("post_office_dialogue_clean")
	opening_dialog.queue_free();await process_frame
	for speaker:String in ["Mossner","周晓六","宇星晴","BEETMAN","南星"]:
		var dialog:=Dialogue.new();dialog.size=Vector2(1600,900);dialog.authored_text_enabled=true;root.add_child(dialog)
		dialog.configure(speaker,"……",[],"courier_source.jpg","")
		await create_timer(.35).timeout
		var original := Cast.texture(Cast.portrait_key(speaker))
		check(dialog._right_portrait.texture==original,"dialogue uses the complete supplied portrait: "+speaker)
		check(dialog._right_portrait.get_rect().end.y>dialog._leaf.position.y,"portrait extends behind the paper: "+speaker)
		check(dialog._right_portrait.material==null,"original colors retained "+speaker)
		await shot(Cast.PORTRAITS[speaker])
		dialog.set_line("Anne","……");await create_timer(.2).timeout
		check(dialog._right_portrait.texture==original,"listener retains the original portrait for player reply "+speaker)
		dialog.queue_free();await process_frame
	var bindings:Dictionary=CampaignArt.get_binding("portraits",{})
	for speaker:String in ["咸鱼","cici","冥冥","Arthur","Rae","Maya","Theo","Xanni"]:
		var dialog:=Dialogue.new()
		dialog.size=Vector2(1600,900);dialog.authored_text_enabled=true
		root.add_child(dialog)
		dialog.configure(speaker,"……",[],"courier_source.jpg",str(bindings.get(speaker,"")))
		await create_timer(.32).timeout
		var anne:TextureRect=dialog._left_portrait
		var villager:TextureRect=dialog._right_portrait
		check(is_instance_valid(villager) and villager.position.x>dialog._leaf.get_rect().get_center().x,"authored portrait stands at the right: "+speaker)
		if is_instance_valid(villager):
			check(anne.get_index()<dialog._leaf.get_index() and villager.get_index()<dialog._leaf.get_index(),"both portraits are drawn behind the paper: "+speaker)
		await shot("dialogue_"+speaker)
		dialog.queue_free();await process_frame
	for id:String in WorldCast.RESIDENTS:
		var height:float=WorldCast.RESIDENTS[id].height
		check(height<WorldCast.COURIER_WORLD_HEIGHT if id=="community" else height>WorldCast.COURIER_WORLD_HEIGHT,"world height order for "+id)
	back.queue_free();await process_frame
	var host:=Host.new();host.size=Vector2(1600,900);root.add_child(host)
	host.core.save_path="user://qa/cast-20261119/legacy.json"
	host.campaign.journey.path="user://qa/cast-20261119/journey.json"
	host.campaign.journey.new_journey()
	for event:Dictionary in host.campaign.journey.catalog.events:
		for index:int in event.steps.size():
			var step:Dictionary=event.steps[index]
			if not str(step.get("speaker","")) in ["周晓六","宇星晴"]:continue
			for id:String in host.campaign.journey.state.events:host.campaign.journey.state.events[id].done=true
			host.campaign.journey.state.day=event.day;host.campaign.journey.state.selected=event.id
			host.campaign.journey.state.events[event.id]={"step":index,"done":false,"work":{},"choices":{}}
			host.core.state.location=step.place;host._world(step.place)
			check(is_instance_valid(host.campaign.supplied_actor),"story encounter shows chibi "+str(step.speaker))
			await shot("world_"+Cast.CHIBIS[step.speaker])
			break
	for pair:Array in [["mayor","nanxing_world"],["returned_mayor","nanxing_neutral"],["dog_gift","nanxing_happy"]]:
		for id:String in host.campaign.journey.state.events:host.campaign.journey.state.events[id].done=true
		var event:Dictionary=host.campaign.journey.event(pair[0])
		host.campaign.journey.state.day=event.day;host.campaign.journey.state.selected=event.id
		host.campaign.journey.state.events[event.id]={"step":0,"done":false,"work":{},"choices":{}}
		host.core.state.location="community_center";host._world("community_center")
		if pair[1]=="nanxing_world":
			check(host.campaign.supplied_actor.texture is ImageTexture,"the mayor uses the dedicated world drawing")
		else:
			check(host.campaign.supplied_actor.texture==Cast.texture(pair[1]),"Nanxing story expression "+pair[0])
		check(host.campaign.supplied_actor.size.y>host.walker.actor_height,"Nanxing's world sprite is taller than Anne")
		await shot("world_"+pair[1])
	# Inspect the supplied street art outside a timed story beat. Siri is absent
	# at some late-day milestones by design, even though the sprite is registered.
	host.campaign.journey.state.clear()
	host.core.state.location="food_truck";host._world("food_truck");await create_timer(.35).timeout
	check(is_instance_valid(host._street_road.world.find_child("BEETMAN",true,false)),"BEETMAN is at the canned-food stall")
	check(is_instance_valid(host._street_road.world.find_child("Siri",true,false)),"raccoon is at the canned-food stall")
	await shot("canned_food_stall_cast")
	host.core.state.minute=720
	host.core.state.location="community_center"
	host._world("grocery")
	# This fixture jumps between districts without using the map. Place Anne
	# beside the grocer so the routed click tests the encounter, not a long walk
	# from the previous food-truck screenshot location.
	await process_frame
	var grocer:Control=host._street_road.world.get_node("Resident_grocer/TalkToChef")
	var grocer_world:Vector2=host._street_road.world.get_global_transform().affine_inverse()*grocer.get_global_rect().get_center()
	host.walker.cancel()
	host.walker.foot=Vector2(grocer_world.x+160,872)
	await process_frame
	var at:=grocer.get_global_rect().get_center()
	for down:bool in [true,false]:
		var click:=InputEventMouseButton.new()
		click.position=at
		click.global_position=at
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=down
		root.push_input(click,true)
		await process_frame
	var grocery_deadline:=Time.get_ticks_msec()+10000
	while not is_instance_valid(host.modal) and Time.get_ticks_msec()<grocery_deadline:
		await create_timer(.05).timeout
	await create_timer(.55).timeout
	var grocery_dialogue=host.modal
	check(grocery_dialogue is Dialogue,"grocery encounter uses the ordinary dialogue renderer")
	if grocery_dialogue is Dialogue:
		var leaf:AtlasTexture=grocery_dialogue._leaf.texture
		check(leaf.region==Rect2(90,192,2624,745),"grocery uses the original stacked leaf crop")
		check(grocery_dialogue._left_portrait.get_rect().is_equal_approx(Rect2(60,278,420,1040)),"Anne's original dialogue slot")
		var grocer_rect:Rect2=grocery_dialogue._right_portrait.get_rect()
		check(grocer_rect.is_equal_approx(Rect2(1005,270,560,1040)),"the grocer's original dialogue slot, measured "+str(grocer_rect))
		check(is_instance_valid(host.tutorial_card) and not host.tutorial_card.visible,"world note stays out of the original composition")
		await shot("original_grocery_dialogue")
		host._close()
		check(host.tutorial_card.visible,"closing the dialogue restores the world note")
	host._post_office_room(0);await create_timer(.35).timeout
	check(not is_instance_valid(host.stage.find_child("MossnerPostalActor",true,false)),"Mossner is not placed on the post-office desk")
	await shot("post_office_mossner")
	host.queue_free();await process_frame
	var receipt:={"checks":checks,"failures":failures,"method":"exact source hashes, live dialogue renderer, isolated production campaign encounters"}
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(receipt))
	print("SUPPLIED_CAST_20261119 ",JSON.stringify(receipt))
	quit(0 if failures.is_empty() else 1)
