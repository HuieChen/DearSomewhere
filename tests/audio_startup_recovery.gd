extends SceneTree
## Run with a real audio driver, isolated OS profile, --final-save=user://qa/... and --qa-out=...
## Observe peaks only. Do not record any music or alter Windows audio.
const Host = preload("res://scripts/rebuild/final_playable.gd")
const Desk = preload("res://extensions/collage_letter/scripts/audio_manager.gd")
var host: Control
var sound: AudioFeedback
var out := ""
var checks := 0
var failures: Array[String] = []
var levels := {}
var language := "zh"

func _initialize() -> void:
	var isolated := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--final-save=user://qa/") and not ".." in arg: isolated = true
		if arg.begins_with("--qa-out="): out = arg.trim_prefix("--qa-out=")
		if arg == "--english": language = "en"
	if not isolated or out.is_empty() or AudioServer.get_driver_name() == "Dummy":
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(2)
		return
	run.call_deferred()

func voice(player: AudioStreamPlayer) -> int:
	if not is_instance_valid(player) or not player.has_stream_playback(): return 0
	return player.get_stream_playback().get_instance_id()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("FAILED ", label)

func wait(seconds: float) -> void:
	var deadline := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline: await process_frame

func probe(label: String, buses: Array, seconds: float) -> void:
	# Sample post-slider bus meters across multiple native mixer callbacks.
	var peaks := {}
	for bus in buses: peaks[bus] = -200.0
	var deadline := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await process_frame
		for bus in buses:
			var index := AudioServer.get_bus_index(bus)
			peaks[bus] = maxf(peaks[bus], maxf(AudioServer.get_bus_peak_volume_left_db(index, 0), AudioServer.get_bus_peak_volume_right_db(index, 0)))
	levels[label] = peaks
	for bus in buses: check(peaks[bus] > -75.0, label + " / " + bus)
	print("PEAK ", label, " ", peaks)

func run() -> void:
	root.content_scale_size = Vector2i(1600, 900)
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	sound = host.sound
	host.preferences.set_value("language", language)
	await wait(.8)
	check(not sound.music.playing and sound.ambience.playing, "cover surf without guitar")
	await probe("cover", ["Master", sound.AMBIENT_BUS], .55)
	var wind: AudioStreamPlayer = sound._beds["wind_bed.ogg"]
	var keep := voice(wind)
	sound.ambience.stop()
	await wait(.95)
	check(sound.ambience.playing, "stopped surf recovered on the same cover")
	check(keep != 0 and voice(wind) == keep, "no restart of the wind")
	host.preferences.set_value("output_device", "QA headphones (absent)")
	host._settings_page(false)
	await wait(.65)
	var settings: Control = host.modal
	var outputs: Button = settings.controls.output_device
	outputs.pressed.emit()
	check(settings._option_values.output_device.has("Default") and AudioServer.output_device == "Default", "fallback for disconnected device")
	check(host.preferences.values.output_device == "QA headphones (absent)", "temporary disconnect keeps chosen name")
	settings._close_options()
	settings.controls.ListenOutput.pressed.emit()
	var listen := settings.get_node_or_null("Listen") as AudioStreamPlayer
	check(listen != null and listen.playing and listen.bus == &"Master", "Test button plays paper")
	host.preferences.set_value("master", 0.0)
	settings.controls.ListenOutput.pressed.emit()
	await wait(.68)
	check(not listen.playing and AudioServer.is_bus_mute(0), "mute survives Test and loop check")
	host.preferences.set_value("master", .68)
	settings.controls.ambience.drag_ended.emit(true)
	await wait(.12)
	check(listen.playing and listen.bus == sound.AMBIENT_BUS and listen.get_playback_position() > 90.0, "preview starts on the audible swell")
	await wait(.15)
	host._close()
	await wait(.35)
	if host.campaign.journey.has_save():
		push_error("Use a fresh isolated profile for this test")
		quit(2)
		return
	host._start()
	var deadline := Time.get_ticks_msec() + 25000
	while not sound._opening_active and Time.get_ticks_msec() < deadline: await process_frame
	check(sound._opening_active, "first journey opens the film")
	await probe("opening", [sound.MUSIC_BUS, "Master"], 2.15)
	check(not sound.music.playing, "no second score under the film")
	var film := host.get_node_or_null("OpeningCinematic")
	if is_instance_valid(film): film._request_skip()
	deadline = Time.get_ticks_msec() + 25000
	while (host.busy or sound._opening_active) and Time.get_ticks_msec() < deadline: await process_frame
	check(sound.location_id == "post_office" and sound.music.playing, "Skip hands over to town music")
	await probe("office", [sound.MUSIC_BUS, sound.AMBIENT_BUS, "Master"], .9)
	var guitar := voice(sound.music)
	host.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await wait(.2)
	check(guitar != 0 and voice(sound.music) == guitar, "focus does not rewind live music")
	check(AudioServer.output_device == "Default", "focus keeps safe fallback")
	host.preferences.set_value("output_device", "Default")
	var before := sound.music.get_playback_position()
	sound.music.stop()
	wind.stop()
	await wait(.95)
	check(sound.music.playing and wind.playing, "stopped town and wind return")
	check(sound.music.get_playback_position() > before - .75, "guitar resumes near last position")
	host.preferences.set_value("music", 0.0)
	sound.music.stop()
	await wait(.82)
	check(not sound.music.playing and AudioServer.is_bus_mute(AudioServer.get_bus_index(sound.MUSIC_BUS)), "no recovery through music mute")
	host.preferences.set_value("music", .59)
	await wait(.88)
	check(sound.music.playing, "music returns after unmute")
	sound.recorder_focus = true
	await wait(.85)
	check(sound.music.stream_paused, "recorder has intentional silence")
	var track := AudioStreamPlayer.new()
	host.add_child(track)
	track.bus = sound.SFX_BUS
	track.stream = sound._stream("paper_1.wav")
	track.play()
	sound.focus_story_recording(track)
	host.preferences.set_value("sfx", 0.0)
	sound.recorder_playback = true
	await wait(.85)
	check(sound._playback_duck > .94, "inaudible replay does not silence the street")
	sound.recorder_playback = false
	sound.recorder_focus = false
	track.stop()
	track.stream = sound.music.stream
	track.play()
	await wait(1.6)
	check(sound.music.volume_db > -24 and sound._playback_duck > .94, "muted record does not suppress guitar")
	host.preferences.set_value("sfx", .65)
	await wait(.6)
	check(sound.music.volume_db < -30 and sound._playback_duck < .6, "audible record has priority")
	track.stop()
	track.queue_free()
	var desk := Desk.new()
	host.add_child(desk)
	desk.play("FIRE_LOOP")
	check(desk.last_clip == "wick" and desk.pool[0].bus == sound.SFX_BUS, "wick contact has a real effects channel")
	await probe("wick", [sound.SFX_BUS], .58)
	check(not desk.pool[0].playing, "wick does not loop")
	await desk.shutdown_for_quit()
	desk.queue_free()
	var journey = host.campaign.journey
	for day in range(1,6):
		journey.state.day = day
		host.campaign._show_pile()
		await wait(.24)
		sound.play("stamp")
		await probe("desk%d" % day, [sound.SFX_BUS, sound.AMBIENT_BUS, sound.MUSIC_BUS, "Master"], .6)
		host._close()
		await wait(.18)
	journey.state.day = 1
	sound.set_location("ending_still")
	sound.hold_ending(true)
	await wait(.68)
	check(sound.music.stream_paused, "held ending stays paused")
	sound.set_location("title")
	await wait(.77)
	check(not sound.music.playing and sound.ambience.playing, "return to cover")
	check(not sound._stream("absent_test_24.wav") and not sound._streams.has("absent_test_24.wav"), "no cached failure")
	var report := {"checks":checks,"failures":failures,"levels_db":levels,"driver":AudioServer.get_driver_name(),"language":language}
	FileAccess.open(out.path_join("recovery.json"), FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("AUDIO_STARTUP ", language, " checks=", checks, " failures=", failures.size())
	if failures.is_empty():
		host.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:
		await host._close_window_after_save()
		quit(1)
