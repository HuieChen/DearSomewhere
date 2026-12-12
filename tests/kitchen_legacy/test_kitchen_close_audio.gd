extends SceneTree
var host
var checks:=0
var failures:Array[String]=[]
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:failures.append(message)
func run():
	root.size=Vector2i(1280,720)
	host=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	host.allow_display_changes=false
	root.add_child(host);current_scene=host
	host.core.new_game();host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	host.core.state.location="food_truck";host._world("food_truck")
	await create_timer(.4).timeout
	await host._open_food_truck_kitchen(true)
	await create_timer(.6).timeout
	var view=host.modal
	var audio=view.kitchen.world.audio
	audio.play_effect("pan")
	check(audio.effects.pan.playing,"the just-moved pan has an actual playing metal contact")
	var blocked:String=view.storage_folder+"/shifts.json.tmp"
	check(DirAccess.make_dir_recursive_absolute(blocked)==OK,"isolate a real atomic ledger write failure")
	await host._close_window_after_save()
	check(not host._window_close_pending and is_instance_valid(host.modal),"failed ledger save keeps the same kitchen open")
	check(audio.effects.pan.stream!=null,"a refused close does not retire the kitchen's reusable voices")
	check(DirAccess.remove_absolute(blocked)==OK,"the same isolated ledger path can be repaired")
	check(view.checkpoint_for_quit(),"the same kitchen checkpoints on retry")
	var count_before:int=view.result.get("served",0)
	view.process_mode=Node.PROCESS_MODE_DISABLED
	audio.play_effect("pan")
	check(audio.effects.pan.has_stream_playback(),"retirement observes a real native playback")
	await view.shutdown_audio_for_quit()
	check(not audio.has_pending_playbacks(),"audio-thread ownership retires before the quit bound")
	for player:AudioStreamPlayer in audio.loops.values()+audio.effects.values():
		check(not player.playing and player.stream==null,"only owned kitchen voices are released")
	check(view.checkpoint_for_quit() and int(view.result.get("served",0))==count_before,"retry does not add another served guest")
	for message in failures:printerr(message)
	print("KITCHEN_CLOSE_AUDIO ",checks," ",failures)
	if failures.is_empty():host._close_window_after_save.call_deferred()
	else:quit.call_deferred(1)
