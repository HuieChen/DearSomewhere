extends SceneTree
const Favour = preload("res://scripts/campaign/chef_favour.gd")
const Talk = preload("res://scripts/rebuild/scene_dialogue.gd")
const Guests = preload("res://modules/restaurant/domain/truck_guests.gd")
var checks := 0
var failures: Array[String] = []
var output := ""
func _initialize() -> void: call_deferred("run")
func check(value: bool, description: String) -> void:
	checks += 1
	if not value: failures.append(description)
func frames(count := 3) -> void:
	for i in count: await process_frame
func run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): output=arg.trim_prefix("--qa-out=")
	for locale in ["zh","en"]:
		var scene := Control.new()
		root.add_child(scene)
		var small := preload("res://scripts/rebuild/authored_cast.gd").scene_figure("chef")
		small.size=Vector2(230,450); small.position=Vector2(80,180)
		scene.add_child(small)
		var dialogue := Talk.new()
		dialogue.authored_text_enabled=true
		dialogue.locale=locale
		dialogue.size=Vector2(1600,900)
		dialogue.track_scene_actors(null,small)
		scene.add_child(dialogue)
		var first_leaf: TextureRect
		var first_portrait: TextureRect
		for page in Favour.LINES.size():
			Favour.present(dialogue,page)
			if page==0:
				first_leaf=dialogue._leaf;first_portrait=dialogue._right_portrait
			check(dialogue._leaf==first_leaf and dialogue._right_portrait==first_portrait,"the same paper and portrait stay throughout the conversation")
			await frames(18)
			var words: String = dialogue._spoken.get_parsed_text()
			check(words == Favour.LINES[page][3 if locale=="en" else 2],locale+" has the selected line, page "+str(page))
			check(dialogue._right_portrait.texture==preload("res://scripts/rebuild/authored_dialogue_art.gd").texture("chef_source.jpg"),"original normal portrait remains on page "+str(page))
			check(dialogue._right_portrait.get_node("NewCardExpression").active==(page<2),"large expression follows the new-card beat")
			check(small.get_node("NewCardExpression").active==(page<2),"chibi expression follows the same beat")
			check(dialogue._choices.size()==(3 if page==Favour.LINES.size()-1 else 0),"last line offers help/chat/leave")
			check(dialogue._spoken.get_content_height()<=dialogue._spoken.size.y+1.0,"complete dialogue fits before replies: "+locale+str(page))
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(output+"/favour-"+locale+"-"+str(page)+".png")
		Favour.clear(dialogue)
		check(not small.get_node("NewCardExpression").active,"leaving clears the street expression")
		var expression=preload("res://scripts/rebuild/chef_expression.gd")
		dialogue.process_mode=Node.PROCESS_MODE_DISABLED
		dialogue.hide();small.self_modulate.a=1.0
		expression.set_drooling(small,true,true)
		var large=preload("res://scripts/rebuild/authored_dialogue_art.gd").portrait("chef_source.jpg")
		large.material=null;large.size=Vector2(500,800);large.position=Vector2(600,30)
		scene.add_child(large);expression.set_drooling(large,true)
		await frames(18)
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output+"/both-expressions-"+locale+".png")
		scene.queue_free();await frames()
		var game=preload("res://modules/restaurant/restaurant.tscn").instantiate()
		game.configure({"food_truck":true,"locale":locale,"repository_path":"user://favour/"+locale+".json"})
		root.add_child(game);await frames()
		check(game.session.customers.size()==11,"eleven residents, with Xianyu away playing")
		game._start_shift();await frames()
		for guest: Dictionary in game.session.customers:
			var id: String = guest.id
			check(Guests.PORTRAITS.has(id) and Guests.texture(id)!=null and Guests.texture(id,true)!=null,"resident has original portrait/window art: "+id)
			game.session.current_customer=guest.duplicate(true)
			game.truck_room.refresh_guest()
			check(game.truck_room.window_guest.visible and game.truck_room.window_guest.get_meta("guest_id")==id,"waiting resident at the window: "+id)
			check(game.truck_room.window_guest.texture==Guests.texture(id,true),"no generic stand-in for "+id)
		game.session.current_customer={};game.truck_room.refresh_guest()
		check(not game.truck_room.window_guest.visible,"empty queue leaves an empty window")
		game.world.audio.stop_all();game.queue_free();await frames()
	for failure in failures: push_error(failure)
	print("%s: Xianyu favour and resident service, %d checks / %d failures" % ["PASS" if failures.is_empty() else "FAIL",checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
