extends SceneTree
const Sound=preload("res://scripts/ui/audio_feedback.gd")
var checks:=0
var failures:Array[String]=[]
var out:=""
var sound:AudioFeedback
var capture:AudioEffectCapture
func _initialize()->void:
    for arg:String in OS.get_cmdline_user_args():
        if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
    if out.is_empty():quit(2);return
    run.call_deferred()
func check(ok:bool,label:String)->void:
    checks+=1
    if not ok:failures.append(label);printerr(label)
func measure(name:String,occupied:bool)->Dictionary:
    for shot:AudioStreamPlayer in sound._shots:
        if is_instance_valid(shot):shot.stop();shot.queue_free()
    await process_frame;sound._clean_shots()
    await create_timer(.2).timeout;capture.clear_buffer()
    if occupied:
        for index:int in 10:sound._spawn("step","wood_piece.wav",-70,Sound.SFX_BUS)
        check(sound._shots.size()==10,"ten quiet contacts occupy the measured case")
    sound._spawn("stamp","stamp_1.wav",-18,Sound.SFX_BUS)
    await create_timer(.8).timeout
    var frames:=capture.get_buffer(capture.get_frames_available())
    var peak:=0.0;var energy:=0.0
    var pcm:=PackedByteArray();pcm.resize(frames.size()*4)
    for index:int in frames.size():
        var value:Vector2=frames[index]
        peak=maxf(peak,maxf(absf(value.x),absf(value.y)));energy+=value.length_squared()
        pcm.encode_s16(index*4,clampi(roundi(value.x*32767),-32768,32767));pcm.encode_s16(index*4+2,clampi(roundi(value.y*32767),-32768,32767))
    var wave:=AudioStreamWAV.new();wave.mix_rate=int(AudioServer.get_mix_rate());wave.stereo=true;wave.format=AudioStreamWAV.FORMAT_16_BITS;wave.data=pcm
    check(wave.save_to_wav(out.path_join(name+".wav"))==OK,"write actual mixer capture "+name)
    check(frames.size()>10000,"actual audio mixer supplies PCM "+name)
    check(peak>.001 and peak<.99,"contact is present without clipping "+name)
    return {"frames":frames.size(),"peak":peak,"rms":sqrt(energy/maxi(1,frames.size()*2))}
func run()->void:
    sound=Sound.new();sound.settings_path=out.path_join("qa/audio.cfg");root.add_child(sound)
    sound.set_location("post_office",720,true);sound.set_volumes(0,1,0);sound.set_process(false)
    var bus:=AudioServer.get_bus_index(Sound.SFX_BUS)
    capture=AudioEffectCapture.new();capture.buffer_length=2.0;AudioServer.add_bus_effect(bus,capture)
    var ordinary:Dictionary=await measure("stamp-normal",false)
    var occupied:Dictionary=await measure("stamp-occupied",true)
    var ratio:=float(occupied.rms)/maxf(float(ordinary.rms),.000001)
    check(ratio>.6 and ratio<1.5,"occupied mixer retains the same audible contact energy")
    AudioServer.remove_bus_effect(bus,AudioServer.get_bus_effect_count(bus)-1)
    sound.shutdown();sound.queue_free();await process_frame;await process_frame
    var report:={"checks":checks,"failures":failures,"normal":ordinary,"occupied":occupied,"energy_ratio":ratio,"method":"real AudioServer PCM capture; no subjective headphone claim"}
    FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
    print("POSTAL_MIX "+JSON.stringify(report));quit(0 if failures.is_empty() else 1)
