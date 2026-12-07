extends Node
## Retail Windows test autoload. Run only in an isolated profile with --cover-qa=<directory>.
var host
var out := ""
var checks := 0
var failures: Array[String] = []
var cues: Array[String] = []
var levels := {}

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cover-qa="):out = arg.trim_prefix("--cover-qa=")
	if not out.is_empty() and "--final-save=user://qa/cover.json" in OS.get_cmdline_user_args():
		run.call_deferred()

func verify(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures.append(detail)
		push_error(detail)

func wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func samples(bus: String) -> AudioEffectCapture:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 4
	AudioServer.add_bus_effect(AudioServer.get_bus_index(bus),capture)
	return capture

func level(capture: AudioEffectCapture) -> float:
	var data := capture.get_buffer(capture.get_frames_available())
	var sum := 0.0
	for frame in data:sum += frame.length_squared()
	return linear_to_db(maxf(.0000001,sqrt(sum / maxf(1,2*data.size()))))

func pointer(point: Vector2, action: String) -> void:
	var pos := get_viewport().get_final_transform()*point
	if action == "move":
		var event := InputEventMouseMotion.new()
		event.position = pos
		event.global_position = pos
		Input.parse_input_event(event)
	else:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.global_position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = action == "down"
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if event.pressed else 0
		Input.parse_input_event(event)
	await get_tree().process_frame

func click(control: Control) -> void:
	for action: String in ["move","down","up"]:
		await pointer(control.get_global_rect().get_center(),action)

func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		Input.parse_input_event(event)
		await get_tree().process_frame

func shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_+".png"))

func run() -> void:
	while get_tree().current_scene == null:await get_tree().process_frame
	host = get_tree().current_scene
	var sound = host.sound
	var en := "--english" in OS.get_cmdline_user_args()
	host.preferences.set_value("language","en" if en else "zh")
	sound.cue_played.connect(func(kind: String,_file: String):cues.append(kind))
	var ambient := samples(sound.AMBIENT_BUS)
	var music := samples(sound.MUSIC_BUS)
	var master := samples("Master")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--check-muted-cover="):
			await check_saved_mute(arg.trim_prefix("--check-muted-cover="),master)
			await finish()
			return
	await wait_seconds(.55)
	levels.cold_ambient_db = level(ambient)
	levels.cold_music_db = level(music)
	levels.cold_master_db = level(master)
	verify(levels.cold_master_db > -45.0, "the first swell reaches the master output")
	verify(levels.cold_ambient_db > -45.0, "shore is audible on first paint without input")
	verify(levels.cold_music_db < -90.0 and not sound.music.playing, "no score on the cover")
	verify(sound.ambience.volume_db > -6 and sound.ambience.get_playback_position() >= 98.0, "surf starts on a recorded swell")
	verify(sound._beds["wind_bed.ogg"].playing and sound._beds["wind_bed.ogg"].volume_db > -26, "wind is in the cover mix")
	await wait_seconds(1.5)
	verify("cover_bird" in cues, "first bird plays while the cover is idle")
	host.preferences.set_value("ambience",0.0)
	verify(AudioServer.is_bus_mute(AudioServer.get_bus_index(sound.AMBIENT_BUS)), "ambience slider silences the seaside")
	host.preferences.set_value("ambience",.85)
	verify(not AudioServer.is_bus_mute(AudioServer.get_bus_index(sound.AMBIENT_BUS)), "ambience slider restores the seaside")
	host.preferences.set_value("master",0.0)
	verify(AudioServer.is_bus_mute(0), "saved master mute remains available")
	host.preferences.set_value("master",.85)
	var start = host.stage.get_node("NewShift")
	var pos: Vector2 = start.get_global_rect().get_center()
	verify(not start.has_node("InteractionAccent"),"start tag has no generic focus or hover mark")
	await pointer(pos,"move")
	await wait_seconds(.17)
	var hit: Rect2 = start.get_global_rect()
	await pointer(pos,"down")
	await wait_seconds(.08)
	verify(start.art.position.y >= 3.0 and start.art.modulate.r < 1.0 and start.get_global_rect() == hit,"ink and paper visibly press together inside a stationary hit area")
	await shot("pressed")
	await pointer(Vector2(920,680),"move")
	await pointer(Vector2(920,680),"up")
	await wait_seconds(.3)
	verify(host.get_node_or_null("OpeningCinematic") == null and not host.busy, "releasing away cancels Start")
	if en:
		start.grab_focus()
		await key(KEY_ENTER)
	else:await click(start)
	var until := Time.get_ticks_msec()+3500
	while host.get_node_or_null("OpeningCinematic")==null and Time.get_ticks_msec()<until:await get_tree().process_frame
	var film = host.get_node_or_null("OpeningCinematic")
	verify(is_instance_valid(film) and cues.count("letter_slide") == 1, "one accepted release lifts the tag into the opening")
	if is_instance_valid(film):
		await wait_seconds(.85)
		verify(film._music.playing and not sound.music.playing,"the opening has its authored score alone on the music bus")
		verify(sound._beds["wind_bed.ogg"].volume_db < -50.0,"cover wind leaves with the title")
		await click(film.get_node("SkipOpening"))
		until=Time.get_ticks_msec()+15000
		while host.busy and Time.get_ticks_msec()<until:await get_tree().process_frame
		verify(sound.music.playing and not sound._opening_active, "guitar enters after film handoff")
		var task = host.stage.find_child("OpenTasks",true,false)
		if is_instance_valid(task):
			verify(task.tooltip_text.is_empty() and not task.accessibility_name.is_empty(), "task paper keeps its accessible name without a duplicate hover caption")
			await pointer(task.get_global_rect().get_center(),"move")
			await wait_seconds(.65)
			await shot("task-hover")
			await click(task)
			verify(is_instance_valid(host.modal) and host.modal.name == "CampaignTasks","task paper opens from the counter")
			await key(KEY_ESCAPE)
		else:verify(false,"task paper present on arrival")
	host._title()
	ambient.clear_buffer()
	await wait_seconds(.6)
	levels.return_ambient_db=level(ambient)
	verify(levels.return_ambient_db > -45 and not sound.music.playing, "return to cover restores shore and ends guitar")
	await wait_seconds(1.3)
	verify(cues.count("cover_bird") >= 2, "bird returns to the cover")
	host.preferences.set_value("ambience",0.0)
	verify(host.preferences.save_settings(), "write the isolated silent preference for the next launch")
	await finish()

func check_saved_mute(setting: String, master: AudioEffectCapture) -> void:
	var sound = host.sound
	var index := 0 if setting == "master" else AudioServer.get_bus_index(sound.AMBIENT_BUS)
	verify(host.preferences.loaded and host.preferences.values[setting] == 0.0 and AudioServer.is_bus_mute(index), "a saved "+setting+" mute is honored on relaunch")
	host.preferences.set_value(setting,.85)
	master.clear_buffer()
	await wait_seconds(.65)
	levels.unmuted_master_db = level(master)
	verify(not AudioServer.is_bus_mute(index) and levels.unmuted_master_db > -45, "unmuting brings back surf without leaving the title")
	host.preferences.set_value("master",0.0 if setting == "ambience" else .85)
	verify(host.preferences.save_settings(), "save the new volume in the isolated profile")

func finish() -> void:
	var sound = host.sound
	var receipt := {"checks":checks,"failures":failures,"driver":AudioServer.get_driver_name(),"levels":levels,"cues":cues}
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(receipt,"  "))
	print("COVER_SHORE ",checks," failed ",failures.size())
	for bus: String in [sound.AMBIENT_BUS,sound.MUSIC_BUS,"Master"]:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.remove_bus_effect(index,AudioServer.get_bus_effect_count(index)-1)
	sound.shutdown()
	await wait_seconds(.35)
	get_tree().quit(0 if failures.is_empty() else 1)
