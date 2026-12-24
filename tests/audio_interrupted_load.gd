extends SceneTree
## Fault injection without changing any game file or the player's preferences.
class DelayedLayer extends AudioFeedback:
	var cold := true

	func _recording(path: String, raw_first := false) -> AudioStream:
		if path.ends_with("gentle_ocean_cc0.mp3"): return null
		if cold and path.ends_with("wind_bed.ogg"): return null
		return super._recording(path, raw_first)

func _initialize() -> void:
	if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	run.call_deferred()

func run() -> void:
	var sound := DelayedLayer.new()
	sound.settings_path = "user://qa/test-only-audio.cfg"
	root.add_child(sound)
	var wind: AudioStreamPlayer = sound._beds["wind_bed.ogg"]
	var passed := sound._configured and wind.stream == null and not sound._streams.has("wind_bed.ogg")
	passed = passed and sound.ambience.playing and sound.ambience.stream is AudioStreamOggVorbis
	sound.set_location("post_office", 540, true)
	sound.play("paper")
	passed = passed and sound.music.playing and sound._shots.size() == 1 and sound._shots[0].playing
	var guitar := sound.music.get_stream_playback().get_instance_id() if sound.music.has_stream_playback() else 0
	sound.cold = false
	await create_timer(4.1).timeout
	passed = passed and wind.playing and sound.music.has_stream_playback() and sound.music.get_stream_playback().get_instance_id() == guitar
	var end_owner := Node.new()
	root.add_child(end_owner)
	sound.play_emotional(end_owner)
	await create_timer(.16).timeout
	passed = passed and sound.emotional_music.playing
	sound.emotional_music.stop()
	await create_timer(.9).timeout
	passed = passed and not sound.emotional_music.playing
	sound.shutdown()
	sound._check_loops()
	var deadline := Time.get_ticks_msec()+1500
	while sound.has_pending_playbacks() and Time.get_ticks_msec()<deadline: await process_frame
	passed = passed and not sound.has_pending_playbacks()
	end_owner.queue_free()
	sound.queue_free()
	await process_frame
	await process_frame
	print("AUDIO_INTERRUPTED_LOAD ",passed)
	quit(0 if passed else 1)
