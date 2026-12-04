extends Control
## Bilingual opening-film presentation, using the user's supplied video and scroll.
signal dialogue_reveal
signal completed

const UI = preload("res://scripts/ui/paper_ui.gd")
const EN_LINES: Array = [
	["Solmere. Sea at the end of every street. I knew most of the faces I passed.", "There was a bookstore on the corner that smelled of rain and old paper,\nand I read the first pages of books I never bought."],
	["Lights out, one by one. Then just the sound of the sea.\nI walked home. That was the day done."],
	["Sometimes I'd sit on the bed in the loft with a book.\nIt was the place I knew best, and the window looked straight out to sea.", "I'd read a while, look at the water, read again, and the afternoon just went."],
	["Up on the hill, I stood at the railing with her. Wind in our hair. Neither of us sat.\nShe pointed past the water, said she'd get there someday. The sun took forever going down."],
	["It got dark. We just stood there.\nNobody said go. The sea made its noise. We listened."],
	["I still see myself at that desk. Pen scratching. Envelopes pushed aside.\nA flower if I had one. A folded corner if I didn't. I wrote to a lot of people. Never thought much about it."],
	["Years later. That post office desk. My hands on the wood. I almost remembered something.", "Window. Counter. Chair by the door. Paper down, paper up. Nothing.", "Back at the old desk. Elbow in the worn groove. And that was where I finally wrote something."]
]
const ZH_LINES: Array = [
	["Solmere。每条街尽头都是海。路上的人，我大多叫得出名字。", "街角有间书店，有雨和旧纸的气味，\n我只读那些没买走的书的第一页。"],
	["灯一盏一盏灭掉。然后只剩海的声音。\n我走回家。一天就这么过去了。"],
	["有时我坐在阁楼的床上看书。\n那是我最熟悉的地方，窗子正对着海。", "我读一会儿，看看海，再读一会儿，下午就这么过去了。"],
	["山坡上，我和她站在栏杆边。风吹着头发。谁也没坐。\n她指着海那边，说总有一天要去。太阳迟迟不落。"],
	["天黑了。我们就那么站着。\n谁也没说走。海在响。我们听着。"],
	["我还能看见自己坐在那张书桌前。笔沙沙地写。信封推到一边。\n手边有花就夹一朵。没有就折个纸角。我给很多人写过信。从没多想。"],
	["多年后。那张邮局桌前。我的手搁在木头上。我差点想起什么。", "窗边。柜台。门旁椅子。信纸放下，拿起。都不行。", "回到旧书桌。手肘搁进磨出的凹痕。就在那里，我终于写下了点什么。"]
]
# Seconds on the authored 30 fps film, excluding the inserted loft memory.
const FILM_PAGE_ENDS := [[1.60, 3.72], [5.50], [], [7.92], [11.33], [14.15]]
const LAST_SCENE := 6
const DESK_HOLD_FROM := 17.0
const DESK_FRAME := preload("res://assets/authoring/opening_20261204/desk_last_frame.webp")
const TITLE_ART := preload("res://assets/authoring/opening_cover_20261204/elements/logo.png")
const LOFT_SCENE_INDEX := 2
const BEAT_TINTS := [
	Color(1.0, 0.98, 0.91),
	Color(0.87, 0.90, 0.98),
	Color(1.0, 0.94, 0.82),
	Color(1.0, 0.91, 0.78),
	Color(0.80, 0.87, 0.99),
	Color(1.0, 0.95, 0.86),
	Color(0.94, 0.92, 0.88)
]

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
var _scene_tint: Tween
var _reading_at_desk := false
var _closing_title := false
var _video: VideoStreamPlayer
var _music: AudioStreamPlayer
var _ocean_tail: AudioStreamPlayer
var _skip_button: Button
var _handoff_cover: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	var video_backdrop := ColorRect.new()
	video_backdrop.color = Color.BLACK
	video_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(video_backdrop, self, Rect2(0, 0, 1600, 900))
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
	_roll.modulate = Color(BEAT_TINTS[0].r, BEAT_TINTS[0].g, BEAT_TINTS[0].b, 0.0)
	UI.place(_roll, self, Rect2(75, 620, 1450, 255))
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
	_music.play()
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
	var resume_position := _music.get_playback_position()
	var music_out := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	music_out.tween_property(_music, "volume_db", -60.0, 0.55)
	_start_ocean_tail()
	_turn_page(LOFT_SCENE_INDEX, pages[0], true)
	await _wait_for_motion(music_out)
	if _skip_requested:
		return
	_music.stop()
	await _wait_or_skip(_reading_seconds(pages[0]) - 0.55)
	if _skip_requested:
		return
	_turn_page(LOFT_SCENE_INDEX, pages[1], false)
	await _wait_or_skip(_reading_seconds(pages[1]))
	if _skip_requested:
		return
	_music.play(resume_position)
	_video.paused = false
	var music_in := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	music_in.tween_property(_music, "volume_db", -5.0, 0.85)
	if is_instance_valid(_ocean_tail) and _ocean_tail.playing:
		music_in.parallel().tween_property(_ocean_tail, "volume_db", -60.0, 0.85)
		music_in.finished.connect(_ocean_tail.stop)


func _reading_seconds(copy: String) -> float:
	var units := copy.replace("\n", " ").split(" ", false).size() if locale == "en" else copy.replace("\n", "").length()
	var rate := 3.4 if locale == "en" else 6.4
	return maxf(3.0, 0.55 + units / rate)


func _turn_page(scene: int, copy: String, new_scene: bool) -> void:
	if is_instance_valid(feedback):
		feedback.play("paper", -5.0)
	if new_scene:
		if _scene_tint:
			_scene_tint.kill()
		_scene_tint = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var tint: Color = BEAT_TINTS[scene]
		tint.a = 0.98
		_scene_tint.tween_property(_roll, "modulate", tint, 0.65)
		_scene_tint.tween_property(_loft_scene, "modulate:a", 1.0 if scene == LOFT_SCENE_INDEX else 0.0, 0.65)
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
	if feedback != null:
		feedback.play("paper",-5.0)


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
	if is_instance_valid(_handoff_cover):
		_handoff_cover.set_loading_enabled(true)
		_handoff_cover.coverage=0.0
	var final_fade := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	final_fade.tween_property(self, "modulate:a", 0.0, 0.56)
	if is_instance_valid(_music) and _music.playing:
		final_fade.tween_property(_music,"volume_db",-60.0,0.95)
	if is_instance_valid(_ocean_tail) and _ocean_tail.playing:
		final_fade.tween_property(_ocean_tail, "volume_db", -60.0, 0.95)
	if is_instance_valid(_handoff_cover):
		await _handoff_cover.cover(true,-5.0)
	if final_fade.is_running():
		await final_fade.finished
	if _video.is_playing():_video.stop()
	if is_instance_valid(_music):_music.stop()
	if is_instance_valid(_handoff_cover):
		await _handoff_cover.uncover(true,-5.0)
	_revealed=true
	dialogue_reveal.emit()
	if is_instance_valid(feedback):feedback.opening_music_duck=false
	completed.emit()

func _exit_tree()->void:
	if is_instance_valid(feedback):feedback.opening_music_duck=false
