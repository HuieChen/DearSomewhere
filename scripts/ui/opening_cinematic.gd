extends Control
## Bilingual opening-film presentation, using the user's supplied video and scroll.
signal completed

const UI = preload("res://scripts/ui/paper_ui.gd")
const FirstPageBitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const BEFORE_INK := "res://assets/authoring/opening_20261204/desk_before_ink.png"

static func prepare_paper()->void:
	FirstPageBitmap.prepare_image(BEFORE_INK)

const INK_WIDTH := 1090.0 # Leave both rolled ends and the crease clear at 1600 x 900.
const EN_LINES: Array = [
	["I’ve loved books since I was a little girl.\nIn a few pages, I could glimpse someone’s whole life.",
	 "In this vast universe, we’re as small as mayflies.\nAnd yet there’s a whole world in each of us."],
	["In Solmere, every street led to the sea.\nWhen the lights went out, I walked home by its sound."],
	["Sometimes I'd sit on the bed in the loft with a book.\nIt was the place I knew best, and the window looked straight out to sea.", "I'd read a while, look at the water,\nread again, and the afternoon just went."],
	["On the hill we stood at the railing, hair in our eyes.", "“I’ll get there someday,” she said,\npointing out past the water."],
	["It got dark before either of us said a word.\nI can still hear the sea."],
	["I used to tuck a flower into my letters.\nIf I had none, I’d fold a corner instead."],
	["Years later, my hand on the post office desk,\nI couldn’t think how to start a letter.", "The window, the counter, the chair by the door.\nI picked up the paper and put it down again.", "Back at the old desk, my elbow settled into the worn groove\nand that was where I finally wrote something."]
]
const ZH_LINES: Array = [
	["我从小就爱看书。\n短短几页，就能窥见一个人的一生。",
	 "在浩瀚的宇宙里，我们像蜉蝣一样渺小。\n可每个人的一生，又都那么辽阔。"],
	["索尔梅尔的街走到底都是海。\n灯一熄，我就听着海声往家走。"],
	["有时我坐在阁楼的床上看书。\n那是我最熟悉的地方，窗子正对着海。", "我读一会儿，看看海，再读一会儿，下午就这么过去了。"],
	["山坡上，我们站在栏杆边，风把头发吹进眼睛里。", "她朝海那边一指，\n“总有一天，我要去那儿。”"],
	["天都黑了，谁也没说走。\n那阵海声，我现在还记得。"],
	["从前写信，手边有花就夹一朵。\n没有，就给人家折个纸角。"],
	["多年后，手搁在邮局那张桌子上，\n我却连信的第一行都写不出来。", "窗边、柜台、门边的椅子。\n纸拿起来，又放下。", "回到旧书桌，手肘搁进磨出的凹痕。\n就在那里，我终于写下了点什么。"]
]
# Source seconds. Keep the brush strokes and fades at their authored cadence.
const RIGHT_ROOM_HOLD := 13.74
const COUNTER_REVEALED := 14.60
const SOURCE_SHOTS := [
	Vector2(0.0, 3.25), Vector2(3.72, 5.39), Vector2.ZERO,
	Vector2(6.07, 7.74), Vector2(8.78, 10.95), Vector2(11.87, 12.83)
]
const LAST_SCENE := 6
const WRITING_SCENE := LAST_SCENE - 1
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
const LOFT_ENTER := .68
const LOFT_EXIT := .72
# The old ink clears at the start of a dissolve. The next page comes up
# just before the picture settles, with its full reading time still ahead.
const INK_OVERLAP := .22
const BOOKSHOP_DISSOLVE := .82
const FADE_INK := .22
const APPEAR_INK := .36
const FADE_SCROLL := .42
# Limit changes to the picture clock, never the supplied recording.
const RATE_SLEW := 2.15

var locale := "zh"
var text_speed := "instant"
var reduce_desk_motion:=false
var feedback: AudioFeedback
const SCORE_GAIN := 0.5623413  # -5 dB, the established film mix.
const SCORE_ATTACK := 0.50
const SCORE_RELEASE := 1.40
var _skip_requested := false
var _closing_game := false
var _writing_anne := false
var _revealed := false
var _first_page: TextureRect
var _reading_task: int = -1
var _bed: AudioStreamWAV
var _scene_cut: Tween
var _source_limit := -1.0
var _shot_rate := 1.0
var _roll: TextureRect
var _copy: Label
var _loft_scene: TextureRect
var _portrait_index := 0
var _desk_hold: TextureRect
var _end_title: TextureRect
var _page_ink: Tween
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


var score:AudioStream
var desk_sheet:Texture2D

# Theora pulls source blocks synchronously as the movie advances. Start a
# bounded sequential read during the private letter, without decoding a
# second movie or retaining a copy. Playback never waits on this task.
static var _film_task := -1

static func prepare_reel(tree:SceneTree)->void:
	if _film_task >= 0:return
	_film_task = WorkerThreadPool.add_task(_read_reel, false, "Opening film read-ahead")
	var task := _film_task
	while task == _film_task and not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	if task == _film_task:finish_reel_read()

static func _read_reel()->void:
	var source := FileAccess.open(PLAYBACK_VIDEO, FileAccess.READ)
	if source == null:return
	var remaining := source.get_length()
	while remaining > 0:
		var count := mini(remaining, 256 * 1024)
		if source.get_buffer(count).size() != count:break
		remaining -= count
	source.close()

static func finish_reel_read()->void:
	if _film_task < 0:return
	WorkerThreadPool.wait_for_task_completion(_film_task)
	_film_task = -1

static func load_score()->AudioStream:
	return load("res://assets/authoring/opening_20261204/solmere_opening_embedded_audio.ogg") as AudioStream

static func upload_desk()->Texture2D:
	var sheet:=FirstPageBitmap.take_image(BEFORE_INK)
	if sheet!=null and not sheet.is_empty():
		return ImageTexture.create_from_image(sheet)
	push_error("Cannot read the opening desk: "+BEFORE_INK)
	return null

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
	_video.audio_track = -1
	_video.bus = "SolmereAmbience"
	_video.volume_db = -60.0
	_video.expand = true
	_video.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_video.loop = false
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_video, self, Rect2(0, 0, 1600, 900))
	_music = AudioStreamPlayer.new()
	_music.name = "OriginalOpeningMusic"
	_music.stream=score if score!=null else load_score()
	_music.bus = "SolmereMusic"
	_music.volume_linear = 0.0
	add_child(_music)
	_reading_music=AudioStreamPlayer.new()
	_reading_music.name="OpeningReadingMusic"
	# This independent looping cue isn't needed until the original score's tail.
	_reading_task=WorkerThreadPool.add_task(_prepare_bed)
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
	UI.place(_loft_scene, self, Rect2(0, 0, 1600, 900))
	_desk_hold = TextureRect.new()
	_desk_hold.name = "ClosingDeskStill"
	_desk_hold.texture = DESK_FRAME
	_desk_hold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_desk_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk_hold.hide()
	UI.place(_desk_hold, self, Rect2(0, 0, 1600, 900))
	# The unmarked page fades directly onto the supplied bookshop footage.
	_video.self_modulate.a = 0.0
	_first_page = TextureRect.new()
	_first_page.name = "BeforeFirstWord"
	# Decode and build mipmaps while the paper tag lifts. Only the upload
	# needs the main thread. Direct replay uses the same synchronous fallback.
	# Keep the exact original counter, hands and telephone on both sides
	# of the story. Only the small writing area needs the unmarked plate.
	_first_page.texture=DESK_FRAME
	var paper:=ShaderMaterial.new()
	paper.shader=preload("res://scripts/ui/before_first_word.gdshader")
	paper.set_shader_parameter("blank_page",desk_sheet if desk_sheet!=null else upload_desk())
	_first_page.material=paper
	desk_sheet=null
	_first_page.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_first_page.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_first_page.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_first_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_first_page, self, Rect2(0, 0, 1600, 900))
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
	_copy.modulate.a = 0.0
	_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_copy.clip_text = true
	_copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_copy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_copy.add_theme_font_override("font", _anne_hand(locale == "en"))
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
	_skip_button = UI.paper_action(self, "Skip film · Esc" if locale == "en" else "跳过影片 · Esc",
		Rect2(1340, 35, 218, 52), _request_skip)
	_skip_button.name = "SkipOpening"
	_skip_button.hide()
	_skip_button.add_theme_font_size_override("font_size", 23)
	_skip_button.accessibility_name = "Skip film (Escape)" if locale == "en" else "跳过影片（Esc）"
	grab_focus.call_deferred()


func _prepare_bed()->void:
	if FileAccess.file_exists(AudioFeedback.EMOTIONAL_TRACK):
		_bed=AudioStreamWAV.load_from_file(AudioFeedback.EMOTIONAL_TRACK)
	if not _bed and ResourceLoader.exists(AudioFeedback.EMOTIONAL_TRACK):
		var imported:=load(AudioFeedback.EMOTIONAL_TRACK) as AudioStreamWAV
		if imported:_bed=imported.duplicate() as AudioStreamWAV

func _attach_bed()->void:
	if _reading_task<0:return
	WorkerThreadPool.wait_for_task_completion(_reading_task)
	_reading_task=-1
	if _bed:
		_bed.loop_mode=AudioStreamWAV.LOOP_FORWARD
		_bed.loop_end=roundi(_bed.get_length()*_bed.mix_rate)
		_reading_music.stream=_bed

var _anne_ink:Label
var _finish_line:=false
var _pen_down:=false
var _pen_time:=0.0
var _pen_travel:=0.0
var _pen_ready:=false
var _pen_paused:=false

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pen_down=false


func _input(event:InputEvent) -> void:
	if not is_visible_in_tree():return
	if _revealed:
		get_viewport().set_input_as_handled()
		return
	# The passage can consume GUI events before the paper button sees release.
	# Test the visible button in its own coordinates, including letterboxing.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not event.canceled:
		if is_instance_valid(_skip_button) and _skip_button.is_visible_in_tree() and _skip_button.modulate.a>0.01:
			var point:Vector2=_skip_button.get_global_transform_with_canvas().affine_inverse()*event.position
			if Rect2(Vector2.ZERO,_skip_button.size).has_point(point):
				get_viewport().set_input_as_handled()
				_request_skip()
				return
		if is_instance_valid(_anne_ink):
			_pen_down=_pen_ready
			_pen_time=0.0
			_pen_travel=0.0
			_pen_paused=false
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_anne_ink):
		if event is InputEventMouseMotion and _pen_down:
			_pen_travel+=event.relative.length()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.button_index==1 and not event.pressed:
			if _pen_down and not event.canceled:
				if _pen_time<.24 and _pen_travel<8:_finish_line=true
				elif _pen_ready:_pen_paused=true
			_pen_down=false
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.keycode==KEY_SPACE:
			if event.pressed and not event.echo:_pen_paused=not _pen_paused
			get_viewport().set_input_as_handled()
			return
	if is_instance_valid(_anne_ink) and event.is_action_pressed("ui_accept",false):
		_pen_paused=false
		_finish_line=true
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.is_action("ui_cancel"):
		_request_skip()
		get_viewport().set_input_as_handled()


func start_sequence(handoff_cover:Control=null, prepare_arrival:Callable=Callable(),resume_writing:=false) -> void:
	_handoff_cover=handoff_cover
	if is_instance_valid(feedback):feedback.set_opening_active(true)
	if resume_writing:
		_start_reading_music()
		await _reveal_and_finish(prepare_arrival)
		return
	_video.stream = load(PLAYBACK_VIDEO) as VideoStream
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
	_scene_cut = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_scene_cut.tween_property(self, "modulate:a", 1.0, .82)
	_scene_cut.tween_callback(_backdrop.show)
	_video.paused = true
	# Give the paper a beat to settle before the bookshop appears.
	await _wait_or_skip(1.08)
	if _skip_requested:
		await _reveal_and_finish(prepare_arrival)
		return
	_video.self_modulate.a = 1.0
	_skip_button.modulate.a = 0.0
	_skip_button.show()
	_roll.pivot_offset = _roll.size * .5
	var lines: Array = EN_LINES if locale == "en" else ZH_LINES
	for scene: int in range(LAST_SCENE):
		if _skip_requested:
			break
		if scene == LOFT_SCENE_INDEX:
			await _show_loft_interlude(lines[scene])
		else:
			await _show_film_memory(scene, lines[scene])
	if not _skip_requested:
		await _read_at_desk(lines[LAST_SCENE])
	await _reveal_and_finish(prepare_arrival)


func _page_budget(pages: Array, bookshop:=false) -> float:
	var duration := 0.0
	for words: String in pages:
		duration += _reading_seconds(words, bookshop) + APPEAR_INK + FADE_INK
	return duration


func _run_to_source(seconds: float) -> void:
	if _skip_requested: return
	_source_limit = -1.0
	# Don't accelerate at the join between the two pages at the same desk.
	# Brake at the end of a wipe before the much slower next reading interval.
	var keep_rolling := is_equal_approx(seconds, SOURCE_SHOTS[WRITING_SCENE].y)
	_video.paused = false
	while not _skip_requested and _video.is_playing() and _video.stream_position < seconds:
		if not keep_rolling:
			var distance := seconds - _video.stream_position
			_shot_rate = minf(1.0, sqrt(.24 * .24 + 2.0 * RATE_SLEW * distance))
		await get_tree().process_frame


func _pace_source(until: float, duration: float) -> void:
	_source_limit = until
	_shot_rate = clampf((until - _video.stream_position) / maxf(duration, .1), .04, 1.0)
	if is_instance_valid(_first_page):
		_video.speed_scale = _shot_rate
	_video.paused = false


func _show_film_memory(scene: int, pages: Array) -> void:
	var shot: Vector2 = SOURCE_SHOTS[scene]
	await _run_to_source(shot.x)
	if _skip_requested:
		return
	var duration := _page_budget(pages, scene==0) - FADE_INK
	if scene == WRITING_SCENE:
		# In both postal shots the letters are on the near edge of the desk.
		# Lower the parchment while it is invisible, leaving the type at full size.
		_roll.scale = Vector2(.97, .79)
		_roll.position.y += 40.0
		_copy.position.y += 40.0
	var lead := BOOKSHOP_DISSOLVE if scene == 0 else (LOFT_EXIT if scene == LOFT_SCENE_INDEX + 1 else 0.0)
	var tail := FADE_SCROLL if scene == 4 else FADE_INK
	if scene == LOFT_SCENE_INDEX - 1 or scene == WRITING_SCENE: tail = 0.0
	var under_loft := scene == LOFT_SCENE_INDEX + 1
	var overlap := INK_OVERLAP if under_loft else 0.0
	_pace_source(shot.y, duration + lead - overlap + tail + (.28 if scene == 4 else 0.0))
	if scene == 0 or under_loft:
		var outgoing := _first_page if scene == 0 else _loft_scene
		_scene_cut = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_scene_cut.tween_property(outgoing, "modulate:a", 0.0, lead)
		if under_loft:
			_scene_cut.tween_callback(outgoing.hide)
			await _clear_paper(true)
			await _wait_or_skip(lead - FADE_INK - overlap)
		else:
			_scene_cut.parallel().tween_property(_skip_button, "modulate:a", 1.0, .36).set_delay(lead - .36)
			_scene_cut.tween_callback(_first_page.queue_free)
			await _wait_for_motion(_scene_cut)
	elif scene == 4:
		await _wait_or_skip(.28)
	for index in pages.size():
		if _skip_requested:
			return
		await _read_page(pages[index], index == 0, scene==0)
	if not _skip_requested and scene not in [LOFT_SCENE_INDEX - 1, WRITING_SCENE]:
		# One continuous piece of stationery through the street, the loft
		# and the hill. Only clear it for the source dip and desk change.
		await _clear_paper(scene < 4)


func _process(delta: float) -> void:
	if _revealed:return
	# The original recording has its own clock, including during the loft insert.
	if is_instance_valid(_music) and _music.playing and not _revealed:
		var beat := _music.get_playback_position() + AudioServer.get_time_since_last_mix()
		var left := _music.stream.get_length() - beat
		if left<=2.6:_start_reading_music()
		_music.volume_linear = SCORE_GAIN * smoothstep(0.0, SCORE_ATTACK, beat) * smoothstep(0.0, SCORE_RELEASE, left)
	if _writing_anne or not is_instance_valid(_video) or _closing_title:
		return
	var position_seconds := _video.stream_position
	# Keep the original brush frames and cadence elsewhere. The score plays at
	# its recorded pitch while the sunset wipe takes about a third longer.
	var twilight := smoothstep(7.58, 7.83, position_seconds) * (1.0 - smoothstep(8.62, 8.87, position_seconds))
	var target := lerpf(_shot_rate, minf(_shot_rate, .72), twilight)
	var speed := move_toward(_video.speed_scale, target, RATE_SLEW * minf(delta, .05))
	if _source_limit >= 0.0 and position_seconds >= _source_limit:
		_video.paused = true
		if _loft_scene.modulate.a >= .999:
			_shot_rate = .12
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
	if _revealed or _skip_requested:return
	_attach_bed()
	if _reading_music.playing or not _reading_music.stream:return
	_reading_music.play()
	_reading_fade=create_tween()
	_reading_fade.tween_property(_reading_music,"volume_linear",0.40,1.65).set_trans(Tween.TRANS_SINE)

func _show_loft_interlude(pages: Array) -> void:
	_source_limit = -1.0
	_video.paused = true
	_loft_scene.show()
	_loft_blend = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_loft_blend.tween_property(_loft_scene, "modulate:a", 1.0, LOFT_ENTER)
	# Only run the hidden brush wipe once the opaque loft covers the film.
	# The same forward-only decoder then holds at the first hill frame.
	_loft_blend.tween_callback(_pace_source.bind(SOURCE_SHOTS[LOFT_SCENE_INDEX + 1].x, 1.0))
	await _clear_paper(true)
	await _wait_or_skip(LOFT_ENTER - FADE_INK - INK_OVERLAP)
	for index in pages.size():
		if _skip_requested: return
		await _read_page(pages[index], index == 0)


func _reading_seconds(copy: String, bookshop:=false) -> float:
	# Instant controls how text appears. Like Normal, it gives a full reading interval.
	var factor := 1.0
	if text_speed == "slow": factor = 1.25
	elif text_speed == "fast": factor = 0.90
	var units := copy.replace("\n", " ").split(" ", false).size() if locale == "en" else copy.replace("\n", "").length()
	# Use the same tempo for subtitle holds and the footage behind them.
	if text_speed != "slow":
		factor *= .80 if bookshop else .87
	return maxf(2.1, factor * units / (3.0 if locale == "en" else 7.2))


func _read_page(copy: String, new_scene: bool, bookshop:=false) -> void:
	_turn_page(copy, new_scene)
	var remaining := _reading_seconds(copy,bookshop)
	var was_readable := false
	while remaining > 0.0 and not _skip_requested:
		await get_tree().process_frame
		var readable := _copy.text == copy and _copy.modulate.a * _copy.self_modulate.a * modulate.a >= 0.95
		if was_readable and readable:
			remaining -= minf(get_process_delta_time(), 0.10)
			# Use the still loft, never the scene dissolve or the moving film.
			# A skip leaves unfinished poses to the normal counter queue.
			if not _skip_requested and remaining > 0.45 and _video.paused and _loft_scene.visible and _loft_scene.modulate.a >= 0.999:
				const Cast = preload("res://scripts/rebuild/supplied_character_art.gd")
				const POSES := ["nanxing_smile", "nanxing_neutral", "nanxing_happy"]
				if _portrait_index < POSES.size() and Cast.prepare_one(POSES[_portrait_index]):
					_portrait_index += 1
		was_readable = readable


func _update_paper_light(seconds: float) -> void:
	var hi := clampi(LIGHT_TIMES.bsearch(seconds), 1, LIGHT_TIMES.size() - 1)
	var mix_time := smoothstep(LIGHT_TIMES[hi - 1], LIGHT_TIMES[hi], seconds)
	var left := (LIGHT_LEFT[hi - 1] as Color).lerp(LIGHT_LEFT[hi], mix_time).lerp(LOFT_LIGHT_LEFT, _loft_scene.modulate.a)
	var right := (LIGHT_RIGHT[hi - 1] as Color).lerp(LIGHT_RIGHT[hi], mix_time).lerp(LOFT_LIGHT_RIGHT, _loft_scene.modulate.a)
	_paper_material.set_shader_parameter("left_light", Vector3(left.r, left.g, left.b))
	_paper_material.set_shader_parameter("right_light", Vector3(right.r, right.g, right.b))
	var ink_light := left.lerp(right, 0.5)
	_copy.self_modulate = Color(ink_light.r, ink_light.g, ink_light.b, _copy.self_modulate.a)


func _turn_page(copy: String, new_scene: bool) -> void:
	if is_instance_valid(feedback):
		feedback.play("paper", -8.0 if new_scene else -12.0)
	if _page_ink:
		_page_ink.kill()
	_page_ink = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not _copy.text.is_empty():
		_page_ink.tween_property(_copy, "modulate:a", 0.0, FADE_INK)
	else:
		_copy.modulate.a = 0.0
	_page_ink.tween_callback(_set_caption.bind(copy))
	_page_ink.tween_property(_roll, "modulate:a", .98, APPEAR_INK)
	_page_ink.parallel().tween_property(_copy, "modulate:a", 1.0, APPEAR_INK)


func _clear_paper(keep_scroll := false) -> void:
	if _skip_requested: return
	if _page_ink: _page_ink.kill()
	_page_ink = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_page_ink.tween_property(_copy, "modulate:a", 0.0, FADE_INK)
	if not keep_scroll:
		_page_ink.tween_property(_roll, "modulate:a", 0.0, FADE_SCROLL)
	await _wait_for_motion(_page_ink)
	if not _skip_requested:
		_copy.text = ""


func _set_caption(copy:String)->void:
	# Measure Anne’s pen face before the page appears. A long line
	# should never spill onto a curl or push a lone word onto a third line.
	var font:=_copy.get_theme_font("font")
	var points:=45 if locale=="en" else 46
	for line:String in copy.split("\n"):
		while points>28 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>INK_WIDTH-4.0:
			points-=1
	_copy.add_theme_font_size_override("font_size",points)
	_copy.text=copy


func _read_at_desk(pages: Array) -> void:
	await _run_to_source(SOURCE_SHOTS[WRITING_SCENE].y)
	if _skip_requested: return
	var right_room_time := _page_budget(pages.slice(0, -1))
	_pace_source(RIGHT_ROOM_HOLD, right_room_time)
	var last_page := pages.size() - 1
	for index in range(last_page):
		await _read_page(pages[index], index == 0)
		if _skip_requested:return
	# Clear the earlier words on their own side of the post office. Run the
	# supplied wipe once, then bring up the final words over the writing hand.
	await _clear_paper()
	if _skip_requested: return
	_reading_at_desk = true
	await _run_to_source(COUNTER_REVEALED)
	if _skip_requested:return
	# The last pan hands off to a live writing hand, not a paced shot.
	# Ease back to the recorded cadence through the end of the stroke.
	_shot_rate = 1.0
	# Give the sound of the paper and sea room before the title and the guitar.
	if _reading_music.playing:
		_reading_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_reading_fade.tween_property(_reading_music, "volume_linear", .12, _reading_seconds(pages[last_page]))
	await _read_page(pages[last_page], false)
	if _skip_requested:return
	# Never leave the writing hand mid-stroke on Fast or on a slow decoder.
	var tail_wait := 3.0
	while not _skip_requested and not _desk_hold.visible and _video.is_playing() and tail_wait > 0.0:
		await get_tree().process_frame
		tail_wait -= get_process_delta_time()
	if _skip_requested:return
	await _clear_paper()
	await _wait_or_skip(.32)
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
	dissolve.tween_property(_end_title, "modulate:a", 1.0, 0.85).set_delay(0.25)
	await _wait_for_motion(dissolve)


# After Grandma's last filmed stroke, the handwriting changes to Anne's.
const ANNE_ZH := "这封信，我已经读过很多遍了。外婆去世以后，我有时还是会下意识地想给她写信。最近尤其如此，我对自己的生活有些迷茫，也有很多事情想听听她的看法。以前总觉得日子还长，攒着一些琐碎的小事，想着下次见面再慢慢讲给她听。现在才发现，原来连这些小事，我都那么想念。外婆曾在 Solmere 经营一家小小的邮局。小时候，我很喜欢听她讲送信途中遇到的人和事。有些故事听过好几遍，我还是会缠着她再讲一次。我想去那里住上一段时间，替她照看几天邮局，走一走她每天送信经过的街道，也去认识那些曾经陪伴她生活的人。我知道，无论我去哪里，都不可能再见到她了。可我还是想离她近一点。"
const ANNE_EN := "I've read this letter so many times. Even after Grandma died, I still catch myself wanting to write to her. Especially lately. I'm not quite sure where my life is going, and there are so many things I'd like to hear her thoughts on. I used to think we had plenty of time. I'd save up all sorts of little things to tell her the next time I saw her. Now I realise how much I miss even those little things.\nGrandma used to run a small post office in Solmere. When I was little, I loved hearing about the people she met and the things that happened on her rounds. I'd ask her to tell some of those stories again, even if I'd already heard them a dozen times. I want to spend a little while there, look after her post office for a few days, walk the streets she used to deliver letters on, and meet the people who were part of her life. I know that wherever I go, I won't get to see her again. But I'd still like to feel a little closer to her."

const SALUTATION=preload("res://scripts/campaign/closing_memories.gd")
const ANNE_HAND=preload("res://scripts/rebuild/character_handwriting.gd")

func _anne_hand(english:bool)->Font:
	if english:return ANNE_HAND.dialogue_font_for("Anne",true)
	# Keep Anne's slant, but use the finer WenKai letter pen on the
	# manuscript and scroll. Do not change her shared dialogue face.
	var face:=FontVariation.new()
	face.base_font=ANNE_HAND.PEN
	face.variation_transform=ANNE_HAND.font_for("Anne").variation_transform
	face.variation_embolden=.24
	face.fallbacks=[ANNE_HAND.MARKER]
	return face

# The original label owns wrapping and pen positions. Keep a word on the
# same canvas item so a ligature (e.g. the ffi in office) is shaped only once.
# Finished groups stay cached for the remainder of the shot.
func _ink_run(run:Control,copy:String,first:int,end:int,boxes:Array[Rect2],face:Font,pt:int,en:bool)->void:
	var baseline:=face.get_ascent(pt)
	var ink:=Color(str(ANNE_HAND.profile("Anne")[2]))
	var limit:=mini(end,_anne_ink.visible_characters if _anne_ink else copy.length())
	var i:=first
	while i<limit:
		var start:=i
		var box:=boxes[start]
		i+=1
		if not box.has_area() or copy[start] in [" ","\n"]:continue
		if en:
			while i<limit and copy[i] not in [" ","\n"]:i+=1
		# Pressure changes the ink gently along the line. Keep the letter
		# forms and baseline intact while the moving nib supplies the gesture.
		var nib:=box.position+Vector2(0,baseline)
		ink.a=.982+.018*sin(box.position.x*.009+box.position.y*.032)
		if en:run.draw_string(face,nib,copy.substr(start,i-start),HORIZONTAL_ALIGNMENT_LEFT,-1,pt,ink)
		else:run.draw_char(face,nib,copy[start],pt,ink)

func _write_anne(remaining_hold:float=0.0)->void:
	const P=preload("res://scripts/ui/town_stationery.gd")
	const Tools=preload("res://modules/letter_office/desk_tools.gd")
	var table:=Control.new()
	UI.place(table,self,Rect2(0,0,1600,900))
	# The same cut of the same sheet, at the salutation's own magnification.
	var fibre:=SALUTATION.photo(table,P.stock())
	fibre.name="SalutationPaper"
	fibre.scale=Vector2.ONE*1.105
	fibre.position=Vector2(-52,-33)
	var stock:=P.quiet(Control.new(),table,Rect2(145,25,1310,817))
	# Measure the same Label during the existing title hold. The pen
	# remains inactive until that hold ends, including on Space / Enter.
	table.mouse_filter=Control.MOUSE_FILTER_IGNORE
	table.modulate.a=0
	_finish_line=false
	_pen_down=false
	_pen_ready=false
	_pen_paused=false
	move_child(_skip_button,-1)
	var en:=locale=="en"
	# Both languages turn from missing Grandma to her post office here.
	# The extra Chinese line break is layout only. Keep the original text
	# as the clock for the quill, including its punctuation pauses.
	var letter:=ANNE_EN if en else ANNE_ZH
	var copy:=letter if en else letter.replace("想念。外婆","想念。\n外婆")
	var layout_break:=-1 if en else copy.find("\n")
	var column:=1190 if en else 1130
	var page:=Rect2((stock.size.x-column)*.5,56,column,704)
	var ink_label:=UI.label(stock,"",page,34,Color("50464a"))
	ink_label.clip_text=true
	ink_label.size=page.size
	ink_label.text=copy
	var hand:=_anne_hand(en)
	ink_label.add_theme_font_override("font",hand)
	ink_label.add_theme_constant_override("line_spacing",6)
	ink_label.visible_characters_behavior=TextServer.VC_CHARS_AFTER_SHAPING
	ink_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	for pt in range(47,21,-1):
		ink_label.add_theme_font_size_override("font_size",pt)
		if ink_label.get_line_count()*(ink_label.get_line_height()+6)<=page.size.y:break
		# Measure one candidate per draw during the existing title hold.
		# On a slow machine finish immediately when the hold is spent.
		if remaining_hold>0:
			await get_tree().process_frame
			if _skip_requested:return
			remaining_hold-=get_process_delta_time()
	ink_label.self_modulate.a=0
	var boxes:Array[Rect2]=[]
	var runs:Array[Control]=[]
	var point_size:=ink_label.get_theme_font_size("font_size")
	var groups:=PackedInt32Array()
	var start:=0
	while start<copy.length():
		var end:=mini(start+32,copy.length())
		if en:
			while end<copy.length() and copy[end] not in [" ","\n"]:end+=1
		for index in range(start,end):
			boxes.append(ink_label.get_character_bounds(index))
			groups.append(runs.size())
		var run:=P.quiet(Control.new(),stock,ink_label.get_rect())
		run.name="PenRun"+str(start)
		run.hide()
		run.draw.connect(_ink_run.bind(run,copy,start,end,boxes,hand,point_size,en))
		runs.append(run)
		start=end
		if runs.size()%2==0 and remaining_hold>0:
			await get_tree().process_frame
			if _skip_requested:return
			remaining_hold-=get_process_delta_time()
	if remaining_hold>0:await _wait_or_skip(remaining_hold)
	if _skip_requested:return
	table.mouse_filter=Control.MOUSE_FILTER_STOP
	stock.name="AnneLetter"
	ink_label.name="Handwriting"
	_anne_ink=ink_label
	_skip_button.text="Skip · Esc" if en else "跳过 · Esc"
	_skip_button.size=Vector2(160,52)
	_skip_button.position=Vector2(1416,12)
	ink_label.visible_characters=0
	for run in runs:run.show()
	var pen:=Control.new()
	pen.name="AnneQuill"
	P.quiet(pen,stock,Rect2(0,0,1,1))
	pen.scale=Vector2.ONE*.74
	pen.rotation=.46
	pen.draw.connect(Tools.pen.bind(pen,-Tools.NIB))
	var guide:=P.text(table,"",Rect2(174,818,1252,54),27,Color("725844"),true,hand)
	guide.name="WritingPace"
	pen.hide()
	_scene_cut=create_tween().set_parallel(true)
	_scene_cut.tween_property(_end_title,"modulate:a",0.0,.45)
	_scene_cut.tween_property(table,"modulate:a",1.0,.6).set_delay(.12)
	if not reduce_desk_motion:_scene_cut.tween_property(stock,"position:y",25.0,.62).from(44.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_instance_valid(feedback):feedback.play("paper",-8.0)
	await _wait_for_motion(_scene_cut)
	if _skip_requested:return
	_pen_ready=true
	_skip_button.accessibility_name="Skip Anne’s letter (Escape)" if en else "跳过 Anne 的手写信（Esc）"
	_skip_button.modulate.a=1.0
	_skip_button.show()
	var rate:=float({"slow":9,"normal":14,"fast":24,"instant":32}.get(text_speed,14))
	if en:rate*=2.55
	var count:=0.0
	var pen_hint:="Hold to write   ·   Click to reveal   ·   Space to pause" if en else "按住落笔　·　轻点读完　·　空格停笔"
	var last:=Vector2.ZERO
	var reached:=0.0
	while not _skip_requested and not _finish_line and count<letter.length():
		await get_tree().process_frame
		var dt:=minf(.08,get_process_delta_time())
		guide.text=("Hold to write   ·   Space for auto" if en else "按住接着写　·　空格自动落笔") if _pen_paused else (pen_hint if count<rate*5 else "")
		if _pen_paused:continue
		if _pen_down:_pen_time+=dt
		# Movement brings the next strokes forward. Letting go never erases a word.
		var distance:=minf(64,_pen_travel-reached)
		reached=_pen_travel if _pen_down else 0.0
		var before:=_anne_ink.visible_characters
		var cadence:=1.03+.112*sin(count*.47)
		if letter[int(count)] in ["，","。","？","！",".",",","?","!","\n"]:cadence=.48 if en else .67
		count+=dt*rate*cadence*(1.48 if _pen_down else 1.0)
		if _pen_down:count+=clampf(distance,0,64)/19.0
		var shown:=int(count)
		if layout_break>=0 and shown>layout_break:shown+=1
		_anne_ink.visible_characters=mini(copy.length(),shown)
		var at:=maxi(_anne_ink.visible_characters-1,0)
		if _anne_ink.visible_characters!=before:
			for i in range(groups[before],groups[at]+1):runs[i].queue_redraw()
		var glyph:=boxes[at]
		if reduce_desk_motion or not glyph.has_area():continue
		pen.show()
		var target:=_anne_ink.position+glyph.position+Vector2(glyph.size.x*(.82+.51*fmod(count,1.0)),glyph.size.y*.76+sin(count*3.5)*2.7)
		if last==Vector2.ZERO or absf(last.y-target.y)>20 or last.distance_to(target)>64:pen.position=target
		else:pen.position=pen.position.lerp(target,1.0-exp(-dt*81))
		last=target
		pen.rotation=.46+.028*cos(count*2.3)
	if _skip_requested:return
	_pen_down=false
	_pen_ready=false
	_anne_ink.visible_characters=copy.length()
	for run in runs:run.queue_redraw()
	guide.text=""
	var rest:=pen.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	rest.tween_property(pen,"position",Vector2(1345,705),.4)
	rest.tween_property(pen,"rotation",-.08,.4)
	var left:=7.0 if text_speed=="slow" else 4.5
	while not _skip_requested and left>0:
		await get_tree().process_frame
		if not _pen_paused:left-=get_process_delta_time()
		guide.text=("Space to resume" if en else "空格继续") if _pen_paused else ""
	_anne_ink=null

func _wait_or_skip(seconds:float) -> void:
	# Use the same clock as the image tweens, including during fixed-rate capture.
	while not _skip_requested and seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()

func _wait_for_motion(motion:Tween)->void:
	while motion.is_running() and not _skip_requested:
		await get_tree().process_frame
	if _skip_requested and motion.is_running():motion.kill()


func close_for_quit()->void:
	if _revealed:return
	_closing_game=true
	_request_skip()

func _request_skip() -> void:
	if _skip_requested or _revealed:return
	# One click skips one part. Don't forward a double press into the quill.
	if _writing_anne and not _closing_game and not _skip_button.visible:return
	_skip_requested = true
	_video.paused=true
	for motion:Tween in [_page_ink,_loft_blend,_scene_cut]:
		if motion:motion.kill()


func _reveal_and_finish(prepare_arrival: Callable) -> void:
	if _revealed:return
	# Anne's page is the reason for the journey. It survives a film skip,
	# including Esc during the first fade or the last desk dissolve.
	if not _closing_game:
		var skipped:=_skip_requested or _video.stream==null
		_writing_anne=true
		_skip_requested=false
		_skip_button.hide()
		if skipped:
			modulate.a=1.0
			_video.paused=true
			_backdrop.show()
		await _write_anne(.18 if skipped else 1.10)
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
	# Closing the window is never evidence that Anne finished the page.
	if prepare_arrival.is_valid() and not _closing_game:
		await get_tree().process_frame
		await prepare_arrival.call()
	if is_instance_valid(_handoff_cover):
		_handoff_cover.set_progress(1.0)
	if is_instance_valid(feedback):feedback.set_opening_active(false)
	if is_instance_valid(_handoff_cover):
		await _handoff_cover.uncover(true, -5.0, 0.72)
	completed.emit()

func _exit_tree()->void:
	if _reading_task>=0:
		WorkerThreadPool.wait_for_task_completion(_reading_task)
		_reading_task=-1
	if is_instance_valid(feedback):feedback.set_opening_active(false)
