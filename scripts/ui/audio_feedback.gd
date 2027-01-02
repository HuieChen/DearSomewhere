class_name AudioFeedback
extends Node
## Shared music, environment and action players for the five-day campaign.
signal cue_played(kind: String, sample: String)

const ROOT := "res://assets/audio/foley/"
const MUSIC_BUS := "SolmereMusic"
const SFX_BUS := "SolmereFoley"
const AUTHORED_SFX_BUS := "SolmereAuthoredFoley"
const FOOTSTEPS := {
	"wood": ["soft_step_wood_1.wav", "soft_step_wood_2.wav", "soft_step_wood_3.wav"],
	"grass": ["user_sfx/SFX_DS_Footstep_Grass_01.wav", "user_sfx/SFX_DS_Footstep_Grass_02.wav", "user_sfx/SFX_DS_Footstep_Grass_03.wav"],
	"concrete": ["user_sfx/SFX_DS_Footstep_Stone_01.wav", "user_sfx/SFX_DS_Footstep_Stone_02.wav", "user_sfx/SFX_DS_Footstep_Stone_03.wav"],
}
const SETTINGS_WATER := {
	true: ["user_sfx/SFX_DS_Settings_Water_Light_01.wav", "user_sfx/SFX_DS_Settings_Water_Light_02.wav"],
	false: ["user_sfx/SFX_DS_Settings_Water_Direct_01.wav", "user_sfx/SFX_DS_Settings_Water_Direct_02.wav"],
}
const AMBIENT_BUS := "SolmereAmbience"
const POOLS := {
	"cup_set":["cups/place.wav"],
	"cup_move":["cups/slide_a.wav","cups/slide_b.wav"],
	"cup_lift":["cups/lift.wav"],
	"tarot_shuffle": ["tarot/shuffle-stroke.wav"],
	"tarot_deal": ["tarot/fan-spread.wav"],
	"tarot_slide": ["tarot/slide-tight-1.wav", "tarot/slide-tight-2.wav"],
	"tarot_place": ["tarot/place-tight-1.wav", "tarot/place-tight-2.wav"],
	"chess_wood":["wood_piece.wav"],
	"chess_lift":["wood_piece.wav"],
	"chess_wood_take":["wood_piece.wav"],
	"chess_stone":["chess_stone.wav"],
	"chess_capture":["chess_gather.wav"],
	"map_close": ["user_sfx/SFX_DS_UI_Map_Fold_01.wav", "user_sfx/SFX_DS_UI_Map_Fold_02.wav"],
	"book_open": ["user_sfx/SFX_DS_Book_Open_01.wav", "user_sfx/SFX_DS_Book_Open_02.wav"],
	"book_close": ["user_sfx/SFX_DS_Book_Close_01.wav", "user_sfx/SFX_DS_Book_Close_02.wav"],
	"book_flip": ["user_sfx/SFX_DS_Book_Page_Turn_01.wav", "user_sfx/SFX_DS_Book_Page_Turn_02.wav", "user_sfx/SFX_DS_Book_Page_Turn_03.wav"],
	"postal_door": ["user_sfx/SFX_DS_PostOffice_Door_Open.wav"],
	"commit": ["user_sfx/SFX_DS_UI_Commit_01.wav", "user_sfx/SFX_DS_UI_Commit_02.wav", "user_sfx/SFX_DS_UI_Commit_03.wav"],
	"journal_clasp": ["user_sfx/SFX_DS_Book_Clasp.wav"],
	"mailbox_open": ["user_sfx/SFX_DS_MailBox_Lid_Open.wav"],
	"parcel_lid_close": ["user_sfx/SFX_DS_Parcel_Box_Lid_Close.wav"],
	"journal_cover": ["paper_1.wav"],
	"journal_turn": ["paper_1.wav", "paper_2.wav"],
	"dialogue_turn": ["stationery/touch_1.wav", "stationery/touch_2.wav"],
	"task_check": ["stationery/check_1.wav", "stationery/check_2.wav", "stationery/check_3.wav"],
	"note_write": ["stationery/check_3.wav", "stationery/check_1.wav"],
	"task_arrive": ["stationery/slip.wav", "stationery/slip_2.wav"],
	"paper_stop": ["stationery/stop_1.wav", "stationery/stop_2.wav"],
	"paper_touch": ["stationery/touch_1.wav", "stationery/touch_2.wav"],
	"brush_pass": ["stationery/brush_1.wav", "stationery/brush_2.wav", "stationery/brush_3.wav"],
	"cord_friction": ["cord_friction.wav"],
	"cord_release": ["cord_release.wav"],
	"title_hover": ["user_sfx/SFX_DS_UI_Title_Hover_01.wav", "user_sfx/SFX_DS_UI_Title_Hover_02.wav", "user_sfx/SFX_DS_UI_Title_Hover_03.wav"],
	"paper": ["user_sfx/SFX_DS_UI_Paper_01.wav", "user_sfx/SFX_DS_UI_Paper_02.wav", "user_sfx/SFX_DS_UI_Paper_03.wav"],
	"flip": ["paper_unfold.wav", "paper_2.wav"],
	"map": ["user_sfx/SFX_DS_UI_Map_Unfold_01.wav", "user_sfx/SFX_DS_UI_Map_Unfold_02.wav"],
	"snap": ["paper_slide.wav"],
	"camera": ["user_sfx/SFX_DS_Camera_Shutter_01.wav", "user_sfx/SFX_DS_Camera_Shutter_02.wav", "user_sfx/SFX_DS_Camera_Shutter_03.wav"],
	"recorder_start": ["tool_metal.wav"],
	"recorder_stop": ["wood_piece.wav"],
	"needle_land": ["wood_piece.wav"],
	"needle_lift": ["stationery/touch_1.wav"],
	"story_tape_play": ["wood_piece.wav"],
	"story_tape_pause": ["paper_1.wav"],
	"sheet_turn": ["paper_2.wav", "paper_1.wav", "paper_3.wav"],
	"letter_lift": ["paper_1.wav", "paper_2.wav"],
	"letter_fold": ["paper_unfold.wav"],
	"letter_slide": ["paper_slide.wav"],
	"letter_seal": ["paper_2.wav"],
	"letter_postage": ["stamp_2.wav"],
	"letter_address": ["paper_1.wav"],
	"letter_slot": ["paper_slide.wav"],
	"letter_wood": ["wood_piece.wav"],
	"letter_return": ["paper_1.wav"],
	"repair": ["paper_slide.wav", "paper_3.wav"],
	"stamp": ["stamp_1.wav", "stamp_2.wav"],
	"deliver": ["paper_3.wav", "paper_1.wav"],
	"tool": ["tool_metal.wav", "paper_slide.wav"],
	"loupe_rest": ["wood_piece.wav"],
	"bell": ["bell.wav"],
	"door": ["door_open_soft.wav"],
	"door_close": ["door_close_soft.wav"],
	"tram": ["tram_pass.wav"],
	"birds": ["birds.wav"],
	"wood": ["wood_piece.wav"],
	"drawer": ["wood_piece.wav"],
	"cat": ["user_sfx/SFX_DS_Cat_Meow_01.wav", "user_sfx/SFX_DS_Cat_Meow_02.wav", "user_sfx/SFX_DS_Cat_Meow_03.wav"],
	"dog": ["puppy_bark_cc0.wav"],
	"water": ["water_touch_1.wav", "water_touch_2.wav", "water_touch_3.wav"]
}
# Enter on an audible swell after the long fade-in of the original surf recording.
const COVER_SURF_START := 98.0
const BEDS := ["sea_bed.ogg", "town_bed.ogg", "wind_bed.ogg", "room_bed.ogg"]
var _weather_wind:=.25
var _weather_swell:=.5
var _weather_foliage:=.2
var leaf_player:AudioStreamPlayer

const EMOTIONAL_TRACK := "res://assets/audio/ds_v2/Peace_E.wav"
var emotional_music: AudioStreamPlayer
var _emotional_owner: WeakRef
var _emotional_mix := 0.0
var _emotional_duck := 1.0
var music: AudioStreamPlayer
var ambience: AudioStreamPlayer
var muted: bool = false
var settings_path: String = "user://audio_settings.cfg"
var location_id: String = "title"
var indoors: bool = false
var minute: int = 540
var _quiet: bool = false
# The host assigns its modal before the paper or kitchen is configured.
# Read its final name and visibility when mixing, without retaining the scene.
var _surface: WeakRef
const FOCUS_SURFACES := [
	&"DailyMailDesk", &"CampaignPaper", &"ArthurRadioTuner", &"FoodTruckKitchen",
	&"KeptLetterViewer", &"AtticLetterViewer", &"GrandmaNotebook", &"CreativeWorkshop",
	&"KeptPhotoViewer"
]
var recorder_focus:=false
var _story_recording: WeakRef
var _opening_active := false
var _welcome_guitar := false
var recorder_playback:=false
var _playback_duck:=1.0
var positional_field:=false
var _rng := RandomNumberGenerator.new()
var _beds: Dictionary = {}
var _bed_gains: Dictionary = {}
var _targets: Dictionary = {}
var _town_base_gain: float = 0.0
var _streams: Dictionary = {}
var _last_variant: Dictionary = {}
var _last_played: Dictionary = {}
var _shots: Array[AudioStreamPlayer] = []
var _fading_shots: Array[AudioStreamPlayer] = []
const MAX_ACTION_VOICES := 10
const MAX_FADING_VOICES := 2
var _elapsed: float = 0.0
var _detail_after: float = 9.0
var _music_gain: float = 0.0
var _configured: bool = false
var _music_volume: float = 0.75
var _sfx_volume: float = 0.85
var _ambience_volume: float = 0.85
var menu_music:AudioStreamPlayer
var _settings_mode:=false
var _settings_feedback_mode:=false
var _last_settings_water:float=-100.0
var _last_settings_water_sample:String=""
var _menu_gain:=0.0
var _shutdown_complete:=false
var _retiring_playbacks:Array[WeakRef]=[]
const TOWN_SCORE_RATE := 1.0
const TOWN_GUITAR := "res://assets/audio/ds_v2/Guitar.wav"
const LEAVES := "leaves_soft_cc0.ogg"
var _loop_check := 0.6
var _last_position: Dictionary = {}
var _retry_at: Dictionary = {}


func _ready() -> void:
	load_settings()
	_rng.randomize()
	for bus: String in [MUSIC_BUS, SFX_BUS, AUTHORED_SFX_BUS, AMBIENT_BUS]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_add_sfx_comfort_compressor()
	emotional_music = AudioStreamPlayer.new()
	emotional_music.name = "EmotionalScore"
	emotional_music.bus = MUSIC_BUS
	emotional_music.volume_db = -80
	add_child(emotional_music)
	emotional_music.finished.connect(func():
		if _closing_score_active():emotional_music.play()
	)
	music = AudioStreamPlayer.new()
	music.bus = MUSIC_BUS
	music.pitch_scale = TOWN_SCORE_RATE
	add_child(music)
	music.volume_db = -80
	music.finished.connect(_score_finished)
	for file: String in BEDS:
		var bed := AudioStreamPlayer.new()
		bed.bus = AMBIENT_BUS
		bed.volume_db = -80
		add_child(bed)
		if _assign_loop(bed, file):
			var start := _rng.randf_range(0.0, maxf(0.0, bed.stream.get_length() - 1.0))
			if file == "sea_bed.ogg" and location_id == "title":
				start = minf(COVER_SURF_START, bed.stream.get_length() * .9)
			bed.play(start)
		_beds[file] = bed
		_bed_gains[file] = 0.0
	ambience = _beds["sea_bed.ogg"]
	set_volumes(_music_volume, _sfx_volume, _ambience_volume)
	set_location(location_id, minute, indoors)
	# The first letter can request any paper take on release. Warm the
	# same three imported sounds, without a playback, random draw or bus edit.
	for take: String in POOLS.paper:
		_stream(take)
	# Load each surface's takes before the first movement frame.
	for samples: Array in FOOTSTEPS.values():
		for file: String in samples:
			_stream(file)
	menu_music=AudioStreamPlayer.new();menu_music.bus=MUSIC_BUS;add_child(menu_music)
	menu_music.volume_db = -80
	_assign_loop(menu_music, "res://assets/audio/settings_vaporware.ogg")
	leaf_player = AudioStreamPlayer.new()
	leaf_player.bus = AMBIENT_BUS
	leaf_player.volume_db = -80
	add_child(leaf_player)
	if _assign_loop(leaf_player, LEAVES): leaf_player.play()


# A missing layer must never abort the other players' initialization.
# Only duplicate valid streams. Imported resources can also be used as one-shots.
func _assign_loop(player: AudioStreamPlayer, file: String) -> bool:
	if _elapsed < float(_retry_at.get(file, 0.0)): return false
	var source := _recording(file, file == TOWN_GUITAR) if file.begins_with("res://") else _stream(file)
	if source == null:
		if not _retry_at.has(file): push_warning("Unavailable audio layer: " + file)
		_retry_at[file] = _elapsed + 3.0
		return false
	_retry_at.erase(file)
	var loop := source.duplicate() as AudioStream
	if loop is AudioStreamWAV:
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	else:
		loop.loop = true
	player.stream = loop
	if file == "sea_bed.ogg" and loop is AudioStreamMP3:
		preload("res://scripts/ui/street_sea_recording.gd").share_loop(loop)
	return true


func _resume_loop(player: AudioStreamPlayer, file: String) -> void:
	if player.stream_paused: return
	if player.playing:
		_last_position[file] = player.get_playback_position()
		return
	if not player.stream and not _assign_loop(player, file): return
	var start := COVER_SURF_START if file == "sea_bed.ogg" and location_id == "title" else 0.0
	var pos := float(_last_position.get(file, start))
	if pos >= player.stream.get_length(): pos = 0.0
	player.volume_db = -80
	if file in _bed_gains: _bed_gains[file] = 0.0
	player.play(maxf(0.0, pos))


func _check_loops() -> void:
	# Never replay a cue, film, a resident's recording or a story score.
	if _shutdown_complete or muted or AudioServer.is_bus_mute(0): return
	if _ambience_volume > 0.0:
		for file: String in _beds:
			_resume_loop(_beds[file], file)
		if not _opening_active: _resume_loop(leaf_player, LEAVES)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_loop_check = 0.0

# Distant beds are the same gain-smoothed players used throughout Solmere.
var _closing_guitar:=0.0
var _closing_paused:=false

func hold_ending(held:bool)->void:
	if location_id!="ending_still":return
	_closing_paused=held
	if is_instance_valid(emotional_music):emotional_music.stream_paused=held
	if is_instance_valid(music):music.stream_paused=held

func score_beds(wind:float,sea:float,room:float,town:float,guitar:=0.0)->void:
	if location_id!="ending_still":return
	_closing_guitar=guitar
	_targets["wind_bed.ogg"]=db_to_linear(wind)
	_targets["sea_bed.ogg"]=db_to_linear(sea)
	_targets["room_bed.ogg"]=db_to_linear(room)
	_targets["town_bed.ogg"]=db_to_linear(town)

func set_weather(wind:float,swell:float,foliage:float)->void:
	_weather_wind=clampf(wind,0.0,1.0)
	_weather_swell=clampf(swell,0.0,1.0)
	_weather_foliage=clampf(foliage,0.0,1.0)

func settings_music(enabled:bool)->void:
	if _shutdown_complete:return
	_settings_feedback_mode=enabled
	# Settings changes its touch feedback, never the user's existing music.
	_settings_mode=false


func set_opening_active(enabled: bool) -> void:
	# The film calls this again on tree exit. Only the first release after
	# the recorded opening can queue the one-time arrival at the counter.
	if enabled:
		_welcome_guitar = false
	elif _opening_active and (location_id=="post_office_gate" or (location_id=="post_office" and indoors)):
		_welcome_guitar = true
	_opening_active = enabled
	if enabled and location_id == "title":
		for shot in _shots:
			if is_instance_valid(shot) and shot.bus == AMBIENT_BUS and shot.playing:
				var fade := shot.create_tween()
				fade.tween_property(shot, "volume_db", -80.0, .18)
				fade.tween_callback(shot.queue_free)
	_sync_score()
	# Keep the surf continuous while the opening score gives way to the desk.
	if is_instance_valid(leaf_player):
		leaf_player.stream_paused = enabled

func play_emotional(owner: Node) -> void:
	if _shutdown_complete or _opening_active or not is_instance_valid(owner):return
	if _emotional_owner and _emotional_owner.get_ref() == owner:return
	if emotional_music.stream == null:
		emotional_music.stream = _recording(EMOTIONAL_TRACK, true)
		if emotional_music.stream == null:return
	_emotional_owner = weakref(owner)
	if not emotional_music.playing:
		_emotional_mix = 0.0
		emotional_music.volume_db = -80
		emotional_music.play()

func _closing_score_active()->bool:
	var room:=_emotional_owner.get_ref() as Node if _emotional_owner else null
	return is_instance_valid(room) and room.is_inside_tree() and room.get_meta("closing_score",false) and not _shutdown_complete

func _mix_emotional(delta: float, listening: bool, solo := false) -> float:
	if not emotional_music.playing:return 0.0
	var owner := _emotional_owner.get_ref() as Node if _emotional_owner else null
	var active:bool = is_instance_valid(owner) and not owner.get_meta("closing_finished",false) and owner.is_inside_tree() and not owner.is_queued_for_deletion() and not _opening_active
	_emotional_mix = move_toward(_emotional_mix, 1.0 if active else 0.0, delta / (1.8 if active else 2.4))
	var playing_at:=emotional_music.get_playback_position()
	var remaining:=emotional_music.stream.get_length()-playing_at
	var weight := smoothstep(0.0, 1.0, _emotional_mix) * smoothstep(0.0, 3.0, remaining)
	if _closing_score_active():weight*=smoothstep(0.0,1.1,playing_at)
	var duck := 0.0 if solo or recorder_focus or (recorder_playback and _channel_open(SFX_BUS)) else (0.06 if listening else 1.0)
	_emotional_duck = lerpf(_emotional_duck, duck, 1.0 - exp(-delta * 7.0))
	emotional_music.volume_db = linear_to_db(maxf(0.0001, db_to_linear(-16.0) * weight * _emotional_duck * float(owner.get_meta("score_gain",1.0) if is_instance_valid(owner) else 1.0)))
	if not active and is_zero_approx(_emotional_mix):emotional_music.stop()
	return weight

# Peace is cut at 32-bar boundaries. A location change within the same
# musical context keeps the transport, including the ambient rests.
const WALK_CUES := ["A", "B", "D"]
const GUITAR_BEAT_IN := 16.0 * 240.0 / 85.0
var _walk_index := 0
var _score_context := ""
var _rest_left := 0.0
var _walk_position := 0.0
var _guitar_stream: AudioStream

func _score_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var imported := load(path) as AudioStream
		if imported: return imported
	return _recording(path, true)

# Clip trims before the player's Music slider. C and the kitchen already
# include the desk reduction. Avoid applying it twice.
func _score_level_db(focused: bool, camera_open: bool) -> float:
	var level := -9.0
	match _score_context:
		"walk":
			level = -12.0 if WALK_CUES[_walk_index] == "D" else -15.0
		"welcome":
			level = -15.0
		"playful":
			level = -17.0 if focused else -15.0
		"C":
			level = -15.0
		"F":
			level = -12.0
	if _quiet or camera_open or (focused and _score_context not in ["C", "playful"]):
		level -= 4.0
	return level

func _score_request() -> String:
	if _opening_active: return ""
	if location_id == "title": return "cover"
	if location_id == "ending_still": return "ending"
	var panel := _surface.get_ref() as Control if _surface else null
	if is_instance_valid(panel) and panel.is_visible_in_tree() and not panel.is_queued_for_deletion():
		match panel.name:
			&"GrandmaNotebook": return "C"
			&"FoodTruckKitchen": return "playful"
			&"ShopListeningDesk": return ""
	if _welcome_guitar and (location_id=="post_office_gate" or (location_id=="post_office" and indoors)): return "welcome"
	if indoors: return ""
	if minute >= 1020 or minute < 360: return "F"
	if location_id == "chess_stall": return "playful"
	return "walk"

func _score_finished() -> void:
	if _score_context == "welcome":
		_welcome_guitar = false
		_rest_left = 0.0
	elif _score_context == "walk":
		_walk_index = (_walk_index + 1) % WALK_CUES.size()
		_walk_position = 0.0
		_rest_left = 28.0
	elif _score_context in ["cover", "ending"]:
		_rest_left = 0.0
	else:
		# A short location cue plays once per visit.
		_rest_left = INF

func _sync_score() -> void:
	if not is_instance_valid(music) or _shutdown_complete: return
	var request := _score_request()
	if request != _score_context:
		if music.playing and _music_gain > 0.0005: return
		if _score_context == "walk" and music.playing and not music.stream_paused:
			_walk_position = music.get_playback_position()
		music.stop()
		_score_context = request
		_rest_left = 0.0
		_music_gain = 0.0
		if request == "cover":
			_walk_index = 0
			_walk_position = 0.0
	if request.is_empty() or music.playing or _rest_left > 0 or recorder_focus or _closing_paused: return
	var start := 0.0
	if request in ["cover","ending","playful","welcome"]:
		if not _guitar_stream: _guitar_stream = _score_stream(TOWN_GUITAR)
		music.stream = _guitar_stream
		if request == "playful": start = GUITAR_BEAT_IN
	else:
		var segment: String = WALK_CUES[_walk_index] if request == "walk" else request
		music.stream = _score_stream("res://assets/audio/ds_v2/Peace_%s.wav" % segment)
		if request == "walk": start = _walk_position
	if music.stream == null:
		_rest_left = 5.0
		return
	music.volume_db = -80.0
	music.play(start)

func set_location(id: String, at_minute: int = 540, inside: bool = false) -> void:
	var entering_cover := _configured and location_id != "title" and id == "title"
	var changed: bool = not _configured or id != location_id or inside != indoors
	if changed and not (location_id=="post_office_gate" and id=="post_office" and inside):
		_welcome_guitar = false
	if changed and location_id=="ending_still":
		hold_ending(false)
		_closing_guitar=0.0
	location_id = id
	indoors = inside
	positional_field=not inside and id!="title"
	_configured = true
	var levels: Dictionary = {}
	if id == "title":
		levels = {"sea_bed.ogg": -2.0, "wind_bed.ogg": -20.0}
		# The sea is already looping under the credits and the streets.
		# Fade that recording back up in place. Seeking the MP3 to the
		# opening swell again stalls the first frame of the returning cover.
		if entering_cover and ambience.stream and not ambience.playing:
			ambience.play(minf(COVER_SURF_START, ambience.stream.get_length() * .9))
	elif id == "ending_still":
		levels = {}
	elif inside:
		levels = {"room_bed.ogg": -20.0, "sea_bed.ogg": -40.0}
	else:
		match id:
			"post_office","post_office_gate": levels = {"town_bed.ogg": -32.0, "wind_bed.ogg": -35.0, "sea_bed.ogg": -20.0}
			"community_center": levels = {"town_bed.ogg": -32.0, "wind_bed.ogg": -32.0, "sea_bed.ogg": -27.0}
			"bus_stop": levels = {"town_bed.ogg": -20.0, "sea_bed.ogg": -22.0, "wind_bed.ogg": -24.0}
			"lookout": levels = {"sea_bed.ogg": -12.0, "wind_bed.ogg": -20.0}
			"residential": levels = {"town_bed.ogg": -30.0, "wind_bed.ogg": -27.0, "sea_bed.ogg": -26.0}
			"chess_stall": levels = {"town_bed.ogg": -30.0, "wind_bed.ogg": -28.0, "sea_bed.ogg": -26.0}
			"tarot_shop": levels = {"wind_bed.ogg": -35.0, "sea_bed.ogg": -20.0, "town_bed.ogg": -34.0}
			_: levels = {"wind_bed.ogg": -29.0}
	for file: String in BEDS:
		var gain: float = db_to_linear(float(levels[file])) if levels.has(file) else 0.0
		_targets[file] = gain
	_town_base_gain = float(_targets["town_bed.ogg"])
	set_time_of_day(at_minute)
	_sync_score()
	if changed:
		# Keep a gentle layer of local detail present without turning the streets
		# into a loop of obvious one-shots.
		_detail_after = _rng.randf_range(7.0, 13.0)
		if id == "title": _detail_after = 1.1
		# A location transition must not leave the previous tram/bird one-shot
		# audible indoors or in an unrelated courtyard.
		for shot: AudioStreamPlayer in _shots:
			if is_instance_valid(shot) and shot.bus == AMBIENT_BUS:
				shot.stop()
				shot.queue_free()
		_clean_shots()


func set_time_of_day(at_minute: int) -> void:
	if _shutdown_complete:return
	# Saves use cumulative minutes. Audio follows the same daily clock as the
	# street lighting without restarting players, fades or random detail timers.
	minute = posmod(at_minute, 1440)
	_targets["town_bed.ogg"] = _town_base_gain * (0.68 if minute >= 1020 else 1.0)


func set_volumes(music_level: float, effects_level: float, ambient_level: float = 0.85) -> void:
	_music_volume = _safe_volume(music_level, _music_volume)
	_sfx_volume = _safe_volume(effects_level, _sfx_volume)
	_ambience_volume = _safe_volume(ambient_level, _ambience_volume)
	for pair: Array in [[MUSIC_BUS, _music_volume], [SFX_BUS, _sfx_volume], [AUTHORED_SFX_BUS, _sfx_volume], [AMBIENT_BUS, _ambience_volume]]:
		var index: int = AudioServer.get_bus_index(pair[0])
		if index >= 0:
			# A change to a different slider must not bring the street back at
			# full level for one audio mix while a field recording is playing.
			var gain := float(pair[1]) * (_playback_duck if pair[0] == AMBIENT_BUS else 1.0)
			AudioServer.set_bus_volume_db(index, linear_to_db(maxf(gain, 0.0001)))
			AudioServer.set_bus_mute(index, muted or float(pair[1]) <= 0.0)
	# Do not bring back the tail of a door, slide or splash when the slider
	# comes back up. Persistent music and room players keep their position.
	var all_off := muted or AudioServer.is_bus_mute(0)
	if all_off or _sfx_volume <= 0.0 or _ambience_volume <= 0.0:
		for shot:AudioStreamPlayer in _shots + _fading_shots:
			if not is_instance_valid(shot) or shot.is_queued_for_deletion():continue
			var level := _ambience_volume if shot.bus == AMBIENT_BUS else _sfx_volume
			if all_off or level <= 0.0:
				shot.stop()
				shot.queue_free()
		_clean_shots()


# A real action (open the map, release a latch, move a sheet) owns its
# sound. A plain paper control gets one light contact only if the action
# did not provide one. Both slots can be connected to the same press.
var _last_action_frame:=-1
var _hover_target:WeakRef
var _hover_at:=0.0

func control_feedback(kind:String,button:BaseButton=null)->void:
	if muted or _shutdown_complete or _sfx_volume<=0.0:return
	if kind=="title_hover" and is_instance_valid(button):
		_hover_target=weakref(button)
		_hover_at=_elapsed+.14
		return
	_hover_target=null
	if kind!="paper" or _settings_feedback_mode:
		play(kind)
		return
	_button_fallback.call_deferred(Engine.get_process_frames())

# A custom control may free itself as soon as it is pressed. Queue only
# the frame and material here, never the departing node. Explicit sounds
# from the action (including the existing paper helpers) win on that frame.
func contact_button(button:BaseButton)->void:
	if muted or _shutdown_complete or _sfx_volume<=0 or _settings_feedback_mode:return
	var target:=str(button.name)
	var cue:="paper_touch"
	if target.begins_with("PackPiece") or target.begins_with("CounterWork"):cue="letter_lift"
	elif target.begins_with("AtticObject") or target.begins_with("AtticPast"):cue="journal_turn"
	elif target.begins_with("CollectedPhoto") or target.begins_with("Photo"):cue="sheet_turn"
	elif target.begins_with("Ledger") or target.begins_with("PencilRow"):cue="note_write"
	elif target.begins_with("Choice_") or target.ends_with("Bubble"):cue="ui_select"
	elif target.begins_with("LiftCup") or target in ["MixCups","ReplayCups","TakeNotebook","AcceptNotebook"]:return
	_button_fallback.call_deferred(Engine.get_process_frames(),cue)

func _button_fallback(frame:int,kind:="paper")->void:
	if _last_action_frame<frame and is_inside_tree():play(kind,-6.0 if kind=="paper" else -1.0)

func dialogue_feedback(kind:String)->void:
	if kind=="flip":play("dialogue_turn")
	elif kind=="paper":play("ui_select")
	else:play(kind)

func play(kind: String = "paper", gain_offset_db:float=0.0) -> void:
	if muted or _shutdown_complete or _sfx_volume<=0.0 or AudioServer.is_bus_mute(0):return
	var settings_cue:bool=_settings_feedback_mode and kind in ["paper","snap"]
	var feedback_key:String="settings_"+kind if settings_cue else kind
	var cooldown: float = 0.16 if kind == "step" else 0.11
	if kind in ["tool", "snap", "repair"]: cooldown = 0.22
	if kind in ["bell", "tram"]: cooldown = 2.0
	if kind=="cat":cooldown=1.2
	if kind=="dog":cooldown=1.6
	if kind=="title_hover":cooldown=.18
	if kind=="dialogue_turn":cooldown=.30
	if kind=="loupe_rest":cooldown=.35
	if kind=="paper_stop":cooldown=.72
	if kind=="paper_touch":cooldown=.23
	if kind=="brush_pass":cooldown=.42
	# The slip coalesces covered steps itself. A second visible save may
	# legitimately follow after a quick close or a change of language.
	if kind in ["task_arrive","task_check"]:cooldown=.24
	if settings_cue:cooldown=0.28
	if _elapsed - float(_last_played.get(feedback_key, -100.0)) < cooldown: return
	_last_played[feedback_key] = _elapsed
	var variants: Array
	var variant_key := kind
	if kind == "step":
		var surface: String = "wood" if indoors else ("grass" if location_id == "residential" else "concrete")
		variants = FOOTSTEPS[surface]
		variant_key = "step_" + surface
	elif kind in ["dialogue_turn", "ui_select"]:
		variants = POOLS.title_hover
	else:
		variants = POOLS.tarot_place if kind=="tarot_settle" else POOLS.get(kind, POOLS.paper)
	var index: int = _rng.randi_range(0, variants.size() - 1)
	if variants.size() > 1 and index == int(_last_variant.get(variant_key, -1)):
		index = (index + 1) % variants.size()
	_last_variant[variant_key] = index
	var gain: float = -13.0
	var file: String = variants[index]
	# Newly supplied one-shots use the effects slider without the legacy
	# transient compressor or pitch variation.
	if (kind == "step" and not indoors) or kind in ["journal_clasp", "mailbox_open", "parcel_lid_close"]:
		_spawn(kind, file, 0.0, AUTHORED_SFX_BUS)
		return
	if kind == "step": gain = -16.0
	elif kind == "bell": gain = -23.0
	elif kind in ["snap", "tool", "repair"]: gain = -18.0
	elif kind == "journal_cover": gain = -16.5
	elif kind == "journal_turn": gain = -16.0
	elif kind in ["dialogue_turn", "ui_select"]:gain=-30.0
	elif kind=="map":gain=-17.0
	elif kind=="task_arrive":gain=-17.0 if index==0 else -20.5
	elif kind in ["task_check","note_write"]:
		# Similar peaks, different pencil pressure. Match the energy of
		# the stroke, with the handwritten map note one step quieter.
		gain=-18.0
		if variants[index]=="stationery/check_2.wav":gain-=2.5
		elif variants[index]=="stationery/check_3.wav":gain-=2.0
		if kind=="note_write":gain-=2.0
	elif kind=="paper_stop":gain=-17.0 if index==0 else -20.0
	elif kind=="paper_touch":gain=-23.0
	# The wood take peaks 12 dB below the paper takes. Keep its tap just behind the paper.
	elif kind=="loupe_rest":gain=-15.0
	elif kind=="brush_pass":gain=-20.0
	elif kind == "cord_friction": gain = -15.0
	elif kind == "cord_release": gain = -16.0
	elif kind == "stamp": gain = -14.0
	elif kind in ["book_open","book_close","book_flip"]:gain=-16.0
	elif kind in ["door","postal_door"]:gain=-23.0
	elif kind == "door_close":gain=-19.0
	elif kind == "tram": gain = -25.0
	elif kind in ["water","drawer"]:gain=-22.0
	elif kind == "cat":gain=-19.0
	elif kind == "dog":gain=-17.0
	elif kind == "camera":gain=-14.0
	elif kind in ["recorder_start","recorder_stop"]:gain=-25.0
	elif kind in ["story_tape_play","story_tape_pause"]:gain=-29.0
	elif kind == "title_hover":gain=-30.0
	if settings_cue:gain=-18.0 if kind=="paper" else -22.0
	if kind.begins_with("letter_"):
		gain = -20.0
		if kind in ["letter_return","letter_address"]: gain = -25.0
		if kind in ["letter_fold","letter_postage"]: gain = -18.0
	# Compare takes within the same action. The third paper take has ~9 dB
	# more active energy than paper_1/2, but only ~2 dB more than paper_slide.
	# Preserve all source bytes and the existing distinct action levels.
	if str(variants[index])=="paper_3.wav":
		if kind in ["paper","sheet_turn","deliver"]:gain-=9.0
		elif kind=="repair":gain-=2.0
	if kind=="water":gain=_water_gain(str(variants[index]),gain)
	gain+=gain_offset_db
	# Small, repeatable mechanical contacts. Preserve the record's level
	# and its original speed rather than pitching the music with the motor.
	if kind=="needle_land":
		_spawn(kind,str(variants[index]),-15.5+gain_offset_db,SFX_BUS,.79)
	elif kind=="needle_lift":
		_spawn(kind,str(variants[index]),-24.0+gain_offset_db,SFX_BUS,1.16)
	elif kind.begins_with("cup_"):
		var level:float=-12.0 if kind=="cup_move" else -13.5
		_spawn(kind,str(variants[index]),level+gain_offset_db,SFX_BUS,1.0)
	elif kind=="chess_lift":
		_spawn(kind,str(variants[index]),-23.0+gain_offset_db,SFX_BUS,1.22)
	elif kind=="chess_wood_take":
		_spawn(kind,str(variants[index]),-15.0+gain_offset_db,SFX_BUS,.77)
	elif kind.begins_with("tarot_"):
		# The fan and the tight slides are much denser than a shuffle.
		# Keep the first contact distinct from the quieter return to the deck.
		var contact_gain := -12.0
		match kind:
			"tarot_shuffle": contact_gain = -10.0
			"tarot_deal": contact_gain = -16.0
			"tarot_slide": contact_gain = -14.0
			"tarot_settle": contact_gain = -19.0
		# The first placing take is ~5 dB denser; do not boost the quiet take.
		if str(variants[index])=="tarot/place-tight-1.wav":contact_gain-=5.0
		_spawn(kind, str(variants[index]), contact_gain + gain_offset_db, SFX_BUS, 1.0)
	else:
		_spawn(kind, str(variants[index]), gain, SFX_BUS, _rng.randf_range(0.98, 1.02) if kind=="step" else _rng.randf_range(0.97, 1.03))


func quiet_case(enabled: bool) -> void:
	_quiet = enabled


func focus_surface(surface: Control) -> void:
	_surface = weakref(surface) if is_instance_valid(surface) else null


func _working_at_table() -> bool:
	if _opening_active or location_id in ["title", "ending_still"]:return false
	var surface := _surface.get_ref() as Control if _surface else null
	return is_instance_valid(surface) and not surface.is_queued_for_deletion() \
		and surface.is_visible_in_tree() and surface.name in FOCUS_SURFACES


func toggle() -> void:
	set_muted(not muted)
	save_settings()


func set_muted(enabled: bool) -> void:
	muted = enabled
	set_volumes(_music_volume, _sfx_volume, _ambience_volume)


func get_volumes() -> Dictionary:
	return {"music": _music_volume, "effects": _sfx_volume, "ambience": _ambience_volume}


func load_settings() -> Error:
	var config := ConfigFile.new()
	var result: Error = config.load(settings_path)
	if result != OK: return result
	_music_volume = _safe_volume(config.get_value("audio", "music", 0.75), 0.75)
	_sfx_volume = _safe_volume(config.get_value("audio", "effects", 0.85), 0.85)
	_ambience_volume = _safe_volume(config.get_value("audio", "ambience", 0.85), 0.85)
	var saved_mute: Variant = config.get_value("audio", "muted", false)
	muted = saved_mute if saved_mute is bool else false
	set_volumes(_music_volume, _sfx_volume, _ambience_volume)
	return OK


func save_settings() -> Error:
	var config := ConfigFile.new()
	config.set_value("audio", "music", _music_volume)
	config.set_value("audio", "effects", _sfx_volume)
	config.set_value("audio", "ambience", _ambience_volume)
	config.set_value("audio", "muted", muted)
	return config.save(settings_path)


static func _safe_volume(value: Variant, fallback: float) -> float:
	if not value is float and not value is int: return fallback
	var number: float = float(value)
	return clampf(number, 0.0, 1.0) if is_finite(number) else fallback


func _recording(path: String, raw_first := false) -> AudioStream:
	# Some builds keep the source recording, others have only an import.
	var stream: AudioStream
	if raw_first and FileAccess.file_exists(path):
		match path.get_extension():
			"wav": stream = AudioStreamWAV.load_from_file(path)
			"mp3": stream = AudioStreamMP3.load_from_file(path)
			"ogg": stream = AudioStreamOggVorbis.load_from_file(path)
	if (not stream or stream.get_length() <= 0.0) and ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	return stream if stream and stream.get_length() > 0.0 else null


func _stream(file: String) -> AudioStream:
	if _streams.has(file): return _streams[file]
	var stream: AudioStream
	if file == "sea_bed.ogg":
		stream = _recording(ROOT + "gentle_ocean_cc0.mp3", true)
	if not stream:
		var raw := file in [LEAVES, "chess_stone.wav", "chess_gather.wav", "camera_shutter_soft.wav", "door_open_soft.wav", "door_close_soft.wav", "puppy_bark_cc0.wav", "cat_meow_cc0.mp3"]
		raw = raw or file.begins_with("cups/") or file.begins_with("soft_step_") or file.begins_with("tarot/") or file.begins_with("stationery/")
		stream = _recording(ROOT + file, raw)
	if stream: _streams[file] = stream
	return stream


func _spawn(kind: String, file: String, gain: float, bus: String, pitch: float = 1.0) -> void:
	if _shutdown_complete or muted or AudioServer.is_bus_mute(0):return
	if (_ambience_volume if bus==AMBIENT_BUS else _sfx_volume)<=0.0:return
	_clean_shots()
	var resource: AudioStream = _stream(file)
	if resource == null: return
	if _shots.size() >= MAX_ACTION_VOICES and not _make_voice_room(_voice_priority(kind,bus)):return
	var shot := AudioStreamPlayer.new()
	# Several different actions can share the same paper take on one frame.
	# Keep the first touch crisp, attenuate just the overlapping attacks.
	if bus==SFX_BUS and (file.begins_with("paper_") or file.begins_with("tarot/") or file.begins_with("stationery/")):
		var family := "cards" if file.begins_with("tarot/") else "paper"
		var overlap := 0.0
		for previous in _shots:
			if previous.get_meta("material_group","")!=family or not previous.playing:continue
			var age := _elapsed - float(previous.get_meta("contact_time"))
			var weight := 1.0 - smoothstep(.04,.32,age)
			overlap += weight * (2.0 if previous.stream==resource else 1.0)
		gain -= minf(9.0,overlap*3.0)
		shot.set_meta("contact_time",_elapsed)
		shot.set_meta("material_group",family)
	shot.set_meta("contact_priority",_voice_priority(kind,bus))
	shot.stream = resource
	shot.bus = bus
	shot.volume_db = gain
	shot.pitch_scale = pitch
	add_child(shot)
	_shots.append(shot)
	shot.finished.connect(shot.queue_free)
	shot.play()
	if bus in [SFX_BUS, AUTHORED_SFX_BUS] and kind not in ["step","title_hover"]:
		_last_action_frame=Engine.get_process_frames()
		_hover_target=null
	cue_played.emit(kind, file)

func _voice_priority(kind: String, bus: String) -> int:
	if bus==AMBIENT_BUS or kind in ["step","title_hover"]:return 0
	if kind.begins_with("letter_") or kind in ["task_check","task_arrive","sheet_turn","stamp","deliver","camera","recorder_start","recorder_stop","cord_friction","cord_release"]:return 2
	return 1

func _make_voice_room(incoming: int) -> bool:
	var victim: AudioStreamPlayer
	var lowest := incoming
	# The oldest voice wins ties. Ordinary touches never cut another touch,
	# while a new physical contact may replace the oldest contact's tail.
	for shot: AudioStreamPlayer in _shots:
		var priority := int(shot.get_meta("contact_priority",1))
		if priority < lowest or (victim==null and incoming==2 and priority==incoming):
			victim=shot;lowest=priority
	if victim==null:return false
	_shots.erase(victim)
	var fading: Array[AudioStreamPlayer] = []
	for shot: AudioStreamPlayer in _fading_shots:
		if is_instance_valid(shot) and not shot.is_queued_for_deletion():fading.append(shot)
	_fading_shots=fading
	if _fading_shots.size()>=MAX_FADING_VOICES:
		var oldest: AudioStreamPlayer = _fading_shots.pop_front()
		oldest.stop();oldest.queue_free()
	_fading_shots.append(victim)
	var tail := victim.create_tween()
	tail.tween_property(victim,"volume_db",-80.0,.025)
	tail.tween_callback(func():victim.stop();victim.queue_free())
	return true

func play_water_touch(point:Vector2,strength:float=1.0,body_contact:bool=false)->void:
	if muted or _sfx_volume<=0.0 or _shutdown_complete or AudioServer.is_bus_mute(0):return
	var value:=clampf(strength,0.1,1.0)
	if _settings_feedback_mode:
		_play_settings_water_touch(point,value,body_contact)
		return
	# Distinct close touch / lighter surface contact; original CC0 PCM remains unchanged.
	var file:="water_touch_3.wav" if body_contact or value<0.45 else ("water_touch_2.wav" if int(point.x+point.y)%2==0 else "water_touch_1.wav")
	var bus:=SFX_BUS
	var side:=0 if point.x<550.0 else (2 if point.x>1050.0 else 1)
	var pan_bus:="SolmereWater"+str(side)
	if AudioServer.get_bus_index(pan_bus)==-1:
		AudioServer.add_bus();var index:=AudioServer.bus_count-1;AudioServer.set_bus_name(index,pan_bus);AudioServer.set_bus_send(index,SFX_BUS)
		var pan:=AudioEffectPanner.new();pan.pan=float(side-1)*0.3;AudioServer.add_bus_effect(index,pan)
	bus=pan_bus
	# Keep direct water contacts quiet beside the original guitar.
	_spawn("water",file,_water_gain(file,-18.0)+linear_to_db(lerpf(0.35,1.0,value)),bus,_rng.randf_range(0.96,1.04))


func _play_settings_water_touch(point:Vector2,value:float,body_contact:bool)->void:
	# Lemon press/release and drag contacts share one clock, so a single gesture
	# does not produce several identical clicks. Direct taps stay responsive.
	var gentle:bool=body_contact or value<0.45
	var cooldown:float=0.44 if gentle else 0.24
	if _elapsed-_last_settings_water<cooldown:return
	_clean_shots()
	var water_voices:int=0
	for shot:AudioStreamPlayer in _shots:
		if shot.playing and str(shot.bus).begins_with("SolmereSettingsWater"):
			water_voices+=1
	if water_voices>=2:return
	var variants: Array = SETTINGS_WATER[gentle]
	var file:String=variants[_rng.randi_range(0,variants.size()-1)]
	if file==_last_settings_water_sample:
		file=variants[1] if file==variants[0] else variants[0]
	_last_settings_water=_elapsed
	_last_settings_water_sample=file
	var side:int=0 if point.x<550.0 else (2 if point.x>1050.0 else 1)
	var bus:String="SolmereSettingsWater"+str(side)
	if AudioServer.get_bus_index(bus)==-1:
		AudioServer.add_bus()
		var index:int=AudioServer.bus_count-1
		AudioServer.set_bus_name(index,bus)
		AudioServer.set_bus_send(index, AUTHORED_SFX_BUS)
		var pan:=AudioEffectPanner.new()
		pan.pan=float(side-1)*0.22
		AudioServer.add_bus_effect(index,pan)
	_spawn("water", file, linear_to_db(lerpf(0.35, 1.0, value)), bus)


func _water_gain(file:String,base:float)->float:
	# The supplied water recordings have the same peak but different energy.
	# Trim the shorter, denser takes so a random contact does not jump in loudness.
	match file:
		"water_touch_2.wav":return base-3.0
		"water_touch_3.wav":return base-6.0
		_:return base


func _add_sfx_comfort_compressor()->void:
	var index:=AudioServer.get_bus_index(SFX_BUS)
	if index<0:return
	for effect_index:int in AudioServer.get_bus_effect_count(index):
		if AudioServer.get_bus_effect(index,effect_index) is AudioEffectCompressor:return
	# Keep transient detail while taking the edge off stacked paper, shutter and
	# water contacts. This is a bus-level safety net, not a replacement for
	# per-sample balancing above.
	var comfort:=AudioEffectCompressor.new()
	comfort.threshold=-14.0
	comfort.ratio=2.0
	comfort.attack_us=9000.0
	comfort.release_ms=180.0
	comfort.gain=0.0
	AudioServer.add_bus_effect(index,comfort)


func _clean_shots() -> void:
	var alive: Array[AudioStreamPlayer] = []
	for shot: AudioStreamPlayer in _shots:
		if is_instance_valid(shot) and not shot.is_queued_for_deletion(): alive.append(shot)
	_shots = alive


func focus_story_recording(player: AudioStreamPlayer) -> void:
	_story_recording = weakref(player)

func _channel_open(bus: StringName) -> bool:
	var index := AudioServer.get_bus_index(bus)
	return index >= 0 and not AudioServer.is_bus_mute(index)


func _process(delta: float) -> void:
	if _shutdown_complete:return
	_loop_check -= delta
	if _loop_check <= 0.0:
		_loop_check = 0.6
		_check_loops()
	var recording := (_story_recording.get_ref() as AudioStreamPlayer) if _story_recording else null
	var story_listening := is_instance_valid(recording) and recording.is_inside_tree() and recording.playing and not recording.stream_paused
	var focused := _working_at_table()
	# The greeting card and the room share the ambience slider. Lower only
	# the background sources while the card is open, never its own output.
	if story_listening:
		story_listening = _channel_open(recording.bus)
	# A second guitar makes the six-note comparison hard to hear. Use the
	# music card mix while tuning, leaving the radio's own bus untouched.
	var surface := _surface.get_ref() as Control if _surface else null
	var radio_open := is_instance_valid(surface) and surface.name==&"ArthurRadioTuner" and _ambience_volume>0.0
	# The tuner ducks the music even when no story player exists.
	# Only the playing recording can request complete silence.
	var solo_record := story_listening and bool(recording.get_meta("solo_record",false))
	var card_playing := radio_open or (story_listening and recording.bus == AMBIENT_BUS)
	story_listening = story_listening or radio_open
	var bed_level := .5 if card_playing else (.71 if focused else 1.0)
	_elapsed += delta
	if _hover_target and _elapsed>=_hover_at:
		var target:=_hover_target.get_ref() as BaseButton
		_hover_target=null
		if is_instance_valid(target) and target.is_visible_in_tree() and target.is_hovered() and not target.disabled and not target.button_pressed:
			play("title_hover")
	for file: String in _beds:
		var current: float = float(_bed_gains[file])
		var destination: float = float(_targets.get(file, 0.0))
		if not indoors and location_id!="title":
			if file=="wind_bed.ogg":destination*=lerpf(.48,1.10,_weather_wind)
			elif file=="sea_bed.ogg":destination*=lerpf(.70,1.0,_weather_swell)
		if _opening_active:
			destination=db_to_linear(-28.0) if file=="sea_bed.ogg" else 0.0
		else:
			destination *= bed_level
		# Roughly two seconds of perceptual, click-free crossfade.
		if recorder_focus and positional_field:destination*=.28
		var fade_rate := 5.0 if location_id == "title" else 1.6
		current = lerpf(current, destination, 1.0 - exp(-delta * fade_rate))
		_bed_gains[file] = current
		(_beds[file] as AudioStreamPlayer).volume_db = linear_to_db(maxf(current, 0.0001))
	if is_instance_valid(leaf_player):
		var leaf_gain:=db_to_linear(-32.0)*_weather_foliage*lerpf(.10,1.0,_weather_wind) if not indoors and location_id not in ["title","ending_still"] else 0.0
		leaf_gain *= bed_level
		if recorder_focus:leaf_gain*=.16
		var now:=db_to_linear(leaf_player.volume_db)
		leaf_player.volume_db=linear_to_db(maxf(.0001,lerpf(now,leaf_gain,1.0-exp(-delta*4.0))))
	if not recorder_focus and not story_listening:
		_rest_left = maxf(0.0, _rest_left - delta)
	_sync_score()
	var changing := _score_context != _score_request()
	var camera_open := is_instance_valid(surface) and surface.name == &"FieldCamera"
	var target_music: float = db_to_linear(_score_level_db(focused, camera_open))
	var emotional_weight := _mix_emotional(delta, story_listening, solo_record)
	target_music *= 1.0 - emotional_weight
	if location_id=="ending_still":target_music=db_to_linear(-13.0)*_closing_guitar
	if changing or not music.playing:
		target_music = 0.0
	elif _score_context != "ending":
		var remaining := music.stream.get_length() - music.get_playback_position()
		target_music *= smoothstep(0.0, 3.5, remaining)
	if story_listening:target_music*=0.0 if solo_record else 0.06
	if recorder_focus:target_music=0.0
	var ambient_index:=AudioServer.get_bus_index(AMBIENT_BUS)
	var audible_replay := recorder_playback and _channel_open(SFX_BUS)
	var ambient_focus := .05 if audible_replay else (.50 if story_listening and not card_playing else 1.0)
	_playback_duck=lerpf(_playback_duck,ambient_focus,1.0-exp(-delta*(6.0 if story_listening or audible_replay else 3.5)))
	if ambient_index>=0:AudioServer.set_bus_volume_db(ambient_index,linear_to_db(maxf(.0001,_ambience_volume*_playback_duck)))
	_music_gain = move_toward(_music_gain,0.0,delta*db_to_linear(-12.0)/.35) if recorder_focus or changing else lerpf(_music_gain, target_music, 1.0 - exp(-delta * (8.0 if story_listening or emotional_weight > 0.0 else 1.3)))
	if music:
		if _score_context == "walk" and recorder_focus and not music.stream_paused:
			_walk_position = music.get_playback_position()
		music.stream_paused=_closing_paused or (recorder_focus and _music_gain<=0.0)
		music.volume_db=linear_to_db(maxf(_music_gain,0.0001))
	_menu_gain=lerpf(_menu_gain,db_to_linear(-15.0) if _settings_mode else 0.0,1.0-exp(-delta*3.0))
	if is_instance_valid(menu_music):
		menu_music.volume_db=linear_to_db(maxf(_menu_gain,0.0001))
		if not _settings_mode and _menu_gain<0.0002:menu_music.stop()
	_detail_after -= delta
	if _detail_after <= 0.0:
		if location_id == "title":
			_detail_after = _rng.randf_range(10.0, 17.0)
			if not _opening_active and not muted and _ambience_volume > 0.0:
				_spawn("cover_bird", "birds.wav", -13.0, AMBIENT_BUS)
			return
		_detail_after = _rng.randf_range(16.0, 30.0) * (1.4 if minute >= 1020 else 1.0)
		# Streets already own spatial birds, chess and tram voices. A second
		# non-spatial copy competes with them and ignores the recorder's aim.
		if muted or indoors or _quiet or focused or _settings_feedback_mode or _opening_active or positional_field:return
		if location_id == "bus_stop" and _rng.randf() < 0.55:
			_spawn("tram_ambient", "tram_pass.wav", -29.0, AMBIENT_BUS, _rng.randf_range(0.96, 1.02))
		elif location_id == "chess_stall" and _rng.randf() < 0.35:
			_spawn("chess_piece", "wood_piece.wav", -27.0, AMBIENT_BUS, _rng.randf_range(0.97, 1.03))
		elif minute>=360 and minute<1140 and _rng.randf() < (0.72 if location_id == "lookout" else 0.42):
			# Fallback for hosts without the street's positional soundscape.
			_spawn("bird_ambient", "birds.wav", -28.0 if location_id == "lookout" else -30.0, AMBIENT_BUS, _rng.randf_range(0.93, 1.05))


func shutdown() -> void:
	# Call while the tree/audio mixer are alive, before the host's quit drain.
	# stop() retires native playback on a subsequent audio mix; _exit_tree alone
	# can be too late during an immediate engine shutdown. Only our players are
	# released here; shared buses, effects and volume/mute settings stay intact.
	if _shutdown_complete:return
	_shutdown_complete=true
	set_process(false)
	_settings_mode=false
	_settings_feedback_mode=false
	for child: Node in get_children():
		if child is AudioStreamPlayer:
			# A weak fence observes only this player's native voice, not a shared
			# imported AudioStream or another owner's use of the same bus.
			if child.has_stream_playback():
				_retiring_playbacks.append(weakref(child.get_stream_playback()))
			child.stop()
			child.stream = null
	_shots.clear()
	_fading_shots.clear()
	_beds.clear()
	_streams.clear()
	_bed_gains.clear()
	_targets.clear()
	music=null
	menu_music=null
	ambience=null

func has_pending_playbacks() -> bool:
	# AudioServer owns stop/fade retirement after the player relinquishes its
	# voice. Poll between process frames; callers provide their own quit bound.
	# The weak observations never keep a stream/playback alive themselves.
	var pending:Array[WeakRef]=[]
	for reference:WeakRef in _retiring_playbacks:
		if reference.get_ref()!=null:pending.append(reference)
	_retiring_playbacks=pending
	return not _retiring_playbacks.is_empty()

func _exit_tree() -> void:
	shutdown()
