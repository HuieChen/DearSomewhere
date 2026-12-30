extends SceneTree
## Run with -- --final-save=user://qa/audio-focus/legacy.json [--english].
## Real host and mounted surfaces, deterministic mix ramps. No listening claim.
var host: Control
var sound: Node
var checks := 0
var failures: Array[String] = []
var language := "zh"
var guitar_voice := 0

func _initialize() -> void:
	var isolated := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--final-save=user://qa/") and not arg.contains(".."):isolated = true
		if arg == "--english":language = "en"
	if not isolated:
		push_error("Use a dedicated --final-save=user://qa/... slot")
		quit(1)
		return
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		push_error(label)

func mix(frames := 150) -> void:
	for frame in frames:sound._process(1.0 / 30.0)

func bus_gain(bus: String) -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus)))

func check_guitar(db: float, label: String) -> void:
	mix()
	check(absf(sound.music.volume_db - db) < .15, label + " guitar level")
	check(sound.music.has_stream_playback() and sound.music.get_stream_playback().get_instance_id() == guitar_voice, label + " continuous guitar")

func run() -> void:
	root.unfocusable = true
	root.content_scale_size = Vector2i(1600,900)
	root.size = Vector2i(960,540)
	host = load("res://scripts/rebuild/final_playable.gd").new()
	host.allow_display_changes = false
	root.add_child(host)
	sound = host.sound
	sound.set_process(false)
	host.preferences.values.language = language
	host.preferences.set_value("master",.45)
	host.preferences.set_value("music",.39)
	host.preferences.set_value("sfx",.61)
	host.preferences.set_value("ambience",.27)
	host.core.new_game()
	var journey = host.campaign.journey
	check(journey.new_journey(), "create isolated journey")
	journey.state.intro_seen = true
	sound.set_opening_active(true)
	await host._post_office_room(0)
	mix()
	check(not sound.music.playing, "preparing the office does not start a second score under the film")
	sound.set_opening_active(false)
	await process_frame
	if not sound.music.has_stream_playback():
		check(false, "guitar reached the office")
		finish()
		return
	guitar_voice = sound.music.get_stream_playback().get_instance_id()
	sound.set_opening_active(false)
	check_guitar(-12, "handoff and repeated cleanup")
	var channels: Dictionary = sound.get_volumes()
	check(channels == {"music":.39,"effects":.61,"ambience":.27}, "host sliders reach their own channels")
	for day in range(1,6):
		journey.state.day = day
		host.campaign._show_pile()
		mix(1)
		check(sound.music.volume_db < -12 and sound.music.volume_db > -18, "smooth desk entry day %d" % day)
		check_guitar(-18, "mail desk day %d" % day)
		host._close()
		check_guitar(-12, "leave desk day %d" % day)
	journey.state.day = 1
	journey.state.selected = "grandmother"
	journey.state.events.grandmother.step = 3
	host.campaign._open_paper(journey.current_step())
	check(host.modal.find_child("CampaignDocument",true,false) != null, "actual first letter mounted")
	mix()
	check(sound.emotional_music.playing and sound.music.volume_db < -40, "letter cue takes precedence")
	# Simulate the end of the one-shot while Anne keeps reading.
	sound.emotional_music.stop()
	check_guitar(-18, "still reading after the cue")
	host.modal.hide()
	check_guitar(-12, "hidden paper")
	host.modal.show()
	check_guitar(-18, "visible paper")
	host._close()
	var receiver:=preload("res://scripts/campaign/arthur_radio_tuner.gd").new()
	receiver.name="ArthurRadioTuner"
	host.modal=receiver
	host.add_child(receiver)
	receiver.configure(.73,language=="en",host._close)
	check_guitar(-18 + linear_to_db(.06), "listen for a station")
	check(is_equal_approx(bus_gain(sound.AMBIENT_BUS),.27), "station keeps its own gain")
	host.preferences.set_value("ambience",0.0)
	check_guitar(-18, "silent receiver leaves the desk mix alone")
	host.preferences.set_value("ambience",.27)
	check_guitar(-18 + linear_to_db(.06), "listen again")
	host.modal.hide()
	check_guitar(-12, "receiver no longer visible")
	host.modal.show()
	check_guitar(-18 + linear_to_db(.06), "receiver visible again")
	host._close()
	check_guitar(-12, "leave tuner")
	journey.state.selected = "music_found"
	for dependency in journey.event("music_found").get("after",[]):journey.state.events[dependency].done = true
	host.campaign._open_paper(journey.current_step())
	var card = host.modal
	var fold := card.find_child("MusicCardFold",true,false) as Button
	if is_instance_valid(fold):
		fold.pressed.emit()
		mix()
		var voice: AudioStreamPlayer = card.card_player
		check(voice.playing and voice.bus == sound.AMBIENT_BUS and not host.campaign.music.playing, "one foreground card")
		check(is_equal_approx(bus_gain(sound.AMBIENT_BUS),.27), "card does not attenuate its own channel")
		check(sound.music.volume_db < -35, "guitar clears the audible clue")
		var take := voice.get_stream_playback().get_instance_id()
		card._update_card_tune()
		check(voice.get_stream_playback().get_instance_id() == take, "repeated refresh does not restart the card")
		host.preferences.set_value("ambience",0.0)
		check_guitar(-18, "muted clue does not silence the guitar")
		check(AudioServer.is_bus_mute(AudioServer.get_bus_index(sound.AMBIENT_BUS)), "ambience zero stays muted")
		host.preferences.set_value("ambience",.27)
		fold.pressed.emit()
		check(not voice.playing, "folding stops the card")
	else:check(false, "open the actual sound card")
	host._close()
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await create_timer(.45).timeout
	check_guitar(-12, "street")
	await host._open_food_truck_kitchen(true)
	await process_frame
	check_guitar(-18, "working kitchen")
	if is_instance_valid(host.modal) and host.modal.name == "FoodTruckKitchen":
		var voices: Array = host.modal.kitchen.world.find_children("*","AudioStreamPlayer",true,false)
		check(voices.size() > 20 and voices.all(func(v):return v.bus == sound.SFX_BUS), "kitchen sounds remain on the effects slider")
		host.preferences.set_value("master",0.0)
		host.preferences.set_value("sfx",.37)
		mix()
		check(AudioServer.is_bus_mute(0) and is_equal_approx(bus_gain(sound.SFX_BUS),.37), "channel changes preserve master mute")
		host.preferences.set_value("master",.45)
		host.preferences.set_value("sfx",.61)
		await host.modal.shutdown_audio_for_quit()
	else:check(false, "kitchen mounted")
	host._close()
	check_guitar(-12, "return to the street")
	sound.recorder_focus = true
	mix()
	check(sound.music.stream_paused and sound._music_gain == 0.0, "field microphone takes precedence")
	sound.recorder_playback = true
	mix()
	check(is_equal_approx(bus_gain(sound.AMBIENT_BUS),.27 * .05), "replay lowers street ambience")
	host.preferences.set_value("sfx",.37)
	check(is_equal_approx(bus_gain(sound.AMBIENT_BUS),.27 * .05), "no one-frame ambience jump on a slider change")
	host.preferences.set_value("sfx",.61)
	sound.recorder_focus = false
	sound.recorder_playback = false
	check_guitar(-12, "leaving the recorder resumes the same guitar")
	check(sound.get_volumes() == channels and is_equal_approx(bus_gain("Master"),.45), "personal mix survives the route")
	check(is_equal_approx(bus_gain(sound.MUSIC_BUS),.39) and is_equal_approx(bus_gain(sound.AMBIENT_BUS),.27), "no gain drift")
	var transient := Control.new()
	transient.name = "DailyMailDesk"
	host.add_child(transient)
	sound.focus_surface(transient)
	check_guitar(-18, "temporary surface")
	transient.free()
	check_guitar(-12, "owner freed without a close callback")
	finish()

func finish() -> void:
	sound.shutdown()
	host.queue_free()
	await process_frame
	await process_frame
	print("AUDIO_SURFACE_FOCUS ", language, " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
