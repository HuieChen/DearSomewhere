extends SceneTree
## Set an isolated day at the door. No simulated clicks or forced recipe state.
var host
var out := OS.get_environment("SHOP_QA_DIR")
var lang := OS.get_environment("SHOP_QA_LANG")
var day := int(OS.get_environment("SHOP_QA_DAYS"))
var last := ""
var shot_count := 0
var latest := ""
var stable := 0
var timeline: FileAccess
var logtime := 0
var mix:=AudioEffectCapture.new()
var previous_count:=0
var audio_due:=0
var audio_tag:=""

func _initialize() -> void:
	if day < 1 or day > 5 or out.is_empty() or lang not in ["zh","en"] or "--final-save=user://qa/shops.json" not in OS.get_cmdline_user_args():
		quit(2)
		return
	var patch := OS.get_environment("SHOP_QA_PATCH")
	if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
		quit(3)
		return
	timeline = FileAccess.open(out+"/track.jsonl", FileAccess.WRITE)
	if not timeline:
		quit(4)
		return
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	host = current_scene
	host.allow_display_changes=false
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(960,540) if OS.get_environment("SHOP_QA_LARGE")!="1" else Vector2i(1280,720)
	host.preferences.values.language=lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	host.campaign.journey.state.day=day
	var minute:int = [0,780,860,1080,690,990][day]
	host.campaign.journey.state.minute=minute
	host.core.state.minute=minute
	host.core.state.location=host.campaign._district("food_truck")
	host._world("food_truck")
	await create_timer(.3).timeout
	host.walker.foot=Vector2(float(host._shop_fronts["food_truck"].x),872)
	host._refresh_shop_fronts()
	mix.buffer_length=1.5
	AudioServer.add_bus_effect(0,mix)
	root.title="Dear Somewhere - Truck hands D%d %s"%[day,lang]
	print("TRUCK_NATIVE_READY ",day," ",lang)
	process_frame.connect(observe)

func observe() -> void:
	if not is_instance_valid(host) or not is_instance_valid(host.modal) or host.modal.name!="FoodTruckKitchen": return
	var k=host.modal.kitchen
	if not is_instance_valid(k) or not is_instance_valid(k.service): return
	var s=k.session
	var b=k.board_closeup
	var flow=k.service
	var p:String=flow.phase
	var key:String="%02d-%s"%[s.served,p]
	if p=="board": key+="-"+str(b.faces.size())+("-held" if b._armed else "-rest")
	if p=="pan": key+="-"+str(s.dish.size())+("-"+str(s.heat_level) if s.heating else "-off")+("-season" if flow.rack.visible else "")
	if p=="basket" and is_instance_valid(flow.basket): key+="-"+str(flow.basket.selected.size())
	if k.modal.visible: key+="-"+str(k._modal_kind)
	var now:=Time.get_ticks_msec()
	if p=="board" and b.faces.size()>previous_count and previous_count>0:
		audio_due=now+580
		audio_tag=key+"-"+str(now)
	previous_count=b.faces.size() if p=="board" else 0
	if audio_due>0 and now>=audio_due:
		save_mix(audio_tag)
		audio_due=0
	if audio_due==0 and mix.get_frames_available()>AudioServer.get_mix_rate()*.47:
		mix.get_buffer(mix.get_frames_available()-int(AudioServer.get_mix_rate()*.32))
	if key!=latest:
		latest=key
		stable=now
		print("TRUCK_HAND ",now," ",key)
	if key!=last and now-stable> (820 if p in ["feedback","order","pan"] else 390):
		last=key
		shot_count+=1
		if shot_count<=90:
			shot("%02d-%s"%[shot_count,key])
	if logtime>now: return
	logtime=now+140
	var data:Dictionary={"t":now,"stage":key,"served":s.served,"guest":s.current_customer.get("id",""),"missed":s.missed,"foods":[],"water":k.world.pan.water_ml}
	if p=="board":
		data.blade=str(b._blade)
		data.armed=b._armed
		data.grip=str(b.handle_point())
		data.edge=str(b._knife_pose()*b.EDGE_CENTRE)
		data.cut_profile=str(k.world.audio.last_cut_profile)
	for body in k.world._foods.get_children():
		if not body.has_meta("batch_uid") or body.is_queued_for_deletion() or body.get_meta("is_container",false):continue
		var th:Dictionary=body.get_meta("thermal",{})
		var a=body.get_node_or_null("FoodArt")
		var part:Dictionary={"id":body.get_meta("id",""),"uid":str(body.get_instance_id()),"mass":body.mass,"batch":body.get_meta("batch_uid"),"cut":body.get_meta("cut",false),"pos":str(body.position),"plated":body.get_meta("plated",false),"registered":body.get_meta("enrolled",false),"temp":th.get("core_c",0),"stir":th.get("stir_work",0)}
		if is_instance_valid(a):part.scale=str(a.scale)
		var paint:Node2D
		if p=="board" and b.faces.has(body.get_instance_id()):
			paint=b.faces[body.get_instance_id()].art
		if p=="pan" and k.pan_closeup.pieces.has(body.get_instance_id()):
			paint=k.pan_closeup.pieces[body.get_instance_id()].art
		if p=="plate" and is_instance_valid(k._plating_canvas) and k._plating_canvas._visuals.has(body.get_instance_id()):
			paint=k._plating_canvas._visuals[body.get_instance_id()].art
		if is_instance_valid(paint) and paint.has_method("volume_surfaces"):
			var widths:Array=[]
			for side in paint.volume_surfaces():
				var across:Vector2=paint.transform.basis_xform(side.b-side.a)
				var down:Vector2=paint.transform.basis_xform(side.down)
				widths.append(absf(across.normalized().cross(down)))
			part.depth=widths
		data.foods.append(part)
	timeline.store_line(JSON.stringify(data))
	timeline.flush()

func shot(key:String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"/"+key+".png")

func save_mix(tag:String) -> void:
	var frames:=mix.get_buffer(mix.get_frames_available())
	if frames.is_empty():return
	var raw:=PackedByteArray()
	raw.resize(frames.size()*2)
	for i in frames.size():
		raw.encode_s16(2*i,clampi(roundi((frames[i].x+frames[i].y)*16383),-32768,32767))
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=int(AudioServer.get_mix_rate())
	clip.data=raw
	clip.save_to_wav(out+"/"+tag+".wav")
