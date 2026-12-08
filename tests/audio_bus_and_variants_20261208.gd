extends SceneTree
const Sound = preload("res://scripts/ui/audio_feedback.gd")
const Workshop = preload("res://extensions/collage_letter/scripts/audio_manager.gd")
const Studio = preload("res://scripts/town_sound/record_shop/postal_studio.gd")
const Press = preload("res://scripts/town_sound/record_shop/PressingTable.gd")
var out := ""
var checks := 0
var failures: Array[String] = []
var readings: Array[Dictionary] = []
var capture: AudioEffectCapture
var sound: AudioFeedback

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): out=arg.trim_prefix("--qa-out=")
	if out.is_empty(): quit(2); return
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr(label)

func measure(label: String, action: Callable, seconds := .75) -> Dictionary:
	await create_timer(.15).timeout
	capture.clear_buffer()
	action.call()
	await create_timer(seconds).timeout
	var frames := capture.get_buffer(capture.get_frames_available())
	var peak := 0.0
	var energy := 0.0
	var pcm := PackedByteArray()
	pcm.resize(frames.size()*4)
	for i in frames.size():
		var value: Vector2 = frames[i]
		peak=maxf(peak,maxf(absf(value.x),absf(value.y)))
		energy += value.length_squared()
		pcm.encode_s16(i*4,clampi(roundi(value.x*32767),-32768,32767))
		pcm.encode_s16(i*4+2,clampi(roundi(value.y*32767),-32768,32767))
	var wav := AudioStreamWAV.new()
	wav.mix_rate=int(AudioServer.get_mix_rate());wav.stereo=true;wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.data=pcm
	check(wav.save_to_wav(out.path_join(label+".wav"))==OK,"capture saved: "+label)
	check(frames.size()>10000,"mixer supplies PCM: "+label)
	var result := {"label":label,"frames":frames.size(),"peak":peak,"rms":sqrt(energy/maxi(1,frames.size()*2))}
	readings.append(result)
	return result

func run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	check(AudioServer.get_driver_name()!="Dummy","real audio driver for PCM evidence")
	# Capture is before Master attenuation. Only this isolated process is quiet;
	# it cannot change Windows or another game's volume.
	AudioServer.set_bus_volume_db(0,-80.0)
	capture=AudioEffectCapture.new();capture.buffer_length=4.0
	AudioServer.add_bus_effect(0,capture)
	sound=Sound.new();sound.settings_path=out.path_join("preferences.cfg");root.add_child(sound)
	sound.set_location("post_office",600,true);sound.set_volumes(0,1,0);sound.set_process(false)
	var workshop=Workshop.new();root.add_child(workshop)
	var normal := await measure("workshop-key",func():workshop.play("TYPE_KEY"))
	check(normal.peak>.0001 and normal.peak<.9,"typewriter present without overload")
	sound.set_volumes(0,0,0)
	var silent := await measure("workshop-key-effects-off",func():workshop.play("TYPE_KEY"))
	check(silent.peak<.00001,"effects zero silences workbench key in actual Master mix")
	sound.set_volumes(0,1,0)
	var studio=Studio.new()
	if "--english" in OS.get_cmdline_user_args():studio.locale="en"
	root.add_child(studio)
	studio.player.stream=sound._stream("paper_3.wav")
	var record := await measure("record-preview",func():studio.player.play())
	check(record.peak>.0001,"record preview is audible")
	sound.set_volumes(0,0,0)
	silent=await measure("record-preview-effects-off",func():studio.player.play())
	check(silent.peak<.00001,"effects zero silences record preview in actual Master mix")
	sound.set_volumes(0,1,0)
	var press=Press.new();press.room=studio;press.model=studio.model
	press.audio=studio.player.stream;press.profile={};studio.add_child(press)
	press.step=3
	var contact := await measure("record-press",press.play_feedback)
	check(contact.peak>.000001,"record press has an audible physical contact")
	sound.set_volumes(0,0,0)
	silent=await measure("record-press-effects-off",press.play_feedback)
	check(silent.peak<.00001,"effects zero silences record pressing in actual Master mix")
	sound.set_volumes(0,1,0)
	# Runtime play() selects both variants. Its gains are measured rather than
	# recreating the mixing rules in this fixture.
	var variants := {}
	for n in 2:
		sound._elapsed+=1.0
		var level := await measure("delivery-variant-"+str(n),func():sound.play("deliver"))
		variants[sound._last_variant.deliver]=level.rms
	check(variants.size()==2,"delivery tests both random takes")
	var ratio: float=maxf(variants.values()[0],variants.values()[1])/maxf(.000001,minf(variants.values()[0],variants.values()[1]))
	check(ratio<1.6,"delivery alternatives differ by less than 4 dB RMS")
	# Source media stays the same and continuous feedback cannot monopolize the pool.
	for i in 30:
		sound._elapsed+=.17;sound.play("step")
	check(sound._shots.size()<=Sound.MAX_ACTION_VOICES,"footstep burst respects voice budget")
	# Every day reuses these buses. Exercise all day counters and quiet room /
	# street contexts, retaining each user's three independent levels.
	for day in range(1,6):
		for place in ["post_office","community_center","residential","lookout"]:
			sound.set_location(place,day*1440+720,place=="post_office")
			check(sound.minute==720,"day %d clock at %s"%[day,place])
			check(workshop.pool[(workshop.cursor+workshop.pool.size()-1)%workshop.pool.size()].bus==Sound.SFX_BUS,"day %d workbench retains shared effects route at %s"%[day,place])
			sound.set_volumes(.21,.37,.58);sound._process(.1)
			check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Sound.SFX_BUS)),linear_to_db(.37)),"day %d slider persists at %s"%[day,place])
	workshop.shutdown();workshop.queue_free();studio.queue_free();sound.shutdown();sound.queue_free()
	await process_frame;await process_frame
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	var report := {"checks":checks,"failures":failures,"readings":readings,"delivery_rms_ratio":ratio,"subjective_listening":"pending; no audio input available"}
	FileAccess.open(out.path_join("verified.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
	print("AUDIO_BUS_VARIANTS checks=%d failures=%d" % [checks,failures.size()]);quit(0 if failures.is_empty() else 1)
