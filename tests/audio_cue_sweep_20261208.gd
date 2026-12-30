extends SceneTree
const Sound = preload("res://scripts/ui/audio_feedback.gd")
const Workshop = preload("res://extensions/collage_letter/scripts/audio_manager.gd")
const Kitchen = preload("res://modules/restaurant/world/kitchen_audio.gd")
var out := ""
var checks := 0
var failures: Array[String] = []
var readings: Array[Dictionary] = []
var capture: AudioEffectCapture
var sound: AudioFeedback
var last_sample := ""
var all_pcm := PackedByteArray()
var levels_only := false
class Stock extends RigidBody2D:
	var response := {"family":"wood"}

const DESK_EVENTS := ["FIRE_LOOP","FOLD_LIFT","PAPER_PRESS","ENVELOPE_INSERT","ENVELOPE_CLOSE","PHOTO_DROP","SEA_WAVE","PAGE_TURN","GLUE_BRUSH","TOOL_PICK","TYPE_KEY","CORK_OPEN","CORK_CLOSE","CORK_DROP","KNIFE_SLICE","PAPER_CUT","TAPE_TEAR","TAPE_PULL","BRUSH_DRAW","PENCIL_DRAW","WRITE_INK","STAMP_PRESS","STAMP_RELEASE","TAPE_STICK","MATCH_STRIKE","WAX_PELLETS","DIALOGUE_ADVANCE","MAIL_DROP","WAX_POUR","PAPER_PICK","PAPER_MOVE","PAPER_SLIDE","PAPER_FOLD"]

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--levels-only":levels_only=true
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if out.is_empty():quit(2);return
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:failures.append(label);printerr(label)

func excerpt(label: String, action: Callable, seconds: float, sample: Callable) -> void:
	await create_timer(.08).timeout
	capture.clear_buffer()
	var at: float=-1.0 if levels_only else float(all_pcm.size())/4.0/AudioServer.get_mix_rate()
	action.call()
	var selected: String=str(sample.call())
	await create_timer(minf(seconds, .42) if levels_only else seconds).timeout
	var frames := capture.get_buffer(capture.get_frames_available())
	var peak := 0.0
	var energy := 0.0
	var attack := 0.0
	var pcm := PackedByteArray()
	if not levels_only:pcm.resize(frames.size()*4)
	var attack_frames:=int(AudioServer.get_mix_rate()*.18)
	for i in frames.size():
		var value:Vector2=frames[i]
		peak=maxf(peak,maxf(absf(value.x),absf(value.y)));energy+=value.length_squared()
		if i < attack_frames:attack=peak
		if levels_only:continue
		pcm.encode_s16(i*4,clampi(roundi(value.x*32767),-32768,32767));pcm.encode_s16(i*4+2,clampi(roundi(value.y*32767),-32768,32767))
	if not levels_only:
		all_pcm.append_array(pcm)
		var gap:=PackedByteArray();gap.resize(int(AudioServer.get_mix_rate()*.18)*4);all_pcm.append_array(gap)
	check(frames.size()>5000,label+" rendered actual frames")
	check(peak>.000001,label+" produced sound")
	# Room tone also produces non-zero frames. Check for an actual attack
	# at the hand movement, before another drag can trigger the next clip.
	if label in ["workbench/PAGE_TURN","workbench/FOLD_LIFT","workbench/PAPER_PRESS","workbench/KNIFE_SLICE"]:
		check(attack>.005,label+" contact rises above room tone within 180 ms")
	check(peak<.98,label+" has sample peak headroom")
	if label in ["kitchen/tap","kitchen/bell","kitchen/stir_metal","kitchen/stir_metal_other"]:
		check(attack>.001,label+" makes contact within 180 ms")
	readings.append({"cue":label,"at_s":at,"seconds":float(frames.size())/AudioServer.get_mix_rate(),"source":selected,"attack":attack,"peak":peak,"rms":sqrt(energy/maxi(1,frames.size()*2))})
	print("CUE "+label)

func stop_contacts() -> void:
	for shot in sound._shots:
		if is_instance_valid(shot):shot.stop();shot.queue_free()
	sound._clean_shots()

func select_take(kind: String, index: int, count: int) -> void:
	# A reproducible seed selects each take through the production play() path.
	# Do not wait for random sampling to happen to cover every variant.
	for candidate in 1000:
		sound._rng.seed=candidate
		if sound._rng.randi_range(0,count-1)==index:
			sound._rng.seed=candidate
			sound._last_variant[kind]=-1
			return
	check(false,"seed for "+kind+" take "+str(index))

func kitchen_contact(kitchen:Node, id:String, stock:RigidBody2D) -> void:
	match id:
		"stock_lift": kitchen.play_stock_lift(stock)
		"stove_detent": kitchen.play_stove_detent("medium")
		"plate_contact": kitchen.play_plate_contact("drop", 1.0, -12.0)
		"basket_contact": kitchen.play_basket({"id":"carrot"},true)
		"pan_contact": kitchen._contact(id,"root",-16.0,1.0,80)
		"pan_heat": kitchen._contact(id,"heat",-16.0,1.0,80)
		"ignite": kitchen.play_burner_ignition("medium")
		_: kitchen.play_effect(id)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	check(AudioServer.get_driver_name()!="Dummy","PCM rendered by real audio driver")
	AudioServer.set_bus_volume_db(0,-80.0)
	capture=AudioEffectCapture.new();capture.buffer_length=4.0;AudioServer.add_bus_effect(0,capture)
	sound=Sound.new();sound.settings_path=out.path_join("preferences.cfg");root.add_child(sound)
	sound.cue_played.connect(func(_kind:String,file:String):last_sample=file)
	sound.set_location("post_office",600,true);sound.set_volumes(0,.85,0);sound.set_process(false)
	# Authored dialogue and selection now use the three short UI takes.
	# Sweep the actual aliases as well as the base pools and check each file.
	var routes:=Sound.POOLS.duplicate()
	routes["dialogue_turn"]=Sound.POOLS.title_hover
	routes["ui_select"]=Sound.POOLS.title_hover
	routes["tarot_settle"]=Sound.POOLS.tarot_place
	for kind in routes:
		for n in routes[kind].size():
			stop_contacts();sound._elapsed+=3.0
			last_sample=""
			select_take(kind,n,routes[kind].size())
			await excerpt("global/"+kind+"/"+str(n),func():sound.play(kind),.75,func():return last_sample)
			check(last_sample==routes[kind][n],"selected exact take "+kind+"/"+str(n))
	for place in ["post_office","residential","bus_stop"]:
		sound.set_location(place,600,place=="post_office")
		for n in 3:
			stop_contacts();sound._elapsed+=3.0
			select_take("step",n,3)
			await excerpt("footstep/"+place+"/"+str(n),func():sound.play("step"),.5,func():return last_sample)
	stop_contacts()
	var workshop=Workshop.new();root.add_child(workshop)
	for event in DESK_EVENTS:
		for voice in workshop.pool:voice.stop()
		await excerpt("workbench/"+event,func():workshop.play(event),.8,func():return workshop.last_clip)
	workshop.shutdown();workshop.queue_free()
	var kitchen=Kitchen.new();kitchen.truck_mix=true;root.add_child(kitchen)
	# Exactly the bus routing used by Restaurant._route_audio.
	for player in kitchen.effects.values()+kitchen.loops.values():player.bus=Sound.SFX_BUS
	var stock := Stock.new()
	for id in kitchen.effects:
		kitchen.stop_all()
		await excerpt("kitchen/"+id,func():kitchen_contact(kitchen,id,stock),.8,func():return kitchen.effects[id].stream.resource_path if kitchen.effects[id].stream else "")
	kitchen.stop_all()
	await excerpt("kitchen/stir_metal_other",func():kitchen.play_effect("stir_metal"),.8,func():return kitchen.effects.stir_metal.stream.resource_path)
	stock.free()
	kitchen.shutdown()
	sound.shutdown()
	var deadline:=Time.get_ticks_msec()+1500
	while (kitchen.has_pending_playbacks() or sound.has_pending_playbacks()) and Time.get_ticks_msec()<deadline:await process_frame
	check(not kitchen.has_pending_playbacks() and not sound.has_pending_playbacks(),"voices released")
	kitchen.queue_free();sound.queue_free()
	await process_frame;await process_frame
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	if not levels_only:
		var wav:=AudioStreamWAV.new();wav.mix_rate=int(AudioServer.get_mix_rate());wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.stereo=true;wav.data=all_pcm
		check(wav.save_to_wav(out.path_join("runtime-cue-excerpts.wav"))==OK,"indexed excerpt reel saved")
	var result:={"levels_only":levels_only,"checks":checks,"failures":failures,"readings":readings,"method":"Isolated real engine cue excerpts at game effects gain .85. Excerpts may omit tails; not a full gameplay playthrough.","subjective_listening":"pending; no audio input available"}
	FileAccess.open(out.path_join("verified.json"),FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
	print("AUDIO_CUE_SWEEP checks=%d failures=%d"%[checks,failures.size()]);quit(0 if failures.is_empty() else 1)
