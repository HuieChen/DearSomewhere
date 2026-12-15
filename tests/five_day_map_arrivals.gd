extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
const Core=preload("res://scripts/rebuild/final_case_state.gd")
const Arrival=preload("res://scripts/rebuild/street_arrival.gd")
const Routes={"post_office":"post_office","chess_stall":"chess_stall","bookstore":"post_office","tarot_shop":"tarot_shop","record_store":"tarot_shop","statue":"tarot_shop","community_center":"community_center","residential":"residential","grocery":"community_center","market":"community_center","food_truck":"community_center","lookout":"lookout","bus_stop":"bus_stop"}
var game:Control
var view:SubViewport
var checks:=0
var failures:Array[String]=[]
var out:="user://qa/experience_routes/"
func _initialize():
	var isolated:=false
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--final-save=user://qa/"):isolated=true
	if not isolated:
		push_error("Pass --final-save=user://qa/<unique-run>/state.json to protect player saves")
		quit(1);return
	run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures.append(label);push_error(label)
func settle(t:float=.1):await create_timer(t).timeout;await process_frame
func click(control:Control):
	var point:=control.get_global_rect().get_center()
	if control.name=="Map_statue":point=control.get_global_rect().position+Vector2(9,10)
	var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point;view.push_input(motion,true)
	for down:bool in [true,false]:
		var event:=InputEventMouseButton.new();event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;view.push_input(event,true)
	await process_frame
func wait_arrival():
	var deadline:=Time.get_ticks_msec()+15000
	while game.busy and Time.get_ticks_msec()<deadline:await process_frame
	await process_frame
func run():
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=").trim_suffix("/")+"/"
	DirAccess.make_dir_recursive_absolute(out)
	root.unfocusable=true;Engine.max_fps=60
	view=SubViewport.new();view.size=Vector2i(1600,900);view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(view);view.notify_mouse_entered()
	game=Host.new();game.allow_display_changes=false;view.add_child(game);game.size=Vector2(1600,900)
	game.core.new_game()
	var j=game.campaign.journey
	game.preferences.set_value("language","en" if "--qa-language=en" in OS.get_cmdline_user_args() else "zh")
	for day in range(1,6):
		j.new_journey()
		j.state.day=day
		j.state.intro_seen=true
		for item in j.catalog.events:
			if int(item.day)<day and not item.get("optional",false):
				j.state.events[item.id].done=true
				j.state.events[item.id].step=item.steps.size()
		j.state.briefings={str(day):true}
		j.state.minute=j.progress_minute()
		game.core.state.location="post_office"
		game._post_office_room()
		for entry in game.PaperMap.hotspot_entries():
			var dest:String=entry[0]
			if game.view=="world" and not game.campaign.at(str(j.current_step().place)):
				game.campaign.show_tasks()
				await settle(.15)
				var route=game.modal.find_child("TasksToMap",true,false)
				if route==null:quit(2);return
				await click(route)
			else:game._map()
			await settle(.18)
			var button=game.modal.find_child("Map_"+dest,true,false)
			var old_road_id:int=game._street_road.get_instance_id() if is_instance_valid(game._street_road) else 0
			var same_street:bool=old_road_id!=0 and game._street_road.family==game._street_family(Routes[dest])
			var started:=Time.get_ticks_usec()
			await click(button)
			await wait_arrival()
			var spent:=Time.get_ticks_usec()-started
			await settle(.25)
			if game.view!="world" or is_instance_valid(game.modal):
				print("MISSED ",day," ",dest)
				quit(1)
				return
			check((game._street_road.get_instance_id()==old_road_id)==same_street,"reuse only within the same street "+dest)
			check(not game.busy and game.walker.manual_enabled,"can walk again at "+dest)
			check(game._nearest_landmark()==dest and j.state.location==dest,"save matches the actual arrival at "+dest)
			print("ARRIVAL_US ",day," ",dest," kept=",same_street," ",spent)
			var neighbour:=nearest_resident(game)
			if day==3 and dest in ["record_store","chess_stall","community_center"]:
				await RenderingServer.frame_post_draw
				view.get_texture().get_image().save_png(out+dest+".png")
			print("VISIT ",day," ",dest," ",neighbour.name," ",neighbour.gap," at=",game.campaign.at(dest))
			check((game.campaign.at(dest) or (dest=="post_office" and game._street_road.entry_ready)) and neighbour.gap>=270,"spacing "+dest)
			if dest in game.SHOP_INTERIORS:
				check(game._near_shop_front(dest),"day %d · use the door on arrival at %s"%[day,dest])
	print("MAP_ARRIVALS checks=",checks," failures=",failures)
	game.sound.shutdown()
	view.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)


static func nearest_resident(game:Control)->Dictionary:
	var x:float=game.walker.foot.x
	var gap:=INF
	var nearest:=""
	for actor in game._street_road.world.get_children():
		if not actor is Control or not actor.is_visible_in_tree() or not actor.has_meta("campaign_resident"):continue
		var ax:float
		if actor.has_method("set_daily_stop"):ax=actor.foot.x
		elif actor is TextureRect:ax=actor.get_rect().get_center().x
		else:continue
		if absf(ax-x)<gap:
			gap=absf(ax-x)
			nearest=actor.name
	for figure in game.get_tree().get_nodes_in_group("street_arrival_figure"):
		if not game._street_road.world.is_ancestor_of(figure) or not figure.is_visible_in_tree():continue
		var ax:float=(game._street_road.world.get_global_transform().affine_inverse()*(figure.get_global_transform()*(figure.size*.5))).x
		if absf(ax-x)<gap:
			gap=absf(ax-x)
			nearest=figure.name
	return {"name":nearest,"gap":gap}
