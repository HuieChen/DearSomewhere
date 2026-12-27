extends Node

const ROOT := "res://extensions/collage_letter/assets/open_pack/audio/"
var muted := false
var bank: Dictionary = {}
var pool: Array[AudioStreamPlayer] = []
var cooldown: Dictionary = {}
var ages: Dictionary = {}
var durations: Dictionary = {}
var recent_playbacks: Array[WeakRef] = []
var cursor := 0
var last_clip := ""
var last_page := 0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	for i in 10:
		var voice := AudioStreamPlayer.new()
		voice.bus=_effects_bus()
		add_child(voice);pool.append(voice)

# A seated player should not have to open every writing, wax, ocean and
# typewriter recording first. The bottle can still supply its own cork clips.
func _clip(key:String)->AudioStream:
	if not bank.has(key):
		var file:=key+".ogg"
		match key:
			"paper","strokes","rustle","scissors","stamp","tear","match","tape":file=key+".mp3"
			"ocean":file="ocean-waves.ogg"
			"cork_pop":file="cork-pop.wav"
			"cork_close":file="cork-close.wav"
			_:
				if key.begins_with("typewriter"):file=key+".wav"
		var path:="res://art/town_sound_cc0/fire.wav" if key=="wick" else ROOT+file
		var sample:=load(path) as AudioStream if ResourceLoader.exists(path) else null
		if not sample:return null
		bank[key]=sample
	return bank[key]

func _process(delta: float) -> void:
	for voice in pool:
		if voice.playing:
			ages[voice] = ages.get(voice,0.0)+delta
			var remaining: float=durations.get(voice,0.3)-ages[voice]
			voice.volume_db=float(voice.get_meta("gain_db",-16.0))+linear_to_db(clampf(remaining/0.035,0.001,1.0))
			if ages[voice] > durations.get(voice,0.3): voice.stop()

func play(event: String, strength: float = 1.0) -> void:
	if muted: return
	var now := Time.get_ticks_msec()
	var gap:int={"KNIFE_SLICE":145,"GLUE_BRUSH":150,"PENCIL_DRAW":100}.get(event,75)
	if now-int(cooldown.get(event,-10000))<gap:return
	cooldown[event]=now
	var clip := "rustle"
	var duration := 0.27
	var offset := 0.0
	match event:
		"SEA_WAVE":clip="ocean";duration=4.0
		"PAGE_TURN":
			var take := rng.randi_range(1,3)
			if take == last_page:take = take % 3 + 1
			last_page = take
			clip = "page_%d" % take
			if not bank.has(clip):
				bank[clip] = load("res://assets/audio/foley/user_sfx/SFX_DS_Book_Page_Turn_%02d.wav" % take)
			duration = .25
			strength *= .52
		"GLUE_BRUSH":clip="strokes";offset=rng.randf_range(.42,.69);duration=.16
		"TOOL_PICK":clip="click2";duration=0.18
		"TYPE_KEY": clip="typewriter"+str([2,4][rng.randi_range(0,1)]);duration=0.32;offset=0.025
		"CORK_OPEN": clip="cork_pop";duration=0.60
		"CORK_CLOSE": clip="cork_close";duration=0.49
		"CORK_DROP": clip="cork_close";duration=0.22;offset=0.1
		"KNIFE_SLICE":
			clip="scissors";offset=rng.randf_range(1.27,1.30);duration=.17
		"PAPER_CUT": clip="tear";duration=0.21;offset=0.2
		"TAPE_TEAR": clip="tape";offset=2.1;duration=0.65
		"TAPE_PULL": clip="tape";offset=0.25;duration=0.8
		"BRUSH_DRAW": clip="strokes";offset=rng.randf_range(0.1,0.5);duration=0.32
		"PENCIL_DRAW": clip="pencil";offset=rng.randf_range(0.1,0.7);duration=0.3
		"WRITE_INK": clip="pencil";offset=rng.randf_range(0.12,0.72);duration=0.24
		"FOLD_LIFT":clip="paper";offset=11.80;duration=.23;strength*=.68
		"PAPER_FOLD":clip="rustle";offset=.22;duration=.33
		"PAPER_PRESS":clip="paper";offset=9.065;duration=.18;strength*=.55
		"STAMP_PRESS", "STAMP_RELEASE", "TAPE_STICK": clip="stamp";duration=0.22
		"MATCH_STRIKE": clip="match";duration=0.48
		# The wick catches once. A candle should not keep crackling like a stove.
		"FIRE_LOOP": clip="wick";offset=.13;duration=.49;strength*=.56
		"WAX_PELLETS", "DIALOGUE_ADVANCE", "MAIL_DROP": clip="click"+str(rng.randi_range(1,5));duration=0.3
		"WAX_POUR": clip="rustle";duration=0.24
		_: offset=rng.randf_range(0.1,2.0)
	var voice := pool[cursor]
	cursor=(cursor+1)%pool.size()
	voice.stop();voice.stream=_clip(clip)
	if not voice.stream:return
	var physical:=event!="DIALOGUE_ADVANCE"
	voice.bus=_effects_bus(physical)
	if physical and has_node("/root/WorldSound"): get_node("/root/WorldSound").note_sound("fire" if event in ["MATCH_STRIKE","FIRE_LOOP"] else "paper")
	voice.pitch_scale=rng.randf_range(0.96,1.04)
	last_clip=clip
	# The hosted desk shares the game's effects slider and transient compressor.
	# Its close recordings used to bypass both at -5 dB, far above desk foley.
	voice.volume_db=(-11.0 if voice.bus=="SolmereFoley" else -5.0)+linear_to_db(clampf(strength,0.1,1.4))
	voice.set_meta("gain_db",voice.volume_db)
	ages[voice]=0.0;durations[voice]=duration
	var length: float = voice.stream.get_length()
	_play_voice(voice, clampf(offset,0,maxf(0,length-duration)))

# A short foley clip can stop before Godot has released it on the mixer thread.
func _play_voice(voice: AudioStreamPlayer, offset: float) -> void:
	_prune_playbacks()
	voice.play(offset)
	if voice.has_stream_playback():
		recent_playbacks.append(weakref(voice.get_stream_playback()))

func _prune_playbacks() -> void:
	for i in range(recent_playbacks.size() - 1, -1, -1):
		if recent_playbacks[i].get_ref() == null:
			recent_playbacks.remove_at(i)

func shutdown_for_quit() -> void:
	shutdown()
	var deadline := Time.get_ticks_msec() + 1000
	_prune_playbacks()
	while not recent_playbacks.is_empty() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		_prune_playbacks()
	if not recent_playbacks.is_empty():
		push_warning("Writing desk audio was still retiring at the quit deadline.")

func toggle() -> void:
	muted=not muted
	if muted:
		for voice in pool: voice.stop()

func shutdown() -> void:
	muted=true
	for voice in pool: voice.stop();voice.stream=null
	bank.clear()

func _exit_tree() -> void:
	shutdown()

func play_pen(kind: String, volume: float) -> void:
	if muted or volume<=0:return
	var clip: String="pen_write_%02d"%rng.randi_range(1,6)
	if kind=="erase":clip="pen_erase"
	elif kind=="paper_move":clip="rustle"
	elif kind=="pen_tap":clip="click2"
	var voice:=pool[cursor];cursor=(cursor+1)%pool.size();voice.stop();voice.stream=_clip(clip)
	if not voice.stream:return
	voice.bus=_effects_bus()
	voice.pitch_scale=rng.randf_range(0.94,1.06);voice.volume_db=linear_to_db(volume)+rng.randf_range(-3,0)
	if voice.bus=="SolmereFoley":voice.volume_db-=6.0
	voice.set_meta("gain_db",voice.volume_db);ages[voice]=0.0;durations[voice]=0.14 if kind!="paper_move" else 0.20;last_clip=clip;_play_voice(voice, 0.0)

func _effects_bus(physical := true) -> String:
	if AudioServer.get_bus_index("SolmereFoley")>=0:return "SolmereFoley"
	if physical and AudioServer.get_bus_index("TownWorldSoundEffects")>=0:return "TownWorldSoundEffects"
	return "SoundEffects" if AudioServer.get_bus_index("SoundEffects")>=0 else "Master"
