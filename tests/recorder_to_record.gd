extends SceneTree

const Host = preload("res://scripts/rebuild/final_playable.gd")
var host
var errors: Array[String] = []
var out := ""
var english := false
var checks:=0
var takes:Dictionary={}

func _initialize()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
		if arg=="--english":english=true
	if out.is_empty() or not OS.get_user_data_dir().contains("workshop-qa") or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,what:String) -> bool:
	checks+=1
	if not ok:errors.append(what);push_error(what)
	return ok

func wait_for(seconds:float=.20) -> void:
	await create_timer(seconds).timeout

# Deliver each recorded contact before the next frame so window input accumulation
# cannot merge an approach from the side with the movement over the pocket.
func send_input(event:InputEvent)->void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func click_at(at:Vector2) -> void:
	var point:=root.get_final_transform()*at
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	motion.global_position=point
	send_input(motion)
	# Let the embedded viewport resolve the hovered control before pressing it.
	await process_frame
	for pressed:bool in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
		send_input(e)
		await process_frame
	await wait_for()

func key(code:Key,unicode:int=0) -> void:
	for pressed:bool in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code;event.physical_keycode=code;event.unicode=unicode;event.pressed=pressed
		send_input(event)
		await process_frame

func picture(name:String)->void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))

func finish()->void:
	var result:={"checks":checks,"errors":errors,"takes":takes,"driver":AudioServer.get_driver_name()}
	print("FIELD_TO_RECORD ",JSON.stringify(result))
	var log:=FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE)
	log.store_string(JSON.stringify(result,"  "))
	log.close()
	host.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)

func take(day:int,place:String,detail:String,voice:String="",aim:Vector2=Vector2(800,400))->bool:
	var journey=host.campaign.journey
	journey.state.day=day
	host.core.state.minute=780
	journey.state.minute=780
	if not voice.is_empty():
		host.core.state.location=place
		host._world()
	elif place=="post_office":
		host._post_office_room(int(detail=="paper"))
	else:
		host._shop_room(place)
	await wait_for(.7)
	var road=host._street_road if not voice.is_empty() else null
	if is_instance_valid(road):
		var sources=road.field_sound.sources.filter(func(s):return s.id==voice)
		if not check(sources.size()==1,"scene has "+voice):return false
		var source:Dictionary=sources[0]
		host.walker.cancel()
		host.walker.foot=Vector2(source.at.x,872)
		host.walker.target=host.walker.foot
		await wait_for(.48)
		aim=road.world.get_global_transform()*source.at
	host._recorder()
	await process_frame
	if not check(is_instance_valid(host.modal) and host.modal.name=="FieldRecorder","recorder opens in "+place):return false
	var rec=host.modal
	if root.focus_exited.is_connected(rec._focus_lost):root.focus_exited.disconnect(rec._focus_lost)
	rec.aim_point=aim
	if takes.is_empty():
		for gesture:String in rec.details.GESTURES:
			for event:Array in rec.details.GESTURES[gesture]:
				var sound=rec.details._stream(event[0])
				check(sound!=null and sound.get_length()>0,"packed source "+event[0])
		check(rec.details._stream(rec.details.DISC).get_length()>12,"music phrase in bounds")
	if detail=="disc":
		check(rec.details._nearby(null,Vector2(1220,250))=="sleeve","no musical phrase away from turntable")
	if is_instance_valid(road):
		check(rec.details._nearby(road,rec._world_aim())==detail,"correct source at "+voice)
		var level:float=rec.details.target_gain
		rec.details._nearby(road,rec._world_aim()+Vector2(1010,0))
		check(rec.details.target_gain<level*.5,"direction attenuates "+voice)
		var old_time=road.display_minute
		road.display_minute=1250
		host.core.state.minute=1250
		journey.state.minute=1250
		check(rec.details._nearby(road,rec._world_aim())!=detail,"no closed shop or late gathering at "+voice)
		road.display_minute=old_time
		host.core.state.minute=780
		journey.state.minute=780
	await key(KEY_R)
	if not check(rec.recording,"R starts "+detail):return false
	await wait_for(1.1)
	print("CAPTURE ",day," ",place," ",rec.details.current," ",rec.details.captured," ",rec.location_caption)
	if detail in ["disc","chess","board"]:await picture(detail)
	await wait_for(3.95 if detail=="disc" else 1.1)
	if detail=="disc":check(not rec.details.playing,"piano phrase resolves and rests before next pass")
	await key(KEY_R)
	if not check(not rec.recording and FileAccess.file_exists(rec.last_path),"R stores "+detail):return false
	var info:Dictionary=rec._metadata(rec.last_path)
	var wav:=AudioStreamWAV.load_from_file(rec.last_path)
	if not check(wav!=null and wav.stereo and wav.get_length()>.8,"stereo WAV "+detail):return false
	var data:=wav.data
	var peak:=0
	for n in range(0,data.size(),2):peak=maxi(peak,absi(data.decode_s16(n)))
	check(peak>0 and peak<32767,"audible non-clipped "+detail)
	check(info.get("field_details",[])==[detail],"only expected detail stored for "+place+" "+detail)
	check(rec.library.get_item_text(0).contains(rec.details.label_for(info,rec.locale)),"local recording list caption "+detail)
	wav.save_to_wav(out.path_join(detail+".wav"))
	takes[detail]={"day":day,"id":"field_"+rec.last_path.get_file(),"peak":peak,"meta":info}
	await key(KEY_P)
	await wait_for(.42)
	check(rec.playback.playing and not rec.details.playing,"playback suspends local details "+detail)
	rec.request_close()
	await wait_for(.46)
	check(not is_instance_valid(host.modal) and not host.sound.recorder_focus,"focus restored after "+detail)
	return true

func run()->void:
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.core.new_game()
	var journey=host.campaign.journey
	journey.new_journey()
	journey.state.intro_seen=true
	host.preferences.values.language="en" if english else "zh"
	for item:Array in [[1,"post_office","stamp"],[1,"post_office","paper"],[1,"chess_stall","chess","chess"],[2,"food_truck","board","food_truck"],[3,"bookstore","book"],[4,"tarot_shop","cards"],[5,"record_store","sleeve"],[5,"record_store","disc","",Vector2(192,798)]]:
		if not await take(item[0],item[1],item[2],item[3] if item.size()>3 else "",item[4] if item.size()>4 else Vector2(800,400)):
			await finish()
			return
	var music=host.stage.find_child("RecordWorktable",true,false)
	if not check(music!=null,"day five has a record player"):await finish();return
	await click_at(music.get_global_rect().get_center())
	if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","click turntable to arrange the takes"):await finish();return
	var studio=host.modal.desk
	check(studio.sample_items.size()==3+takes.size(),"all and only completed recordings appear")
	check(studio.sample_items[studio.samples.selected].id==takes.disc.id,"newest recording ready to use")
	var second:=-1
	for i in studio.sample_items.size():
		if studio.sample_items[i].id==takes.chess.id:second=i
	if not check(second>=0,"day one still available on day five"):await finish();return
	check(studio.sample_items[second].name.contains("Stones" if english else "棋子"),"localised unnamed field sample")
	await studio.audition_sample()
	check(studio.player.playing and studio.player.stream!=null,"audition captured record shop sample")
	studio.add_sample()
	studio.samples.select(second)
	studio.track.select(1)
	studio.timeline.playhead=.55
	studio.add_sample()
	var mix=await studio.model.mix_async()
	check(mix!=null and studio.model.clips.size()==2 and mix.get_length()>4.0,"two field tapes mixed")
	if mix!=null:
		mix.save_to_wav(out.path_join("field-mix.wav"))
		studio.model.muted[1]=true
		var solo=await studio.model.mix_async()
		check(solo!=null and solo.data!=mix.data,"chess actually contributes to rendered mix")
		studio.model.muted[1]=false
	await picture("field-tapes")
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	await finish()
