extends Node
## World-space sound sources. Same voices are heard, aimed at and recorded.
const ROOT:="res://assets/audio/foley/"
const KITCHEN:="res://modules/restaurant/assets/audio/recorded/"
const SHOP_VOICES := {
	"bookstore":[["book_pages","paper_unfold.wav",false,-23.0,470.0,1.0]],
	"record_store":[["record_sleeve","paper_slide.wav",false,-23.0,460.0,.7],["record_needle","res://assets/audio/snap.wav",false,-30.0,340.0,3.8]],
	"tarot_shop":[["tarot_cards","tarot/shuffle-stroke.wav",false,-24.0,440.0,1.3]],
	"food_truck":[["food_truck",KITCHEN+"simmer_sauce_02.wav",true,-17.0,650.0,0.0],["truck_pan",KITCHEN+"lid_tick_01.wav",false,-25.0,470.0,2.0]],
}
const Sea := preload("res://scripts/ui/street_sea_recording.gd")
var road:Control
var sources:Array[Dictionary]=[]
# The street inventory is fixed. Keep only its immutable recordings across
# visits, keyed by playback mode. Players, buses and effects belong to the road.
static var _samples:Dictionary={}
var focused:=false
var aim:=Vector2.ZERO
var _clock:=0.0
var _gain:=0.0
var _next_bird:=0.0
var _owned_buses:Array[String]=[]
var _rng:=RandomNumberGenerator.new()
var _covered_loops:Array[int]=[]
var _covered_at:=0

func _ready()->void:
	_rng.randomize()
	# On a return visit the road is built immediately after the outgoing
	# snapshot. Keep the positional controls live, but open compressed loops
	# after the first covered draw, before the crossfade starts. Never
	# delay an exposed street, a first split arrival or the recorder.
	if road.get_meta("covered_return",false):
		_covered_at=Time.get_ticks_usec()
	var birds:Array=preload("res://scripts/rebuild/street_bird_motion.gd").inventory(road.family,0)
	for i in range(0,birds.size(),3):
		var anchor:Vector4=birds[i].anchor
		_add("birds",Vector2(anchor.x,anchor.y)*1.5,"birds.wav",false,-21.0,1800.0,float(i)*.8+1.0)
	var trees:Array=preload("res://scripts/rebuild/street_atmosphere.gd").REGIONS.get(road.family,{}).get("trees",[])
	for i in range(0,trees.size(),3):
		var crown:Vector4=trees[i]
		_add("leaves",Vector2((crown.x+crown.z)*.75,(crown.y+crown.w)*.75),"leaves_soft_cc0.ogg",true,-25.0,1000.0,0)
	var sea_db:float={"coastal":-19.0,"postal":-30.0,"community":-36.0,"residential":-25.0}.get(road.family,-26.0)
	_add("sea",Vector2(road.world.size.x*.63,480),Sea.PATH,true,sea_db,3800.0,0)
	if is_instance_valid(road.fountain):
		_add("fountain",road.fountain.position+road.fountain.size*Vector2(.5,.82),"fountain_flow_cc0.mp3",true,-20.0,650.0,0)
	match road.family:
		"postal":
			_add("chess",Vector2(550,520)*1.5,"wood_piece.wav",false,-24.0,550.0,3.0)
			_add("post_stamp",Vector2(road.world.size.x*.376,640),"stamp_1.wav",false,-25.0,500.0,1.4)
		"community":
			_add("market",Vector2(6400,520)*1.5,"town_bed.ogg",true,-22.0,1000.0,0)
			_add("grocery_bell",Vector2(4350,500)*1.5,"bell.wav",false,-29.0,520.0,9.0)
		"residential":
			_add("lookout_wind",Vector2(4470,400)*1.5,"wind_bed.ogg",true,-21.0,1500.0,0)
			_add("tram",Vector2(6500,520)*1.5,"tram_pass.wav",false,-24.0,1350.0,8.0)
		"coastal":
			_add("shore_wind",Vector2(road.world.size.x*.75,540),"wind_bed.ogg",true,-28.0,2400.0,0)
	if not _covered_loops.is_empty():
		RenderingServer.frame_post_draw.connect(_open_street_loops,CONNECT_ONE_SHOT)
	else:_covered_at=0

func _open_street_loops()->void:
	if not is_inside_tree():return
	var elapsed:=float(Time.get_ticks_usec()-_covered_at)/1000000.0
	_covered_at=0
	for i in _covered_loops:
		var player:AudioStreamPlayer=sources[i].player
		if not is_instance_valid(player) or player.stream==null:continue
		_play_loop(player,i+1,elapsed)
	_covered_loops.clear()

static func _play_loop(player:AudioStreamPlayer,ordinal:int,elapsed:float)->void:
	player.play(fmod(float(ordinal)*.73+elapsed,maxf(.1,player.stream.get_length())))

func add_shop(place:String, entrance:Vector2, is_open:Callable)->void:
	for voice:Array in SHOP_VOICES.get(place,[]):
		_add(voice[0],entrance,voice[1],voice[2],voice[3],voice[4],voice[5],is_open)

func enable_arthur_radio()->void:
	if road.family!="postal" or sources.any(func(source:Dictionary)->bool:return source.id=="arthur_radio"):return
	_add("arthur_radio",Vector2(755,663),"res://assets/audio/afternoon.wav",true,-27.0,390.0,0.0)

# Decode a single recording per frame while the street paintings load.
# Keep positional players, loop offsets and effects local to the new street.
static func prepare_postal(tree:SceneTree)->void:
	for file:String in ["birds.wav","leaves_soft_cc0.ogg","fountain_flow_cc0.mp3","wood_piece.wav","stamp_1.wav"]:
		var loop:=file.ends_with(".ogg") or file.ends_with(".mp3")
		var key:=ROOT+file+("#loop" if loop else "")
		if _samples.has(key):continue
		await tree.process_frame
		_sample(file,loop)

static func _sample(file:String,loop:bool)->AudioStream:
	var path:=file if file.begins_with("res://") else ROOT+file
	var sample_key:=path+"#loop" if loop else path
	var stream:AudioStream=_samples.get(sample_key)
	if path == Sea.PATH and loop:
		stream = Sea.recording()
		if stream == null:return null
	elif stream==null:
		if path.begins_with(KITCHEN):
			# The restaurant ships imported audio resources in the Windows pack.
			var imported:=load(path) as AudioStream
			if imported!=null:stream=imported.duplicate() as AudioStream
		elif path.ends_with(".wav"):stream=AudioStreamWAV.load_from_file(path)
		elif path.ends_with(".mp3"):stream=AudioStreamMP3.load_from_file(path)
		else:stream=AudioStreamOggVorbis.load_from_file(path)
		if stream==null:return null
		if loop:
			if stream is AudioStreamWAV:
				stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
				stream.loop_end=int(stream.get_length()*stream.mix_rate)
			else:stream.set("loop",true)
		_samples[sample_key]=stream
	return stream

func _add(id:String,at:Vector2,file:String,loop:bool,db:float,radius:float,delay:float,is_open:Callable=Callable())->void:
	var stream:=_sample(file,loop)
	if stream==null:return
	var bus:="DearField_%s_%s"%[get_instance_id(),sources.size()]
	AudioServer.add_bus();var index:=AudioServer.bus_count-1;AudioServer.set_bus_name(index,bus);AudioServer.set_bus_send(index,"SolmereAmbience")
	var pan:=AudioEffectPanner.new();AudioServer.add_bus_effect(index,pan)
	var filter:=AudioEffectLowPassFilter.new();filter.cutoff_hz=12000;filter.resonance=.5;AudioServer.add_bus_effect(index,filter)
	_owned_buses.append(bus)
	var player:=AudioStreamPlayer.new();player.bus=bus;player.stream=stream;player.volume_db=-80;add_child(player)
	sources.append({"id":id,"at":at,"player":player,"pan":pan,"filter":filter,"base":db,"radius":radius,"loop":loop,"next":delay,"gain":0.0,"is_open":is_open,"near":false,"wait":delay})
	if loop and not is_open.is_valid():
		if _covered_at!=0 and id!="arthur_radio":_covered_loops.append(sources.size()-1)
		else:_play_loop(player,sources.size(),0.0)
func set_focus(value:bool,target:Vector2=Vector2.ZERO)->void:
	focused=value;aim=target
func _process(delta:float)->void:
	if not is_instance_valid(road.courier):return
	_clock+=delta;_gain=move_toward(_gain,1.0,delta*1.5)
	# The street remains mounted under letters, dialogue and the kitchen.
	# Keep distant air, but let the foreground own its actions. A live
	# microphone must still hear the original position and full dynamics.
	var covered:bool=not focused and road.can_walk.is_valid() and not road.can_walk.call()
	var ear:Vector2=road.courier.foot-Vector2(0,210)
	var direction:Vector2=(aim-ear).normalized()
	for source:Dictionary in sources:
		var position:Vector2=source.at
		if source.id=="tram" and source.player.playing:
			position.x+=lerpf(-950.0,950.0,clampf(source.player.get_playback_position()/maxf(.1,stream_length(source.player)),0.0,1.0))
		var offset:Vector2=position-ear
		var attenuation:=1.0/(1.0+pow(offset.length()/float(source.radius),2.5))
		var alignment:=maxf(0.0,direction.dot(offset.normalized()))
		var pickup:=lerpf(.20,1.0,pow(alignment,2)) if focused else .40
		var shop:Callable=source.is_open
		var open_now:=not shop.is_valid() or bool(shop.call())
		var near:=offset.length()<float(source.radius)*(1.52 if source.near else 1.35) and open_now
		if shop.is_valid():
			# Stepping over the threshold and back must not re-arm a page
			# turn or a needle tick which just played.
			if near and not source.near:source.next=maxf(float(source.next),_clock+float(source.wait))
			source.near=near
			# Smoothly roll off the sound through the wall as the player leaves.
			attenuation*=1.0-smoothstep(float(source.radius)*.7,float(source.radius)*2.0,offset.length())
		var desired:float=db_to_linear(float(source.base))*attenuation*pickup*_gain if open_now else 0.0
		if covered:
			desired*=.36 if source.id in ["sea","leaves","lookout_wind","shore_wind","fountain"] else 0.0
		if source.id in ["birds","market","grocery_bell","chess","post_stamp"] and (road.display_minute>=1140 or road.display_minute<360):desired=0.0
		if source.id in ["leaves","lookout_wind","shore_wind"]:
			desired*=lerpf(.45,1.15,preload("res://scripts/rebuild/street_atmosphere.gd").wind_at(road.weather_time,source.at.x/1.5))
		source.gain=lerpf(float(source.gain),desired,1.0-exp(-delta*7.0))
		var player:AudioStreamPlayer=source.player
		player.volume_db=linear_to_db(maxf(.00001,float(source.gain)))
		source.pan.pan=clampf(offset.x/1100.0,-.78,.78)
		source.filter.cutoff_hz=lerpf(1800.0,12000.0,alignment) if focused else 10000.0
		if source.id=="arthur_radio":source.filter.cutoff_hz=minf(source.filter.cutoff_hz,2700.0)
		if shop.is_valid() and source.loop:
			if not player.playing and desired>.0001:player.play()
			elif player.playing and source.gain<.00002 and desired<.00002:player.stop()
		if source.loop:continue
		if covered:
			# Defer overdue voices separately. Closing a letter should not
			# release a queued chorus, bell and passing tram on the same beat.
			if _clock+.45>=source.next:source.next=_clock+_rng.randf_range(1.2,4.2)
			continue
		if not player.playing and _clock>=source.next and (not shop.is_valid() or near):
			if not focused and source.id=="birds" and _clock<_next_bird:
				source.next=_next_bird+_rng.randf_range(.2,1.2)
				continue
			if attenuation>.06 and desired>0.00001:
				player.pitch_scale=_rng.randf_range(.96,1.04) if source.id in ["birds","chess","book_pages","food_truck"] else 1.0
				player.play()
				if source.id=="birds":_next_bird=_clock+stream_length(player)/player.pitch_scale+1.2
			var gap:=_rng.randf_range(10.0,22.0) if source.id=="birds" else _rng.randf_range(16.0,34.0)
			if shop.is_valid():gap=_rng.randf_range(8.0,16.0)
			if source.id=="tram":gap=_rng.randf_range(30.0,48.0)
			source.next=_clock+stream_length(player)+gap
func stream_length(player:AudioStreamPlayer)->float:return player.stream.get_length() if player.stream else 0.0
func strongest()->Dictionary:
	var best:Dictionary={};var gain:float=0
	for source:Dictionary in sources:
		if source.player.playing and float(source.gain)>gain:gain=source.gain;best=source
	return best
func shutdown()->void:
	if RenderingServer.frame_post_draw.is_connected(_open_street_loops):
		RenderingServer.frame_post_draw.disconnect(_open_street_loops)
	_covered_loops.clear()
	_covered_at=0
	set_process(false)
	for source:Dictionary in sources:
		var player:AudioStreamPlayer=source.player
		if is_instance_valid(player):player.stop();player.stream=null
	for bus:String in _owned_buses:
		var index:=AudioServer.get_bus_index(bus)
		if index>=0:AudioServer.remove_bus(index)
	_owned_buses.clear()
func _exit_tree()->void:shutdown()
