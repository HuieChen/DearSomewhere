extends SceneTree

var game: Control
var failures: Array[String] = []
var checks := 0
var out := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/") or out.is_empty():
		quit(1)
		return
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:failures.append(label)

func source(id:String) -> Dictionary:
	for voice:Dictionary in game._street_road.field_sound.sources:
		if voice.id==id:return voice
	return {}

func enter(location:String,minute:int) -> void:
	game.core.state.location=location
	game.core.state.minute=minute
	game._world()
	await process_frame

func run() -> void:
	root.unfocusable=true
	game=load("res://scripts/rebuild/final_playable.gd").new()
	game.allow_display_changes=false
	root.add_child(game)
	game.core.new_game()
	await enter("post_office",825)
	check(not source("post_stamp").is_empty(),"postal stamp exists")
	check(not source("book_pages").is_empty(),"bookstore pages exist")
	if not source("book_pages").is_empty():
		check(is_equal_approx(source("book_pages").at.x,game._shop_fronts.bookstore.x),"bookstore source is anchored to its door")
	await enter("record_store",825)
	for id:String in ["record_sleeve","record_needle","tarot_cards"]:
		var voice:=source(id)
		check(not voice.is_empty() and voice.player.stream!=null,id+" has a real asset")
		if not voice.is_empty():
			var index:=AudioServer.get_bus_index(voice.player.bus)
			check(AudioServer.get_bus_send(index)=="SolmereAmbience",id+" routed into the recorder")
	await enter("food_truck",825)
	var stove:=source("food_truck")
	check(not stove.is_empty(),"restaurant simmer sample is available in the exported pack")
	if not stove.is_empty():
		game.walker.foot=Vector2(stove.at.x,872)
		await create_timer(.85).timeout
		var near_level:float=stove.gain
		check(stove.player.playing and near_level>.006,"restaurant sounds near the serving window")
		game._recorder()
		await create_timer(.35).timeout
		var recorder=game.modal
		check(is_instance_valid(recorder),"actual field recorder mounted")
		if is_instance_valid(recorder):
			recorder.aim_point=recorder.get_global_transform().affine_inverse()*game._street_road.world.get_global_transform()*stove.at
			recorder.toggle_recording()
			await create_timer(5.5).timeout
			check(recorder.recording and recorder.stop_recording(),"actual take saved")
			var clips=recorder.saved_paths(recorder.directory)
			check(not clips.is_empty(),"take on disk")
			if not clips.is_empty():
				var take:=AudioStreamWAV.load_from_file(clips[0])
				check(take!=null and take.get_length()>1.0,"saved take contains audio")
				DirAccess.copy_absolute(ProjectSettings.globalize_path(clips[0]),out.path_join("food-truck-take.wav"))
			recorder.request_close()
			await create_timer(.4).timeout
		game.walker.foot.x=stove.at.x-2300.0
		await create_timer(1.5).timeout
		check(stove.gain<near_level*.005 and not stove.player.playing,"walking away fades the stove")
		game.walker.foot.x=stove.at.x
		game.core.state.minute=1320
		await create_timer(.8).timeout
		check(not stove.player.playing and stove.gain<.00002,"closed truck falls quiet")
	game._street_road.field_sound.shutdown()
	game.sound.shutdown()
	game.queue_free()
	await process_frame
	print("STREET_SOUND checks=",checks," failures=",failures)
	FileAccess.open(out.path_join("street-sound.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

