extends Control
## Bilingual opening-film presentation, using the user's supplied video and scroll.
signal completed

const UI = preload("res://scripts/ui/paper_ui.gd")
const INK_WIDTH := 1090.0 # Leave both rolled ends and the crease clear at 1600 x 900.
const EN_LINES: Array = [
	["In Solmere, every street ended at the sea\nand I knew most of the faces I passed.", "There was a bookstore on the corner that smelled of rain and old paper,\nand I read the first pages of books I never bought."],
	["One by one, the lights went out until all I could hear was the sea.\nI walked home and that was the day done."],
	["Sometimes I'd sit on the bed in the loft with a book.\nIt was the place I knew best, and the window looked straight out to sea.", "I'd read a while, look at the water,\nread again, and the afternoon just went."],
	["Up on the hill, we stood at the railing\nwith the wind in our hair. Neither of us sat.", "She pointed past the water and said she'd get there someday\nwhile the sun took forever going down."],
	["When it got dark, we just stood there.\nNobody said go, so we listened to the sea."],
	["I still see myself at that desk,\npen scratching, envelopes pushed aside.", "I'd tuck in a flower if I had one or fold a corner if I didn't.\nI wrote to a lot of people without thinking much about it."],
	["Years later, with my hands on the wood of that post office desk,\nI almost remembered something.", "I tried the window, the counter, the chair by the door.\nI put the paper down and picked it up again, but nothing came.", "Back at the old desk, my elbow settled into the worn groove\nand that was where I finally wrote something."]
]
const ZH_LINES: Array = [
	["在索尔梅尔，每条街的尽头都是海，\n路上的人我大多叫得出名字。", "街角有间书店，有雨和旧纸的气味，\n我只读那些没买走的书的第一页。"],
	["灯一盏一盏灭掉，最后只剩海的声音。\n我走回家，一天就这么过去了。"],
	["有时我坐在阁楼的床上看书。\n那是我最熟悉的地方，窗子正对着海。", "我读一会儿，看看海，再读一会儿，下午就这么过去了。"],
	["山坡上，我和她站在栏杆边，风吹着头发，谁也没坐。", "她指着海那边，说总有一天要去，太阳迟迟不落。"],
	["天黑了，我们就那么站着，谁也没说走。\n海在响，我们听着。"],
	["我还能看见自己坐在那张书桌前，\n信封推到一边，笔沙沙地写。", "手边有花就夹一朵，没有就折个纸角。\n我给很多人写过信，从没多想。"],
	["多年后，我站在那张邮局桌前，\n手搁在木头上，差点想起什么。", "窗边、柜台、门旁的椅子，我都试过了。\n信纸放下又拿起，还是想不起来。", "回到旧书桌，手肘搁进磨出的凹痕。\n就在那里，我终于写下了点什么。"]
]
# Seconds on the authored 30 fps film, excluding the inserted loft memory.
# Hold the actual right-hand writing room just before the original wipe.
const RIGHT_ROOM_HOLD := 13.74
const COUNTER_REVEALED := 14.60
# Each pair marks a quiet frame for extra reading time, and the next original cut.
const FILM_CUES := [
	[Vector2(0.70, 1.60), Vector2(2.77, 3.72)], [Vector2(4.97, 5.50)], [],
	[Vector2(6.67, 6.87), Vector2(7.48, 7.92)], [Vector2(10.57, 11.33)],
	[Vector2(12.33, 12.54), Vector2(13.37, RIGHT_ROOM_HOLD)]
]
const LAST_SCENE := 6
const DESK_HOLD_FROM := 17.0
const DESK_FRAME := preload("res://assets/authoring/opening_20261204/desk_last_frame.webp")
const TITLE_ART := preload("res://assets/authoring/opening_cover_20261204/elements/logo.png")
const PLAYBACK_VIDEO := "res://assets/authoring/opening_20261204/solmere_opening_playback.ogv"
# Dominant opaque stroke in the supplied six loading frames.
const LOADING_INK := Color("#60d6d3")
const LOFT_SCENE_INDEX := 2
# Reflected light across the paper, matched to the left and right of the film frame.
# The lookout's blue brush reaches the left edge before it reaches the right.
const LIGHT_TIMES := [0.0, 3.8, 5.35, 6.1, 7.76, 8.20, 8.74, 11.30, 11.78, 14.10, 14.90]
const LIGHT_LEFT := [Color("#d8c1ae"), Color("#e3c29b"), Color("#e3c29b"), Color("#ffdfb7"), Color("#ffdfb7"), Color("#a4aacc"), Color("#889be8"), Color("#889be8"), Color("#e9d1b9"), Color("#e9d1b9"), Color("#e2d1bc")]
const LIGHT_RIGHT := [Color("#f1dfc6"), Color("#f4dcaf"), Color("#f4dcaf"), Color("#efd1ab"), Color("#efd1ab"), Color("#dcc9ad"), Color("#909fed"), Color("#909fed"), Color("#ceb9a8"), Color("#ceb9a8"), Color("#cdb8a3")]
const LOFT_LIGHT_LEFT := Color("#e0c9b6")
const LOFT_LIGHT_RIGHT := Color("#f2ddc6")
const LOFT_ENTER := 0.32
const LOFT_EXIT := 0.38

var locale := "zh"
var text_speed := "instant"
var feedback: AudioFeedback
const SCORE_GAIN := 0.5623413  # -5 dB, the established film mix.
const SCORE_ATTACK := 0.50
const SCORE_RELEASE := 1.40
var _skip_requested := false
var _revealed := false
var _roll: TextureRect
var _copy: Label
var _loft_scene: TextureRect
var _desk_hold: TextureRect
var _end_title: TextureRect
var _page_ink: Tween
var _camera: Tween
var _loft_blend: Tween
var _paper_material: ShaderMaterial
var _reading_at_desk := false
var _closing_title := false
var _backdrop: ColorRect
var _video: VideoStreamPlayer
var _reading_music: AudioStreamPlayer
var _reading_fade: Tween
var _music: AudioStreamPlayer
var _skip_button: Button
var _handoff_cover: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	modulate.a = 0.0
	_backdrop = ColorRect.new()
	_backdrop.hide()
	_backdrop.color = Color.BLACK
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_backdrop, self, Rect2(0, 0, 1600, 900))
	_video = VideoStreamPlayer.new()
	_video.name = "SuppliedOpeningVideo"
	_video.stream = load(PLAYBACK_VIDEO) as VideoStream
	_video.audio_track = -1
	_video.bus = "SolmereAmbience"
	_video.volume_db = -60.0
	_video.expand = true
	_video.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_video.pivot_offset = Vector2(800,390)
	_video.loop = false
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_video, self, Rect2(0, 0, 1600, 900))
	_music = AudioStreamPlayer.new()
	_music.name = "OriginalOpeningMusic"
	_music.stream = load("res://assets/authoring/opening_20261204/solmere_opening_embedded_audio.ogg") as AudioStream
	_music.bus = "SolmereMusic"
	_music.volume_linear = 0.0
	add_child(_music)
	_reading_music=AudioStreamPlayer.new()
	_reading_music.name="OpeningReadingMusic"
	var bed:=AudioStreamWAV.load_from_file(AudioFeedback.EMOTIONAL_TRACK)
	if bed!=null:
		bed.loop_mode=AudioStreamWAV.LOOP_FORWARD
		bed.loop_end=roundi(bed.get_length()*bed.mix_rate)
		_reading_music.stream=bed
	_reading_music.bus=_music.bus
	_reading_music.volume_linear=0.0
	add_child(_reading_music)
	_loft_scene = TextureRect.new()
	_loft_scene.name = "LoftMemoryScene"
	_loft_scene.texture = preload("res://assets/authoring/opening_cover_20261205/loft_bedroom.png") as Texture2D
	_loft_scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_loft_scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_loft_scene.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_loft_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loft_scene.modulate.a = 0.0
	_loft_scene.pivot_offset = Vector2(716,367)
	UI.place(_loft_scene, self, Rect2(0, 0, 1600, 900))
	_desk_hold = TextureRect.new()
	_desk_hold.name = "ClosingDeskStill"
	_desk_hold.texture = DESK_FRAME
	_desk_hold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_desk_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk_hold.hide()
	UI.place(_desk_hold, self, Rect2(0, 0, 1600, 900))
	_roll = TextureRect.new()
	_roll.name = "RestoredScroll"
	_roll.texture = preload("res://assets/authoring/opening_cover_20261204/scroll_overlay_clean.png") as Texture2D
	_roll.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_roll.stretch_mode = TextureRect.STRETCH_SCALE
	_roll.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper_material = ShaderMaterial.new()
	_paper_material.shader = preload("res://scripts/ui/opening_scroll.gdshader")
	_roll.material = _paper_material
	_roll.modulate.a = 0.0
	var paper_rect := Rect2(75, 620, 1450, 255)
	var padded_rect := paper_rect.grow(8.0)
	_paper_material.set_shader_parameter("padded_scale", padded_rect.size / paper_rect.size)
	UI.place(_roll, self, padded_rect)
	_copy = Label.new()
	_copy.name = "OpeningMemoryText"
	_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_copy.clip_text = true
	_copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_copy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_copy.add_theme_font_override("font", load("res://assets/fonts/DearRounded.tres"))
	_copy.add_theme_font_size_override("font_size", 34 if locale == "en" else 38)
	_copy.add_theme_color_override("font_color", Color("583c29"))
	_copy.add_theme_constant_override("line_spacing", 10)
	_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_copy, self, Rect2((1600-INK_WIDTH)*.5, 636, INK_WIDTH, 220))
	_end_title = TextureRect.new()
	_end_title.name = "OpeningEndTitle"
	_end_title.texture = TITLE_ART
	_end_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_end_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_end_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_title.modulate.a = 0.0
	UI.place(_end_title, self, Rect2(500, 300, 600, 300))
	_skip_button = UI.paper_action(self, "Skip · Esc" if locale == "en" else "跳过 · Esc",
		Rect2(1390, 35, 160, 52), _request_skip)
	_skip_button.name = "SkipOpening"
	_skip_button.add_theme_font_size_override("font_size", 23)
	_skip_button.accessibility_name = "Skip opening (Escape)" if locale == "en" else "跳过开场动画（Esc）"
	grab_focus.call_deferred()


func _input(event:InputEvent) -> void:
	if not is_visible_in_tree():return
	if _revealed:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.is_action("ui_cancel"):
		_request_skip()
		get_viewport().set_input_as_handled()


func start_sequence(handoff_cover:Control=null, prepare_arrival:Callable=Callable()) -> void:
	_handoff_cover=handoff_cover
	if is_instance_valid(feedback):feedback.set_opening_active(true)
	if _video.stream == null:
		push_error("The supplied opening video could not be loaded.")
		await _reveal_and_finish(prepare_arrival)
		return
	_video.play()
	_music.finished.connect(_start_reading_music,CONNECT_ONE_SHOT)
	_music.play()
	# The live cover remains visible until the decoder advances.
	var first_frame_deadline := Time.get_ticks_msec() + 1000
	while _video.stream_position <= 0.0 and _video.is_playing() and not _skip_requested and Time.get_ticks_msec() < first_frame_deadline:
		await get_tree().process_frame
	if _skip_requested:
		await _reveal_and_finish(prepare_arrival)
		return
	var entrance := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	entrance.tween_property(self, "modulate:a", 1.0, 0.66)
	entrance.tween_callback(_backdrop.show)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_roll, "modulate:a", 0.98, 0.45)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var lines:Array = EN_LINES if locale == "en" else ZH_LINES
	for scene: int in range(LAST_SCENE):
		if _skip_requested:
			break
		_frame_memory(scene,lines)
		if scene == LOFT_SCENE_INDEX:
			await _show_loft_interlude(lines[scene])
			continue
		for page: int in range(lines[scene].size()):
			if _skip_requested:
				break
			var cue: Vector2 = FILM_CUES[scene][page]
			await _read_page(scene, lines[scene][page], page == 0, cue.x)
			while not _skip_requested and _video.is_playing() and _video.stream_position < cue.y:
				await get_tree().process_frame
	if not _skip_requested:
		await _read_at_desk(lines[LAST_SCENE])
	if is_instance_valid(_skip_button):
		_skip_button.hide()
	await _reveal_and_finish(prepare_arrival)


# A single slow camera move spans each memory, including the time spent reading.
# The film still runs through every original cut. The writing hand stays at 1:1.
func _frame_memory(scene:int,lines:Array)->void:
	if scene not in [0, LOFT_SCENE_INDEX, LOFT_SCENE_INDEX+1]:return
	var loft:=scene==LOFT_SCENE_INDEX
	var target:Control=_loft_scene if loft else _video
	var duration:=0.0
	for i in range(scene,scene+(1 if loft else 2)):
		for words:String in lines[i]:
			duration+=_reading_seconds(words)+.4
	if _camera:_camera.kill()
	var pulling_back:=scene==LOFT_SCENE_INDEX+1
	# The lookout starts behind the fully opaque loft, so the lens can reset here.
	if pulling_back:target.scale=Vector2.ONE*1.022
	var framing:=1.0 if pulling_back else (1.035 if loft else 1.022)
	_camera=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_camera.tween_property(target,"scale",Vector2.ONE*framing,duration)


func _process(_delta: float) -> void:
	if _revealed:return
	# The film pauses in the loft, but the original recording has its own clock.
	if is_instance_valid(_music) and _music.playing and not _revealed:
		var beat := _music.get_playback_position() + AudioServer.get_time_since_last_mix()
		var left := _music.stream.get_length() - beat
		if left<=2.6:_start_reading_music()
		_music.volume_linear = SCORE_GAIN * smoothstep(0.0, SCORE_ATTACK, beat) * smoothstep(0.0, SCORE_RELEASE, left)
	if not is_instance_valid(_video) or _closing_title:
		return
	var position_seconds := _video.stream_position
	# Keep the original brush frames and cadence elsewhere. The score plays at
	# its recorded pitch while the sunset wipe takes about a third longer.
	var twilight := smoothstep(7.58, 7.83, position_seconds) * (1.0 - smoothstep(8.62, 8.87, position_seconds))
	var speed := lerpf(1.0, 0.72, twilight)
	if not is_equal_approx(_video.speed_scale, speed) or (speed == 1.0 and _video.speed_scale != 1.0):
		_video.speed_scale = speed
	_update_paper_light(DESK_HOLD_FROM if _desk_hold.visible else position_seconds)
	# The source dips to black between the night lookout and the writing desk.
	var visibility := 1.0
	if position_seconds >= 11.0 and position_seconds < 11.85:
		visibility = 1.0 - smoothstep(11.0, 11.33, position_seconds) + smoothstep(11.42, 11.85, position_seconds)
	_roll.self_modulate.a = visibility
	_copy.self_modulate.a = visibility
	# The last live frame is followed by black at frame 518. Keep its exact desk
	# composition under the closing lines, including on a slow rendering frame.
	if _reading_at_desk and (position_seconds >= DESK_HOLD_FROM or not _video.is_playing()):
		_desk_hold.show()


func _start_reading_music()->void:
	if _revealed or _skip_requested or _reading_music.playing or not _reading_music.stream:return
	_reading_music.play()
	_reading_fade=create_tween()
	_reading_fade.tween_property(_reading_music,"volume_linear",0.40,1.65).set_trans(Tween.TRANS_SINE)

func _show_loft_interlude(pages: Array) -> void:
	_video.paused = true
	for index in pages.size():
		await _read_page(LOFT_SCENE_INDEX, pages[index], index == 0)
		if _skip_requested:return
	_video.paused = false


func _reading_seconds(copy: String) -> float:
	# Instant controls how text appears. Like Normal, it gives a full reading interval.
	var factor := 1.0
	if text_speed == "slow": factor = 1.25
	elif text_speed == "fast": factor = 0.90
	var units := copy.replace("\n", " ").split(" ", false).size() if locale == "en" else copy.replace("\n", "").length()
	return maxf(2.1, factor * units / (3.0 if locale == "en" else 7.2))


func _read_page(scene: int, copy: String, new_scene: bool, hold_at := -1.0) -> void:
	_turn_page(scene, copy, new_scene)
	var remaining := _reading_seconds(copy)
	var was_readable := false
	while remaining > 0.0 and not _skip_requested:
		await get_tree().process_frame
		if hold_at >= 0.0 and not _video.paused and _video.stream_position >= hold_at:
			_video.paused = true
		var readable := _copy.text == copy and _copy.modulate.a * _copy.self_modulate.a * modulate.a >= 0.95
		if was_readable and readable:
			remaining -= minf(get_process_delta_time(), 0.10)
		was_readable = readable
	if hold_at >= 0.0 and not _skip_requested:
		_video.paused = false


func _update_paper_light(seconds: float) -> void:
	var hi := clampi(LIGHT_TIMES.bsearch(seconds), 1, LIGHT_TIMES.size() - 1)
	var mix_time := smoothstep(LIGHT_TIMES[hi - 1], LIGHT_TIMES[hi], seconds)
	var left := (LIGHT_LEFT[hi - 1] as Color).lerp(LIGHT_LEFT[hi], mix_time).lerp(LOFT_LIGHT_LEFT, _loft_scene.modulate.a)
	var right := (LIGHT_RIGHT[hi - 1] as Color).lerp(LIGHT_RIGHT[hi], mix_time).lerp(LOFT_LIGHT_RIGHT, _loft_scene.modulate.a)
	_paper_material.set_shader_parameter("left_light", Vector3(left.r, left.g, left.b))
	_paper_material.set_shader_parameter("right_light", Vector3(right.r, right.g, right.b))
	var ink_light := left.lerp(right, 0.5)
	_copy.self_modulate = Color(ink_light.r, ink_light.g, ink_light.b, _copy.self_modulate.a)


func _turn_page(scene: int, copy: String, new_scene: bool) -> void:
	if is_instance_valid(feedback):
		feedback.play("paper", -5.0)
	if new_scene and (scene == LOFT_SCENE_INDEX or scene == LOFT_SCENE_INDEX + 1):
		_loft_blend = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var entering := scene == LOFT_SCENE_INDEX
		_loft_blend.tween_property(_loft_scene, "modulate:a", 1.0 if entering else 0.0, LOFT_ENTER if entering else LOFT_EXIT)
	if _page_ink:
		_page_ink.kill()
	_page_ink = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not _copy.text.is_empty():
		_page_ink.tween_property(_copy, "modulate:a", 0.0, 0.14)
	else:
		_copy.modulate.a = 0.0
	_page_ink.tween_callback(_set_caption.bind(copy))
	_page_ink.tween_property(_copy, "modulate:a", 1.0, 0.30)


func _set_caption(copy:String)->void:
	# Measure the actual Settings font before the page appears. A long line
	# should never spill onto a curl or push a lone word onto a third line.
	var font:=_copy.get_theme_font("font")
	var points:=34 if locale=="en" else 38
	for line:String in copy.split("\n"):
		while points>28 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>INK_WIDTH-4.0:
			points-=1
	_copy.add_theme_font_size_override("font_size",points)
	_copy.text=copy


func _read_at_desk(pages: Array) -> void:
	_video.paused = true
	var last_page := pages.size() - 1
	for index in range(last_page):
		await _read_page(LAST_SCENE, pages[index], index == 0)
		if _skip_requested:return
	# Clear the earlier words on their own side of the post office. Run the
	# supplied wipe once, then bring up the final words over the writing hand.
	if _page_ink:_page_ink.kill()
	var clear_ink:=create_tween().set_trans(Tween.TRANS_SINE)
	clear_ink.tween_property(_copy,"modulate:a",0.0,0.14)
	await _wait_for_motion(clear_ink)
	if _skip_requested:return
	_copy.text=""
	_reading_at_desk=true
	_video.paused=false
	while _video.is_playing() and _video.stream_position<COUNTER_REVEALED and not _skip_requested:
		await get_tree().process_frame
	if _skip_requested:return
	await _read_page(LAST_SCENE, pages[last_page], false)
	if _skip_requested:return
	_closing_title = true
	# The last live desk is already covered by its exact held frame. Remove
	# the black video tail underneath before dissolving the desk into the blue.
	if _desk_hold.visible:
		_video.hide()
	_backdrop.color = LOADING_INK
	var dissolve := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	dissolve.tween_property(_desk_hold, "modulate:a", 0.0, 0.85)
	dissolve.tween_property(_video, "modulate:a", 0.0, 0.85)
	dissolve.tween_property(_roll, "modulate:a", 0.0, 0.85)
	dissolve.tween_property(_copy, "modulate:a", 0.0, 0.70)
	dissolve.tween_property(_end_title, "modulate:a", 1.0, 0.85).set_delay(0.25)
	await _wait_for_motion(dissolve)
	await _wait_or_skip(1.10)


func _wait_or_skip(seconds:float) -> void:
	var started := Time.get_ticks_msec()
	while not _skip_requested and float(Time.get_ticks_msec() - started) / 1000.0 < seconds:
		await get_tree().process_frame

func _wait_for_motion(motion:Tween)->void:
	while motion.is_running() and not _skip_requested:
		await get_tree().process_frame
	if _skip_requested and motion.is_running():motion.kill()


func _request_skip() -> void:
	if _skip_requested or _revealed:return
	_skip_requested = true
	_video.paused=true
	for motion:Tween in [_page_ink,_loft_blend,_camera]:
		if motion:motion.kill()


func _reveal_and_finish(prepare_arrival: Callable) -> void:
	if _revealed:return
	_revealed = true
	_skip_button.hide()
	if _reading_music.playing:
		if _reading_fade:_reading_fade.kill()
		create_tween().tween_property(_reading_music,"volume_linear",0.0,.55).set_trans(Tween.TRANS_SINE)
	if _music.playing:
		create_tween().tween_property(_music, "volume_linear", 0.0, .55).set_trans(Tween.TRANS_SINE)
	if is_instance_valid(_handoff_cover):
		_handoff_cover.guard_input = true
		_handoff_cover.show()
		if _closing_title:
			var title_out := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			title_out.tween_property(_end_title, "modulate:a", 0.0, 0.50)
		await _handoff_cover.cover(true, -5.0, 0.88 if _closing_title else 0.68)
	# Change rooms under opaque paper so the first postal frame includes Mossner.
	hide()
	_video.stop()
	_music.stop()
	_reading_music.stop()
	if prepare_arrival.is_valid():
		await get_tree().process_frame
		await prepare_arrival.call()
	if is_instance_valid(_handoff_cover):
		_handoff_cover.set_progress(1.0)
	if is_instance_valid(feedback):feedback.set_opening_active(false)
	if is_instance_valid(_handoff_cover):
		await _handoff_cover.uncover(true, -5.0, 0.72)
	completed.emit()

func _exit_tree()->void:
	if is_instance_valid(feedback):feedback.set_opening_active(false)
