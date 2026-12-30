extends SceneTree
## Isolated input / sound checks. The days are staged, not a campaign replay.
const Host = preload("res://scripts/rebuild/final_playable.gd")
var game: Control
var sound: AudioFeedback
var folder := ""
var language := "zh"
var compare := false
var checks := 0
var failures: Array[String] = []
var events: Array[String] = []
var samples: Array[String] = []
var evidence := {}
var tap: AudioEffectCapture
var score_node:AudioStreamPlayer
const POSTAL_TAKE := "user_sfx/SFX_DS_PostOffice_Door_Open.wav"

func remember_cue(kind:String,file:String)->void:
	events.append(kind)
	samples.append(file)
	if kind!="postal_door":return
	var shot:AudioStreamPlayer=sound._shots.back()
	check(shot.playing and shot.bus==sound.SFX_BUS and is_equal_approx(shot.volume_db,-23.0),"postal recording plays on SFX at its authored level")

func postal_contact(label:String)->void:
	var at:=events.find("postal_door")
	check(at>=0 and events.count("postal_door")==1 and samples[at]==POSTAL_TAKE and samples.count(POSTAL_TAKE)==1,label+" uses the recorded postal door exactly once")
	check("flip" not in events and "door" not in events and "door_close" not in events,label+" adds neither page turn nor generic door")

func hear(context:String,label:String)->void:
	var deadline:=Time.get_ticks_msec()+1500
	while (sound._score_context!=context or (not context.is_empty() and (not sound.music.playing or sound.music.get_playback_position()<.1))) and Time.get_ticks_msec()<deadline:
		await process_frame
	check(sound.music==score_node and sound._score_context==context and sound._score_request()==context,label+" correct score at this location")
	check(sound.music.playing!=context.is_empty() and not sound.music.stream_paused,label+" playback state")
	if context=="playful":check(sound.music.stream==sound._guitar_stream and sound.music.get_playback_position()>=sound.GUITAR_BEAT_IN-.08,label+" enters on the guitar cue")
	evidence[label]=[sound._score_context,sound._walk_index,sound._walk_position,sound.music.get_playback_position() if sound.music.playing else -1.0]

func playback_id()->int:
	var playback:=sound.music.get_stream_playback() if sound.music.playing else null
	return playback.get_instance_id() if playback else 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
	if folder.is_empty() or not str(args).contains("--final-save=user://qa/"):
		quit(2)
		return
	language="en" if "--english" in args else "zh"
	compare="--compare-original" in args
	root.unfocusable=true
	root.size=Vector2i(960,540) if language=="en" else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr(label)

func wait_for(seconds:float) -> void:
	await create_timer(seconds,true,false,true).timeout

func settle() -> void:
	var limit:=Time.get_ticks_msec()+40000
	while game.busy and Time.get_ticks_msec()<limit:await process_frame
	check(not game.busy,"change of scene completes")
	await wait_for(.24)

func shot(label:String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,label+" screenshot")

func listen(label:String) -> void:
	var frames:=tap.get_buffer(tap.get_frames_available())
	var pcm:=PackedByteArray()
	pcm.resize(frames.size()*4)
	var peak:=0.0
	for i in frames.size():
		var frame:Vector2=frames[i]
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		pcm.encode_s16(i*4,clampi(roundi(frame.x*32767),-32768,32767))
		pcm.encode_s16(i*4+2,clampi(roundi(frame.y*32767),-32768,32767))
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=int(AudioServer.get_mix_rate())
	clip.stereo=true
	clip.data=pcm
	check(frames.size()>5000 and peak>.0001 and peak<.95,label+" audible and below clipping")
	check(clip.save_to_wav(folder.path_join(label+".wav"))==OK,label+" saved")
	evidence[label]={"events":events.duplicate(),"takes":samples.duplicate(),"peak":peak}

func start() -> void:
	events.clear()
	samples.clear()
	tap.clear_buffer()

func source(id:String) -> Dictionary:
	for item:Dictionary in game._street_road.field_sound.sources:
		if item.id==id:return item
	return {}

func day(n:int,location:String) -> void:
	var journey=game.campaign.journey
	journey.state.day=n
	journey.state.minute=825
	game.core.state.minute=825
	game.core.state.location=location
	game._world()
	await settle()
	check(game.view=="world" and int(journey.state.day)==n,"set up day "+str(n))
	print("STREET DAY ",n," ",location)

func compare_field(n:int,voice:String,kitchen:=false) -> void:
	var field=game._street_road.field_sound
	var item:=source(voice)
	check(not item.is_empty(),voice+" is attached")
	if item.is_empty():return
	game.walker.foot=Vector2(item.at.x,872)
	await wait_for(.8)
	var before:float=item.gain
	check(before>.0001,voice+" reached")
	var cue:="playful" if n==4 else "walk"
	await hear(cue,voice+"_before")
	var prior:=playback_id()
	var position:=sound.music.get_playback_position()
	if kitchen:
		await game._open_food_truck_kitchen(true)
		check(is_instance_valid(game.modal) and game.modal.name=="FoodTruckKitchen","actual kitchen entrance")
	else:
		game._map()
		check(is_instance_valid(game.modal) and game.modal.name=="MapInspection","actual map on day "+str(n))
	await wait_for(1.3)
	await hear("playful" if kitchen else cue,voice+"_behind")
	if not kitchen:check(prior!=0 and prior==playback_id() and sound.music.get_playback_position()>position,voice+" map does not restart or stop the music")
	var behind:float=item.gain
	if not compare:
		check(behind<before*.015,voice+" yields to foreground")
		if kitchen:check(not item.player.playing,"street stove retired under real kitchen")
		if not item.loop:
			item.player.stop()
			item.next=field._clock-.5
			await process_frame
			await process_frame
			check(not item.player.playing and item.next>field._clock+.45,voice+" defers a missed cue")
	if kitchen or n==4:await shot("day-"+str(n))
	if kitchen and is_instance_valid(game.modal) and game.modal.has_method("shutdown_audio_for_quit"):
		await game.modal.shutdown_audio_for_quit()
	game._close()
	await wait_for(.83)
	await hear(cue,voice+"_back")
	if kitchen:check(sound.music.get_playback_position()>=position-.08,"walk resumes after the kitchen")
	else:check(prior==playback_id(),voice+" same playback after closing map")
	var back:float=item.gain
	check(back>before*.90 and back<before*1.1,voice+" returns to street level")
	if kitchen:check(item.player.playing,"street simmer back")
	evidence[voice]={"day":n,"before":before,"behind":behind,"after":back}
	if voice=="book_pages":
		var next:float=field._clock+7.0
		item.next=next
		game.walker.foot.x+=1100
		await process_frame
		await process_frame
		game.walker.foot.x-=1100
		await process_frame
		await process_frame
		evidence["book_delay_retained"]=item.next>=next
		if not compare:check(item.next>=next,"walking back cannot replay the same page immediately")
	if kitchen:
		game._recorder()
		await wait_for(.3)
		check(field.focused and sound.recorder_focus,"microphone reached")
		if is_instance_valid(game.modal):
			game.modal.aim_point=game.modal.get_global_transform().affine_inverse()*game._street_road.world.get_global_transform()*item.at
			await wait_for(.73)
			check(item.player.playing and item.gain>before*1.3,"aimed recording keeps the original shop voice")
			game.modal.request_close()
			await wait_for(.55)
			check(not field.focused and not sound.recorder_focus,"recorder put away")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	game=Host.new()
	game.allow_display_changes=false
	root.add_child(game)
	game.preferences.values.language=language
	game.core.new_game()
	check(game.campaign.journey.new_journey(),"new isolated journey")
	game.campaign.journey.state.intro_seen=true
	sound=game.sound
	sound.cue_played.connect(remember_cue)
	score_node=sound.music
	await day(1,"post_office")
	await hear("walk","outside")
	var street:=sound.music.stream
	var track:=sound._walk_index
	var start_at:=sound.music.get_playback_position()
	var bus:=AudioServer.get_bus_index(sound.SFX_BUS)
	tap=AudioEffectCapture.new()
	tap.buffer_length=18
	AudioServer.add_bus_effect(bus,tap)
	AudioServer.set_bus_volume_db(0,-80.0)
	check(AudioServer.get_driver_name()!="Dummy","real audio driver")
	start()
	game._street_road.post_office_requested.emit()
	await settle()
	check(game.view=="post_office_room","street leads to counter")
	await wait_for(.95)
	listen("enter")
	if not compare:postal_contact("entry")
	await hear("","indoor")
	var resume:=sound._walk_position
	check(resume>=start_at-.08 and resume>0,"walk position retained at the counter")
	start()
	var exit:Node=game.stage.get_node("PostOfficeExit")
	exit.activated.emit()
	await settle()
	await wait_for(.72)
	listen("exit")
	if not compare:postal_contact("exit")
	check(game.view=="world","back on the street")
	await hear("walk","street_return")
	check(sound.music.stream==street and sound._walk_index==track and sound.music.get_playback_position()>=resume-.08,"same street piece continues from the position retained on entry")
	await compare_field(1,"book_pages")
	start()
	game._visit_map_destination("food_truck")
	await settle()
	if not compare:check(events.count("paper")==1 and "flip" not in events,"map trip has only the selected paper contact")
	evidence["travel"]=events.duplicate()
	await day(2,"food_truck")
	await compare_field(2,"food_truck",true)
	await day(3,"tarot_shop")
	await compare_field(3,"record_sleeve")
	await day(4,"chess_stall")
	await compare_field(4,"chess")
	await day(5,"residential")
	await compare_field(5,"tram")
	start()
	var still_walking:=playback_id()
	var levels:Array[float]=[]
	for take in [0,1,2,1,0,2]:
		for seed_value in 100:
			sound._rng.seed=seed_value
			if sound._rng.randi_range(0,2)==take:
				sound._rng.seed=seed_value
				break
		game._street_road.footstep.emit()
		var voice:AudioStreamPlayer=sound._shots.back()
		levels.append(voice.volume_db)
		check(samples.back()=="step_grass_%d.wav"%(take+1),"grass contact matches foot")
		await wait_for(.34)
	await wait_for(.50)
	listen("walk")
	evidence.walk.gains=levels
	check(events.count("step")==6,"six contacts")
	sound.play("door")
	var touch:AudioStreamPlayer=sound._shots.back()
	sound.set_volumes(.75,0,.85)
	events.clear()
	sound.play("stamp")
	sound.play("paper")
	evidence["muted"]={"tail":touch.playing,"leaked":events.duplicate()}
	if not compare:check(not touch.playing and events.is_empty(),"silent slider retires old tails and ignores new sounds")
	sound.set_volumes(.75,.85,.85)
	events.clear()
	sound.play("stamp")
	if not compare:check(events==["stamp"],"silent action did not use the cooldown")
	game.preferences.set_value("master",0.0)
	events.clear()
	sound.play("letter_lift")
	sound.settings_music(true)
	sound.play_water_touch(Vector2(620,460))
	if not compare:check(events.is_empty() and sound._shots.is_empty(),"no old sound on master unmute")
	game.preferences.set_value("master",.6)
	events.clear()
	sound.play_water_touch(Vector2(620,460))
	if not compare:check(events==["water"],"first lemon touch after unmute is audible")
	sound.settings_music(false)
	check(still_walking!=0 and playback_id()==still_walking and score_node==sound.music,"walking and adjusting sliders keep the same playback")
	AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
	game._street_road.field_sound.shutdown()
	sound.shutdown()
	await wait_for(.42)
	game.queue_free()
	await process_frame
	await process_frame
	FileAccess.open(folder.path_join("street-mix.json"),FileAccess.WRITE).store_string(JSON.stringify({"driver":AudioServer.get_driver_name(),"checks":checks,"failures":failures,"measures":evidence},"  "))
	print("STREET_MIX ",language," ",checks," failures=",failures)
	quit(0 if failures.is_empty() else 1)
