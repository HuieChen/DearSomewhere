extends SceneTree
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var audio = preload("res://modules/restaurant/world/kitchen_audio.gd").new()
	root.add_child(audio)
	for group: String in ["fry_egg","fry_vegetable","fry_meat","boil","simmer_sauce","flame","water","squeeze","pour_oil","pour","powder","powder_pepper"]:
		for variant in audio.banks[group].size():
			var stream: AudioStreamWAV = audio._stream(group,true)
			var frames := roundi(stream.get_length()*stream.mix_rate)
			checks += 1
			print("AUDIO_LOOP_FRAMES ",JSON.stringify({"group":group,"format":stream.format,"bytes":stream.data.size(),"frames":frames,"loop_end":stream.loop_end}))
			if stream.loop_mode!=AudioStreamWAV.LOOP_FORWARD or stream.loop_begin!=0 or absi(stream.loop_end-frames)>1:
				failures.append("loop uses decoded frame count for "+group+" (compressed byte counts are not sample positions)")
			checks += 1
			for path in audio.banks[group]:
				if audio._samples[path].loop_mode!=AudioStreamWAV.LOOP_DISABLED: failures.append("loop settings mutated the original recording: "+path)
	audio.queue_free()
	await process_frame
	await create_timer(.15).timeout
	for failure in failures: push_error(failure)
	print("%s: recorded loop frame bounds, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)
