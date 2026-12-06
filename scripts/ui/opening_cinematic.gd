extends Control
## Bilingual opening-film presentation, using the user's supplied video and scroll.
signal loading_covered
signal completed

const UI = preload("res://scripts/ui/paper_ui.gd")
const EN_LINES: Array = [
	["In Solmere, every street ended at the sea and I knew most of the faces I passed.", "There was a bookstore on the corner that smelled of rain and old paper,\nand I read the first pages of books I never bought."],
	["One by one, the lights went out until all I could hear was the sea.\nI walked home and that was the day done."],
	["Sometimes I'd sit on the bed in the loft with a book.\nIt was the place I knew best, and the window looked straight out to sea.", "I'd read a while, look at the water, read again, and the afternoon just went."],
	["Up on the hill, we stood at the railing with the wind in our hair. Neither of us sat.\nShe pointed past the water and said she'd get there someday while the sun took forever going down."],
	["When it got dark, we just stood there.\nNobody said go, so we listened to the sea."],
	["I still see myself at that desk, pen scratching, envelopes pushed aside.\nI'd tuck in a flower if I had one or fold a corner if I didn't.\nI wrote to a lot of people without thinking much about it."],
	["Years later, with my hands on the wood of that post office desk, I almost remembered something.", "I tried the window, the counter, the chair by the door.\nI put the paper down and picked it up again, but nothing came.", "Back at the old desk, my elbow settled into the worn groove\nand that was where I finally wrote something."]
]
const ZH_LINES: Array = [
	["在索尔梅尔，每条街的尽头都是海，路上的人我大多叫得出名字。", "街角有间书店，有雨和旧纸的气味，\n我只读那些没买走的书的第一页。"],
	["灯一盏一盏灭掉，最后只剩海的声音。\n我走回家，一天就这么过去了。"],
	["有时我坐在阁楼的床上看书。\n那是我最熟悉的地方，窗子正对着海。", "我读一会儿，看看海，再读一会儿，下午就这么过去了。"],
	["山坡上，我和她站在栏杆边，风吹着头发，谁也没坐。\n她指着海那边，说总有一天要去，太阳迟迟不落。"],
	["天黑了，我们就那么站着，谁也没说走。\n海在响，我们听着。"],
	["我还能看见自己坐在那张书桌前，信封推到一边，笔沙沙地写。\n手边有花就夹一朵，没有就折个纸角。\n我给很多人写过信，从没多想。"],
	["多年后，我站在那张邮局桌前，手搁在木头上，差点想起什么。", "窗边、柜台、门旁的椅子，我都试过了。\n信纸放下又拿起，还是想不起来。", "回到旧书桌，手肘搁进磨出的凹痕。\n就在那里，我终于写下了点什么。"]
]
# Seconds on the authored 30 fps film, excluding the inserted loft memory.
const FILM_PAGE_ENDS := [[1.60, 3.72], [5.50], [], [7.92], [11.33], [14.15]]
const LAST_SCENE := 6
const DESK_HOLD_FROM := 17.0
const DESK_FRAME := preload("res://assets/authoring/opening_20261204/desk_last_frame.webp")
const TITLE_ART := preload("res://assets/authoring/opening_cover_20261204/elements/logo.png")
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
var feedback: AudioFeedback
var _skip_requested := false
var _revealed := false
var _roll: TextureRect
var _copy: Label
var _loft_scene: TextureRect
var _desk_hold: TextureRect
var _end_title: TextureRect
var _page_ink: Tween
var _paper_material: ShaderMaterial
var _reading_at_desk := false
var _closing_title := false
var _backdrop: ColorRect
var _video: VideoStreamPlayer
var _music: AudioStreamPlayer
var _ocean_tail: AudioStreamPlayer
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
	_video.stream = load("res://assets/authoring/opening_20261204/solmere_opening.ogv") as VideoStream
	_video.audio_track = -1
	_video.bus = "SolmereAmbience"
	_video.volume_db = -60.0
	_video.expand = true
	_video.loop = false
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_video, self, Rect2(0, 0, 1600, 900))
	_music = AudioStreamPlayer.new()
	_music.name = "OriginalOpeningMusic"
	_music.stream = load("res://assets/authoring/opening_20261204/solmere_opening_embedded_audio.ogg") as AudioStream
	_music.bus = "SolmereAmbience"
	_music.volume_db = -60.0
	add_child(_music)
	_loft_scene = TextureRect.new()
	_loft_scene.name = "LoftMemoryScene"
	_loft_scene.texture = load("res://assets/authoring/opening_cover_20261205/loft_bedroom.png") as Texture2D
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
	_roll = TextureRect.new()
	_roll.name = "RestoredScroll"
	_roll.texture = load("res://assets/authoring/opening_cover_20261204/scroll_overlay_clean.png") as Texture2D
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
	_copy.add_theme_font_size_override("font_size", 27 if locale == "en" else 26)
	_copy.add_theme_color_override("font_color", Color("62452f"))
	_copy.add_theme_color_override("font_shadow_color", Color(0.38, 0.27, 0.17, 0.16))
	_copy.add_theme_constant_override("shadow_offset_x", 1)
	_copy.add_theme_constant_override("shadow_offset_y", 1)
	_copy.add_theme_constant_override("line_spacing", 4)
	_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_copy, self, Rect2(175, 636, 1250, 220))
	_end_title = TextureRect.new()
	_end_title.name = "OpeningEndTitle"
	_end_title.texture = TITLE_ART
	_end_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_end_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_end_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_title.modulate.a = 0.0
	UI.place(_end_title, self, Rect2(500, 300, 600, 300))
	_skip_button = Button.new()
	_skip_button.name = "SkipOpening"
	_skip_button.text = "跳过  ›" if locale != "en" else "Skip  ›"
	_skip_button.add_theme_font_size_override("font_size", 19)
	_skip_button.add_theme_color_override("font_color", Color(1.0, 0.97, 0.89, 0.84))
	_skip_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_skip_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_skip_button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_skip_button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_skip_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_skip_button.pressed.connect(_request_skip)
	UI.place(_skip_button, self, Rect2(1390, 824, 155, 48))
	grab_focus.call_deferred()


func _input(event:InputEvent) -> void:
	if not is_visible_in_tree():return
	if _revealed:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_request_skip()
		get_viewport().set_input_as_handled()


func start_sequence(handoff_cover:Control=null) -> void:
	_handoff_cover=handoff_cover
	if _video.stream == null:
		push_error("The supplied opening video could not be loaded.")
		await _reveal_and_finish()
		return
	if is_instance_valid(feedback):feedback.opening_music_duck=true
	_video.play()
	# The live cover remains visible until the decoder advances.
	var first_frame_deadline := Time.get_ticks_msec() + 1000
	while _video.stream_position <= 0.0 and _video.is_playing() and not _skip_requested and Time.get_ticks_msec() < first_frame_deadline:
		await get_tree().process_frame
	if _skip_requested:
		await _reveal_and_finish()
		return
	var entrance := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	entrance.tween_property(self, "modulate:a", 1.0, 0.66)
	entrance.tween_callback(_backdrop.show)
	_music.play()
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_roll, "modulate:a", 0.98, 0.45)
	var music_in:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	music_in.tween_property(_music,"volume_db",-5.0,0.85)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var lines:Array = EN_LINES if locale == "en" else ZH_LINES
	for scene: int in range(LAST_SCENE):
		if _skip_requested:
			break
		if scene == LOFT_SCENE_INDEX:
			await _show_loft_interlude(lines[scene])
			continue
		for page: int in range(lines[scene].size()):
			if _skip_requested:
				break
			_turn_page(scene, lines[scene][page], page == 0)
			var until: float = FILM_PAGE_ENDS[scene][page]
			while not _skip_requested and _video.is_playing() and _video.stream_position < until:
				await get_tree().process_frame
	if not _skip_requested:
		await _read_at_desk(lines[LAST_SCENE])
	if is_instance_valid(_skip_button):
		_skip_button.hide()
	await _reveal_and_finish()


func _process(_delta: float) -> void:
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
	if not _video.paused and position_seconds >= 11.0 and position_seconds < 11.85:
		visibility = 1.0 - smoothstep(11.0, 11.33, position_seconds) + smoothstep(11.42, 11.85, position_seconds)
	_roll.self_modulate.a = visibility
	_copy.self_modulate.a = visibility
	# The last live frame is followed by black at frame 518. Keep its exact desk
	# composition under the closing lines, including on a slow rendering frame.
	if _reading_at_desk and (position_seconds >= DESK_HOLD_FROM or not _video.is_playing()):
		_desk_hold.show()


func _show_loft_interlude(pages: Array) -> void:
	_video.paused = true
	var music_out := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	music_out.tween_property(_music, "volume_db", -60.0, 0.55)
	_start_ocean_tail()
	_turn_page(LOFT_SCENE_INDEX, pages[0], true)
	await _wait_for_motion(music_out)
	if _skip_requested:
		return
	var resume_position := _music.get_playback_position()
	_music.stop()
	await _wait_or_skip(_loft_reading_seconds(pages[0]) - 0.55)
	if _skip_requested:
		return
	_turn_page(LOFT_SCENE_INDEX, pages[1], false)
	await _wait_or_skip(_loft_reading_seconds(pages[1]))
	if _skip_requested:
		return
	_music.play(resume_position)
	_video.paused = false
	var music_in := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	music_in.tween_property(_music, "volume_db", -5.0, 0.85)
	if is_instance_valid(_ocean_tail) and _ocean_tail.playing:
		music_in.parallel().tween_property(_ocean_tail, "volume_db", -60.0, 0.85)
		music_in.finished.connect(_ocean_tail.stop)


func _reading_seconds(copy: String, rate_en := 3.4, rate_zh := 6.4) -> float:
	var units := copy.replace("\n", " ").split(" ", false).size() if locale == "en" else copy.replace("\n", "").length()
	return maxf(2.4, 0.55 + units / (rate_en if locale == "en" else rate_zh))


func _loft_reading_seconds(copy: String) -> float:
	return _reading_seconds(copy, 4.4, 8.4)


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
		var loft := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var entering := scene == LOFT_SCENE_INDEX
		loft.tween_property(_loft_scene, "modulate:a", 1.0 if entering else 0.0, LOFT_ENTER if entering else LOFT_EXIT)
	if _page_ink:
		_page_ink.kill()
	_page_ink = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not _copy.text.is_empty():
		_page_ink.tween_property(_copy, "modulate:a", 0.0, 0.14)
	else:
		_copy.modulate.a = 0.0
	_page_ink.tween_callback(_copy.set_text.bind(copy))
	_page_ink.tween_property(_copy, "modulate:a", 1.0, 0.30)


func _read_at_desk(pages: Array) -> void:
	_reading_at_desk = true
	for index: int in range(pages.size()):
		_turn_page(LAST_SCENE, pages[index], index == 0)
		if index == 1:
			_start_ocean_tail()
			if _music.playing:
				var tail := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tail.tween_property(_music, "volume_db", -60.0, 1.2)
		await _wait_or_skip(_reading_seconds(pages[index]))
		if _skip_requested:
			return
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


func _start_ocean_tail() -> void:
	if is_instance_valid(_ocean_tail) and _ocean_tail.playing:return
	var sea_stream:=load("res://assets/audio/foley/sea_bed.ogg") as AudioStreamOggVorbis
	if sea_stream==null:
		return
	_ocean_tail=AudioStreamPlayer.new()
	_ocean_tail.name="TitleCardSea"
	var loop:AudioStreamOggVorbis=sea_stream.duplicate() as AudioStreamOggVorbis
	loop.loop=true
	_ocean_tail.stream=loop
	_ocean_tail.bus="SolmereAmbience"
	_ocean_tail.volume_db=-42.0
	add_child(_ocean_tail)
	_ocean_tail.play(1.0)
	var rise:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rise.tween_property(_ocean_tail,"volume_db",-32.0,0.65)


func _reveal_and_finish() -> void:
	if _revealed:return
	_revealed = true
	_skip_button.hide()
	var tail := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for player: AudioStreamPlayer in [_music, _ocean_tail]:
		if is_instance_valid(player) and player.playing:
			tail.tween_property(player, "volume_db", -60.0, 0.95)
	tail.tween_interval(0.01)
	if is_instance_valid(_handoff_cover):
		_handoff_cover.guard_input = true
		_handoff_cover.show()
		if _closing_title:
			var title_out := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			title_out.tween_property(_end_title, "modulate:a", 0.0, 0.50)
		await _handoff_cover.cover(true, -5.0, 0.88 if _closing_title else 0.68)
	# Change rooms under opaque paper so the first postal frame includes Mossner.
	hide()
	loading_covered.emit()
	if is_instance_valid(_handoff_cover):
		_handoff_cover.set_progress(1.0)
	if tail.is_running():
		await tail.finished
	_video.stop()
	_music.stop()
	if is_instance_valid(feedback):feedback.opening_music_duck=false
	if is_instance_valid(_handoff_cover):
		await _handoff_cover.uncover(true, -5.0, 0.72)
	completed.emit()

func _exit_tree()->void:
	if is_instance_valid(feedback):feedback.opening_music_duck=false
