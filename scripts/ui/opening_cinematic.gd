extends Control
## Bilingual opening-film presentation, using the user's supplied video and scroll.
signal dialogue_reveal
signal completed

const UI = preload("res://scripts/ui/paper_ui.gd")
const EN_LINES: Array = [
	["Solmere. Sea at the end of every street. I knew most of the faces I passed.", "There was a bookstore on the corner that smelled of rain and old paper, and I read the first pages of books I never bought."],
	["Lights out, one by one. Then just the sound of the sea.", "I walked home. That was the day done."],
	["Up on the hill, I stood at the railing with her. Wind in our hair. Neither of us sat.", "She pointed past the water, said she'd get there someday. The sun took forever going down."],
	["It got dark. We just stood there.", "Nobody said go. The sea made its noise. We listened."],
	["I still see myself at that desk. Pen scratching. Envelopes pushed aside.", "A flower if I had one. A folded corner if I didn't.", "I wrote to a lot of people. Never thought much about it."],
	["Years later. That post office desk. My hands on the wood. I almost remembered something.", "Window. Counter. Chair by the door. Paper down, paper up. Nothing.", "Back at the old desk. Elbow in the worn groove. And that was where I finally wrote something."]
]
const ZH_LINES: Array = [
	["Solmere。每条街尽头都是海。路上的人，我大多叫得出名字。", "街角有间书店，有雨和旧纸的气味，我只读那些没买走的书的第一页。"],
	["灯一盏一盏灭掉。然后只剩海的声音。", "我走回家。一天就这么过去了。"],
	["山坡上，我和她站在栏杆边。风吹着头发。谁也没坐。", "她指着海那边，说总有一天要去。太阳迟迟不落。"],
	["天黑了。我们就那么站着。", "谁也没说走。海在响。我们听着。"],
	["我还能看见自己坐在那张书桌前。笔沙沙地写。信封推到一边。", "手边有花就夹一朵。没有就折个纸角。", "我给很多人写过信。从没多想。"],
	["多年后。那张邮局桌前。我的手搁在木头上。我差点想起什么。", "窗边。柜台。门旁椅子。信纸放下，拿起。都不行。", "回到旧书桌。手肘搁进磨出的凹痕。就在那里，我终于写下了点什么。"]
]
const BEAT_SECONDS := [4.0, 2.7, 4.0, 2.8, 4.8, 4.0]
const BEAT_TINTS := [
	Color(1.0, 0.98, 0.91),
	Color(0.98, 0.93, 0.84),
	Color(1.0, 0.92, 0.81),
	Color(0.84, 0.90, 1.0),
	Color(1.0, 0.96, 0.86),
	Color(0.88, 0.93, 1.0)
]

var locale := "zh"
var feedback: AudioFeedback
var _skip_requested := false
var _revealed := false
var _roll: TextureRect
var _copy: Label
var _logo: TextureRect
var _video: VideoStreamPlayer
var _soundtrack: AudioStreamPlayer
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
	_video.expand = true
	_video.loop = false
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_video, self, Rect2(0, 0, 1600, 900))
	_roll = TextureRect.new()
	_roll.name = "RestoredScroll"
	_roll.texture = load("res://assets/authoring/opening_cover_20261204/scroll_overlay_upscaled.png") as Texture2D
	_roll.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_roll.stretch_mode = TextureRect.STRETCH_SCALE
	_roll.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll.modulate = Color(BEAT_TINTS[0].r, BEAT_TINTS[0].g, BEAT_TINTS[0].b, 0.0)
	UI.place(_roll, self, Rect2(75, 620, 1450, 255))
	_copy = Label.new()
	_copy.name = "HandwrittenMemory"
	_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_copy.clip_text = true
	_copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_copy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_copy.add_theme_font_override("font", load("res://assets/fonts/Caveat.ttf") if locale == "en" else load("res://assets/fonts/handwriting/LongCang-Regular.ttf"))
	_copy.add_theme_font_size_override("font_size", 29 if locale == "en" else 28)
	_copy.add_theme_color_override("font_color", Color("403024"))
	_copy.add_theme_color_override("font_shadow_color", Color(0.38, 0.27, 0.17, 0.18))
	_copy.add_theme_constant_override("shadow_offset_x", 1)
	_copy.add_theme_constant_override("shadow_offset_y", 1)
	_copy.add_theme_constant_override("line_spacing", 2)
	_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_copy, self, Rect2(225, 636, 1150, 220))
	_logo = TextureRect.new()
	_logo.name = "DearSomewhereEndCard"
	_logo.texture = load("res://assets/authoring/opening_cover_20261204/elements/logo.png") as Texture2D
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_SCALE
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.modulate.a = 0.0
	UI.place(_logo, self, Rect2(500, 322, 600, 274))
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
	_soundtrack = AudioStreamPlayer.new()
	_soundtrack.name = "OpeningSoundtrack"
	_soundtrack.stream = load("res://assets/authoring/opening_20261204/solmere_opening_audio.ogg") as AudioStream
	_soundtrack.bus = "SolmereAmbience"
	_soundtrack.volume_db = -4.0
	add_child(_soundtrack)
	if _soundtrack.stream != null:
		_soundtrack.play()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var lines:Array = EN_LINES if locale == "en" else ZH_LINES
	for index:int in range(lines.size()):
		if _skip_requested:
			break
		await _show_beat(index, lines[index], BEAT_SECONDS[index])
	if not _skip_requested:
		if feedback != null:
			feedback.play("paper")
		_start_ocean_tail()
		var outro := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		outro.tween_property(_roll, "modulate:a", 0.0, 0.48)
		outro.tween_property(_copy, "modulate:a", 0.0, 0.38)
		outro.tween_property(_logo, "modulate:a", 1.0, 0.85).set_delay(0.06)
		await _wait_for_motion(outro)
		await _wait_or_skip(1.20)
	if is_instance_valid(_skip_button):
		_skip_button.hide()
	await _reveal_and_finish()


func _show_beat(index:int, lines:Array, duration:float) -> void:
	var fade_out := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade_out.tween_property(_copy, "modulate:a", 0.0, 0.20)
	fade_out.tween_property(_roll, "modulate", Color(BEAT_TINTS[index].r, BEAT_TINTS[index].g, BEAT_TINTS[index].b, 0.98), 0.72)
	await _wait_for_motion(fade_out)
	if _skip_requested:
		return
	_copy.text = "\n".join(lines)
	_copy.modulate.a = 0.0
	var fade_in := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fade_in.tween_property(_copy, "modulate:a", 1.0, 0.34)
	await _wait_for_motion(fade_in)
	await _wait_or_skip(maxf(0.0, duration - 1.06))
	if index == 4 and not _skip_requested and feedback != null:
		feedback.play("paper")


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
		feedback.play("paper")


func _start_ocean_tail() -> void:
	var sea_stream:=load("res://assets/audio/foley/sea_bed.ogg") as AudioStreamOggVorbis
	if sea_stream==null:
		return
	_ocean_tail=AudioStreamPlayer.new()
	_ocean_tail.name="TitleCardSea"
	var loop:AudioStreamOggVorbis=sea_stream.duplicate() as AudioStreamOggVorbis
	loop.loop=true
	_ocean_tail.stream=loop
	_ocean_tail.bus="SolmereAmbience"
	_ocean_tail.volume_db=-31.0
	add_child(_ocean_tail)
	_ocean_tail.play(1.0)
	var rise:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rise.tween_property(_ocean_tail,"volume_db",-25.0,0.65)
	if is_instance_valid(_soundtrack) and _soundtrack.playing:
		rise.parallel().tween_property(_soundtrack,"volume_db",-45.0,0.65)


func _reveal_and_finish() -> void:
	while is_instance_valid(_handoff_cover) and _handoff_cover.coverage>0.002:
		await get_tree().process_frame
	if not _revealed:
		_revealed = true
		dialogue_reveal.emit()
	var final_fade := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	final_fade.tween_property(self, "modulate:a", 0.0, 0.72)
	if is_instance_valid(_soundtrack) and _soundtrack.playing:
		final_fade.tween_property(_soundtrack, "volume_db", -60.0, 0.72)
	if is_instance_valid(_ocean_tail) and _ocean_tail.playing:
		final_fade.tween_property(_ocean_tail, "volume_db", -60.0, 0.72)
	await final_fade.finished
	if is_instance_valid(feedback):feedback.opening_music_duck=false
	completed.emit()

func _exit_tree()->void:
	if is_instance_valid(feedback):feedback.opening_music_duck=false
